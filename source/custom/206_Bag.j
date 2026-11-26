//TESH.scrollpos=0
//TESH.alwaysfold=0
library Bag /* v2.1a -- related: hiveworkshop.com/threads/bag-v1-6-1.252002/

*/ requires /*
        
        */ Inventory    /* hiveworkshop.com/threads/bag-v1-6-1.252002/


    Information
    ___________

        Extenstion library to "Inventory".
        It allows units the usage of the Bag Abilty,
        and handles all kind of item drop and pickup internaly with using the Inventor's API.
        

    Mechanics
    __________
    
        Items registered in Inventory are hidden by default.
        The Bag library switches between the current items inside the unit inventory,
        and the hidden items from Inventory, depending on the usage of the Bag ability.
        
        
    Importing
    __________
    
        Copy the bag ability to your map.
        Ensure that ABILITY_ID (directly after API docu) hold the bag's rawcode.
    
*/

//  --- API --- 
//! novjass
    struct Bag
    
    //  Functions to handle bags. (The bag ability will be added/removed automaticaly)
    
        static method getBagAmount takes unit u returns integer
        static method setBagAmount takes unit u, integer amount returns boolean
        static method addBag takes unit u, integer amount returns nothing
        
        static method getCurrentBag takes unit u returns integer
        static method setCurrentBag takes unit u, integer whichBag returns boolean
        static method removeBag takes unit u, integer whichBag returns boolean
        
    // Functions to handle inventory.
        
        static method getItem takes unit u, integer whichBag, integer whichSlot returns item
        static method setItem takes unit u, item it, integer whichBag, integer whichSlot returns boolean
        static method removeItem takes unit u, integer whichBag, item it returns boolean
        
    // The size of a bag equals the "UnitInventorySize()" of the unit when registered.
        

    //  You can registder code that runs when a unit uses bag ability. 
    
         static method register takes boolexpr bx returns triggercondition
         static method unregister takes triggercondition tc returns nothing
         
         //inside the code refer to:
            static unit Unit
//! endnovjass
// ==== End API ====
    
    struct Bag extends array
        private static constant integer ABILITY_ID = 'A04Y'
        
        private static constant trigger Handler = CreateTrigger()
        public static unit Unit
        public static method register takes boolexpr bx returns triggercondition
            return TriggerAddCondition(Handler, bx)
        endmethod
        public static method unregister takes triggercondition tc returns nothing
            call TriggerRemoveCondition(Handler, tc)
        endmethod
        
        public static method getBagAmount takes unit u returns integer
            return Inventory[u].getInventoryAmount()
        endmethod
        
        public static method setBagAmount takes unit u, integer amount returns boolean
            local Inventory this
            local integer size = getBagAmount(u)
            local integer i
            local boolean initCurrentBag
            
            if amount == size then
                return true
            endif
            
            set this = GetUnitId(u)
            set initCurrentBag = false
            
            if amount < 1 then
                if size < 1 then
                    return true
                endif
                
                // Remove all bags from unit
                if getCurrentBag(u) != 0 then
                    call setCurrentBag(u, 0)
                    set Unit = u
                    call TriggerEvaluate(Handler)
                endif
                call UnitRemoveAbility(u, ABILITY_ID)
                return Inventory[u].flush()
            endif
        
            if size > 0 then
                
                // Remove some bags from unit
                if amount < size then
                
                    if amount < getCurrentBag(u) then
                        call setCurrentBag(u, amount)
                        set Unit = u
                        call TriggerEvaluate(Handler)
                    endif
                    
                    loop
                        exitwhen amount >= size
                        call Inventory[u].removeInventory(size)
                        set size = size - 1
                    endloop
                endif
            else
                set initCurrentBag = UnitAddAbility(u, ABILITY_ID)
            endif
            
            call Inventory[u].setInventoryAmount(amount)
            loop
                exitwhen size > amount
                call this.inventory[size].init(5)
                set size = size + 1
            endloop
            
            if initCurrentBag then
                // apply current inventory to first bag
                set size = UnitInventorySize(u)
                loop
                    exitwhen size < 0
                    call this.inventory[0].addItemAtSlot(UnitItemInSlot(u, size), size)
                    set size = size - 1
                endloop
            endif
            
            return true
        endmethod
        
        public static method addBag takes unit u, integer amount returns nothing
            call setBagAmount(u, getBagAmount(u) + amount)
        endmethod
        
        private static constant integer SLOT_OFFSET = 852002
        private static method openInventory takes unit u, integer vectorPos returns nothing
            local Inventory this = GetUnitId(u)
            local integer i = this.inventory[vectorPos].item.size() - 1
            local item it
            set UnitInventory.pickUp_enabled = false
            set UnitInventory.order_enabled = false
            loop
                exitwhen i < 0
                
                set it = this.inventory[vectorPos].item[i]
                if it != null then
                    call SetItemVisible(it, true)
                    call UnitAddItem(u, it)
                    // For safety, move item to wanted slot
                    call IssueTargetOrderById(u, SLOT_OFFSET + i, it)
                endif
                set it = null
                set i = i - 1
            endloop
            set UnitInventory.pickUp_enabled = true
            set UnitInventory.order_enabled = true
            set it = null
        endmethod
        
        private static method dropCurrentInventory takes unit u returns nothing
            local integer i = UnitInventorySize(u)
            local item it
            set UnitInventory.drop_enabled = false
            loop
                exitwhen i < 0
                set it = UnitItemInSlot(u, i)
                if (it != null) then
                    call UnitRemoveItem(u, it)
                    call SetItemVisible(it, false)
                endif
                set i = i - 1
            endloop
            set UnitInventory.drop_enabled = true
        endmethod
        
        public static method getCurrentBag takes unit u returns integer
            if getBagAmount(u) == 0 then
                return -1
            else
                return Inventory[u].vectorPos
            endif
        endmethod
        
        public static method setCurrentBag takes unit u, integer whichBag returns boolean
        
            if (getBagAmount(u) == 0 or (not UnitAlive(u)) or (whichBag > getBagAmount(u)) )then
                return false
            endif
            if (whichBag == getCurrentBag(u) ) then
                return true
            endif
           
            call dropCurrentInventory(u)
            set Inventory[u].vectorPos = whichBag
            call openInventory(u, whichBag)
            return true
        endmethod
        
        private static method onCast takes nothing returns nothing
            local unit u
            
            if (GetSpellAbilityId() == ABILITY_ID) then
                
                set u = GetTriggerUnit()
                
                if getCurrentBag(u) == getBagAmount(u) then
                
                    // open 1st bag
                    call setCurrentBag(u, 0)
                    
                else
                    // open next bag
                    call setCurrentBag(u, getCurrentBag(u) + 1)
                
                endif
                set Unit = u
                call TriggerEvaluate(Handler)
            endif
            set u = null
        endmethod
        
        public static method removeBag takes unit u, integer whichBag returns boolean
            return Inventory[u].removeInventory(whichBag)
        endmethod
        
        public static method getItem takes unit u, integer whichBag, integer whichSlot returns item
            return Inventory[u].inventory[whichBag].item[whichSlot]
        endmethod
        
        public static method removeItem takes unit u, integer whichBag, item it returns boolean
            return Inventory[u].inventory[whichBag].removeItem(it)
        endmethod
        
        public static method setItem takes unit u, item it, integer whichBag, integer whichSlot returns boolean
            return Inventory[u].inventory[whichBag].addItemAtSlot(it, whichSlot)
        endmethod
        
        private static method onInit takes nothing returns nothing
            //call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, function thistype.onCast)
            call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, function thistype.onCast)
        endmethod

    endstruct
endlibrary
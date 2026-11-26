//TESH.scrollpos=0
//TESH.alwaysfold=0
library FullInventory /* v1.1a -- related: hiveworkshop.com/threads/bag-v1-6-1.252002/

*/ requires /*
        
        */ Inventory                /* hiveworkshop.com/threads/bag-v1-6-1.252002/
        */ OrderType                /* hiveworkshop.com/threads/ordertype.291223/
        */ TimerUtils               /* Vexorian -- wc3c.net/showthread.php?t=101322


    Information
    ___________

        Extenstion library to "Inventory".
        It allows to pickup/stack items with having full inventory.
        The default wc3 mechnaics don't allow picking up items with full inventory.

    Mechanics
    __________
    
        When a unit gets a move/smart order towards an item, and at same time
        it has full inventory, the unit would stop with error "Full Inventory".
        The system ignores this error, and orders the unit to move to x/y of wanted item,
        so it looks like the unit accpeted the first order. When the unit is close enough
        of the target item, the system will emulate a possible pickup/stacking with the item.
        
        ATTENTION.
        
        The default wc3 mechanis will play an eror sound and display a error message,
        when a unit tries to pickup an item with full inventory.
        You easily can disable both.
        
        GameInterface -> Text-Message-FullInventory -> Shift-double click it, and write in a space character.
        GameInterface -> Sound-FullInventory -> Shift-double click it, and write in a space character.
*/

//  API -- You can registder code that runs when a unit tries to add an item to a full inventory.
//! novjass
    struct FullInventory
    
         static method register takes boolexpr bx returns triggercondition
         static method unregister takes triggercondition tc returns nothing
         
         //inside the code refer to:
            static unit Unit
//! endnovjass
// ==== End API ====      
       
struct FullInventory extends array

    
    // set this to something close to the value inside your gameplay constants
    private static constant real PICKUP_RANGE = 120.
    
// ============================================================== //

    private unit whichUnit
    private item whichItem
    private real x
    private real y
    private timer clock
    
    private static constant trigger Handler = CreateTrigger()
    public static unit Unit
    public static method register takes boolexpr bx returns triggercondition
        return TriggerAddCondition(Handler, bx)
    endmethod
    public static method unregister takes triggercondition tc returns nothing
        call TriggerRemoveCondition(Handler, tc)
    endmethod
    
    private method destroy takes nothing returns nothing
        if IsUnitInGroup(.whichUnit, GROUP) then
            call GroupRemoveUnit(GROUP, .whichUnit)
            call ReleaseTimer(.clock)
            set .whichItem = null
            set .whichUnit = null
        endif
    endmethod
    
    // check if item is still available to be picked up
    private static method itemValidate takes item it returns boolean
        return GetItemTypeId(it) != 0 and IsItemVisible(it) and not IsItemOwned(it)
    endmethod
    
    // callback perodicly checks distance from unit and item, and then adds to inventory
    
    private static constant real INTERVAL = 0.1
    private static method callback takes nothing returns nothing
        local thistype this = GetTimerData(GetExpiredTimer())
        
        if (itemValidate(.whichItem)) then
            
            if (IsUnitInRangeXY(.whichUnit, .x, .y, PICKUP_RANGE)) then
                
                // double check with the current x/y of the item, to ensure the item wasn't moved somewhere else, however
                if IsUnitInRangeXY(.whichUnit, GetItemX(.whichItem), GetItemY(.whichItem), PICKUP_RANGE + 1) then
                    call Inventory[.whichUnit].addItem(.whichItem)
                endif
                set cancel_enabled_p = false
                call IssueImmediateOrderById(.whichUnit, ORDER_stop)
                set cancel_enabled_p = true
                call .destroy()
            endif
        else
             
            set cancel_enabled_p = false
            call IssueImmediateOrderById(.whichUnit, ORDER_stop)
            set cancel_enabled_p = true
            call .destroy()
            
        endif
    endmethod
    
    // start periodic callback
    private static constant group GROUP = CreateGroup()
    private static method create takes unit u, item it returns thistype
        local thistype this = GetUnitId(u)
        set .whichUnit = u
        set .whichItem = it
        set .x = GetItemX(it)
        set .y = GetItemY(it)
        
        set cancel_enabled_p = false
        call IssuePointOrderById(u, ORDER_move, .x, .y)
        set cancel_enabled_p = true
        
        if not IsUnitInGroup(u, GROUP) then
            set .clock = NewTimerEx(this)
            call TimerStart(.clock, INTERVAL, true, function thistype.callback)
            call GroupAddUnit(GROUP, u)
        endif
        
        return this
    endmethod
    
    // kein patrol, no
    private static method isMoveOrder takes integer orderId returns boolean
        return orderId == ORDER_smart or orderId == ORDER_move
    endmethod
    
    // onTargetOrder actually
    private static method onOrder takes nothing returns nothing
        local unit u = GetTriggerUnit()
        local item it = GetOrderTargetItem()
        if it != null and isMoveOrder(GetIssuedOrderId()) and (UnitInventory.getFreeSlot(u) == -1) then
            // order was on item, and inventory is full
            
            if (it != thistype(GetUnitId(u)).whichItem) then
                if IsUnitInGroup(u, Inventory.GROUP) then
                    if (Inventory[u].hasFreeSlot() or Inventory[u].hasStackableItem(it)) then
                        // start callback
                        call create(u, it)
                    else
                        set Unit = u
                        call TriggerEvaluate(Handler) 
                    endif
                elseif (UnitInventory.getItemStackableSlot(u, it) != -1) then
                     // start callback
                    call create(u, it)
                else
                    set Unit = u
                    call TriggerEvaluate(Handler) 
                endif
               
            else
                // targeted same item, do nothing
                
                // actually we must order unit to move again,
                // because by default it would stop, as it received a move order on an item with having ful inventory
                set cancel_enabled_p = false
                call IssuePointOrderById(u, ORDER_move, GetItemX(it), GetItemY(it))
                set cancel_enabled_p = true
            endif
        elseif IsUnitInGroup(u, GROUP) then
        
            // targeted something different, stop callback
            call thistype(GetUnitId(u)).destroy()
        endif
        
        set u = null
        set it = null
    endmethod
    
    /*
        onCancel will cancel the periodic check for any new no-target, or point-orders the unit gets
        because then, the unit obviously doesn't wanna pick up the item anymore.
    
        problem:
        The problem is that the unit has currently a "move" order onto a point,
        instead of a default itemTarget-order.
        So, when a Queue-Order like Avatar finished, then it will automaticaly order this normal move-point order again.
        The problem is, by nature we don't trust move orders, and usually cancel the periodic check.
        So the trick is, after we ordered a Queue-Order, we allow the same unit to make ONE move order,
        and if the move order is exactly the same as the old, means same x/y and onto a point, then we allow it.
        We also make a item validation check, to check if item visible at that very position, and pickable.
        These together hopefully ensure not to fail.
    
    */
    
    private static boolean cancel_enabled_p = true
    private boolean dirtyTrick
    private static method onCancel takes nothing returns nothing
        local unit u = GetTriggerUnit()
        local integer orderId = GetIssuedOrderId()
        local thistype this
        if IsUnitInGroup(u, GROUP) and cancel_enabled_p and OrderType[orderId] != OrderType.INSTANT then
            
            set this = thistype(GetUnitId(u))
            
            if OrderType[orderId] == OrderType.QUEUE then
                set .dirtyTrick = true
            elseif not .dirtyTrick or not (orderId == ORDER_move) or not (GetOrderPointX() == .x) or not  (GetOrderPointY() == .y) and itemValidate(.whichItem) then
                set .dirtyTrick = false
                call .destroy()
            endif
        endif
        set u = null
    endmethod
    
    private static method onDeindex takes nothing returns boolean
        if IsUnitInGroup(GetIndexedUnit(), GROUP) then
            call thistype(GetUnitId(GetIndexedUnit())).destroy()
        endif
        return false
    endmethod

    private static method onInit takes nothing returns nothing
        //call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, function thistype.onCancel)
        call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, function thistype.onCancel)
        call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_ORDER, function thistype.onCancel)
        call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, function thistype.onCancel)
        call OnUnitDeindex(function thistype.onDeindex)
        
        call RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, function thistype.onOrder)
    endmethod
endstruct
endlibrary
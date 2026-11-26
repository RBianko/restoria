function Trig_CodeGen_SaveActions takes nothing returns nothing
    // --------------------
    // Save players hero.
    // --------------------
    set udg_SaveCount=0
    set udg_Hero=udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())]
    set udg_TempPet=udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]
    set udg_Save[udg_SaveCount]=CodeGen_ConvertUnit(GetUnitTypeId(udg_Hero))
    // --------------------
    // Save heroes level.
    // --------------------
    set udg_SaveCount=( udg_SaveCount + 1 )
    set udg_Save[udg_SaveCount]=GetHeroLevel(udg_Hero)
    // --------------------
    // Save players gold.
    // --------------------
    set udg_SaveCount=( udg_SaveCount + 1 )
    set udg_Save[udg_SaveCount]=GetPlayerState(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD)
    // --------------------
    // Save heroes items.
    // --------------------
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        set udg_SaveCount=( udg_SaveCount + 1 )
        set udg_Item=UnitItemInSlotBJ(udg_Hero, GetForLoopIndexA())
        set udg_Save[udg_SaveCount]=CodeGen_ConvertItem(GetItemTypeId(udg_Item))
        // BOUND
        set udg_IB_Item=udg_Item
        set udg_IB_Key=GetHandleId(udg_IB_Item)
        set udg_IB_IsOwned=true
        set udg_IB_PlayerOwned=GetTriggerPlayer()
        call SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
        call SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    // --------------------
    // Save backpack items.
    // --------------------
    call s__Bag_setCurrentBag(udg_TempPet , 0)
    set udg_i=s__Bag_getCurrentBag(udg_TempPet)
    set bj_forLoopAIndex=0
    set bj_forLoopAIndexEnd=2
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        // Loop for Bags
        set udg_Bag=GetForLoopIndexA()
        set bj_forLoopBIndex=0
        set bj_forLoopBIndexEnd=6
        loop
            exitwhen bj_forLoopBIndex > bj_forLoopBIndexEnd
            // Loop for Items in Bag
            set udg_SaveCount=( udg_SaveCount + 1 )
            set udg_Slot=GetForLoopIndexB()
            set udg_Item=(LoadItemHandle(Table__ht, (((s__ItemVector_table[((s__InventoryData_item[(LoadInteger(Table__ht, (((s__IntegerVector_table[((s__InventoryVector_parent[(s__Inventory_inventory[(GetUnitUserData((((udg_TempPet )))))])]))]))), ((((( udg_Bag )))))))]))]))), (((( udg_Slot)))))) // INLINED!!
            set udg_Save[udg_SaveCount]=CodeGen_ConvertItem(GetItemTypeId(udg_Item))
            // BOUND
            set udg_IB_Item=udg_Item
            set udg_IB_Key=GetHandleId(udg_IB_Item)
            set udg_IB_IsOwned=true
            set udg_IB_PlayerOwned=GetOwningPlayer(GetTriggerUnit())
            call SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
            call SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
            set bj_forLoopBIndex=bj_forLoopBIndex + 1
        endloop
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    // --------------------
    // Set the filename for where the loadcode will be stored.
    // --------------------
    set udg_SaveLoad_Filename=( GetPlayerName(GetTriggerPlayer()) + ( " " + ( " " + ( ( GetUnitName(udg_Hero) + ( " (" + ( I2S(GetUnitLevel(udg_Hero)) + ")" ) ) ) + ".txt" ) ) ) )
    // --------------------
    // Show Code
    // --------------------
    set udg_Code=CodeGen_Compile()
    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 60.00, udg_Code)
endfunction

function InitTrig_CodeGen_Save takes nothing returns nothing
    set gg_trg_CodeGen_Save=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(0), "-save", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(1), "-save", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(2), "-save", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(3), "-save", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(4), "-save", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(5), "-save", true)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(6), "-save", true)
    call TriggerAddAction(gg_trg_CodeGen_Save, function Trig_CodeGen_SaveActions)
endfunction

function Trig_delete_itemFunc001Func002A takes nothing returns nothing
    call UnitRemoveItemFromSlotSwapped(S2I(SubStringBJ(GetEventPlayerChatString(), 3, 4)), GetEnumUnit())
    call RemoveItem(GetLastRemovedItem())
endfunction

function Trig_delete_itemActions takes nothing returns nothing
    if ( ( SubStringBJ(GetEventPlayerChatString(), 2, 3) == "d" ) ) then
        call ForGroupBJ(YDWEGetUnitsSelectedAllNull(GetTriggerPlayer()), function Trig_delete_itemFunc001Func002A)
        call DestroyGroup(bj_lastCreatedGroup)
    else
    endif
endfunction

function InitTrig_delete_item takes nothing returns nothing
    set gg_trg_delete_item=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(0), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(1), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(2), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(3), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(4), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(5), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(6), "-", false)
    call TriggerAddAction(gg_trg_delete_item, function Trig_delete_itemActions)
endfunction

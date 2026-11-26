function Trig_Teleport_IceHills_dialogConditions takes nothing returns boolean
    return ( ( GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] ) )
endfunction

function Trig_Teleport_IceHills_dialogActions takes nothing returns nothing
    call IssueImmediateOrder(GetEnteringUnit(), "stop")
    call DialogDisplayBJ(true, udg_TeleportDT[4], GetOwningPlayer(GetEnteringUnit()))
endfunction

function InitTrig_Teleport_IceHills_dialog takes nothing returns nothing
    set gg_trg_Teleport_IceHills_dialog=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_IceHills_dialog , gg_rct_Rect_083)
    call TriggerAddCondition(gg_trg_Teleport_IceHills_dialog, Condition(function Trig_Teleport_IceHills_dialogConditions))
    call TriggerAddAction(gg_trg_Teleport_IceHills_dialog, function Trig_Teleport_IceHills_dialogActions)
endfunction

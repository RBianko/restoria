function Trig_Teleport_Middlestone_dialogConditions takes nothing returns boolean
    return ( ( GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] ) )
endfunction

function Trig_Teleport_Middlestone_dialogActions takes nothing returns nothing
    call IssueImmediateOrder(GetEnteringUnit(), "stop")
    call DialogDisplayBJ(true, udg_TeleportDT[2], GetOwningPlayer(GetEnteringUnit()))
endfunction

function InitTrig_Teleport_Middlestone_dialog takes nothing returns nothing
    set gg_trg_Teleport_Middlestone_dialog=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Middlestone_dialog , gg_rct_TeleportT2)
    call TriggerAddCondition(gg_trg_Teleport_Middlestone_dialog, Condition(function Trig_Teleport_Middlestone_dialogConditions))
    call TriggerAddAction(gg_trg_Teleport_Middlestone_dialog, function Trig_Teleport_Middlestone_dialogActions)
endfunction

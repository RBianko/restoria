function Trig_Teleport_Great_Forest_dialogConditions takes nothing returns boolean
    return ( ( GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] ) )
endfunction

function Trig_Teleport_Great_Forest_dialogActions takes nothing returns nothing
    call IssueImmediateOrder(GetEnteringUnit(), "stop")
    call DialogDisplayBJ(true, udg_TeleportDT[1], GetOwningPlayer(GetEnteringUnit()))
endfunction

function InitTrig_Teleport_Great_Forest_dialog takes nothing returns nothing
    set gg_trg_Teleport_Great_Forest_dialog=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Great_Forest_dialog , gg_rct_TeleportT1)
    call TriggerAddCondition(gg_trg_Teleport_Great_Forest_dialog, Condition(function Trig_Teleport_Great_Forest_dialogConditions))
    call TriggerAddAction(gg_trg_Teleport_Great_Forest_dialog, function Trig_Teleport_Great_Forest_dialogActions)
endfunction

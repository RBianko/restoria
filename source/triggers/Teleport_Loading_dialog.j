function Trig_Teleport_Loading_dialogConditions takes nothing returns boolean
    return ( ( GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] ) )
endfunction

function Trig_Teleport_Loading_dialogActions takes nothing returns nothing
    call IssueImmediateOrder(GetEnteringUnit(), "stop")
    call DialogDisplayBJ(true, udg_TeleportDT[3], GetOwningPlayer(GetEnteringUnit()))
endfunction

function InitTrig_Teleport_Loading_dialog takes nothing returns nothing
    set gg_trg_Teleport_Loading_dialog=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010_Copy)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010_Copy_2)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010_Copy_4)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010_Copy_3)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010_Copy_5)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog , gg_rct_Rect_010_Copy_6)
    call TriggerAddCondition(gg_trg_Teleport_Loading_dialog, Condition(function Trig_Teleport_Loading_dialogConditions))
    call TriggerAddAction(gg_trg_Teleport_Loading_dialog, function Trig_Teleport_Loading_dialogActions)
endfunction

function Trig_PetsStayNearActions takes nothing returns nothing
    call IssuePointOrderLoc(gg_unit_nech_0746, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00U_0525), 150.00, 100.00)))
    call IssuePointOrderLoc(gg_unit_nfro_0524, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00S_0777), 150.00, 150.00)))
    call IssuePointOrderLoc(gg_unit_ndog_0521, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00Q_0775), 150.00, 150.00)))
    call IssuePointOrderLoc(gg_unit_nrac_0522, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_n00R_0776), 100.00, 150.00)))
    call IssuePointOrderLoc(gg_unit_nrac_0522, "move", GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_h02I_0246), 100.00, 150.00)))
endfunction

function InitTrig_PetsStayNear takes nothing returns nothing
    set gg_trg_PetsStayNear=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_PetsStayNear, 15.00)
    call TriggerAddAction(gg_trg_PetsStayNear, function Trig_PetsStayNearActions)
endfunction

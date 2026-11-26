function Trig_EnterOvoConditions takes nothing returns boolean
    return ( ( IsUnitAliveBJ(gg_unit_n008_0180) == false ) )
endfunction

function Trig_EnterOvoActions takes nothing returns nothing
    call SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________114))
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
endfunction

function InitTrig_EnterOvo takes nothing returns nothing
    set gg_trg_EnterOvo=CreateTrigger()
    call DisableTrigger(gg_trg_EnterOvo)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_EnterOvo , gg_rct_Sovuh2)
    call TriggerAddCondition(gg_trg_EnterOvo, Condition(function Trig_EnterOvoConditions))
    call TriggerAddAction(gg_trg_EnterOvo, function Trig_EnterOvoActions)
endfunction

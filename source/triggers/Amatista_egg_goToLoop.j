function Trig_Amatista_egg_goToLoopConditions takes nothing returns boolean
    return ( ( udg_BossPhase[1] == 2 ) )
endfunction

function Trig_Amatista_egg_goToLoopActions takes nothing returns nothing
    call IssuePointOrderLoc(gg_unit_n00E_0787, "move", GetRectCenter(udg_AmatistaGoTo))
endfunction

function InitTrig_Amatista_egg_goToLoop takes nothing returns nothing
    set gg_trg_Amatista_egg_goToLoop=CreateTrigger()
    call DisableTrigger(gg_trg_Amatista_egg_goToLoop)
    call TriggerRegisterTimerEventPeriodic(gg_trg_Amatista_egg_goToLoop, 1.00)
    call TriggerAddCondition(gg_trg_Amatista_egg_goToLoop, Condition(function Trig_Amatista_egg_goToLoopConditions))
    call TriggerAddAction(gg_trg_Amatista_egg_goToLoop, function Trig_Amatista_egg_goToLoopActions)
endfunction

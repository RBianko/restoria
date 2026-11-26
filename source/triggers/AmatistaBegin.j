function Trig_AmatistaBeginConditions takes nothing returns boolean
    return ( ( udg_BossPhase[1] == 0 ) )
endfunction

function Trig_AmatistaBeginActions takes nothing returns nothing
    call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "AmatistaBegin")
    set udg_BossPhase[1]=1
    call ConditionalTriggerExecute(gg_trg_Amatista_egg_runTimer)
    call IssuePointOrderLoc(gg_unit_n00E_0787, "patrol", GetRectCenter(gg_rct_AmatistaEntrase))
endfunction

function InitTrig_AmatistaBegin takes nothing returns nothing
    set gg_trg_AmatistaBegin=CreateTrigger()
    call TriggerAddCondition(gg_trg_AmatistaBegin, Condition(function Trig_AmatistaBeginConditions))
    call TriggerAddAction(gg_trg_AmatistaBegin, function Trig_AmatistaBeginActions)
endfunction

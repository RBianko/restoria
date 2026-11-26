function Trig_Bernaoz2Conditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A03P' ) )
endfunction

function Trig_Bernaoz2Func003001 takes nothing returns boolean
    return ( ( TimerGetElapsed(udg_TimerGlobal[1]) == 0.00 ) )
endfunction

function Trig_Bernaoz2Actions takes nothing returns nothing
    call UnitAddAbilityBJ('A03Q', GetSpellAbilityUnit())
    call StartTimerBJ(udg_TimerGlobal[1], false, 9.00)
    loop
        exitwhen ( (TimerGetElapsed(udg_TimerGlobal[1]) == 0.00) ) // INLINED!!
        call TriggerSleepAction(RMaxBJ(bj_WAIT_FOR_COND_MIN_INTERVAL, 1))
    endloop
    call UnitRemoveAbilityBJ('A03Q', GetSpellAbilityUnit())
    call DestroyTimer(udg_TimerGlobal[1])
endfunction

function InitTrig_Bernaoz2 takes nothing returns nothing
    set gg_trg_Bernaoz2=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_Bernaoz2, Condition(function Trig_Bernaoz2Conditions))
    call TriggerAddAction(gg_trg_Bernaoz2, function Trig_Bernaoz2Actions)
endfunction

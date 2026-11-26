function Trig_Amatista_egg_runTimerConditions takes nothing returns boolean
    return ( ( udg_BossPhase[1] == 1 ) )
endfunction

function Trig_Amatista_egg_runTimerActions takes nothing returns nothing
    call TriggerSleepAction(GetRandomReal(10.00, 15.00))
    set udg_BossPhase[1]=2
    set udg_RandomNumber=GetRandomInt(1, 4)
    if ( ( udg_RandomNumber == 1 ) ) then
        set udg_AmatistaGoTo=gg_rct_Amatista_spawnEgg1
    else
    endif
    if ( ( udg_RandomNumber == 2 ) ) then
        set udg_AmatistaGoTo=gg_rct_Amatista_spawnEgg2
    else
    endif
    if ( ( udg_RandomNumber == 3 ) ) then
        set udg_AmatistaGoTo=gg_rct_Amatista_spawnEgg3
    else
    endif
    if ( ( udg_RandomNumber == 4 ) ) then
        set udg_AmatistaGoTo=gg_rct_Amatista_spawnEgg4
    else
    endif
    call UnitAddAbility(gg_unit_n00E_0787, 'A040')
    call IssueImmediateOrder(gg_unit_n00E_0787, "windwalk")
    call EnableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
    call EnableTrigger(gg_trg_Amatista_egg_goToLoop)
endfunction

function InitTrig_Amatista_egg_runTimer takes nothing returns nothing
    set gg_trg_Amatista_egg_runTimer=CreateTrigger()
    call TriggerAddCondition(gg_trg_Amatista_egg_runTimer, Condition(function Trig_Amatista_egg_runTimerConditions))
    call TriggerAddAction(gg_trg_Amatista_egg_runTimer, function Trig_Amatista_egg_runTimerActions)
endfunction

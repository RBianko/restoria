function Trig_Amatista_egg_diedConditions takes nothing returns boolean
    return ( ( GetDyingUnit() == udg_AmatistaEgg ) )
endfunction

function Trig_Amatista_egg_diedActions takes nothing returns nothing
    set udg_BossPhase[1]=1
    call DestroyEffect(udg_AmatistaEffect[2])
    set udg_AmatistaEgg=null
    set udg_AmatistaEggSpawn=GetUnitLoc(null)
    set udg_AmatistaGoTo=null
    call IssueTargetOrder(gg_unit_n00E_0787, "attack", GetKillingUnitBJ())
    call DisableTrigger(GetTriggeringTrigger())
    call ConditionalTriggerExecute(gg_trg_Amatista_egg_runTimer)
endfunction

function InitTrig_Amatista_egg_died takes nothing returns nothing
    set gg_trg_Amatista_egg_died=CreateTrigger()
    call DisableTrigger(gg_trg_Amatista_egg_died)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_egg_died, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_Amatista_egg_died, Condition(function Trig_Amatista_egg_diedConditions))
    call TriggerAddAction(gg_trg_Amatista_egg_died, function Trig_Amatista_egg_diedActions)
endfunction

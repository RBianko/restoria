function Trig_Amatista_LS_chanceConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetAttacker()) == 'n00E' ) and ( GetAttackedUnitBJ() != udg_AmatistaLSUnit ) and ( GetRandomInt(1, 100) <= 10 ) )
endfunction

function Trig_Amatista_LS_chanceActions takes nothing returns nothing
    call DisableTrigger(GetTriggeringTrigger())
    set udg_AmatistaLSUnit=GetAttackedUnitBJ()
    call AddSpecialEffectTargetUnitBJ("overhead", udg_AmatistaLSUnit, "Abilities\\Spells\\Other\\Parasite\\ParasiteTarget.mdl")
    set udg_AmatistaEffect[1]=bj_lastCreatedEffect
    call TriggerSleepAction(10.00)
    call TriggerExecute(gg_trg_Amatista_LS_ended)
endfunction

function InitTrig_Amatista_LS_chance takes nothing returns nothing
    set gg_trg_Amatista_LS_chance=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_LS_chance, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_Amatista_LS_chance, Condition(function Trig_Amatista_LS_chanceConditions))
    call TriggerAddAction(gg_trg_Amatista_LS_chance, function Trig_Amatista_LS_chanceActions)
endfunction

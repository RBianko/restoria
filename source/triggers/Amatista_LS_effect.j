function Trig_Amatista_LS_effectConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetAttacker()) == 'n00E' ) and ( GetAttackedUnitBJ() == udg_AmatistaLSUnit ) )
endfunction

function Trig_Amatista_LS_effectActions takes nothing returns nothing
    call SetUnitLifeBJ(GetAttacker(), ( GetUnitStateSwap(UNIT_STATE_LIFE, GetAttacker()) + 150.00 ))
    call AddSpecialEffectTargetUnitBJ("chest", GetAttacker(), "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_Amatista_LS_effect takes nothing returns nothing
    set gg_trg_Amatista_LS_effect=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_LS_effect, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_Amatista_LS_effect, Condition(function Trig_Amatista_LS_effectConditions))
    call TriggerAddAction(gg_trg_Amatista_LS_effect, function Trig_Amatista_LS_effectActions)
endfunction

function Trig_Padshii_3_skill_add2Conditions takes nothing returns boolean
    return ( ( ( GetSpellAbilityId() == 'A04U' ) and ( GetUnitAbilityLevelSwapped('A04N', GetTriggerUnit()) >= 1 ) ) )
endfunction

function Trig_Padshii_3_skill_add2Actions takes nothing returns nothing
    call UnitAddAbilityBJ('A04P', GetTriggerUnit())
    call UnitAddAbilityBJ('A04C', GetTriggerUnit())
    call UnitAddAbilityBJ('A04R', GetSpellTargetUnit())
    call TriggerSleepAction(4.00)
    call UnitRemoveAbilityBJ('A04P', GetTriggerUnit())
    call UnitRemoveAbilityBJ('A04C', GetTriggerUnit())
    call UnitRemoveAbilityBJ('A04R', GetSpellTargetUnit())
endfunction

function InitTrig_Padshii_3_skill_add2 takes nothing returns nothing
    set gg_trg_Padshii_3_skill_add2=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_add2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_Padshii_3_skill_add2, Condition(function Trig_Padshii_3_skill_add2Conditions))
    call TriggerAddAction(gg_trg_Padshii_3_skill_add2, function Trig_Padshii_3_skill_add2Actions)
endfunction

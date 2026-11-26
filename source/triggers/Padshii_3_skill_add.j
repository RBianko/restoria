function Trig_Padshii_3_skill_addConditions takes nothing returns boolean
    return ( ( ( GetSpellAbilityId() == 'A04U' ) and ( GetUnitAbilityLevelSwapped('A04M', GetTriggerUnit()) >= 1 ) ) )
endfunction

function Trig_Padshii_3_skill_addActions takes nothing returns nothing
    call UnitAddAbilityBJ('A04Q', GetTriggerUnit())
    call UnitAddAbilityBJ('A04O', GetTriggerUnit())
    call UnitAddAbilityBJ('A04S', GetSpellTargetUnit())
    call TriggerSleepAction(4.00)
    call UnitRemoveAbilityBJ('A04Q', GetTriggerUnit())
    call UnitRemoveAbilityBJ('A04O', GetTriggerUnit())
    call UnitRemoveAbilityBJ('A04S', GetSpellTargetUnit())
endfunction

function InitTrig_Padshii_3_skill_add takes nothing returns nothing
    set gg_trg_Padshii_3_skill_add=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_add, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_Padshii_3_skill_add, Condition(function Trig_Padshii_3_skill_addConditions))
    call TriggerAddAction(gg_trg_Padshii_3_skill_add, function Trig_Padshii_3_skill_addActions)
endfunction

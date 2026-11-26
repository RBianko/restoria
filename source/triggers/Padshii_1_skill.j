function Trig_Padshii_1_skillConditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A04J' ) )
endfunction

function Trig_Padshii_1_skillActions takes nothing returns nothing
    if ( ( GetUnitAbilityLevelSwapped('A04N', GetTriggerUnit()) >= 1 ) ) then
        call SetUnitLifeBJ(GetSpellAbilityUnit(), ( GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellAbilityUnit()) + ( I2R(( GetHeroStatBJ(bj_HEROSTAT_STR, GetSpellAbilityUnit(), true) * 1 )) + ( ( I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())) * 50.00 ) + 50.00 ) ) ))
    else
        if ( ( GetUnitAbilityLevelSwapped('A04M', GetTriggerUnit()) >= 1 ) ) then
            call UnitDamageTargetBJ(GetSpellAbilityUnit(), GetSpellTargetUnit(), ( I2R(( GetHeroStatBJ(bj_HEROSTAT_AGI, GetSpellAbilityUnit(), true) * 1 )) + ( ( I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())) * 50.00 ) + 50.00 ) ), ATTACK_TYPE_MAGIC, DAMAGE_TYPE_NORMAL)
        else
        endif
    endif
endfunction

function InitTrig_Padshii_1_skill takes nothing returns nothing
    set gg_trg_Padshii_1_skill=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_1_skill, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_Padshii_1_skill, Condition(function Trig_Padshii_1_skillConditions))
    call TriggerAddAction(gg_trg_Padshii_1_skill, function Trig_Padshii_1_skillActions)
endfunction

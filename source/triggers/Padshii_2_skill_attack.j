function Trig_Padshii_2_skill_attackConditions takes nothing returns boolean
    return ( ( ( GetUnitTypeId(udg_GDD_DamageSource) == 'H000' ) and ( udg_GDD_Damage > 0.00 ) ) )
endfunction

function Trig_Padshii_2_skill_attackActions takes nothing returns nothing
    if ( ( GetUnitAbilityLevelSwapped('A04M', udg_GDD_DamageSource) >= 1 ) ) then
        call SetUnitLifeBJ(udg_GDD_DamageSource, ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamageSource) - ( I2R(GetHeroStatBJ(bj_HEROSTAT_AGI, udg_GDD_DamageSource, true)) * 0.25 ) ))
        call DisableTrigger(GetTriggeringTrigger())
        call UnitDamageTargetBJ(udg_GDD_DamageSource, udg_GDD_DamagedUnit, ( udg_GDD_Damage * 0.50 ), ATTACK_TYPE_MELEE, DAMAGE_TYPE_NORMAL)
        call EnableTrigger(GetTriggeringTrigger())
    else
        if ( ( GetUnitAbilityLevelSwapped('A04N', udg_GDD_DamageSource) >= 1 ) ) then
            call SetUnitLifeBJ(udg_GDD_DamageSource, ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamageSource) + ( I2R(GetHeroStatBJ(bj_HEROSTAT_STR, udg_GDD_DamageSource, true)) * 0.25 ) ))
            call SetUnitLifeBJ(udg_GDD_DamagedUnit, ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamagedUnit) + ( udg_GDD_Damage * 0.40 ) ))
        else
            call DisplayTextToForce(GetPlayersAll(), "TRIGSTR_4319")
        endif
    endif
endfunction

function InitTrig_Padshii_2_skill_attack takes nothing returns nothing
    set gg_trg_Padshii_2_skill_attack=CreateTrigger()
    call TriggerRegisterVariableEvent(gg_trg_Padshii_2_skill_attack, "udg_GDD_Event", EQUAL, 0)
    call TriggerAddCondition(gg_trg_Padshii_2_skill_attack, Condition(function Trig_Padshii_2_skill_attackConditions))
    call TriggerAddAction(gg_trg_Padshii_2_skill_attack, function Trig_Padshii_2_skill_attackActions)
endfunction

function Trig_VolwebnicaSkill1Conditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A016' ) )
endfunction

function Trig_VolwebnicaSkill1Actions takes nothing returns nothing
    if ( ( GetPlayerController(GetOwningPlayer(GetSpellTargetUnit())) == GetPlayerController(Player(PLAYER_NEUTRAL_AGGRESSIVE)) ) ) then
        call UnitDamageTargetBJ(GetSpellAbilityUnit(), GetSpellTargetUnit(), ( ( 25.00 * I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) ) + 75.00 ), ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL)
    else
        call SetUnitLifeBJ(GetSpellTargetUnit(), ( GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellTargetUnit()) + ( 75.00 + ( I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) * 25.00 ) ) ))
    endif
endfunction

function InitTrig_VolwebnicaSkill1 takes nothing returns nothing
    set gg_trg_VolwebnicaSkill1=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_VolwebnicaSkill1, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_VolwebnicaSkill1, Condition(function Trig_VolwebnicaSkill1Conditions))
    call TriggerAddAction(gg_trg_VolwebnicaSkill1, function Trig_VolwebnicaSkill1Actions)
endfunction

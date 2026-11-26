function Trig_MagTmiSkill1Conditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A01K' ) )
endfunction

function Trig_MagTmiSkill1Actions takes nothing returns nothing
    call SetUnitLifeBJ(GetSpellAbilityUnit(), ( GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellAbilityUnit()) + ( 50.00 + ( I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) * 25.00 ) ) ))
endfunction

function InitTrig_MagTmiSkill1 takes nothing returns nothing
    set gg_trg_MagTmiSkill1=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_MagTmiSkill1, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_MagTmiSkill1, Condition(function Trig_MagTmiSkill1Conditions))
    call TriggerAddAction(gg_trg_MagTmiSkill1, function Trig_MagTmiSkill1Actions)
endfunction

function Trig_Padshii_2_skill_animationConditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A04M' ) and ( GetSpellAbilityId() == 'A04N' ) )
endfunction

function Trig_Padshii_2_skill_animationActions takes nothing returns nothing
    call SetUnitAnimation(GetTriggerUnit(), "stand channel")
endfunction

function InitTrig_Padshii_2_skill_animation takes nothing returns nothing
    set gg_trg_Padshii_2_skill_animation=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_2_skill_animation, EVENT_PLAYER_UNIT_SPELL_CAST)
    call TriggerAddCondition(gg_trg_Padshii_2_skill_animation, Condition(function Trig_Padshii_2_skill_animationConditions))
    call TriggerAddAction(gg_trg_Padshii_2_skill_animation, function Trig_Padshii_2_skill_animationActions)
endfunction

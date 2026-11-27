--===========================================================================
-- Trigger: MagTmiSkill1
--===========================================================================
function Trig_MagTmiSkill1Conditions()
	return GetSpellAbilityId() == FourCC("A01K")
end

function Trig_MagTmiSkill1Actions()
	SetUnitLifeBJ(GetSpellAbilityUnit(), GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellAbilityUnit()) + (50.00 + (I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) * 25.00)))
end

--===========================================================================
function InitTrig_MagTmiSkill1()
	gg_trg_MagTmiSkill1 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_MagTmiSkill1, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_MagTmiSkill1, Condition(Trig_MagTmiSkill1Conditions))
	TriggerAddAction(gg_trg_MagTmiSkill1, Trig_MagTmiSkill1Actions)
end


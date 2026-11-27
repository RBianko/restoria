--===========================================================================
-- Trigger: VolwebnicaSkill1
--===========================================================================
function Trig_VolwebnicaSkill1Conditions()
	return GetSpellAbilityId() == FourCC("A016")
end

function Trig_VolwebnicaSkill1Actions()
	if GetPlayerController(GetOwningPlayer(GetSpellTargetUnit())) == GetPlayerController(Player(PLAYER_NEUTRAL_AGGRESSIVE)) then
		UnitDamageTargetBJ(GetSpellAbilityUnit(), GetSpellTargetUnit(), (25.00 * I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit()))) + 75.00, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL)
	else
		SetUnitLifeBJ(GetSpellTargetUnit(), GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellTargetUnit()) + (75.00 + (I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit())) * 25.00)))
	end
end

--===========================================================================
function InitTrig_VolwebnicaSkill1()
	gg_trg_VolwebnicaSkill1 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_VolwebnicaSkill1, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_VolwebnicaSkill1, Condition(Trig_VolwebnicaSkill1Conditions))
	TriggerAddAction(gg_trg_VolwebnicaSkill1, Trig_VolwebnicaSkill1Actions)
end


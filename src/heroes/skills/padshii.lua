--===========================================================================
-- Trigger: Padshii 1 skill
--===========================================================================
function Trig_Padshii_1_skillConditions()
	return GetSpellAbilityId() == FourCC("A04J")
end

function Trig_Padshii_1_skillActions()
	if GetUnitAbilityLevelSwapped(FourCC("A04N"), GetTriggerUnit()) >= 1 then
		SetUnitLifeBJ(GetSpellAbilityUnit(), GetUnitStateSwap(UNIT_STATE_LIFE, GetSpellAbilityUnit()) + (I2R(GetHeroStatBJ(bj_HEROSTAT_STR, GetSpellAbilityUnit(), true) * 1) + ((I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())) * 50.00) + 50.00)))
	else
		if GetUnitAbilityLevelSwapped(FourCC("A04M"), GetTriggerUnit()) >= 1 then
			UnitDamageTargetBJ(GetSpellAbilityUnit(), GetSpellTargetUnit(), I2R(GetHeroStatBJ(bj_HEROSTAT_AGI, GetSpellAbilityUnit(), true) * 1) + ((I2R(GetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetTriggerUnit())) * 50.00) + 50.00), ATTACK_TYPE_MAGIC, DAMAGE_TYPE_NORMAL)
		end
	end
end

--===========================================================================
function InitTrig_Padshii_1_skill()
	gg_trg_Padshii_1_skill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_1_skill, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Padshii_1_skill, Condition(Trig_Padshii_1_skillConditions))
	TriggerAddAction(gg_trg_Padshii_1_skill, Trig_Padshii_1_skillActions)
end

--===========================================================================
-- Trigger: Padshii 2 skill animation
--===========================================================================
function Trig_Padshii_2_skill_animationConditions()
	return (GetSpellAbilityId() == FourCC("A04M")) and (GetSpellAbilityId() == FourCC("A04N"))
end

function Trig_Padshii_2_skill_animationActions()
	SetUnitAnimation(GetTriggerUnit(), "stand channel")
end

--===========================================================================
function InitTrig_Padshii_2_skill_animation()
	gg_trg_Padshii_2_skill_animation = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_2_skill_animation, EVENT_PLAYER_UNIT_SPELL_CAST)
	TriggerAddCondition(gg_trg_Padshii_2_skill_animation, Condition(Trig_Padshii_2_skill_animationConditions))
	TriggerAddAction(gg_trg_Padshii_2_skill_animation, Trig_Padshii_2_skill_animationActions)
end

--===========================================================================
-- Trigger: Padshii 2 skill stance
--===========================================================================
function Trig_Padshii_2_skill_stanceConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("H000")
end

function Trig_Padshii_2_skill_stanceActions()
	ResetUnitAnimation(GetTriggerUnit())
	if GetSpellAbilityId() == FourCC("A04M") then
		DestroyEffect(udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
		UnitRemoveAbilityBJ(FourCC("A04M"), GetTriggerUnit())
		UnitAddAbilityBJ(FourCC("A04N"), GetTriggerUnit())
		udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = bj_lastCreatedEffect
	else
		if GetSpellAbilityId() == FourCC("A04N") then
			DestroyEffect(udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
			UnitRemoveAbilityBJ(FourCC("A04N"), GetTriggerUnit())
			UnitAddAbilityBJ(FourCC("A04M"), GetTriggerUnit())
			udg_Skill_padshii2[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = bj_lastCreatedEffect
		end
	end
end

--===========================================================================
function InitTrig_Padshii_2_skill_stance()
	gg_trg_Padshii_2_skill_stance = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_2_skill_stance, EVENT_PLAYER_UNIT_SPELL_FINISH)
	TriggerAddCondition(gg_trg_Padshii_2_skill_stance, Condition(Trig_Padshii_2_skill_stanceConditions))
	TriggerAddAction(gg_trg_Padshii_2_skill_stance, Trig_Padshii_2_skill_stanceActions)
end

--===========================================================================
-- Trigger: Padshii 2 skill attack
--===========================================================================
function Trig_Padshii_2_skill_attackConditions()
	return (GetUnitTypeId(udg_GDD_DamageSource) == FourCC("H000")) and (udg_GDD_Damage > 0.00)
end

function Trig_Padshii_2_skill_attackActions()
	if GetUnitAbilityLevelSwapped(FourCC("A04M"), udg_GDD_DamageSource) >= 1 then
		SetUnitLifeBJ(udg_GDD_DamageSource, GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamageSource) - (I2R(GetHeroStatBJ(bj_HEROSTAT_AGI, udg_GDD_DamageSource, true)) * 0.25))
		DisableTrigger(GetTriggeringTrigger())
		UnitDamageTargetBJ(udg_GDD_DamageSource, udg_GDD_DamagedUnit, udg_GDD_Damage * 0.50, ATTACK_TYPE_MELEE, DAMAGE_TYPE_NORMAL)
		EnableTrigger(GetTriggeringTrigger())
	else
		if GetUnitAbilityLevelSwapped(FourCC("A04N"), udg_GDD_DamageSource) >= 1 then
			SetUnitLifeBJ(udg_GDD_DamageSource, GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamageSource) + (I2R(GetHeroStatBJ(bj_HEROSTAT_STR, udg_GDD_DamageSource, true)) * 0.25))
			SetUnitLifeBJ(udg_GDD_DamagedUnit, GetUnitStateSwap(UNIT_STATE_LIFE, udg_GDD_DamagedUnit) + (udg_GDD_Damage * 0.40))
		else
			DisplayTextToForce(GetPlayersAll(), "TRIGSTR_4319")
		end
	end
end

--===========================================================================
function InitTrig_Padshii_2_skill_attack()
	gg_trg_Padshii_2_skill_attack = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Padshii_2_skill_attack, "udg_GDD_Event", EQUAL, 0)
	TriggerAddCondition(gg_trg_Padshii_2_skill_attack, Condition(Trig_Padshii_2_skill_attackConditions))
	TriggerAddAction(gg_trg_Padshii_2_skill_attack, Trig_Padshii_2_skill_attackActions)
end

--===========================================================================
-- Trigger: Padshii 3 skill animation
--===========================================================================
function Trig_Padshii_3_skill_animationConditions()
	return GetSpellAbilityId() == FourCC("A04U")
end

function Trig_Padshii_3_skill_animationActions()
	SetUnitAnimation(GetTriggerUnit(), "Victory")
end

--===========================================================================
function InitTrig_Padshii_3_skill_animation()
	gg_trg_Padshii_3_skill_animation = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_animation, EVENT_PLAYER_UNIT_SPELL_CAST)
	TriggerAddCondition(gg_trg_Padshii_3_skill_animation, Condition(Trig_Padshii_3_skill_animationConditions))
	TriggerAddAction(gg_trg_Padshii_3_skill_animation, Trig_Padshii_3_skill_animationActions)
end

--===========================================================================
-- Trigger: Padshii 3 skill add
--===========================================================================
function Trig_Padshii_3_skill_addConditions()
	return (GetSpellAbilityId() == FourCC("A04U")) and (GetUnitAbilityLevelSwapped(FourCC("A04M"), GetTriggerUnit()) >= 1)
end

function Trig_Padshii_3_skill_addActions()
	UnitAddAbilityBJ(FourCC("A04Q"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04O"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04S"), GetSpellTargetUnit())
	TriggerSleepAction(4.00)
	UnitRemoveAbilityBJ(FourCC("A04Q"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04O"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04S"), GetSpellTargetUnit())
end

--===========================================================================
function InitTrig_Padshii_3_skill_add()
	gg_trg_Padshii_3_skill_add = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_add, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Padshii_3_skill_add, Condition(Trig_Padshii_3_skill_addConditions))
	TriggerAddAction(gg_trg_Padshii_3_skill_add, Trig_Padshii_3_skill_addActions)
end

--===========================================================================
-- Trigger: Padshii 3 skill add2
--===========================================================================
function Trig_Padshii_3_skill_add2Conditions()
	return (GetSpellAbilityId() == FourCC("A04U")) and (GetUnitAbilityLevelSwapped(FourCC("A04N"), GetTriggerUnit()) >= 1)
end

function Trig_Padshii_3_skill_add2Actions()
	UnitAddAbilityBJ(FourCC("A04P"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04C"), GetTriggerUnit())
	UnitAddAbilityBJ(FourCC("A04R"), GetSpellTargetUnit())
	TriggerSleepAction(4.00)
	UnitRemoveAbilityBJ(FourCC("A04P"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04C"), GetTriggerUnit())
	UnitRemoveAbilityBJ(FourCC("A04R"), GetSpellTargetUnit())
end

--===========================================================================
function InitTrig_Padshii_3_skill_add2()
	gg_trg_Padshii_3_skill_add2 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Padshii_3_skill_add2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Padshii_3_skill_add2, Condition(Trig_Padshii_3_skill_add2Conditions))
	TriggerAddAction(gg_trg_Padshii_3_skill_add2, Trig_Padshii_3_skill_add2Actions)
end


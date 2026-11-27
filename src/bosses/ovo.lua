--===========================================================================
-- Trigger: EnterOvo
--===========================================================================
function Trig_EnterOvoConditions()
	return IsUnitAliveBJ(gg_unit_n008_0180) == false
end

function Trig_EnterOvoActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________114))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
end

--===========================================================================
function InitTrig_EnterOvo()
	gg_trg_EnterOvo = CreateTrigger()
	DisableTrigger(gg_trg_EnterOvo)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_EnterOvo, gg_rct_Sovuh2)
	TriggerAddCondition(gg_trg_EnterOvo, Condition(Trig_EnterOvoConditions))
	TriggerAddAction(gg_trg_EnterOvo, Trig_EnterOvoActions)
end

--===========================================================================
-- Trigger: ovo7run1
--
-- earth
--===========================================================================
function Trig_ovo7run1Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run1Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[1] = 1
		udg_Rune7owner[1] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________046), "Objects\\Spawnmodels\\NightElf\\EntBirthTarget\\EntBirthTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run1()
	gg_trg_ovo7run1 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run1, gg_rct________________046)
	TriggerAddCondition(gg_trg_ovo7run1, Condition(Trig_ovo7run1Conditions))
	TriggerAddAction(gg_trg_ovo7run1, Trig_ovo7run1Actions)
end

--===========================================================================
-- Trigger: ovo7run2
--
-- arcane
--===========================================================================
function Trig_ovo7run2Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run2Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[2] = 1
		udg_Rune7owner[2] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________047), "Abilities\\Spells\\Human\\Invisibility\\InvisibilityTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run2()
	gg_trg_ovo7run2 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run2, gg_rct________________047)
	TriggerAddCondition(gg_trg_ovo7run2, Condition(Trig_ovo7run2Conditions))
	TriggerAddAction(gg_trg_ovo7run2, Trig_ovo7run2Actions)
end

--===========================================================================
-- Trigger: ovo7run3
--
-- fire
--===========================================================================
function Trig_ovo7run3Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run3Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[3] = 1
		udg_Rune7owner[3] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________048), "Abilities\\Spells\\Other\\Doom\\DoomDeath.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run3()
	gg_trg_ovo7run3 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run3, gg_rct________________048)
	TriggerAddCondition(gg_trg_ovo7run3, Condition(Trig_ovo7run3Conditions))
	TriggerAddAction(gg_trg_ovo7run3, Trig_ovo7run3Actions)
end

--===========================================================================
-- Trigger: ovo7run4
--
-- life
--===========================================================================
function Trig_ovo7run4Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run4Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[4] = 1
		udg_Rune7owner[4] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________049), "Abilities\\Spells\\Human\\ManaFlare\\ManaFlareBoltImpact.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run4()
	gg_trg_ovo7run4 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run4, gg_rct________________049)
	TriggerAddCondition(gg_trg_ovo7run4, Condition(Trig_ovo7run4Conditions))
	TriggerAddAction(gg_trg_ovo7run4, Trig_ovo7run4Actions)
end

--===========================================================================
-- Trigger: ovo7run5
--
-- dark
--===========================================================================
function Trig_ovo7run5Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run5Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[5] = 1
		udg_Rune7owner[5] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________050), "Abilities\\Spells\\Other\\HowlOfTerror\\HowlCaster.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run5()
	gg_trg_ovo7run5 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run5, gg_rct________________050)
	TriggerAddCondition(gg_trg_ovo7run5, Condition(Trig_ovo7run5Conditions))
	TriggerAddAction(gg_trg_ovo7run5, Trig_ovo7run5Actions)
end

--===========================================================================
-- Trigger: ovo7run6
--
-- water
--===========================================================================
function Trig_ovo7run6Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run6Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[6] = 1
		udg_Rune7owner[6] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________051), "Objects\\Spawnmodels\\Naga\\NagaDeath\\NagaDeath.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run6()
	gg_trg_ovo7run6 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run6, gg_rct________________051)
	TriggerAddCondition(gg_trg_ovo7run6, Condition(Trig_ovo7run6Conditions))
	TriggerAddAction(gg_trg_ovo7run6, Trig_ovo7run6Actions)
end

--===========================================================================
-- Trigger: ovo7run7
--
-- wind
--===========================================================================
function Trig_ovo7run7Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run7Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[7] = 1
		udg_Rune7owner[7] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________052), "Abilities\\Spells\\Other\\Monsoon\\MonsoonBoltTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

--===========================================================================
function InitTrig_ovo7run7()
	gg_trg_ovo7run7 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run7, gg_rct________________052)
	TriggerAddCondition(gg_trg_ovo7run7, Condition(Trig_ovo7run7Conditions))
	TriggerAddAction(gg_trg_ovo7run7, Trig_ovo7run7Actions)
end

--===========================================================================
-- Trigger: ovo7runSkills
--===========================================================================
function Trig_ovo7runSkillsActions()
	DisableTrigger(gg_trg_ovo7run1)
	DisableTrigger(gg_trg_ovo7run2)
	DisableTrigger(gg_trg_ovo7run3)
	DisableTrigger(gg_trg_ovo7run4)
	DisableTrigger(gg_trg_ovo7run5)
	DisableTrigger(gg_trg_ovo7run6)
	DisableTrigger(gg_trg_ovo7run7)
	AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________053), "Abilities\\Spells\\Human\\MarkOfChaos\\MarkOfChaosTarget.mdl")
	TriggerSleepAction(0.10)
	SetUnitPositionLoc(gg_unit_n00I_0434, GetRectCenter(gg_rct________________053))
end

--===========================================================================
function InitTrig_ovo7runSkills()
	gg_trg_ovo7runSkills = CreateTrigger()
	TriggerAddAction(gg_trg_ovo7runSkills, Trig_ovo7runSkillsActions)
end

--===========================================================================
-- Trigger: OvoSkills
--===========================================================================
function Trig_OvoSkillsActions()
end

--===========================================================================
function InitTrig_OvoSkills()
	gg_trg_OvoSkills = CreateTrigger()
	TriggerAddAction(gg_trg_OvoSkills, Trig_OvoSkillsActions)
end


--===========================================================================
-- Trigger: SovuhInstEnter
--===========================================================================
function Trig_SovuhInstEnterConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_SovuhInstEnterActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_SovuhIn))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetEnteringUnit()), 0)
end

--===========================================================================
function InitTrig_SovuhInstEnter()
	gg_trg_SovuhInstEnter = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhInstEnter, gg_rct_SovuhEnter)
	TriggerAddCondition(gg_trg_SovuhInstEnter, Condition(Trig_SovuhInstEnterConditions))
	TriggerAddAction(gg_trg_SovuhInstEnter, Trig_SovuhInstEnterActions)
end

--===========================================================================
-- Trigger: SovuhInstLeave
--===========================================================================
function Trig_SovuhInstLeaveConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_SovuhInstLeaveActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_HeroSpawn1stVillage))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0)
end

--===========================================================================
function InitTrig_SovuhInstLeave()
	gg_trg_SovuhInstLeave = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhInstLeave, gg_rct_SovuhLeave)
	TriggerAddCondition(gg_trg_SovuhInstLeave, Condition(Trig_SovuhInstLeaveConditions))
	TriggerAddAction(gg_trg_SovuhInstLeave, Trig_SovuhInstLeaveActions)
end

--===========================================================================
-- Trigger: SovuhEnter
--===========================================================================
function Trig_SovuhEnterConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_SovuhEnterActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________097))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
	udg_BossPPL[2] = udg_BossPPL[2] + 1
	if udg_BossPPL[2] == 1 then
		SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n008_0180))
		ConditionalTriggerExecute(gg_trg_SovuhBegin)
	end
end

--===========================================================================
function InitTrig_SovuhEnter()
	gg_trg_SovuhEnter = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhEnter, gg_rct_Sovuh1)
	TriggerAddCondition(gg_trg_SovuhEnter, Condition(Trig_SovuhEnterConditions))
	TriggerAddAction(gg_trg_SovuhEnter, Trig_SovuhEnterActions)
end

--===========================================================================
-- Trigger: Sovuh EVADE
--===========================================================================
function Trig_Sovuh_EVADEFunc003Func016A()
	if ((((GetUnitTypeId(GetEnumUnit()) == FourCC("n006")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n003"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00W"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00Y"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00X")) then
		RemoveUnit(GetEnumUnit())
	end
end

function Trig_Sovuh_EVADEActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "Sovuh EVADE")
	udg_BossPPL[2] = udg_BossPPL[2] - 1
	if udg_BossPPL[2] == 0 then
		SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n008_0180))
		SetUnitManaBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_MANA, gg_unit_n008_0180))
		SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct_SovuhResp))
		udg_BossPhase[2] = 0
		udg_SovuhCount = 0
		DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
		DisableTrigger(gg_trg_SovuhSkillsTPLoop)
		DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
		EnableTrigger(gg_trg_SovuhSkillsUltimate)
		KillUnit(udg_SovuhSova)
		UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n008_0180)
		SetUnitInvulnerable(gg_unit_n008_0180, false)
		IssueImmediateOrder(gg_unit_n008_0180, "stop")
		UnitRemoveAbilityBJ(FourCC("A02T"), gg_unit_n008_0180)
		ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_SovuhArea, nil), Trig_Sovuh_EVADEFunc003Func016A)
	end
end

--===========================================================================
function InitTrig_Sovuh_EVADE()
	gg_trg_Sovuh_EVADE = CreateTrigger()
	TriggerAddAction(gg_trg_Sovuh_EVADE, Trig_Sovuh_EVADEActions)
end

--===========================================================================
-- Trigger: Sovuh onLeave
--===========================================================================
function Trig_Sovuh_onLeaveConditions()
	return ((IsUnitType(GetLeavingUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetLeavingUnit()) ~= FourCC("U002"))) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_Sovuh_onLeaveActions()
	ConditionalTriggerExecute(gg_trg_Sovuh_EVADE)
end

--===========================================================================
function InitTrig_Sovuh_onLeave()
	gg_trg_Sovuh_onLeave = CreateTrigger()
	YDWETriggerRegisterLeaveRectSimpleNull(gg_trg_Sovuh_onLeave, gg_rct_SovuhArea)
	TriggerAddCondition(gg_trg_Sovuh_onLeave, Condition(Trig_Sovuh_onLeaveConditions))
	TriggerAddAction(gg_trg_Sovuh_onLeave, Trig_Sovuh_onLeaveActions)
end

--===========================================================================
-- Trigger: Sovuh onDied
--===========================================================================
function Trig_Sovuh_onDiedConditions()
	return ((IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == true) and (RectContainsUnit(gg_rct_SovuhArea, GetDyingUnit()) == true)) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_Sovuh_onDiedActions()
	ConditionalTriggerExecute(gg_trg_Sovuh_EVADE)
end

--===========================================================================
function InitTrig_Sovuh_onDied()
	gg_trg_Sovuh_onDied = CreateTrigger()
	DisableTrigger(gg_trg_Sovuh_onDied)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Sovuh_onDied, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Sovuh_onDied, Condition(Trig_Sovuh_onDiedConditions))
	TriggerAddAction(gg_trg_Sovuh_onDied, Trig_Sovuh_onDiedActions)
end

--===========================================================================
-- Trigger: SovuhBegin
--===========================================================================
function Trig_SovuhBeginConditions()
	return udg_BossPhase[2] == 0
end

function Trig_SovuhBeginActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "SovuhBegin")
	udg_BossPhase[2] = 1
	IssuePointOrderLoc(gg_unit_n008_0180, "patrol", GetRectCenter(gg_rct________________097))
	EnableTrigger(gg_trg_SovuhSkillsTPLoop)
	EnableTrigger(gg_trg_SovuhSkillsSovaLoop)
end

--===========================================================================
function InitTrig_SovuhBegin()
	gg_trg_SovuhBegin = CreateTrigger()
	TriggerAddCondition(gg_trg_SovuhBegin, Condition(Trig_SovuhBeginConditions))
	TriggerAddAction(gg_trg_SovuhBegin, Trig_SovuhBeginActions)
end

--===========================================================================
-- Trigger: SovuhDead
--===========================================================================
function Trig_SovuhDeadConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n008")
end

function Trig_SovuhDeadFunc008A()
	if ((((GetUnitTypeId(GetEnumUnit()) == FourCC("n006")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n003"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00W"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00Y"))) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n00X")) then
		KillUnit(GetEnumUnit())
	end
end

function Trig_SovuhDeadActions()
	DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
	DisableTrigger(gg_trg_SovuhEnter)
	DisableTrigger(gg_trg_SovuhInstEnter)
	DisableTrigger(gg_trg_SovuhSkillsTPLoop)
	udg_BossPhase[2] = 4
	KillUnit(udg_SovuhSova)
	SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_RED)
	ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_SovuhArea, nil), Trig_SovuhDeadFunc008A)
end

--===========================================================================
function InitTrig_SovuhDead()
	gg_trg_SovuhDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhDead, Condition(Trig_SovuhDeadConditions))
	TriggerAddAction(gg_trg_SovuhDead, Trig_SovuhDeadActions)
end

--===========================================================================
-- Trigger: SovuhSkillsTPLoop
--===========================================================================
function Trig_SovuhSkillsTPLoopActions()
	ConditionalTriggerExecute(gg_trg_SovuhSkillsTP)
end

--===========================================================================
function InitTrig_SovuhSkillsTPLoop()
	gg_trg_SovuhSkillsTPLoop = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsTPLoop)
	TriggerRegisterTimerEventPeriodic(gg_trg_SovuhSkillsTPLoop, 22.00)
	TriggerAddAction(gg_trg_SovuhSkillsTPLoop, Trig_SovuhSkillsTPLoopActions)
end

--===========================================================================
-- Trigger: SovuhSkillsTP
--===========================================================================
function Trig_SovuhSkillsTPConditions()
	return udg_BossPhase[2] == 1
end

function Trig_SovuhSkillsTPActions()
	udg_SovuhPoint = GetUnitLoc(gg_unit_n008_0180)
	SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________110))
	AddSpecialEffectLocBJ(udg_SovuhPoint, "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	TriggerSleepAction(0.50)
	CreateNUnitsAtLoc(1, FourCC("n00X"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_SovuhPoint, bj_UNIT_FACING)
	udg_RandomNumber = GetRandomInt(1, 5)
	TriggerSleepAction(1.00)
	if udg_RandomNumber == 1 then
		SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________091))
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________091), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
	else
		if udg_RandomNumber == 2 then
			SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________092))
			AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________092), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
			DestroyEffect(bj_lastCreatedEffect)
		else
			if udg_RandomNumber == 3 then
				SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________093))
				AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________093), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
				DestroyEffect(bj_lastCreatedEffect)
			else
				if udg_RandomNumber == 4 then
					SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________094))
					AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________094), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
					DestroyEffect(bj_lastCreatedEffect)
				else
					if udg_RandomNumber == 5 then
						SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct________________095))
						AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________095), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
						DestroyEffect(bj_lastCreatedEffect)
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_SovuhSkillsTP()
	gg_trg_SovuhSkillsTP = CreateTrigger()
	TriggerAddCondition(gg_trg_SovuhSkillsTP, Condition(Trig_SovuhSkillsTPConditions))
	TriggerAddAction(gg_trg_SovuhSkillsTP, Trig_SovuhSkillsTPActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaLoop
--===========================================================================
function Trig_SovuhSkillsSovaLoopConditions()
	return udg_BossPhase[2] >= 1
end

function Trig_SovuhSkillsSovaLoopActions()
	CreateNUnitsAtLoc(1, FourCC("n00L"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRandomLocInRect(gg_rct________________096), bj_UNIT_FACING)
	udg_SovuhSova = GetLastCreatedUnit()
	SetUnitLifeBJ(udg_SovuhSova, 400.00 + (I2R(udg_BossPPL[2]) * 200.00))
	AddSpecialEffectTargetUnitBJ("origin", GetLastCreatedUnit(), "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851986, GetRectCenter(gg_rct________________091))
end

--===========================================================================
function InitTrig_SovuhSkillsSovaLoop()
	gg_trg_SovuhSkillsSovaLoop = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
	TriggerRegisterTimerEventPeriodic(gg_trg_SovuhSkillsSovaLoop, 35.00)
	TriggerAddCondition(gg_trg_SovuhSkillsSovaLoop, Condition(Trig_SovuhSkillsSovaLoopConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaLoop, Trig_SovuhSkillsSovaLoopActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova1
--===========================================================================
function Trig_SovuhSkillsSova1Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova1Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________092))
	EnableTrigger(gg_trg_SovuhSkillsSovaEnd)
end

--===========================================================================
function InitTrig_SovuhSkillsSova1()
	gg_trg_SovuhSkillsSova1 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova1, gg_rct________________091)
	TriggerAddCondition(gg_trg_SovuhSkillsSova1, Condition(Trig_SovuhSkillsSova1Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova1, Trig_SovuhSkillsSova1Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova2
--===========================================================================
function Trig_SovuhSkillsSova2Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova2Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________093))
end

--===========================================================================
function InitTrig_SovuhSkillsSova2()
	gg_trg_SovuhSkillsSova2 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova2, gg_rct________________092)
	TriggerAddCondition(gg_trg_SovuhSkillsSova2, Condition(Trig_SovuhSkillsSova2Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova2, Trig_SovuhSkillsSova2Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova3
--===========================================================================
function Trig_SovuhSkillsSova3Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova3Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________094))
end

--===========================================================================
function InitTrig_SovuhSkillsSova3()
	gg_trg_SovuhSkillsSova3 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova3, gg_rct________________093)
	TriggerAddCondition(gg_trg_SovuhSkillsSova3, Condition(Trig_SovuhSkillsSova3Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova3, Trig_SovuhSkillsSova3Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova4
--===========================================================================
function Trig_SovuhSkillsSova4Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova4Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________095))
end

--===========================================================================
function InitTrig_SovuhSkillsSova4()
	gg_trg_SovuhSkillsSova4 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova4, gg_rct________________094)
	TriggerAddCondition(gg_trg_SovuhSkillsSova4, Condition(Trig_SovuhSkillsSova4Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova4, Trig_SovuhSkillsSova4Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSova5
--===========================================================================
function Trig_SovuhSkillsSova5Conditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSova5Actions()
	IssuePointOrderByIdLoc(udg_SovuhSova, 851986, GetRectCenter(gg_rct________________096))
end

--===========================================================================
function InitTrig_SovuhSkillsSova5()
	gg_trg_SovuhSkillsSova5 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSova5, gg_rct________________095)
	TriggerAddCondition(gg_trg_SovuhSkillsSova5, Condition(Trig_SovuhSkillsSova5Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsSova5, Trig_SovuhSkillsSova5Actions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaEnd
--===========================================================================
function Trig_SovuhSkillsSovaEndConditions()
	return GetUnitTypeId(GetEnteringUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSovaEndActions()
	ConditionalTriggerExecute(gg_trg_SovuhSkillsSovaCreate)
end

--===========================================================================
function InitTrig_SovuhSkillsSovaEnd()
	gg_trg_SovuhSkillsSovaEnd = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhSkillsSovaEnd, gg_rct________________096)
	TriggerAddCondition(gg_trg_SovuhSkillsSovaEnd, Condition(Trig_SovuhSkillsSovaEndConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaEnd, Trig_SovuhSkillsSovaEndActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaCreate
--===========================================================================
function Trig_SovuhSkillsSovaCreateConditions()
	return udg_BossPhase[2] >= 1
end

function Trig_SovuhSkillsSovaCreateActions()
	DisableTrigger(GetTriggeringTrigger())
	DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
	AddSpecialEffectTargetUnitBJ("chest", udg_SovuhSova, "Abilities\\Spells\\Orc\\Purge\\PurgeBuffTarget.mdl")
	RemoveUnit(udg_SovuhSova)
	AddSpecialEffectTargetUnitBJ("chest", gg_unit_n008_0180, "Abilities\\Spells\\Human\\Avatar\\AvatarCaster.mdl")
	SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_LIFE, gg_unit_n008_0180) + 500.00)
	udg_RandomNumber = GetRandomInt(1, 2)
	if udg_RandomNumber == 1 then
		CreateNUnitsAtLoc(1, FourCC("n00W"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
		AddSpecialEffectTargetUnitBJ("chest", GetLastCreatedUnit(), "Abilities\\Spells\\Demon\\DemonBoltImpact\\DemonBoltImpact.mdl")
	else
		CreateNUnitsAtLoc(1, FourCC("n00Y"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
		AddSpecialEffectTargetUnitBJ("chest", GetLastCreatedUnit(), "Abilities\\Spells\\Items\\AIlb\\AIlbSpecialArt.mdl")
	end
end

--===========================================================================
function InitTrig_SovuhSkillsSovaCreate()
	gg_trg_SovuhSkillsSovaCreate = CreateTrigger()
	TriggerAddCondition(gg_trg_SovuhSkillsSovaCreate, Condition(Trig_SovuhSkillsSovaCreateConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaCreate, Trig_SovuhSkillsSovaCreateActions)
end

--===========================================================================
-- Trigger: SovuhSkillsSovaKill
--===========================================================================
function Trig_SovuhSkillsSovaKillConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00L")
end

function Trig_SovuhSkillsSovaKillActions()
	SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_LIFE, gg_unit_n008_0180) - 150.00)
	AddSpecialEffectTargetUnitBJ("chest", gg_unit_n008_0180, "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
end

--===========================================================================
function InitTrig_SovuhSkillsSovaKill()
	gg_trg_SovuhSkillsSovaKill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhSkillsSovaKill, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhSkillsSovaKill, Condition(Trig_SovuhSkillsSovaKillConditions))
	TriggerAddAction(gg_trg_SovuhSkillsSovaKill, Trig_SovuhSkillsSovaKillActions)
end

--===========================================================================
-- Trigger: SovuhSkillsUltimate
--===========================================================================
function Trig_SovuhSkillsUltimateActions()
	DisableTrigger(GetTriggeringTrigger())
	DisableTrigger(gg_trg_SovuhSkillsTPLoop)
	SetUnitPositionLocFacingBJ(gg_unit_n008_0180, GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
	AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________096), "Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl")
	CreateNUnitsAtLoc(1, FourCC("h01T"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
	UnitAddAbilityBJ(FourCC("AHbn"), GetLastCreatedUnit())
	IssueTargetOrderById(GetLastCreatedUnit(), 852486, gg_unit_n008_0180)
	RemoveUnit(GetLastCreatedUnit())
	SetUnitInvulnerable(gg_unit_n008_0180, true)
	UnitAddAbilityBJ(FourCC("A02T"), gg_unit_n008_0180)
	IssueImmediateOrder(GetTriggerUnit(), "starfall")
	udg_SovuhCount = 0
	EnableTrigger(gg_trg_SovuhSkillsUltimate1)
	udg_RandomNumber = GetRandomInt(1, 2)
	if udg_PlayerNumber == 1 then
		if udg_BossPhase[2] >= 1 then
			CreateNUnitsAtLoc(1, FourCC("n006"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________091), bj_UNIT_FACING)
			TriggerSleepAction(5.00)
			if udg_BossPhase[2] >= 1 then
				CreateNUnitsAtLoc(1, FourCC("n003"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________092), bj_UNIT_FACING)
				TriggerSleepAction(5.00)
				if udg_BossPhase[2] >= 1 then
					CreateNUnitsAtLoc(1, FourCC("n006"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________093), bj_UNIT_FACING)
					TriggerSleepAction(5.00)
					if udg_BossPhase[2] >= 1 then
						CreateNUnitsAtLoc(1, FourCC("n00W"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________094), bj_UNIT_FACING)
						TriggerSleepAction(5.00)
						if udg_BossPhase[2] >= 1 then
							CreateNUnitsAtLoc(1, FourCC("n00Y"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________095), bj_UNIT_FACING)
						end
					end
				end
			end
		end
	else
		if udg_BossPhase[2] >= 1 then
			CreateNUnitsAtLoc(1, FourCC("n003"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________091), bj_UNIT_FACING)
			TriggerSleepAction(5.00)
			if udg_BossPhase[2] >= 1 then
				CreateNUnitsAtLoc(1, FourCC("n006"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________092), bj_UNIT_FACING)
				TriggerSleepAction(5.00)
				if udg_BossPhase[2] >= 1 then
					CreateNUnitsAtLoc(1, FourCC("n003"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________093), bj_UNIT_FACING)
					TriggerSleepAction(5.00)
					if udg_BossPhase[2] >= 1 then
						CreateNUnitsAtLoc(1, FourCC("n00Y"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________094), bj_UNIT_FACING)
						TriggerSleepAction(5.00)
						if udg_BossPhase[2] >= 1 then
							CreateNUnitsAtLoc(1, FourCC("n00W"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________095), bj_UNIT_FACING)
						end
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_SovuhSkillsUltimate()
	gg_trg_SovuhSkillsUltimate = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_SovuhSkillsUltimate, gg_unit_n008_0180, LESS_THAN, 1000.00)
	TriggerAddAction(gg_trg_SovuhSkillsUltimate, Trig_SovuhSkillsUltimateActions)
end

--===========================================================================
-- Trigger: SovuhSkillsUltimate1
--===========================================================================
function Trig_SovuhSkillsUltimate1Conditions()
	return ((GetUnitTypeId(GetDyingUnit()) == FourCC("n00Y")) or (GetUnitTypeId(GetDyingUnit()) == FourCC("n00W"))) or ((GetUnitTypeId(GetDyingUnit()) == FourCC("n006")) or (GetUnitTypeId(GetDyingUnit()) == FourCC("n003")))
end

function Trig_SovuhSkillsUltimate1Actions()
	udg_SovuhCount = udg_SovuhCount + 1
	if udg_SovuhCount == 5 then
		DisableTrigger(GetTriggeringTrigger())
		EnableTrigger(gg_trg_SovuhSkillsTPLoop)
		UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n008_0180)
		SetUnitInvulnerable(gg_unit_n008_0180, false)
		IssueImmediateOrder(gg_unit_n008_0180, "stop")
		UnitRemoveAbilityBJ(FourCC("A02T"), gg_unit_n008_0180)
	end
end

--===========================================================================
function InitTrig_SovuhSkillsUltimate1()
	gg_trg_SovuhSkillsUltimate1 = CreateTrigger()
	DisableTrigger(gg_trg_SovuhSkillsUltimate1)
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhSkillsUltimate1, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhSkillsUltimate1, Condition(Trig_SovuhSkillsUltimate1Conditions))
	TriggerAddAction(gg_trg_SovuhSkillsUltimate1, Trig_SovuhSkillsUltimate1Actions)
end

--===========================================================================
-- Trigger: SovuhBomb
--===========================================================================
function Trig_SovuhBombConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00X")
end

function Trig_SovuhBombActions()
	AddSpecialEffectLocBJ(GetUnitLoc(GetDyingUnit()), "Units\\NightElf\\Wisp\\WispExplode.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_SovuhBomb()
	gg_trg_SovuhBomb = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhBomb, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_SovuhBomb, Condition(Trig_SovuhBombConditions))
	TriggerAddAction(gg_trg_SovuhBomb, Trig_SovuhBombActions)
end


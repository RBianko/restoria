--===========================================================================
-- Trigger: AmatistaInstEnter
--===========================================================================
function Trig_AmatistaInstEnterConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetEnteringUnit()) ~= FourCC("U002"))
end

function Trig_AmatistaInstEnterActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_AmatistaEntrase))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0)
	udg_BossPPL[1] = udg_BossPPL[1] + 1
	if udg_BossPPL[1] == 1 then
		SetUnitLifeBJ(gg_unit_n00E_0787, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n00E_0787))
		ConditionalTriggerExecute(gg_trg_AmatistaBegin)
	end
end

--===========================================================================
function InitTrig_AmatistaInstEnter()
	gg_trg_AmatistaInstEnter = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_AmatistaInstEnter, gg_rct_AmatistaEnter)
	TriggerAddCondition(gg_trg_AmatistaInstEnter, Condition(Trig_AmatistaInstEnterConditions))
	TriggerAddAction(gg_trg_AmatistaInstEnter, Trig_AmatistaInstEnterActions)
end

--===========================================================================
-- Trigger: AmatistaInst EVADE
--===========================================================================
function Trig_AmatistaInst_EVADEFunc003Func015A()
	if (GetUnitTypeId(GetEnumUnit()) == FourCC("n014")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n015")) then
		RemoveUnit(GetEnumUnit())
	end
end

function Trig_AmatistaInst_EVADEActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "AmatistaInst EVADE")
	udg_BossPPL[1] = udg_BossPPL[1] - 1
	if udg_BossPPL[1] == 0 then
		DisableTrigger(gg_trg_Amatista_egg_goToLoop)
		DisableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
		SetUnitPositionLoc(gg_unit_n00E_0787, GetRectCenter(gg_rct________________064))
		IssueImmediateOrder(gg_unit_n00E_0787, "stop")
		SetUnitLifeBJ(gg_unit_n00E_0787, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n00E_0787))
		udg_BossPhase[1] = 0
		KillUnit(udg_AmatistaEgg)
		udg_AmatistaGoTo = nil
		udg_AmatistaEgg = nil
		udg_AmatistaLSUnit = nil
		DestroyEffect(udg_AmatistaEffect[1])
		UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n00E_0787)
		SetUnitInvulnerable(gg_unit_n00E_0787, false)
		ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, nil), Trig_AmatistaInst_EVADEFunc003Func015A)
	end
end

--===========================================================================
function InitTrig_AmatistaInst_EVADE()
	gg_trg_AmatistaInst_EVADE = CreateTrigger()
	TriggerAddAction(gg_trg_AmatistaInst_EVADE, Trig_AmatistaInst_EVADEActions)
end

--===========================================================================
-- Trigger: AmatistaInst onLeave
--===========================================================================
function Trig_AmatistaInst_onLeaveConditions()
	return ((IsUnitType(GetLeavingUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetLeavingUnit()) ~= FourCC("U002"))) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_AmatistaInst_onLeaveActions()
	TriggerExecute(gg_trg_AmatistaInst_EVADE)
end

--===========================================================================
function InitTrig_AmatistaInst_onLeave()
	gg_trg_AmatistaInst_onLeave = CreateTrigger()
	YDWETriggerRegisterLeaveRectSimpleNull(gg_trg_AmatistaInst_onLeave, gg_rct_AmatistaArea)
	TriggerAddCondition(gg_trg_AmatistaInst_onLeave, Condition(Trig_AmatistaInst_onLeaveConditions))
	TriggerAddAction(gg_trg_AmatistaInst_onLeave, Trig_AmatistaInst_onLeaveActions)
end

--===========================================================================
-- Trigger: AmatistaInst onDied
--===========================================================================
function Trig_AmatistaInst_onDiedConditions()
	return ((IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == true) and (RectContainsUnit(gg_rct_AmatistaArea, GetDyingUnit()) == true)) and (GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER)
end

function Trig_AmatistaInst_onDiedActions()
	TriggerExecute(gg_trg_AmatistaInst_EVADE)
end

--===========================================================================
function InitTrig_AmatistaInst_onDied()
	gg_trg_AmatistaInst_onDied = CreateTrigger()
	DisableTrigger(gg_trg_AmatistaInst_onDied)
	TriggerRegisterAnyUnitEventBJ(gg_trg_AmatistaInst_onDied, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_AmatistaInst_onDied, Condition(Trig_AmatistaInst_onDiedConditions))
	TriggerAddAction(gg_trg_AmatistaInst_onDied, Trig_AmatistaInst_onDiedActions)
end

--===========================================================================
-- Trigger: AmatistaBegin
--===========================================================================
function Trig_AmatistaBeginConditions()
	return udg_BossPhase[1] == 0
end

function Trig_AmatistaBeginActions()
	DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "AmatistaBegin")
	udg_BossPhase[1] = 1
	ConditionalTriggerExecute(gg_trg_Amatista_egg_runTimer)
	IssuePointOrderLoc(gg_unit_n00E_0787, "patrol", GetRectCenter(gg_rct_AmatistaEntrase))
end

--===========================================================================
function InitTrig_AmatistaBegin()
	gg_trg_AmatistaBegin = CreateTrigger()
	TriggerAddCondition(gg_trg_AmatistaBegin, Condition(Trig_AmatistaBeginConditions))
	TriggerAddAction(gg_trg_AmatistaBegin, Trig_AmatistaBeginActions)
end

--===========================================================================
-- Trigger: AmatistaDead
--===========================================================================
function Trig_AmatistaDeadFunc007A()
	if (GetUnitTypeId(GetEnumUnit()) == FourCC("n014")) or (GetUnitTypeId(GetEnumUnit()) == FourCC("n015")) then
		KillUnit(GetEnumUnit())
	end
end

function Trig_AmatistaDeadActions()
	DisableTrigger(gg_trg_AmatistaInstEnter)
	DisableTrigger(gg_trg_AmatistaPoison)
	KillUnit(udg_AmatistaEgg)
	DestroyEffect(udg_AmatistaEffect[2])
	udg_BossPhase[1] = 4
	SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_RED)
	ForGroupBJ(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, nil), Trig_AmatistaDeadFunc007A)
end

--===========================================================================
function InitTrig_AmatistaDead()
	gg_trg_AmatistaDead = CreateTrigger()
	TriggerRegisterUnitEvent(gg_trg_AmatistaDead, gg_unit_n00E_0787, EVENT_UNIT_DEATH)
	TriggerAddAction(gg_trg_AmatistaDead, Trig_AmatistaDeadActions)
end

--===========================================================================
-- Trigger: Amatista_LS_effect
--===========================================================================
function Trig_Amatista_LS_effectConditions()
	return (GetUnitTypeId(GetAttacker()) == FourCC("n00E")) and (GetAttackedUnitBJ() == udg_AmatistaLSUnit)
end

function Trig_Amatista_LS_effectActions()
	SetUnitLifeBJ(GetAttacker(), GetUnitStateSwap(UNIT_STATE_LIFE, GetAttacker()) + 150.00)
	AddSpecialEffectTargetUnitBJ("chest", GetAttacker(), "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Amatista_LS_effect()
	gg_trg_Amatista_LS_effect = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_LS_effect, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Amatista_LS_effect, Condition(Trig_Amatista_LS_effectConditions))
	TriggerAddAction(gg_trg_Amatista_LS_effect, Trig_Amatista_LS_effectActions)
end

--===========================================================================
-- Trigger: Amatista_LS_chance
--===========================================================================
function Trig_Amatista_LS_chanceConditions()
	return ((GetUnitTypeId(GetAttacker()) == FourCC("n00E")) and (GetAttackedUnitBJ() ~= udg_AmatistaLSUnit)) and (GetRandomInt(1, 100) <= 10)
end

function Trig_Amatista_LS_chanceActions()
	DisableTrigger(GetTriggeringTrigger())
	udg_AmatistaLSUnit = GetAttackedUnitBJ()
	AddSpecialEffectTargetUnitBJ("overhead", udg_AmatistaLSUnit, "Abilities\\Spells\\Other\\Parasite\\ParasiteTarget.mdl")
	udg_AmatistaEffect[1] = bj_lastCreatedEffect
	TriggerSleepAction(10.00)
	TriggerExecute(gg_trg_Amatista_LS_ended)
end

--===========================================================================
function InitTrig_Amatista_LS_chance()
	gg_trg_Amatista_LS_chance = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_LS_chance, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Amatista_LS_chance, Condition(Trig_Amatista_LS_chanceConditions))
	TriggerAddAction(gg_trg_Amatista_LS_chance, Trig_Amatista_LS_chanceActions)
end

--===========================================================================
-- Trigger: Amatista_LS_ended
--===========================================================================
function Trig_Amatista_LS_endedActions()
	EnableTrigger(gg_trg_Amatista_LS_chance)
	udg_AmatistaLSUnit = nil
	DestroyEffect(udg_AmatistaEffect[1])
end

--===========================================================================
function InitTrig_Amatista_LS_ended()
	gg_trg_Amatista_LS_ended = CreateTrigger()
	TriggerAddAction(gg_trg_Amatista_LS_ended, Trig_Amatista_LS_endedActions)
end

--===========================================================================
-- Trigger: Amatista_egg_runTimer
--===========================================================================
function Trig_Amatista_egg_runTimerConditions()
	return udg_BossPhase[1] == 1
end

function Trig_Amatista_egg_runTimerActions()
	TriggerSleepAction(GetRandomReal(10.00, 15.00))
	udg_BossPhase[1] = 2
	udg_RandomNumber = GetRandomInt(1, 4)
	if udg_RandomNumber == 1 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg1
	end
	if udg_RandomNumber == 2 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg2
	end
	if udg_RandomNumber == 3 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg3
	end
	if udg_RandomNumber == 4 then
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg4
	end
	UnitAddAbility(gg_unit_n00E_0787, FourCC("A040"))
	IssueImmediateOrder(gg_unit_n00E_0787, "windwalk")
	EnableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
	EnableTrigger(gg_trg_Amatista_egg_goToLoop)
end

--===========================================================================
function InitTrig_Amatista_egg_runTimer()
	gg_trg_Amatista_egg_runTimer = CreateTrigger()
	TriggerAddCondition(gg_trg_Amatista_egg_runTimer, Condition(Trig_Amatista_egg_runTimerConditions))
	TriggerAddAction(gg_trg_Amatista_egg_runTimer, Trig_Amatista_egg_runTimerActions)
end

--===========================================================================
-- Trigger: Amatista_egg_goToLoop
--===========================================================================
function Trig_Amatista_egg_goToLoopConditions()
	return udg_BossPhase[1] == 2
end

function Trig_Amatista_egg_goToLoopActions()
	IssuePointOrderLoc(gg_unit_n00E_0787, "move", GetRectCenter(udg_AmatistaGoTo))
end

--===========================================================================
function InitTrig_Amatista_egg_goToLoop()
	gg_trg_Amatista_egg_goToLoop = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_egg_goToLoop)
	TriggerRegisterTimerEventPeriodic(gg_trg_Amatista_egg_goToLoop, 1.00)
	TriggerAddCondition(gg_trg_Amatista_egg_goToLoop, Condition(Trig_Amatista_egg_goToLoopConditions))
	TriggerAddAction(gg_trg_Amatista_egg_goToLoop, Trig_Amatista_egg_goToLoopActions)
end

--===========================================================================
-- Trigger: Amatista_egg_cameToEggSpawn
--===========================================================================
function Trig_Amatista_egg_cameToEggSpawnConditions()
	return (GetEnteringUnit() == gg_unit_n00E_0787) and (RectContainsLoc(udg_AmatistaGoTo, GetUnitLoc(GetTriggerUnit())) == true)
end

function Trig_Amatista_egg_cameToEggSpawnActions()
	UnitRemoveAbility(GetTriggerUnit(), FourCC("A040"))
	UnitRemoveBuffs(GetTriggerUnit(), true, false)
	DisableTrigger(GetTriggeringTrigger())
	DisableTrigger(gg_trg_Amatista_egg_goToLoop)
	IssueImmediateOrder(gg_unit_n00E_0787, "holdposition")
	SetUnitAnimation(GetEnteringUnit(), "spell")
	TriggerSleepAction(0.15)
	ConditionalTriggerExecute(gg_trg_Amatista_egg_create)
	TriggerSleepAction(0.15)
	EnableTrigger(gg_trg_Amatista_goToCenter)
	IssuePointOrderLoc(gg_unit_n00E_0787, "move", GetRectCenter(gg_rct_Amatista_center))
end

--===========================================================================
function InitTrig_Amatista_egg_cameToEggSpawn()
	gg_trg_Amatista_egg_cameToEggSpawn = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg2)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg3)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg1)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn, gg_rct_Amatista_spawnEgg4)
	TriggerAddCondition(gg_trg_Amatista_egg_cameToEggSpawn, Condition(Trig_Amatista_egg_cameToEggSpawnConditions))
	TriggerAddAction(gg_trg_Amatista_egg_cameToEggSpawn, Trig_Amatista_egg_cameToEggSpawnActions)
end

--===========================================================================
-- Trigger: Amatista_egg_create
--===========================================================================
function Trig_Amatista_egg_createConditions()
	return udg_BossPhase[1] == 2
end

function Trig_Amatista_egg_createActions()
	CreateNUnitsAtLoc(1, FourCC("e002"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(udg_AmatistaGoTo), bj_UNIT_FACING)
	udg_AmatistaEgg = GetLastCreatedUnit()
	udg_AmatistaEggSpawn = GetUnitLoc(udg_AmatistaEgg)
	SetUnitLifeBJ(udg_AmatistaEgg, 350.00 + (I2R(udg_BossPPL[1]) * 200.00))
	ConditionalTriggerExecute(gg_trg_Amatista_egg_spawnSpiders)
	AddSpecialEffectLocBJ(GetRectCenter(udg_AmatistaGoTo), "Abilities\\Spells\\Undead\\Web\\WebTarget.mdl")
	udg_AmatistaEffect[2] = bj_lastCreatedEffect
	EnableTrigger(gg_trg_Amatista_egg_died)
end

--===========================================================================
function InitTrig_Amatista_egg_create()
	gg_trg_Amatista_egg_create = CreateTrigger()
	TriggerAddCondition(gg_trg_Amatista_egg_create, Condition(Trig_Amatista_egg_createConditions))
	TriggerAddAction(gg_trg_Amatista_egg_create, Trig_Amatista_egg_createActions)
end

--===========================================================================
-- Trigger: Amatista_egg_spawnSpiders
--===========================================================================
function Trig_Amatista_egg_spawnSpidersActions()
	TriggerSleepAction(GetRandomReal(9.00, 13.00))
	if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
		AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
		CreateNUnitsAtLoc(1, FourCC("n014"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
		TriggerSleepAction(1.00)
		if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
			AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
			CreateNUnitsAtLoc(1, FourCC("n015"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
			TriggerSleepAction(1.00)
			if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
				AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
				CreateNUnitsAtLoc(1, FourCC("n014"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
				TriggerSleepAction(1.00)
				if (IsUnitAliveBJ(udg_AmatistaEgg) == true) and (udg_BossPhase[1] >= 1) then
					AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
					CreateNUnitsAtLoc(1, FourCC("n015"), Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
					KillUnit(udg_AmatistaEgg)
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Amatista_egg_spawnSpiders()
	gg_trg_Amatista_egg_spawnSpiders = CreateTrigger()
	TriggerAddAction(gg_trg_Amatista_egg_spawnSpiders, Trig_Amatista_egg_spawnSpidersActions)
end

--===========================================================================
-- Trigger: Amatista_egg_died
--===========================================================================
function Trig_Amatista_egg_diedConditions()
	return GetDyingUnit() == udg_AmatistaEgg
end

function Trig_Amatista_egg_diedActions()
	udg_BossPhase[1] = 1
	DestroyEffect(udg_AmatistaEffect[2])
	udg_AmatistaEgg = nil
	udg_AmatistaEggSpawn = GetUnitLoc(nil)
	udg_AmatistaGoTo = nil
	IssueTargetOrder(gg_unit_n00E_0787, "attack", GetKillingUnitBJ())
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_Amatista_egg_runTimer)
end

--===========================================================================
function InitTrig_Amatista_egg_died()
	gg_trg_Amatista_egg_died = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_egg_died)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Amatista_egg_died, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Amatista_egg_died, Condition(Trig_Amatista_egg_diedConditions))
	TriggerAddAction(gg_trg_Amatista_egg_died, Trig_Amatista_egg_diedActions)
end

--===========================================================================
-- Trigger: Amatista_goToCenter
--===========================================================================
function Trig_Amatista_goToCenterConditions()
	return GetEnteringUnit() == gg_unit_n00E_0787
end

function Trig_Amatista_goToCenterFunc004002002()
	return IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true
end

function Trig_Amatista_goToCenterActions()
	DisableTrigger(GetTriggeringTrigger())
	UnitRemoveBuffBJ(FourCC("B01A"), gg_unit_n00E_0787)
	udg_AmatistaShakleGroup = YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, Condition(Trig_Amatista_goToCenterFunc004002002))
	udg_AmatistaShakleUnit[1] = GroupPickRandomUnit(udg_AmatistaShakleGroup)
	GroupRemoveUnitSimple(udg_AmatistaShakleUnit[1], udg_AmatistaShakleGroup)
	IssueTargetOrder(gg_unit_n00E_0787, "ensnare", udg_AmatistaShakleUnit[1])
end

--===========================================================================
function InitTrig_Amatista_goToCenter()
	gg_trg_Amatista_goToCenter = CreateTrigger()
	DisableTrigger(gg_trg_Amatista_goToCenter)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_goToCenter, gg_rct_Amatista_center)
	TriggerAddCondition(gg_trg_Amatista_goToCenter, Condition(Trig_Amatista_goToCenterConditions))
	TriggerAddAction(gg_trg_Amatista_goToCenter, Trig_Amatista_goToCenterActions)
end

--===========================================================================
-- Trigger: AmatistaShakle
--===========================================================================
function Trig_AmatistaShakleConditions()
	return (GetSpellAbilityUnit() == gg_unit_n00E_0787) and (GetSpellAbilityId() == FourCC("A03Z"))
end

function Trig_AmatistaShakleActions()
	udg_AmatistaShakle = udg_BossPPL[1]
	bj_forLoopAIndex = 2
	bj_forLoopAIndexEnd = 4
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		CreateNUnitsAtLoc(1, FourCC("h01T"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetUnitLoc(GetSpellAbilityUnit()), bj_UNIT_FACING)
		udg_DummuUnit = GetLastCreatedUnit()
		UnitAddAbilityBJ(FourCC("A03Z"), udg_DummuUnit)
		udg_AmatistaShakleUnit[GetForLoopIndexA()] = GroupPickRandomUnit(udg_AmatistaShakleGroup)
		IssueTargetOrder(udg_DummuUnit, "ensnare", udg_AmatistaShakleUnit[GetForLoopIndexA()])
		GroupRemoveUnitSimple(udg_AmatistaShakleUnit[GetForLoopIndexA()], udg_AmatistaShakleGroup)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_AmatistaShakle()
	gg_trg_AmatistaShakle = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_AmatistaShakle, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_AmatistaShakle, Condition(Trig_AmatistaShakleConditions))
	TriggerAddAction(gg_trg_AmatistaShakle, Trig_AmatistaShakleActions)
end

--===========================================================================
-- Trigger: AmatistaPoison
--===========================================================================
function Trig_AmatistaPoisonConditions()
	return udg_BossPPL[1] >= 1
end

function Trig_AmatistaPoisonFunc001004001001002()
	return IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true
end

function Trig_AmatistaPoisonActions()
	CreateNUnitsAtLoc(1, FourCC("h01T"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetUnitLoc(GroupPickRandomUnit(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea, Condition(Trig_AmatistaPoisonFunc001004001001002)))), bj_UNIT_FACING)
	udg_DummuUnit1 = GetLastCreatedUnit()
	AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Items\\OrbVenom\\OrbVenomSpecialArt.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Other\\AcidBomb\\BottleImpact.mdl")
	udg_AmatistaEffect[3] = bj_lastCreatedEffect
	AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Human\\slow\\slowtarget.mdl")
	udg_AmatistaEffect[4] = bj_lastCreatedEffect
	UnitAddAbilityBJ(FourCC("A042"), udg_DummuUnit1)
	IssueImmediateOrder(udg_DummuUnit1, "immolation")
	TriggerSleepAction(5.00)
	RemoveUnit(udg_DummuUnit1)
	DestroyEffect(udg_AmatistaEffect[3])
	DestroyEffect(udg_AmatistaEffect[4])
end

--===========================================================================
function InitTrig_AmatistaPoison()
	gg_trg_AmatistaPoison = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_AmatistaPoison, 9.00)
	TriggerAddCondition(gg_trg_AmatistaPoison, Condition(Trig_AmatistaPoisonConditions))
	TriggerAddAction(gg_trg_AmatistaPoison, Trig_AmatistaPoisonActions)
end


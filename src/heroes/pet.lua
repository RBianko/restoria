--===========================================================================
-- Trigger: PetToggleShow
--
-- PetShow 
-- 0 - hidden
-- 1 - follow
-- 2 - cooldown
--===========================================================================
function Trig_PetToggleShowConditions()
	return (IsUnitAliveBJ(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]) == true) and (udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] ~= 2)
end

function Trig_PetToggleShowActions()
	if udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] == 0 then
		udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 2
		AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], GetUnitLoc(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]))
		AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		TriggerSleepAction(2)
		udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 1
	else
		if udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] == 1 then
			udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 2
			AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
			DestroyEffect(bj_lastCreatedEffect)
			SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], GetRandomLocInRect(gg_rct________________098))
			AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
			DestroyEffect(bj_lastCreatedEffect)
			TriggerSleepAction(2)
			udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] = 0
		end
	end
end

--===========================================================================
function InitTrig_PetToggleShow()
	gg_trg_PetToggleShow = CreateTrigger()
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(0))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(1))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(2))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(3))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(4))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(5))
	TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(6))
	TriggerAddCondition(gg_trg_PetToggleShow, Condition(Trig_PetToggleShowConditions))
	TriggerAddAction(gg_trg_PetToggleShow, Trig_PetToggleShowActions)
end

--===========================================================================
-- Trigger: PetTPNear
--===========================================================================
function Trig_PetTPNearActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (DistanceBetweenPoints(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), GetUnitLoc(udg_Pet[GetForLoopIndexA()])) >= 650.00) and (udg_PetShow[GetForLoopIndexA()] == 1) then
			AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetForLoopIndexA()]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
			SetUnitPositionLoc(udg_Pet[GetForLoopIndexA()], GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), 150.00, 150.00)))
			AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetForLoopIndexA()], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_PetTPNear()
	gg_trg_PetTPNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetTPNear, 2)
	TriggerAddAction(gg_trg_PetTPNear, Trig_PetTPNearActions)
end

--===========================================================================
-- Trigger: PetFollow
--===========================================================================
function Trig_PetFollowActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (DistanceBetweenPoints(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), GetUnitLoc(udg_Pet[GetForLoopIndexA()])) >= 300.00) and (udg_PetShow[GetForLoopIndexA()] == 1) then
			IssueTargetOrderById(udg_Pet[GetForLoopIndexA()], 851990, udg_PetHero[GetForLoopIndexA()])
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_PetFollow()
	gg_trg_PetFollow = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetFollow, 2.00)
	TriggerAddAction(gg_trg_PetFollow, Trig_PetFollowActions)
end

--===========================================================================
-- Trigger: PetAfraidAttack
--===========================================================================
function Trig_PetAfraidAttackConditions()
	return ((GetOwningPlayer(GetAttacker()) == Player(PLAYER_NEUTRAL_AGGRESSIVE)) and (GetOwningPlayer(GetAttackedUnitBJ()) == GetOwningPlayer(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]))) and (udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))] == 1)
end

function Trig_PetAfraidAttackFunc001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetAttackedUnitBJ())
end

function Trig_PetAfraidAttackActions()
	DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_PetAfraidAttackFunc001001001)), "TRIGSTR_4413")
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))], GetRandomLocInRect(gg_rct________________098))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetAfraidAttack()
	gg_trg_PetAfraidAttack = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttack, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttack, Condition(Trig_PetAfraidAttackConditions))
	TriggerAddAction(gg_trg_PetAfraidAttack, Trig_PetAfraidAttackActions)
end

--===========================================================================
-- Trigger: PetAfraidAttaced
--===========================================================================
function Trig_PetAfraidAttacedConditions()
	return ((GetOwningPlayer(GetAttackedUnitBJ()) == Player(PLAYER_NEUTRAL_AGGRESSIVE)) and (GetOwningPlayer(GetAttacker()) == GetOwningPlayer(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]))) and (udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))] == 1)
end

function Trig_PetAfraidAttacedFunc001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetAttacker())
end

function Trig_PetAfraidAttacedActions()
	DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_PetAfraidAttacedFunc001001001)), "TRIGSTR_4843")
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))], GetRandomLocInRect(gg_rct________________098))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetAfraidAttaced()
	gg_trg_PetAfraidAttaced = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttaced, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttaced, Condition(Trig_PetAfraidAttacedConditions))
	TriggerAddAction(gg_trg_PetAfraidAttaced, Trig_PetAfraidAttacedActions)
end

--===========================================================================
-- Trigger: PetAfraidCast
--===========================================================================
function Trig_PetAfraidCastConditions()
	return ((GetSpellAbilityUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))]) and (GetOwningPlayer(GetSpellTargetUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE))) and (udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))] == 1)
end

function Trig_PetAfraidCastFunc001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetSpellAbilityUnit())
end

function Trig_PetAfraidCastActions()
	DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_PetAfraidCastFunc001001001)), "TRIGSTR_4414")
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))], GetRandomLocInRect(gg_rct________________098))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetAfraidCast()
	gg_trg_PetAfraidCast = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidCast, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_PetAfraidCast, Condition(Trig_PetAfraidCastConditions))
	TriggerAddAction(gg_trg_PetAfraidCast, Trig_PetAfraidCastActions)
end

--===========================================================================
-- Trigger: PetSyncHP
--===========================================================================
function Trig_PetSyncHPActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if R2I(GetUnitLifePercent(udg_PetHero[GetForLoopIndexA()])) >= 5 then
			SetUnitLifePercentBJ(udg_Pet[GetForLoopIndexA()], GetUnitLifePercent(udg_PetHero[GetForLoopIndexA()]))
			SetUnitManaPercentBJ(udg_Pet[GetForLoopIndexA()], GetUnitManaPercent(udg_PetHero[GetForLoopIndexA()]))
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_PetSyncHP()
	gg_trg_PetSyncHP = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetSyncHP, 0.50)
	TriggerAddAction(gg_trg_PetSyncHP, Trig_PetSyncHPActions)
end

--===========================================================================
-- Trigger: PetPotions
--===========================================================================
function Trig_PetPotionsConditions()
	return GetTriggerUnit() == udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]
end

function Trig_PetPotionsActions()
	if GetItemTypeId(GetManipulatedItem()) == FourCC("I017") then
		SetUnitLifeBJ(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], GetUnitStateSwap(UNIT_STATE_LIFE, udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]) + 150.00)
		AddSpecialEffectTargetUnitBJ("chest", udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl")
	else
		if GetItemTypeId(GetManipulatedItem()) == FourCC("I018") then
			SetUnitManaBJ(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], GetUnitStateSwap(UNIT_STATE_MANA, udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]) + 50.00)
			AddSpecialEffectTargetUnitBJ("chest", udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], "Abilities\\Spells\\Items\\AIma\\AImaTarget.mdl")
		end
	end
end

--===========================================================================
function InitTrig_PetPotions()
	gg_trg_PetPotions = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetPotions, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_PetPotions, Condition(Trig_PetPotionsConditions))
	TriggerAddAction(gg_trg_PetPotions, Trig_PetPotionsActions)
end

--===========================================================================
-- Trigger: PetTPTown
--===========================================================================
function Trig_PetTPTownConditions()
	return GetSpellAbilityId() == FourCC("A04X")
end

function Trig_PetTPTownFunc001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_PetTPTownFunc001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
	DestroyEffect(bj_lastCreatedEffect)
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_PetTPTownActions()
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetOwningPlayer(GetTriggerUnit()), Condition(Trig_PetTPTownFunc001001002)), Trig_PetTPTownFunc001A)
end

--===========================================================================
function InitTrig_PetTPTown()
	gg_trg_PetTPTown = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetTPTown, EVENT_PLAYER_UNIT_SPELL_CAST)
	TriggerAddCondition(gg_trg_PetTPTown, Condition(Trig_PetTPTownConditions))
	TriggerAddAction(gg_trg_PetTPTown, Trig_PetTPTownActions)
end

--===========================================================================
-- Trigger: PetLevel
--===========================================================================
function Trig_PetLevelConditions()
	return GetLevelingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]
end

function Trig_PetLevelActions()
	SuspendHeroXPBJ(true, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
	SetHeroLevelBJ(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))], GetHeroLevel(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]) + 5, false)
	SuspendHeroXPBJ(false, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
end

--===========================================================================
function InitTrig_PetLevel()
	gg_trg_PetLevel = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetLevel, EVENT_PLAYER_HERO_LEVEL)
	TriggerAddCondition(gg_trg_PetLevel, Condition(Trig_PetLevelConditions))
	TriggerAddAction(gg_trg_PetLevel, Trig_PetLevelActions)
end

--===========================================================================
-- Trigger: PetHeroDead
--===========================================================================
function Trig_PetHeroDeadConditions()
	return GetDyingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_PetHeroDeadActions()
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))] = 0
	AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], GetRandomLocInRect(gg_rct________________110))
	AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_PetHeroDead()
	gg_trg_PetHeroDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetHeroDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_PetHeroDead, Condition(Trig_PetHeroDeadConditions))
	TriggerAddAction(gg_trg_PetHeroDead, Trig_PetHeroDeadActions)
end


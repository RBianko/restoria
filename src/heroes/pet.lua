-- Trigger: PetToggleShow
--
-- PetShow
-- 0 - hidden
-- 1 - follow
-- 2 - cooldown
local PET_BLINK_TARGET = "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl"
local PET_BLINK_CASTER = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl"

local function petBlinkTo(pet, x, y)
	DestroyEffect(AddSpecialEffect(PET_BLINK_TARGET, GetUnitX(pet), GetUnitY(pet)))
	SetUnitPosition(pet, x, y)
	DestroyEffect(AddSpecialEffectTarget(PET_BLINK_CASTER, pet, "chest"))
end

local function petBlinkToRect(pet, r)
	local x = GetRandomReal(GetRectMinX(r), GetRectMaxX(r))
	local y = GetRandomReal(GetRectMinY(r), GetRectMaxY(r))
	petBlinkTo(pet, x, y)
end

function Trig_PetToggleShowConditions()
	return (IsUnitAliveBJ(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]) == true) and (udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] ~= 2)
end

function Trig_PetToggleShowActions()
	local i = GetConvertedPlayerId(GetTriggerPlayer())
	local pet = udg_Pet[i]
	if udg_PetShow[i] == 0 then
		udg_PetShow[i] = 2
		local hero = udg_PetHero[i]
		petBlinkTo(pet, GetUnitX(hero), GetUnitY(hero))
		TriggerSleepAction(2)
		udg_PetShow[i] = 1
	elseif udg_PetShow[i] == 1 then
		udg_PetShow[i] = 2
		petBlinkToRect(pet, gg_rct________________098)
		TriggerSleepAction(2)
		udg_PetShow[i] = 0
	end
end

function InitTrig_PetToggleShow()
	gg_trg_PetToggleShow = CreateTrigger()
	for i = 0, 6 do
		TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(i))
	end
	TriggerAddCondition(gg_trg_PetToggleShow, Condition(Trig_PetToggleShowConditions))
	TriggerAddAction(gg_trg_PetToggleShow, Trig_PetToggleShowActions)
end

local function petDistance(i)
	local hero, pet = udg_PetHero[i], udg_Pet[i]
	local dx, dy = GetUnitX(hero) - GetUnitX(pet), GetUnitY(hero) - GetUnitY(pet)
	return SquareRoot(dx * dx + dy * dy)
end

-- Trigger: PetTPNear
function Trig_PetTPNearActions()
	for i = 1, 7 do
		if petDistance(i) >= 650.00 and udg_PetShow[i] == 1 then
			local hero = udg_PetHero[i]
			local x = GetRandomReal(GetUnitX(hero) - 75.00, GetUnitX(hero) + 75.00)
			local y = GetRandomReal(GetUnitY(hero) - 75.00, GetUnitY(hero) + 75.00)
			petBlinkTo(udg_Pet[i], x, y)
		end
	end
end

function InitTrig_PetTPNear()
	gg_trg_PetTPNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetTPNear, 2)
	TriggerAddAction(gg_trg_PetTPNear, Trig_PetTPNearActions)
end

-- Trigger: PetFollow
function Trig_PetFollowActions()
	for i = 1, 7 do
		if petDistance(i) >= 300.00 and udg_PetShow[i] == 1 then
			IssueTargetOrderById(udg_Pet[i], 851990, udg_PetHero[i])
		end
	end
end

function InitTrig_PetFollow()
	gg_trg_PetFollow = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetFollow, 2.00)
	TriggerAddAction(gg_trg_PetFollow, Trig_PetFollowActions)
end

local function petRunAway(owner, message)
	local i = GetConvertedPlayerId(owner)
	DisplayTextToPlayer(owner, 0, 0, message)
	udg_PetShow[i] = 0
	petBlinkToRect(udg_Pet[i], gg_rct________________098)
end

-- Only the hero and the pet put a shown pet to flight; summons and dummies of the owner do not.
local function petFightsWith(u)
	local i = GetConvertedPlayerId(GetOwningPlayer(u))
	return (u == udg_PetHero[i] or u == udg_Pet[i]) and udg_PetShow[i] == 1
end

-- Trigger: PetAfraidAttack
function Trig_PetAfraidAttackConditions()
	return GetOwningPlayer(GetAttacker()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and petFightsWith(GetAttackedUnitBJ())
end

function Trig_PetAfraidAttackActions()
	petRunAway(GetOwningPlayer(GetAttackedUnitBJ()), "|Cffffcc00You can't use a pet during a battle|r")
end

function InitTrig_PetAfraidAttack()
	gg_trg_PetAfraidAttack = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttack, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttack, Condition(Trig_PetAfraidAttackConditions))
	TriggerAddAction(gg_trg_PetAfraidAttack, Trig_PetAfraidAttackActions)
end

-- Trigger: PetAfraidAttaced
function Trig_PetAfraidAttacedConditions()
	return GetOwningPlayer(GetAttackedUnitBJ()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and petFightsWith(GetAttacker())
end

function Trig_PetAfraidAttacedActions()
	petRunAway(GetOwningPlayer(GetAttacker()), "|Cffffcc00You can't use a pet during a battle|r")
end

function InitTrig_PetAfraidAttaced()
	gg_trg_PetAfraidAttaced = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttaced, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttaced, Condition(Trig_PetAfraidAttacedConditions))
	TriggerAddAction(gg_trg_PetAfraidAttaced, Trig_PetAfraidAttacedActions)
end

-- Trigger: PetAfraidCast
function Trig_PetAfraidCastActions(caster, _, target)
	local pid = GetConvertedPlayerId(GetOwningPlayer(caster))
	if caster == udg_PetHero[pid] and target ~= nil and GetOwningPlayer(target) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and udg_PetShow[pid] == 1 then
		petRunAway(GetOwningPlayer(caster), "|Cffffcc00You can't use a pet during a battle|r")
	end
end

function InitTrig_PetAfraidCast()
	Spells.onCast(Trig_PetAfraidCastActions)
end

-- Trigger: PetSyncHP
function Trig_PetSyncHPActions()
	for i = 1, 7 do
		if R2I(GetUnitLifePercent(udg_PetHero[i])) >= 5 then
			SetUnitLifePercentBJ(udg_Pet[i], GetUnitLifePercent(udg_PetHero[i]))
			SetUnitManaPercentBJ(udg_Pet[i], GetUnitManaPercent(udg_PetHero[i]))
		end
	end
end

function InitTrig_PetSyncHP()
	gg_trg_PetSyncHP = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetSyncHP, 0.50)
	TriggerAddAction(gg_trg_PetSyncHP, Trig_PetSyncHPActions)
end

-- Trigger: PetPotions
function Trig_PetPotionsConditions()
	return GetTriggerUnit() == udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]
end

local PET_POTIONS = {
	[FourCC("I017")] = {life = 125}, [FourCC("I566")] = {life = 300}, [FourCC("I568")] = {life = 600}, [FourCC("I56A")] = {life = 1000},
	[FourCC("I018")] = {mana = 50}, [FourCC("I567")] = {mana = 120}, [FourCC("I569")] = {mana = 240}, [FourCC("I56B")] = {mana = 400},
}

function Trig_PetPotionsActions()
	local hero = udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]
	local potion = PET_POTIONS[GetItemTypeId(GetManipulatedItem())]
	if potion == nil then
		return
	end
	if potion.life then
		Heal.apply(GetTriggerUnit(), hero, potion.life, Heal.NO_CRIT)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Heal\\HealTarget.mdl", hero, "chest"))
	else
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MANA) + potion.mana)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIma\\AImaTarget.mdl", hero, "chest"))
	end
end

function InitTrig_PetPotions()
	gg_trg_PetPotions = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetPotions, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_PetPotions, Condition(Trig_PetPotionsConditions))
	TriggerAddAction(gg_trg_PetPotions, Trig_PetPotionsActions)
end

-- Trigger: PetTPTown
local PET_TELEPORT = FourCC("A04X")
local PET_TELEPORT_TICK = 0.10
local PET_TELEPORT_TICKS = 50
local PET_TELEPORT_EFFECT = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl"
local PET_TELEPORT_BUFF = "pet_teleport"
local petTeleporting = {}

function Trig_PetTPTownConditions()
	return GetSpellAbilityId() == PET_TELEPORT
end

-- The hero stands still for 5 s; death, a new hero unit or any lost life cancels and gives the cooldown back.
function Trig_PetTPTownActions()
	local pet = GetTriggerUnit()
	local owner = GetOwningPlayer(pet)
	local i = GetConvertedPlayerId(owner)
	local hero = udg_HeroPlayer[i]
	if petTeleporting[i] then
		return
	end
	if hero == nil or not UnitAlive(hero) then
		BlzEndUnitAbilityCooldown(pet, PET_TELEPORT)
		return
	end
	petTeleporting[i] = true
	BlzPauseUnitEx(hero, true)
	local fx = AddSpecialEffectTarget(PET_TELEPORT_EFFECT, hero, "origin")
	local life = GetWidgetLife(hero)
	local ticks = 0
	local timer = CreateTimer()
	TimerStart(timer, PET_TELEPORT_TICK, true, function()
		ticks = ticks + 1
		local current = GetWidgetLife(hero)
		local interrupted = not UnitAlive(hero) or udg_HeroPlayer[i] ~= hero or current < life - 0.5
		life = math.max(life, current)
		if not interrupted and ticks < PET_TELEPORT_TICKS then
			return
		end
		PauseTimer(timer)
		DestroyTimer(timer)
		DestroyEffect(fx)
		BlzPauseUnitEx(hero, false)
		petTeleporting[i] = nil
		SafeCall(BuffBar.hide, hero, PET_TELEPORT_BUFF)
		if interrupted then
			BlzEndUnitAbilityCooldown(pet, PET_TELEPORT)
			DisplayTextToPlayer(owner, 0, 0, "|cffffcc00Teleport interrupted|r")
			return
		end
		TeleportPlayerHeroes(owner, Respawn.spawnRect(GetUnitX(hero), GetUnitY(hero)))
	end)
	SafeCall(BuffBar.show, hero, PET_TELEPORT_BUFF, {
		name = "Teleporting",
		icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
		tip = "Returning to the respawn point. Losing health interrupts the teleport.",
		duration = PET_TELEPORT_TICK * PET_TELEPORT_TICKS,
		harmful = false,
	})
end

function InitTrig_PetTPTown()
	gg_trg_PetTPTown = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetTPTown, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_PetTPTown, Condition(Trig_PetTPTownConditions))
	TriggerAddAction(gg_trg_PetTPTown, Trig_PetTPTownActions)
end

-- Trigger: PetLevel
function Trig_PetLevelConditions()
	return GetLevelingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]
end

-- SetHeroLevel does nothing while hero XP is suspended; the pet keeps XP suspended so only its hero levels it.
function PetSyncLevel(pet, hero)
	if pet == nil or hero == nil then
		return
	end
	local target = GetHeroLevel(hero) + 5
	SuspendHeroXP(pet, false)
	local level = GetHeroLevel(pet)
	if target > level then
		SetHeroLevel(pet, target, false)
	elseif target < level then
		UnitStripHeroLevel(pet, level - target)
	end
	SuspendHeroXP(pet, true)
end

function Trig_PetLevelActions()
	local hero = GetLevelingUnit()
	PetSyncLevel(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(hero))], hero)
end

function InitTrig_PetLevel()
	gg_trg_PetLevel = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetLevel, EVENT_PLAYER_HERO_LEVEL)
	TriggerAddCondition(gg_trg_PetLevel, Condition(Trig_PetLevelConditions))
	TriggerAddAction(gg_trg_PetLevel, Trig_PetLevelActions)
end

-- Trigger: PetHeroDead
function Trig_PetHeroDeadConditions()
	return GetDyingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_PetHeroDeadActions()
	local i = GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))
	udg_PetShow[i] = 0
	petBlinkToRect(udg_Pet[i], gg_rct________________110)
end

function InitTrig_PetHeroDead()
	gg_trg_PetHeroDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetHeroDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_PetHeroDead, Condition(Trig_PetHeroDeadConditions))
	TriggerAddAction(gg_trg_PetHeroDead, Trig_PetHeroDeadActions)
end

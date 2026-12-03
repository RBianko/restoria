Amatista = {}

do
	local SPIDERS = {"n014", "n015", "n014", "n015"}
	local POLL = 0.10

	Boss.define{
		id = "amatista",
		lineHeight = 210.00,
		type = "n00E",
		level = 20,
		name = "|cFF4D4464Amatista|r",
		lines = {
			intro = "Welcome to my web, little flies.",
		},
		home = "gg_rct________________064",
		facing = 332.63,
		respawn = 240.00,
		arena = {rect = "gg_rct_AmatistaArea", portals = {{from = "gg_rct_AmatistaEnter", to = "gg_rct_AmatistaEntrase"}}},
		tempAbilities = {"A040"},
		tuning = {
			eggDelay = {10.00, 15.00},
			hatchDelay = {9.00, 13.00},
			spiderStep = 1.00,
			walkTimeout = 20.00,
			poisonEvery = 9.00,
			markChance = 10,
			markTime = 10.00,
		},
		onStart = function(fight)
			Amatista.start(fight)
		end,
		onDeath = function()
			SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_RED)
		end,
		onRespawn = function()
			SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_GREEN)
		end,
	}

	local function between(range)
		return GetRandomReal(range[1], range[2])
	end

	local function enemiesInArena()
		local found = {}
		local g = CreateGroup()
		GroupEnumUnitsInRect(g, gg_rct_AmatistaArea, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if UnitAlive(u) and IsUnitEnemy(u, Player(PLAYER_NEUTRAL_AGGRESSIVE)) then
				found[#found + 1] = u
			end
		end)
		DestroyGroup(g)
		return found
	end

	local function takeRandom(list)
		if #list == 0 then
			return nil
		end
		return table.remove(list, GetRandomInt(1, #list))
	end

	function Amatista.ensnare(fight)
		local boss = fight.def.unit
		UnitRemoveAbility(boss, FourCC("B01A"))
		fight.snareTargets = enemiesInArena()
		local target = takeRandom(fight.snareTargets)
		if target then
			IssueTargetOrder(boss, "ensnare", target)
		end
	end

	function Amatista.ensnareMore(fight)
		local boss = fight.def.unit
		local targets = fight.snareTargets or {}
		for _ = 2, 4 do
			local target = takeRandom(targets)
			if target == nil then
				return
			end
			local dummy = fight:dummy("h01T", GetUnitX(boss), GetUnitY(boss), 5.00)
			UnitAddAbility(dummy, FourCC("A03Z"))
			IssueTargetOrder(dummy, "ensnare", target)
		end
	end

	function Amatista.poison(fight)
		local targets = enemiesInArena()
		if #targets == 0 then
			return
		end
		local target = targets[GetRandomInt(1, #targets)]
		local dummy = fight:spawn("h01T", GetUnitX(target), GetUnitY(target))
		local x, y = GetUnitX(dummy), GetUnitY(dummy)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Items\\OrbVenom\\OrbVenomSpecialArt.mdl", x, y))
		local bottle = fight:effect(AddSpecialEffect("Abilities\\Spells\\Other\\AcidBomb\\BottleImpact.mdl", x, y))
		local slow = fight:effect(AddSpecialEffect("Abilities\\Spells\\Human\\slow\\slowtarget.mdl", x, y))
		UnitAddAbility(dummy, FourCC("A042"))
		IssueImmediateOrder(dummy, "immolation")
		fight:emit("poison")
		fight:after(5.00, function()
			RemoveUnit(dummy)
			fight:destroy(bottle)
			fight:destroy(slow)
		end)
	end

	-- Polls instead of one long wait so the cycle notices an egg the players killed.
	local function waitUnless(wait, seconds, stop)
		local left = seconds
		while left > 0.01 do
			if stop() then
				return true
			end
			local step = math.min(POLL, left)
			wait(step)
			left = left - step
		end
		return stop()
	end

	local function walkTo(fight, wait, rect)
		local boss = fight.def.unit
		local x, y = GetRectCenterX(rect), GetRectCenterY(rect)
		UnitAddAbility(boss, FourCC("A040"))
		IssueImmediateOrder(boss, "windwalk")
		local waited, sinceOrder = 0.00, 0.75
		while not RectContainsUnit(rect, boss) do
			if waited >= fight.def.tuning.walkTimeout then
				UnitRemoveAbility(boss, FourCC("A040"))
				UnitRemoveBuffs(boss, true, false)
				IssueImmediateOrder(boss, "stop")
				fight:emit("walk_timeout")
				return false
			end
			if sinceOrder >= 1.00 then
				IssuePointOrder(boss, "move", x, y)
				sinceOrder = 0.00
			end
			wait(POLL)
			waited, sinceOrder = waited + POLL, sinceOrder + POLL
		end
		return true
	end

	local function layEgg(fight, wait, rect)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		UnitRemoveAbility(boss, FourCC("A040"))
		UnitRemoveBuffs(boss, true, false)
		IssueImmediateOrder(boss, "holdposition")
		SetUnitAnimation(boss, "spell")
		wait(0.15)
		local egg = fight:spawn("e002", GetRectCenterX(rect), GetRectCenterY(rect))
		local x, y = GetUnitX(egg), GetUnitY(egg)
		local life = BossShares.of("amatista", "eggLife")
		BlzSetUnitMaxHP(egg, life)
		SetUnitState(egg, UNIT_STATE_LIFE, life)
		fight.egg, fight.eggKiller = egg, nil
		local web = fight:effect(AddSpecialEffect("Abilities\\Spells\\Undead\\Web\\WebTarget.mdl", x, y))
		fight:emit("egg")
		local hatch = between(tuning.hatchDelay)
		local function eggDead()
			return not UnitAlive(egg)
		end
		wait(0.15)
		fight.toCenter = true
		IssuePointOrder(boss, "move", GetRectCenterX(gg_rct_Amatista_center), GetRectCenterY(gg_rct_Amatista_center))
		if not waitUnless(wait, hatch - 0.15, eggDead) then
			for i = 1, #SPIDERS do
				if i > 1 and waitUnless(wait, tuning.spiderStep, eggDead) then
					break
				end
				DestroyEffect(AddSpecialEffect("Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl", x, y))
				fight:spawn(SPIDERS[i], x, y)
				fight:emit("spider:" .. SPIDERS[i])
			end
			if UnitAlive(egg) then
				KillUnit(egg)
			end
		end
		fight.egg = nil
		fight:destroy(web)
		fight:emit("egg_dead")
		if fight.eggKiller then
			IssueTargetOrder(boss, "attack", fight.eggKiller)
		end
	end

	local function eggCycle(fight)
		return function(wait)
			local rects = {gg_rct_Amatista_spawnEgg1, gg_rct_Amatista_spawnEgg2, gg_rct_Amatista_spawnEgg3, gg_rct_Amatista_spawnEgg4}
			while true do
				wait(between(fight.def.tuning.eggDelay))
				local rect = rects[GetRandomInt(1, #rects)]
				fight.toCenter = false
				fight:emit("run")
				if walkTo(fight, wait, rect) then
					layEgg(fight, wait, rect)
				end
			end
		end
	end

	function Amatista.start(fight)
		local boss = fight.def.unit
		IssuePointOrder(boss, "patrol", GetRectCenterX(gg_rct_AmatistaEntrase), GetRectCenterY(gg_rct_AmatistaEntrase))
		fight:every(fight.def.tuning.poisonEvery, function()
			Amatista.poison(fight)
		end)
		fight:every(POLL, function()
			if fight.toCenter and RectContainsUnit(gg_rct_Amatista_center, boss) then
				fight.toCenter = false
				fight:emit("center")
				Amatista.ensnare(fight)
			end
		end)
		fight:run(eggCycle(fight))
	end

	function Amatista.drain(boss)
		Heal.apply(boss, boss, BossShares.of("amatista", "markHeal"))
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl", boss, "chest"))
	end

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		local fight = Boss.get("amatista").fight
		if fight and u == fight.egg then
			fight.eggKiller = GetKillingUnit()
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(target)
		local def = Boss.get("amatista")
		local fight, boss = def.fight, GetAttacker()
		if fight == nil or boss ~= def.unit then
			return
		end
		if target == fight.mark then
			Amatista.drain(boss)
		elseif fight.mark == nil and GetRandomInt(1, 100) <= def.tuning.markChance then
			fight.mark = target
			local parasite = fight:effect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Parasite\\ParasiteTarget.mdl", target, "overhead"))
			fight:emit("mark")
			fight:after(def.tuning.markTime, function()
				fight.mark = nil
				fight:destroy(parasite)
			end)
		end
	end)

	Spells.register("A03Z", function(caster)
		local def = Boss.get("amatista")
		if caster == def.unit and def.fight then
			Amatista.ensnareMore(def.fight)
		end
	end)
end

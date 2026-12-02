Cronk = {}

do
	local WOLF = "nwwd"
	local WOLF_DAMAGE = 70
	local CHAIN = "LEAS"
	local HOWL = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl"
	local PREY_MARK = "Abilities\\Spells\\Other\\HowlOfTerror\\HowlTarget.mdl"
	local LAND_ART = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local SLOW_ART = "Abilities\\Spells\\Human\\Slow\\SlowTarget.mdl"
	local WINDED_ART = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local FROST_HIT = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
	local GLOW = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local REVIVE_ART = "Abilities\\Spells\\Orc\\FeralSpirit\\feralspirittarget.mdl"
	local TICK = 0.10
	local LEAP_STEP = 0.03
	local REACH_STEP = 25.00
	local TRAIL = 8
	local MAX_REVIVES = 2
	local pathingOff = {}

	local def = Boss.define{
		id = "cronk",
		type = "nsw3",
		level = 41,
		name = "|cFF705098Cronk|r",
		lines = {
			intro = "The pack smells your fear.",
			phases = {wolves66 = "Brothers, to my side!", wolves33 = "The pack never hunts alone!", frenzy = "Blood! I smell your blood!"},
			hunt = "You cannot outrun the hound!",
			breath = "Freeze where you stand!",
		},
		home = "gg_rct_CronkHome",
		facing = 23.25,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			huntFirst = 10.00,
			huntEvery = 20.00,
			huntRange = 1400.00,
			huntTrack = 2.00,
			huntLock = 0.80,
			leapTime = 0.40,
			pathWidth = 150.00,
			pathShare = 0.25,
			landRadius = 250.00,
			landShare = 0.50,
			slowFor = 3.00,
			slowBy = 0.40,
			windedTime = 3.00,
			windedTaken = 1.25,
			windedFor = 6.00,
			huntEveryLate = 12.00,
			breathFirst = 7.00,
			breathEvery = 14.00,
			breathWarn = 1.50,
			breathAngle = 90.00,
			breathLength = 450.00,
			breathShare = 0.45,
			breathTargetShare = 0.10,
			packRevive = 10.00,
			packReviveLife = 0.50,
			griefTaken = 1.20,
			griefFor = 10.00,
		},
		phases = {
			{id = "wolves66", atLife = 0.66, run = function(fight)
				Cronk.callWolves(fight)
			end},
			{id = "wolves33", atLife = 0.33, run = function(fight)
				Cronk.callWolves(fight)
			end},
			{id = "frenzy", atLife = 0.20, run = function(fight)
				fight.late = true
			end},
		},
		onStart = function(fight)
			Cronk.start(fight)
		end,
	}

	function Cronk.huntEvery(tuning, late)
		return late and tuning.huntEveryLate or tuning.huntEvery
	end

	-- heroes: {{unit, x, y}}; the landing takes precedence, and the path starts pathWidth past his center so a melee tank beside him is safe.
	function Cronk.leapVictims(heroes, sx, sy, lx, ly, tuning)
		local land, path = {}, {}
		local length = BossGeo.dist(sx, sy, lx, ly)
		local skip = tuning.pathWidth
		local px, py = nil, nil
		if length > skip then
			px, py = sx + (lx - sx) * skip / length, sy + (ly - sy) * skip / length
		end
		for i = 1, #heroes do
			local h = heroes[i]
			if BossGeo.dist(h.x, h.y, lx, ly) <= tuning.landRadius then
				land[#land + 1] = h.unit
			elseif px ~= nil and BossGeo.distToSegment(h.x, h.y, px, py, lx, ly) <= tuning.pathWidth then
				path[#path + 1] = h.unit
			end
		end
		return land, path
	end

	function Cronk.newPack()
		return {diedAt = {}, revives = 0}
	end

	-- "broken": both wolves died within the window; "revive": the partner lives and a revive is left; "alone" otherwise.
	function Cronk.packDeath(pack, slot, now, window)
		pack.diedAt[slot] = now
		local other = pack.diedAt[3 - slot]
		if other ~= nil then
			return now - other <= window + 0.001 and "broken" or "alone"
		end
		return pack.revives < MAX_REVIVES and "revive" or "alone"
	end

	function Cronk.packRevive(pack, slot)
		if pack.diedAt[slot] == nil or pack.diedAt[3 - slot] ~= nil or pack.revives >= MAX_REVIVES then
			return false
		end
		pack.diedAt[slot] = nil
		pack.revives = pack.revives + 1
		return true
	end

	local function setPathing(u, on)
		SetUnitPathing(u, on)
		pathingOff[u] = (not on) or nil
	end

	function Cronk.pathingOff(u)
		return pathingOff[u] == true
	end

	local function blocked(x, y)
		return IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
	end

	local function liveTarget(fight)
		local target = fight.target
		if target and UnitAlive(target) then
			return target
		end
		return nil
	end

	local function attackTarget(fight, u)
		local target = liveTarget(fight)
		if target then
			IssueTargetOrder(u, "attack", target)
		else
			IssuePointOrderById(u, 851983, GetUnitX(fight.def.unit), GetUnitY(fight.def.unit))
		end
	end

	-- Stock Dire Frost Wolves are level 6; their HP (a share of the boss's) and damage are raised to fit the 40+ zone.
	local function spawnWolf(fight, x, y, facing, lifeShare)
		local wolf = fight:spawn(WOLF, x, y, facing)
		local life = BossShares.of("cronk", "wolfLife")
		BlzSetUnitMaxHP(wolf, life)
		SetUnitState(wolf, UNIT_STATE_LIFE, life * lifeShare)
		BlzSetUnitBaseDamage(wolf, WOLF_DAMAGE, 0)
		attackTarget(fight, wolf)
		return wolf
	end

	local function bind(fight, pack)
		fight.packOf[pack.wolves[1]] = pack
		fight.packOf[pack.wolves[2]] = pack
		pack.beam = fight:lightning(CHAIN, pack.wolves[1], pack.wolves[2])
	end

	function Cronk.callWolves(fight)
		local boss = fight.def.unit
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		local pack = Cronk.newPack()
		pack.wolves = {}
		for i = 1, 2 do
			local wx, wy = BossGeo.polar(x, y, 150.00, facing + (i == 1 and 90.00 or -90.00))
			pack.wolves[i] = spawnWolf(fight, wx, wy, facing, 1.00)
		end
		bind(fight, pack)
	end

	local function unglow(fight, pack)
		if pack.glow then
			fight:destroy(pack.glow)
			pack.glow = nil
		end
	end

	local function revive(fight, pack, slot)
		pack.timer = nil
		unglow(fight, pack)
		local partner = pack.wolves[3 - slot]
		if not UnitAlive(partner) or not Cronk.packRevive(pack, slot) then
			return
		end
		local x, y = BossGeo.polar(GetUnitX(partner), GetUnitY(partner), 150.00, GetRandomReal(0.00, 360.00))
		DestroyEffect(AddSpecialEffect(REVIVE_ART, x, y))
		local wolf = spawnWolf(fight, x, y, GetUnitFacing(partner), fight.def.tuning.packReviveLife)
		pack.wolves[slot] = wolf
		bind(fight, pack)
		fight:emit("pack_revive", {wolf = wolf, revives = pack.revives})
	end

	-- One Grieving Howl at a time: a second broken pack refreshes it.
	local function grieve(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		if fight.grief then
			fight.grief:remove()
		end
		fight.grief = fight:modifier{unit = boss, taken = tuning.griefTaken, seconds = tuning.griefFor}
		DestroyEffect(AddSpecialEffectTarget(HOWL, boss, "origin"))
		fight:emit("pack_broken")
	end

	local function wolfDied(fight, pack, u)
		fight.packOf[u] = nil
		local slot = pack.wolves[1] == u and 1 or 2
		if pack.beam then
			pack.beam:remove()
			pack.beam = nil
		end
		local result = Cronk.packDeath(pack, slot, Boss.now(), fight.def.tuning.packRevive)
		if result == "broken" then
			fight:cancel(pack.timer)
			pack.timer = nil
			unglow(fight, pack)
			grieve(fight)
		elseif result == "revive" then
			pack.glow = fight:effect(AddSpecialEffectTarget(GLOW, pack.wolves[3 - slot], "chest"))
			pack.timer = fight:after(fight.def.tuning.packRevive, function()
				revive(fight, pack, slot)
			end)
		end
	end

	local function winded(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		fight:pause(boss, tuning.windedTime)
		if fight.winded then
			fight.winded:remove()
		end
		fight.winded = fight:modifier{unit = boss, taken = tuning.windedTaken, seconds = tuning.windedFor}
		local art = fight:effect(AddSpecialEffectTarget(WINDED_ART, boss, "overhead"))
		fight:after(tuning.windedFor, function()
			fight:destroy(art)
		end)
		fight:emit("hunt_miss")
	end

	local function land(fight, sx, sy, lx, ly)
		local tuning = fight.def.tuning
		DestroyEffect(AddSpecialEffect(LAND_ART, lx, ly))
		local reach = BossGeo.dist(sx, sy, lx, ly) / 2 + math.max(tuning.pathWidth, tuning.landRadius)
		local found = Boss.heroesIn((sx + lx) / 2, (sy + ly) / 2, reach)
		local heroes = {}
		for i = 1, #found do
			heroes[i] = {unit = found[i], x = GetUnitX(found[i]), y = GetUnitY(found[i])}
		end
		local landed, path = Cronk.leapVictims(heroes, sx, sy, lx, ly, tuning)
		if #landed + #path == 0 then
			winded(fight)
			return
		end
		Boss.hit(fight, landed, tuning.landShare)
		for i = 1, #landed do
			local h = landed[i]
			if UnitAlive(h) then
				fight:slow{unit = h, by = tuning.slowBy, seconds = tuning.slowFor}
				local art = fight:effect(AddSpecialEffectTarget(SLOW_ART, h, "origin"))
				fight:after(tuning.slowFor, function()
					fight:destroy(art)
				end)
			end
		end
		Boss.hit(fight, path, tuning.pathShare)
		fight:emit("hunt_hit", {count = #landed + #path, land = landed, path = path})
	end

	-- The landing is fixed at the lock, so a prey that sidesteps afterwards is safe.
	local function hunt(fight, wait)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local prey = Boss.pickHeroes(fight, {farthest = true, avoidTarget = true, range = tuning.huntRange})[1]
		if prey == nil then
			return
		end
		fight.hunting = true
		DestroyEffect(AddSpecialEffect(HOWL, GetUnitX(boss), GetUnitY(boss)))
		SetUnitAnimation(boss, "spell")
		local mark = fight:effect(AddSpecialEffectTarget(PREY_MARK, prey, "overhead"))
		local px, py = GetUnitX(prey), GetUnitY(prey)
		local trail = BossFx.line(fight, GetUnitX(boss), GetUnitY(boss), px, py, nil, "white", TRAIL)
		fight:emit("hunt", {prey = prey})
		local tracked = 0.00
		while tracked < tuning.huntTrack - 0.001 do
			wait(TICK)
			tracked = tracked + TICK
			if UnitAlive(prey) then
				px, py = GetUnitX(prey), GetUnitY(prey)
			end
			BossFx.moveLine(trail, GetUnitX(boss), GetUnitY(boss), px, py)
		end
		trail:remove()
		local sx, sy = GetUnitX(boss), GetUnitY(boss)
		local lx, ly = BossGeo.reach(sx, sy, px, py, REACH_STEP, blocked)
		local hold = fight:pause(boss)
		local locked = BossFx.line(fight, sx, sy, lx, ly, nil, "red", TRAIL)
		fight:emit("hunt_lock", {prey = prey, x1 = sx, y1 = sy, x2 = lx, y2 = ly})
		wait(tuning.huntLock)
		locked:remove()
		fight:destroy(mark)
		if lx ~= sx or ly ~= sy then
			BlzSetUnitFacingEx(boss, BossGeo.angleTo(sx, sy, lx, ly))
		end
		setPathing(boss, false)
		local steps = math.max(1, math.ceil(tuning.leapTime / LEAP_STEP - 0.001))
		for i = 1, steps do
			wait(tuning.leapTime / steps)
			SetUnitX(boss, sx + (lx - sx) * i / steps)
			SetUnitY(boss, sy + (ly - sy) * i / steps)
		end
		setPathing(boss, true)
		hold:remove()
		land(fight, sx, sy, lx, ly)
		fight.hunting = false
	end

	function Cronk.breath(fight)
		if fight.hunting then
			fight:emit("breath_skipped")
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		IssueImmediateOrder(boss, "holdposition")
		SetUnitAnimation(boss, "spell")
		BossFx.cone(fight, x, y, facing, tuning.breathAngle, tuning.breathLength, tuning.breathWarn, "white")
		fight:emit("breath", {x = x, y = y, facing = facing})
		fight:after(tuning.breathWarn, function()
			local target = liveTarget(fight)
			local front, aimed = {}, {}
			local heroes = Boss.heroesIn(x, y, tuning.breathLength)
			for i = 1, #heroes do
				local h = heroes[i]
				if BossGeo.inCone(GetUnitX(h), GetUnitY(h), x, y, facing, tuning.breathAngle, tuning.breathLength) then
					DestroyEffect(AddSpecialEffectTarget(FROST_HIT, h, "origin"))
					if h == target then
						aimed[#aimed + 1] = h
					else
						front[#front + 1] = h
					end
				end
			end
			Boss.hit(fight, front, tuning.breathShare, "breath")
			Boss.hit(fight, aimed, tuning.breathTargetShare)
			IssueImmediateOrder(boss, "stop")
			if target then
				IssueTargetOrder(boss, "attack", target)
			end
		end)
	end

	function Cronk.start(fight)
		local boss = fight.def.unit
		fight.packOf = {}
		fight:onEnd(function()
			if pathingOff[boss] then
				setPathing(boss, true)
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.huntFirst)
			while true do
				if not fight.hunting then
					fight:run(function(huntWait)
						hunt(fight, huntWait)
					end)
				end
				wait(Cronk.huntEvery(fight.def.tuning, fight.late))
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.breathFirst)
			while true do
				Cronk.breath(fight)
				wait(fight.def.tuning.breathEvery)
			end
		end)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		local fight = def.fight
		local pack = fight and fight.packOf[u]
		if pack then
			wolfDied(fight, pack, u)
		end
	end)
end

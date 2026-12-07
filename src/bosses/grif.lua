Grif = {}

do
	local DRAIN = "DRAL"
	local ROOT_ART = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl"
	local SNAP_ART = "Objects\\Spawnmodels\\NightElf\\NEDeathSmall\\NEDeathSmall.mdl"
	local TORN_ART = "Abilities\\Spells\\NightElf\\Barkskin\\BarkSkinTarget.mdl"
	local FALL_ART = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local STUN_ART = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local POOL_ART = "Units\\Undead\\PlagueCloud\\PlagueCloud.mdl"
	local UPROOT_ART = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local TICK = 0.10
	local POOL_TICK = 1.00
	local WALK_STEP = 0.05
	local rooted = {}
	local pathingOff = {}

	BossFx.STYLES.green = {model = "Abilities\\Weapons\\ChimaeraAcidMissile\\ChimaeraAcidMissile.mdl", scale = 0.60, color = {90, 220, 60}}

	local def = nil
	def = Boss.define{
		id = "grif",
		lineHeight = 565.00,
		type = "n5G0",
		level = 55,
		name = "|cFF6B8E23Grif, the Fallen Tree|r",
		lines = {
			intro = "Who walks upon my rotting roots?",
			phases = {uproot = "My roots tear free!", lastroot = "Back to the earth. Back to rot."},
		},
		home = "gg_rct_GrifHome",
		facing = 135.00,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		optional = true,
		tuning = {
			bindFirst = 8.00,
			bindEvery = 20.00,
			bindEveryLate = 15.00,
			bindWarn = 1.50,
			bindFail = 8.00,
			snapRange = 1000.00,
			drainEvery = 1.00,
			drainShare = 0.03,
			failShare = 0.30,
			failRoot = 2.00,
			bindSlow = 0.30,
			tornTaken = 1.15,
			tornFor = 6.00,
			fallFirst = 5.00,
			fallEvery = 12.00,
			fallEveryLast = 8.00,
			fallWarn = 2.00,
			fallRadius = 200.00,
			fallShare = 0.25,
			fallStun = 1.00,
			poolRadius = 250.00,
			poolShare = 0.08,
			poolLife = 15.00,
			poolMax = 6,
			uprootTime = 2.00,
			walkBack = 3.00,
			rootedRange = 700.00,
			rootedCooldown = 1.60,
			uprootedRange = 150.00,
			uprootedCooldown = 1.40,
		},
		phases = {
			{id = "uproot", atLife = 0.60, run = function(fight)
				Grif.uprootPhase(fight)
			end},
			{id = "lastroot", atLife = 0.25, run = function(fight)
				Grif.lastRootPhase(fight)
			end},
		},
		onStart = function(fight)
			Grif.start(fight)
		end,
		onReset = function()
			Grif.rest(def.unit)
		end,
		onRespawn = function(_, u)
			Grif.rest(u)
		end,
	}

	-- Only the index-1 setter works, and it adds (value - object range) to the effective range read at index 0.
	local function setRange(u, range)
		local current = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 0)
		local base = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1)
		BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1, base + range - current)
	end

	local function setPathing(u, on)
		SetUnitPathing(u, on)
		pathingOff[u] = (not on) or nil
	end

	-- A propulsion window of 0 keeps the unit in place while it still turns and attacks.
	function Grif.root(u, tuning)
		SetUnitPropWindow(u, 0.00)
		setRange(u, tuning.rootedRange)
		BlzSetUnitAttackCooldown(u, tuning.rootedCooldown, 0)
		rooted[u] = true
	end

	function Grif.unroot(u, tuning)
		SetUnitPropWindow(u, GetUnitDefaultPropWindow(u))
		setRange(u, tuning.uprootedRange)
		BlzSetUnitAttackCooldown(u, tuning.uprootedCooldown, 0)
		rooted[u] = nil
	end

	function Grif.rooted(u)
		return rooted[u] == true
	end

	function Grif.pathingOff(u)
		return pathingOff[u] == true
	end

	-- Reset and respawn keep runtime unit fields, so the rooted stance is put back by hand.
	function Grif.rest(u)
		if u == nil then
			return
		end
		if pathingOff[u] then
			setPathing(u, true)
		end
		Grif.root(u, def.tuning)
	end

	local function dist(a, b)
		return BossGeo.dist(GetUnitX(a), GetUnitY(a), GetUnitX(b), GetUnitY(b))
	end

	local function attackTarget(fight)
		local boss, target = fight.def.unit, fight.target
		if target and UnitAlive(target) then
			IssueTargetOrder(boss, "attack", target)
		end
	end

	local function removeFrom(list, item)
		for i = #list, 1, -1 do
			if list[i] == item then
				table.remove(list, i)
				return
			end
		end
	end

	local function dropPool(fight, p)
		fight:cancel(p.timer)
		p.timer = nil
		p.mark:remove()
		fight:destroy(p.art)
	end

	function Grif.pool(fight, x, y)
		local tuning = fight.def.tuning
		local p = {x = x, y = y}
		p.mark = BossFx.circle(fight, x, y, tuning.poolRadius, nil, "green")
		p.art = fight:effect(AddSpecialEffect(POOL_ART, x, y))
		if fight.phase < 3 then
			p.timer = fight:after(tuning.poolLife, function()
				p.timer = nil
				removeFrom(fight.pools, p)
				dropPool(fight, p)
			end)
		end
		local pushed = GrifRules.addPool(fight.pools, p, tuning.poolMax)
		for i = 1, #pushed do
			dropPool(fight, pushed[i])
		end
		fight:emit("pool", {x = x, y = y, count = #fight.pools})
		return p
	end

	local function tickPools(fight)
		local tuning = fight.def.tuning
		for i = 1, #fight.pools do
			local p = fight.pools[i]
			Boss.hit(fight, Boss.heroesIn(p.x, p.y, tuning.poolRadius), tuning.poolShare, "pool")
		end
	end

	local function endBind(fight, b)
		removeFrom(fight.binds, b)
		fight.bound[b.hero] = nil
		b.beam:remove()
		b.slow:remove()
	end

	-- Torn Root: every snap opens a damage window on the tree, refreshed rather than stacked.
	local function tear(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		if fight.torn then
			fight.torn:remove()
			fight:destroy(fight.tornArt)
		end
		local torn = fight:modifier{unit = boss, taken = tuning.tornTaken, seconds = tuning.tornFor}
		local art = fight:effect(AddSpecialEffectTarget(TORN_ART, boss, "chest"))
		fight.torn, fight.tornArt = torn, art
		fight:after(tuning.tornFor, function()
			fight:destroy(art)
		end)
	end

	local function snap(fight, b)
		local h = b.hero
		local x, y = GetUnitX(h), GetUnitY(h)
		endBind(fight, b)
		DestroyEffect(AddSpecialEffect(SNAP_ART, x, y))
		tear(fight)
		fight:emit("bind_snap", {hero = h, x = x, y = y})
		if fight.phase >= 2 then
			Grif.pool(fight, x, y)
		end
	end

	local function drain(fight, b, due)
		local boss = fight.def.unit
		local hit = Boss.hit(fight, {b.hero}, fight.def.tuning.drainShare * due)
		if #hit == 0 then
			return
		end
		local healed = Heal.apply(boss, boss, BossShares.of("grif", "bindHeal") * due, Heal.NO_CRIT)
		fight:emit("bind_drain", {hero = b.hero, healed = healed})
	end

	local function fail(fight, b)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local h = b.hero
		endBind(fight, b)
		Boss.hit(fight, {h}, tuning.failShare)
		local healed = Heal.apply(boss, boss, BossShares.of("grif", "failHeal"))
		if UnitAlive(h) then
			fight:pause(h, tuning.failRoot)
			local art = fight:effect(AddSpecialEffectTarget(ROOT_ART, h, "origin"))
			fight:after(tuning.failRoot, function()
				fight:destroy(art)
			end)
		end
		fight:emit("bind_fail", {hero = h, healed = healed})
	end

	local function tickBinds(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local list = {table.unpack(fight.binds)}
		for i = 1, #list do
			local b = list[i]
			if not UnitAlive(b.hero) then
				endBind(fight, b)
			else
				local outcome, due = GrifRules.tickBind(b, TICK, dist(boss, b.hero), tuning)
				if outcome == "snap" then
					snap(fight, b)
				else
					if due > 0 then
						drain(fight, b, due)
					end
					if outcome == "fail" and fight.bound[b.hero] == b then
						fail(fight, b)
					end
				end
			end
		end
	end

	local function bind(fight, h)
		local tuning = fight.def.tuning
		local b = GrifRules.newBind()
		b.hero = h
		b.beam = fight:lightning(DRAIN, fight.def.unit, h)
		b.slow = fight:slow{unit = h, by = tuning.bindSlow}
		fight.binds[#fight.binds + 1] = b
		fight.bound[h] = b
		fight:emit("bind", {hero = h})
	end

	function Grif.rootbind(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local n = #Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		local picked = Boss.pickHeroes(fight, {count = GrifRules.binds(n, fight.phase), avoidTarget = true})
		local marked = {}
		for i = 1, #picked do
			local h = picked[i]
			if not fight.bound[h] then
				marked[#marked + 1] = {hero = h, art = fight:effect(AddSpecialEffectTarget(ROOT_ART, h, "origin"))}
				DisplayTimedTextToForce(GetPlayersAll(), 3.00, "|cffff3030Grif's roots reach for " .. GetPlayerName(GetOwningPlayer(h)) .. "!|r")
			end
		end
		if #marked == 0 then
			return
		end
		local heroes = {}
		for i = 1, #marked do
			heroes[i] = marked[i].hero
		end
		SetUnitAnimation(boss, "spell")
		fight:castBar("Rootbind", tuning.bindWarn)
		fight:emit("bind_warn", {heroes = heroes, target = fight.target, n = n})
		fight:after(tuning.bindWarn, function()
			for i = 1, #marked do
				local h = marked[i].hero
				fight:destroy(marked[i].art)
				if UnitAlive(h) and not fight.bound[h] then
					bind(fight, h)
				end
			end
		end)
	end

	local function deadfallLands(fight, spots)
		local tuning = fight.def.tuning
		local hits, struck, heroes = 0, {}, {}
		for i = 1, #spots do
			local s = spots[i]
			DestroyEffect(AddSpecialEffect(FALL_ART, s.x, s.y))
			DestroyEffect(AddSpecialEffect(SNAP_ART, s.x, s.y))
			local hit = Boss.hit(fight, Boss.heroesIn(s.x, s.y, tuning.fallRadius), tuning.fallShare)
			hits = hits + #hit
			for j = 1, #hit do
				if not struck[hit[j]] then
					struck[hit[j]] = true
					heroes[#heroes + 1] = hit[j]
				end
			end
		end
		for i = 1, #heroes do
			local h = heroes[i]
			if UnitAlive(h) then
				fight:pause(h, tuning.fallStun)
				local art = fight:effect(AddSpecialEffectTarget(STUN_ART, h, "overhead"))
				fight:after(tuning.fallStun, function()
					fight:destroy(art)
				end)
			end
		end
		if hits > 0 then
			fight:emit("deadfall_hit", {count = hits, heroes = heroes})
		end
	end

	-- One circle under every hero; phase 3 drops one more next to each, so a crowd has nowhere to step.
	function Grif.deadfall(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local heroes = Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		if #heroes == 0 then
			return
		end
		local spots = {}
		for i = 1, #heroes do
			spots[i] = {x = GetUnitX(heroes[i]), y = GetUnitY(heroes[i])}
		end
		local extra = GrifRules.deadfallCircles(#heroes, fight.phase) - #heroes
		for i = 1, extra do
			local h = heroes[(i - 1) % #heroes + 1]
			local x, y = BossGeo.polar(GetUnitX(h), GetUnitY(h), GetRandomReal(1.25, 2.25) * tuning.fallRadius, GetRandomReal(0.00, 360.00))
			spots[#spots + 1] = {x = x, y = y}
		end
		for i = 1, #spots do
			BossFx.circle(fight, spots[i].x, spots[i].y, tuning.fallRadius, tuning.fallWarn, "red")
		end
		fight:castBar("Deadfall", tuning.fallWarn)
		fight:emit("deadfall", {count = #spots, spots = spots})
		fight:after(tuning.fallWarn, function()
			deadfallLands(fight, spots)
		end)
	end

	function Grif.uprootPhase(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		fight.phase = 2
		DestroyEffect(AddSpecialEffect(UPROOT_ART, GetUnitX(boss), GetUnitY(boss)))
		SetUnitAnimation(boss, "morph")
		fight:pause(boss, tuning.uprootTime)
		fight:after(tuning.uprootTime, function()
			if fight.phase ~= 2 then
				return
			end
			Grif.unroot(boss, tuning)
			attackTarget(fight)
			fight:emit("uproot")
		end)
	end

	function Grif.lastRootPhase(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		fight.phase = 3
		for i = 1, #fight.pools do
			fight:cancel(fight.pools[i].timer)
			fight.pools[i].timer = nil
		end
		fight:run(function(wait)
			local hold = fight:pause(boss)
			setPathing(boss, false)
			SetUnitAnimation(boss, "walk")
			local sx, sy = GetUnitX(boss), GetUnitY(boss)
			local hx, hy = fight.def.homeX, fight.def.homeY
			local steps = math.max(1, math.ceil(tuning.walkBack / WALK_STEP - 0.001))
			for i = 1, steps do
				wait(tuning.walkBack / steps)
				SetUnitX(boss, sx + (hx - sx) * i / steps)
				SetUnitY(boss, sy + (hy - sy) * i / steps)
			end
			setPathing(boss, true)
			Grif.root(boss, tuning)
			DestroyEffect(AddSpecialEffect(UPROOT_ART, hx, hy))
			hold:remove()
			attackTarget(fight)
			fight:emit("lastroot")
		end)
	end

	function Grif.start(fight)
		local boss = fight.def.unit
		fight.phase = 1
		fight.binds, fight.bound, fight.pools = {}, {}, {}
		Grif.root(boss, fight.def.tuning)
		fight:onEnd(function()
			if pathingOff[boss] then
				setPathing(boss, true)
			end
		end)
		fight:every(TICK, function()
			tickBinds(fight)
		end)
		fight:every(POOL_TICK, function()
			tickPools(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.bindFirst)
			while true do
				Grif.rootbind(fight)
				wait(GrifRules.bindEvery(fight.def.tuning, fight.phase))
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.fallFirst)
			while true do
				Grif.deadfall(fight)
				wait(GrifRules.fallEvery(fight.def.tuning, fight.phase))
			end
		end)
	end

	function Grif.init()
		CreepRespawn.exclude("n5G0")
		Grif.rest(def.unit)
	end
end

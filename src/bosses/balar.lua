Balar = {}

do
	local NOVA = FourCC("ACfn")
	local ENRAGE_ART = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local ROAR = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl"
	local ICE_BLOCK = "Abilities\\Spells\\Undead\\FreezingBreath\\FreezingBreathTargetArt.mdl"
	local SHARDS = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
	local STUN_ART = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local SHATTERED_ART = "Abilities\\Spells\\Undead\\FrostArmor\\FrostArmorTarget.mdl"
	local GLACIAL_ART = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
	local SNOW = "Abilities\\Spells\\Human\\Blizzard\\BlizzardTarget.mdl"
	local SHATTER_RANGE = 1500.00
	local TAG_EVERY = 0.20
	local RING_START, RING_GROW = 150.00, 60.00
	local novaTargets = {}
	local novaDummies = {}
	local def = nil

	function Balar.shellSize(heroes, tuning)
		if tuning.shellPerHero <= 0 then
			return 0
		end
		return tuning.shellPerHero * math.max(heroes, tuning.shellMinHeroes)
	end

	function Balar.shellText(left, total)
		return string.format("ЛЁД %d %%", math.ceil(100 * math.max(left, 0) / total - 0.001))
	end

	function Balar.avalancheCount(heroes)
		if heroes >= 5 then
			return 2
		elseif heroes >= 1 then
			return 1
		end
		return 0
	end

	function Balar.avalancheEvery(tuning, late)
		return late and tuning.avalancheEveryLate or tuning.avalancheEvery
	end

	local function inRange(boss, u, range)
		return BossGeo.dist(GetUnitX(boss), GetUnitY(boss), GetUnitX(u), GetUnitY(u)) <= range
	end

	local function novaTarget(fight)
		local boss = fight.def.unit
		local range = fight.def.tuning.novaRange
		local target = fight.target
		if target and Boss.isPlayerHero(target) and inRange(boss, target, range) then
			return target
		end
		local best, bestDist = nil, nil
		local heroes = Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), range)
		for i = 1, #heroes do
			local u = heroes[i]
			local dist = BossGeo.dist(GetUnitX(boss), GetUnitY(boss), GetUnitX(u), GetUnitY(u))
			if bestDist == nil or dist < bestDist then
				best, bestDist = u, dist
			end
		end
		return best
	end

	local function frostNova(fight)
		if fight.shell then
			return
		end
		local target = novaTarget(fight)
		if target == nil then
			return
		end
		local dummy = fight:dummy("h01T", GetUnitX(target), GetUnitY(target), 3.00)
		UnitAddAbility(dummy, NOVA)
		BlzSetUnitAbilityManaCost(dummy, NOVA, 0, 0)
		BlzSetUnitAbilityCooldown(dummy, NOVA, 0, 0.00)
		novaTargets[dummy] = {fight = fight, target = target}
		novaDummies[dummy] = true
		local t = CreateTimer()
		TimerStart(t, 3.50, false, function()
			novaTargets[dummy] = nil
			novaDummies[dummy] = nil
			DestroyTimer(t)
		end)
		IssueTargetOrder(dummy, "frostnova", target)
	end

	local function restoreCooldown(u)
		if def.baseCooldown and u then
			BlzSetUnitAttackCooldown(u, def.baseCooldown, 0)
		end
	end

	local function enrage(fight)
		local boss = fight.def.unit
		fight.late = true
		BlzSetUnitAttackCooldown(boss, def.baseCooldown / fight.def.tuning.enrageSpeed, 0)
		fight:effect(AddSpecialEffectTarget(ENRAGE_ART, boss, "hand left"))
		fight:effect(AddSpecialEffectTarget(ENRAGE_ART, boss, "hand right"))
	end

	local function endShell(fight, s)
		fight.shell = nil
		fight:cancel(s.timer)
		fight:cancel(s.ring)
		s.bar:remove()
		s.tag:remove()
		s.pool:remove()
		fight:destroy(s.art)
	end

	local function shattered(fight, s)
		if fight.shell ~= s then
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		endShell(fight, s)
		fight:pause(boss, tuning.shatteredStun)
		s.hold:remove()
		DestroyEffect(AddSpecialEffectTarget(SHARDS, boss, "origin"))
		local stun = fight:effect(AddSpecialEffectTarget(STUN_ART, boss, "overhead"))
		fight:after(tuning.shatteredStun, function()
			fight:destroy(stun)
		end)
		if fight.exposed then
			fight.exposed:remove()
		end
		fight.exposed = fight:modifier{unit = boss, taken = tuning.shatteredTaken, seconds = tuning.shatteredFor}
		local glow = fight:effect(AddSpecialEffectTarget(SHATTERED_ART, boss, "chest"))
		fight:after(tuning.shatteredFor, function()
			fight:destroy(glow)
		end)
		fight:emit("shell_broken")
	end

	local function glacialShatter(fight, s)
		if fight.shell ~= s then
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		endShell(fight, s)
		s.hold:remove()
		local x, y = GetUnitX(boss), GetUnitY(boss)
		DestroyEffect(AddSpecialEffect(SHARDS, x, y))
		local hit = Boss.hit(fight, Boss.heroesIn(x, y, SHATTER_RANGE), tuning.shatterShare)
		for i = 1, #hit do
			local h = hit[i]
			if UnitAlive(h) then
				fight:pause(h, tuning.freezeTime)
				local art = fight:effect(AddSpecialEffectTarget(ICE_BLOCK, h, "origin"))
				fight:after(tuning.freezeTime, function()
					fight:destroy(art)
				end)
			end
		end
		fight:emit("glacial_shatter", {count = #hit, heroes = hit})
	end

	-- A shell phase that fires while a shell is up is spent, not queued.
	function Balar.shell(fight)
		if fight.shell then
			fight:emit("shell_skipped")
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local x, y = GetUnitX(boss), GetUnitY(boss)
		local heroes = #Boss.heroesIn(x, y, tuning.shellRange)
		local amount = Balar.shellSize(heroes, tuning)
		if amount <= 0 then
			return
		end
		local s = {amount = amount}
		fight.shell = s
		DestroyEffect(AddSpecialEffectTarget(ROAR, boss, "origin"))
		s.hold = fight:pause(boss)
		s.art = fight:effect(AddSpecialEffectTarget(ICE_BLOCK, boss, "origin"))
		s.pool = fight:shield{unit = boss, amount = amount, onBreak = function()
			shattered(fight, s)
		end}
		s.tag = fight:textTag(boss, function()
			return Balar.shellText(s.pool.left, amount)
		end, TAG_EVERY)
		local grown = 0
		s.ring = fight:every(1.00, function()
			grown = grown + 1
			BossFx.circle(fight, x, y, RING_START + RING_GROW * grown, 1.00, "white")
		end)
		s.bar = fight:castBar("Glacial Shatter", tuning.shellCast)
		s.timer = fight:after(tuning.shellCast, function()
			glacialShatter(fight, s)
		end)
		fight:emit("shell", {amount = amount, heroes = heroes})
	end

	local function avalancheLands(fight, x, y)
		local tuning = fight.def.tuning
		DestroyEffect(AddSpecialEffect(GLACIAL_ART, x, y))
		for i = 0, 2 do
			local sx, sy = BossGeo.polar(x, y, tuning.avalancheRadius * 0.5, 120 * i)
			DestroyEffect(AddSpecialEffect(SNOW, sx, sy))
		end
		local heroes = Boss.heroesIn(x, y, tuning.avalancheRadius)
		Boss.hitFlat(fight, heroes, BossGeo.split(tuning.avalancheTotal, #heroes), "avalanche")
	end

	-- Paused during a shell; circles already on the ground still land.
	function Balar.avalanche(fight)
		if fight.shell then
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local count = Balar.avalancheCount(#Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE))
		local picked = Boss.pickHeroes(fight, {count = count, avoidTarget = true})
		if #picked == 0 then
			return
		end
		fight:castBar("Avalanche", tuning.avalancheWarn)
		local spots = {}
		for i = 1, #picked do
			local x, y = GetUnitX(picked[i]), GetUnitY(picked[i])
			spots[i] = {x = x, y = y}
			BossFx.circle(fight, x, y, tuning.avalancheRadius, tuning.avalancheWarn, "red")
			DestroyEffect(AddSpecialEffect(SNOW, x, y))
			fight:after(tuning.avalancheWarn, function()
				avalancheLands(fight, x, y)
			end)
		end
		fight:emit("avalanche", {count = #spots, spots = spots})
	end

	function Balar.start(fight)
		def.baseCooldown = def.baseCooldown or BlzGetUnitAttackCooldown(def.unit, 0)
		fight:every(def.tuning.novaEvery, function()
			frostNova(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.avalancheFirst)
			while true do
				Balar.avalanche(fight)
				wait(Balar.avalancheEvery(fight.def.tuning, fight.late))
			end
		end)
	end

	def = Boss.define{
		id = "balar",
		lineHeight = 425.00,
		type = "nfov",
		level = 45,
		name = "|cFF982803Balar|r",
		lines = {
			intro = "The ice will keep your corpses.",
			phases = {shell75 = "The ice shields me!", shell50 = "Break the ice, if you can!", enrage = "Enough! I will crush you!", shell25 = "Freeze, and shatter!"},
		},
		home = "gg_rct_BalarHome",
		facing = 15.73,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			novaEvery = 15.00,
			novaRange = 800.00,
			novaDamage = 250.00,
			enrageSpeed = 1.50,
			shellPerHero = 400.00,
			shellMinHeroes = 2,
			shellRange = 1200.00,
			shellCast = 8.00,
			shatteredStun = 4.00,
			shatteredTaken = 1.30,
			shatteredFor = 8.00,
			shatterShare = 0.55,
			freezeTime = 2.00,
			avalancheFirst = 9.00,
			avalancheEvery = 18.00,
			avalancheWarn = 3.00,
			avalancheRadius = 280.00,
			avalancheTotal = 1000.00,
			avalancheEveryLate = 12.00,
		},
		phases = {
			{id = "shell75", atLife = 0.75, run = function(fight)
				Balar.shell(fight)
			end},
			{id = "shell50", atLife = 0.50, run = function(fight)
				Balar.shell(fight)
			end},
			{id = "enrage", atLife = 0.30, run = enrage},
			{id = "shell25", atLife = 0.25, run = function(fight)
				Balar.shell(fight)
			end},
		},
		onStart = function(fight)
			Balar.start(fight)
		end,
		-- A reset keeps runtime unit fields, so the enraged attack cooldown has to be put back by hand.
		onReset = function()
			restoreCooldown(def.unit)
		end,
		onDeath = function()
			restoreCooldown(def.unit)
		end,
		onRespawn = function(_, u)
			restoreCooldown(u)
		end,
	}

	-- The stock nova only carries the visual and slow; its own damage is zeroed and the boss deals novaDamage instead.
	Damage.onBefore(function(event)
		if novaDummies[event.source] then
			event.amount = 0
		end
	end)

	Spells.register(NOVA, function(caster)
		local cast = novaTargets[caster]
		if cast == nil then
			return
		end
		novaTargets[caster] = nil
		local fight = cast.fight
		if fight:alive() and UnitAlive(cast.target) and UnitAlive(fight.def.unit) then
			Damage.deal(fight.def.unit, cast.target, fight.def.tuning.novaDamage, Damage.ELEMENTAL)
			fight:emit("frostnova")
		end
	end)
end

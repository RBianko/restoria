Seer = {
	BOUNCE_RANGE = 500.00,
	FALLOFF = 0.30,
	STATIC_MAX = 3,
	STATIC_TIME = 8.00,
	SPLIT_LENGTH = 800.00,
	SPLIT_HALF_WIDTH = 125.00,
	PER_STATIC = 0.20,
	SHIELD_RANGE = 200.00,
	SHIELD_TIME = 8.00,
	TOTEM_TIME = 15.00,
	TOTEM_STEP = 1.50,
	TOTEM_RANGE = 600.00,
	ECHO_RANGE = 800.00,
	ECHO = 0.50,
	MAELSTROM_TIME = 6.00,
	MAELSTROM_STEP = 0.50,
	MAELSTROM_HEIGHT = 300.00,
}

do
	local BOUNCES = {2, 3, 3, 4, 4}
	local STATIC = "seer_static"
	local HIT_EFFECT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local MAELSTROM_BUFF = FourCC("B8E1")
	local shields = {}
	local totems = {}
	local maelstroms = {}

	function Seer.bounces(level)
		return BOUNCES[level]
	end

	-- Share of the base amount for each hit of one chain: 1, 0.7, 0.49, ...
	function Seer.chainShares(bounces)
		local out, share = {}, 1.00
		for i = 1, bounces + 1 do
			out[i] = share
			share = share * (1.00 - Seer.FALLOFF)
		end
		return out
	end

	function Seer.splitMultiplier(static)
		return 1.00 + Seer.PER_STATIC * static
	end

	function Seer.static(unit, seer)
		return SkillMarks.stacks(unit, STATIC, seer)
	end

	local function addStatic(unit, seer)
		if UnitAlive(unit) then
			SkillMarks.add(unit, STATIC, {owner = seer, stacks = 1, max = Seer.STATIC_MAX, duration = Seer.STATIC_TIME})
		end
	end

	local function bolt(x, y, z, target)
		local lightning = AddLightningEx("CLPB", true, x, y, z, GetUnitX(target), GetUnitY(target), 60.00)
		local t = CreateTimer()
		TimerStart(t, 0.25, false, function()
			DestroyLightning(lightning)
			DestroyTimer(t)
		end)
		DestroyEffect(AddSpecialEffectTarget(HIT_EFFECT, target, "origin"))
	end

	local function chain(caster, first, amount, bounces, x, y, z)
		local enemy = Targets.enemiesOf(caster)
		local shares = Seer.chainShares(bounces)
		local hit = {}
		local current = first
		for i = 1, #shares do
			bolt(x, y, z, current)
			hit[current] = true
			Damage.deal(caster, current, amount * shares[i], Damage.ELEMENTAL)
			addStatic(current, caster)
			x, y, z = GetUnitX(current), GetUnitY(current), 60.00
			local next = Targets.near(x, y, Seer.BOUNCE_RANGE, function(u)
				return not hit[u] and enemy(u)
			end)[1]
			if next == nil then
				return
			end
			current = next.unit
		end
	end

	local function liveTotem(caster)
		local zone = totems[caster]
		if zone == nil or zone.stopped then
			return nil
		end
		return zone
	end

	-- A live totem of the Seer within ECHO_RANGE of him casts a weaker copy from itself.
	local function chainLightning(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E1"), level)
		local tx, ty = GetUnitX(target), GetUnitY(target)
		chain(caster, target, amount, BOUNCES[level], GetUnitX(caster), GetUnitY(caster), 80.00)
		local totem = liveTotem(caster)
		if totem == nil then
			return
		end
		local dx, dy = totem.x - GetUnitX(caster), totem.y - GetUnitY(caster)
		if dx * dx + dy * dy > Seer.ECHO_RANGE * Seer.ECHO_RANGE then
			return
		end
		local first = target
		if not UnitAlive(first) then
			local next = Targets.near(tx, ty, Seer.BOUNCE_RANGE, Targets.enemiesOf(caster))[1]
			first = next and next.unit
		end
		if first ~= nil then
			chain(caster, first, amount * Seer.ECHO, BOUNCES[level], totem.x, totem.y, 120.00)
		end
	end

	function Seer.splitLine(caster, x, y)
		local cx, cy = GetUnitX(caster), GetUnitY(caster)
		local dx, dy = x - cx, y - cy
		local length = math.sqrt(dx * dx + dy * dy)
		if length < 1.00 then
			local facing = GetUnitFacing(caster) * bj_DEGTORAD
			dx, dy, length = Cos(facing), Sin(facing), 1.00
		end
		return cx, cy, cx + dx / length * Seer.SPLIT_LENGTH, cy + dy / length * Seer.SPLIT_LENGTH
	end

	local function earthsplitter(caster, target, level, x, y)
		if target ~= nil then
			x, y = GetUnitX(target), GetUnitY(target)
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E2"), level)
		local x1, y1, x2, y2 = Seer.splitLine(caster, x, y)
		local list = Targets.line(x1, y1, x2, y2, Seer.SPLIT_HALF_WIDTH, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			local static = SkillMarks.consume(u, STATIC, caster)
			Damage.deal(caster, u, amount * Seer.splitMultiplier(static), Damage.ELEMENTAL)
		end
	end

	function Seer.shieldOf(unit)
		local zone = shields[unit]
		if zone == nil or zone.stopped then
			return nil
		end
		return zone
	end

	local function stormShield(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local old = Seer.shieldOf(target)
		if old ~= nil then
			Zones.stop(old)
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E3"), level)
		shields[target] = Zones.start({
			owner = caster, follow = target, radius = Seer.SHIELD_RANGE, duration = Seer.SHIELD_TIME, interval = 1.00,
			tag = "storm_shield",
			onTick = function(zone)
				if GetUnitTypeId(caster) == 0 then
					return
				end
				local list = Zones.units(zone, Targets.enemiesOf(caster))
				for i = 1, #list do
					Damage.deal(caster, list[i].unit, amount, Damage.ELEMENTAL, Damage.NO_CRIT)
					if zone.ticks % 2 == 0 then
						addStatic(list[i].unit, caster)
					end
				end
			end,
		})
	end

	function Seer.totemOf(caster)
		return liveTotem(caster)
	end

	local function stormTotem(caster, _, level, x, y)
		local old = liveTotem(caster)
		if old ~= nil then
			Zones.stop(old)
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E4"), level)
		local zone = Zones.start({
			owner = caster, x = x, y = y, radius = Seer.TOTEM_RANGE, duration = Seer.TOTEM_TIME, interval = Seer.TOTEM_STEP,
			tag = "storm_totem", ward = "n2E1",
			onTick = function(z)
				if GetUnitTypeId(caster) == 0 then
					return
				end
				local nearest = Zones.units(z, Targets.enemiesOf(caster))[1]
				if nearest ~= nil then
					bolt(z.x, z.y, 120.00, nearest.unit)
					Damage.deal(caster, nearest.unit, amount, Damage.ELEMENTAL, Damage.NO_CRIT)
				end
			end,
			onEnd = function(z)
				if totems[caster] == z then
					totems[caster] = nil
				end
			end,
		})
		totems[caster] = zone
	end

	function Seer.maelstromOf(caster)
		local zone = maelstroms[caster]
		if zone == nil or zone.stopped then
			return nil
		end
		return zone
	end

	-- The slow is the ward's aura, whose buff outlives the ward, so the end strips it.
	local function maelstrom(caster, _, level, x, y)
		local row = SkillScaling.row("A2E5")
		local amount = SkillScaling.amount(caster, row, level)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local old = Seer.maelstromOf(caster)
		if old ~= nil then
			Zones.stop(old)
		end
		maelstroms[caster] = Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = Seer.MAELSTROM_TIME, interval = Seer.MAELSTROM_STEP,
			tag = "maelstrom", ward = "n8E1",
			onTick = function(zone)
				if GetUnitTypeId(caster) == 0 then
					return
				end
				local list = Zones.units(zone, Targets.enemiesOf(caster))
				if #list == 0 then
					return
				end
				local pick = list[GetRandomInt(1, #list)].unit
				bolt(zone.x, zone.y, Seer.MAELSTROM_HEIGHT, pick)
				Damage.deal(caster, pick, amount, Damage.ELEMENTAL, Damage.NO_CRIT)
				addStatic(pick, caster)
			end,
			onEnd = function(zone)
				if maelstroms[caster] == zone then
					maelstroms[caster] = nil
				end
				local list = Targets.near(zone.x, zone.y, zone.radius + 200.00, Targets.enemiesOf(caster))
				for i = 1, #list do
					UnitRemoveAbility(list[i].unit, MAELSTROM_BUFF)
				end
			end,
		})
	end

	Spells.register("A2E1", chainLightning, {castTime = SkillScaling.row("A2E1").castTime, filler = SkillScaling.row("A2E1").filler})
	Spells.register("A2E5", maelstrom, {castTime = SkillScaling.row("A2E5").castTime})
	Spells.register("A2E2", earthsplitter)
	Spells.register("A2E3", stormShield)
	Spells.register("A2E4", stormTotem)

	function Seer.init()
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			shields[u] = nil
			totems[u] = nil
			maelstroms[u] = nil
		end)
	end
end

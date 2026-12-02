Sorcerer = {
	FIRE = "fire",
	FROST = "frost",
	THERMAL_SHOCK = 1.30,
	NOVA_MAIN = 1.50,
	BURST_PLAIN = 1.25,
	BURST_BURN = 0.30,
	FLAME_DELAY = 0.80,
	BURN_TIME = 3.00,
	BURN_TICKS = 3,
	CHILL_TIME = 3.00,
	MAX_ALLIES = 4,
	AURA_RANGE = 900.00,
	METEOR_DELAY = 1.50,
	METEOR_BURN = 0.25,
	METEOR_BURN_TIME = 4.00,
	METEOR_BURN_TICKS = 4,
}

do
	local ARCANE_AURA = FourCC("A2S4")
	local BURST_STUN = "A2S6"
	local FLAMESTRIKE = FourCC("A2S1")
	local FLAME_EFFECT = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrike1.mdl"
	local FLAME_TARGET = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrikeTarget.mdl"
	local FLAME_EMBERS = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrikeEmbers.mdl"
	local METEOR_STUN = "A2S7"
	local METEOR_EFFECT = "Units\\Demon\\Infernal\\InfernalBirth.mdl"
	local GROUND_FIRE = "Environment\\LargeBuildingFire\\LargeBuildingFire1.mdl"
	local AURA_POWER ={0.03, 0.04, 0.05, 0.06, 0.07}
	local attunement = {}
	local chillEnds = {}
	local flameStarts = {}

	-- Thermal Shock: fire on a chilled enemy or frost on a burning one.
	function Sorcerer.shock(element, burning, chilled)
		if (element == Sorcerer.FIRE and chilled) or (element == Sorcerer.FROST and burning) then
			return Sorcerer.THERMAL_SHOCK
		end
		return 1.00
	end

	-- Flamestrike lands well after its cast began, so a chill that was on at the start still counts.
	function Sorcerer.chilledSince(chillEnd, since)
		return chillEnd ~= nil and chillEnd >= since
	end

	-- Returns the damage multiplier and the burn share of one Elemental Burst for the attunement it spends.
	function Sorcerer.burst(element)
		if element == Sorcerer.FIRE then
			return 1.00, Sorcerer.BURST_BURN
		elseif element == Sorcerer.FROST then
			return 1.00, 0.00
		end
		return Sorcerer.BURST_PLAIN, 0.00
	end

	function Sorcerer.auraPower(level, allies)
		return AURA_POWER[level] * math.min(allies, Sorcerer.MAX_ALLIES)
	end

	function Sorcerer.attunement(unit)
		return attunement[unit]
	end

	function Sorcerer.attune(unit, element)
		attunement[unit] = element
	end

	local function burning(u)
		return SkillMarks.get(u, "sorcerer_burn") ~= nil
	end

	local function chilled(u)
		return SkillMarks.get(u, "sorcerer_chill") ~= nil
	end

	local function chill(u)
		SkillMarks.add(u, "sorcerer_chill", {duration = Sorcerer.CHILL_TIME})
		chillEnds[u] = Clock.now() + Sorcerer.CHILL_TIME
	end

	local function burn(caster, target, total)
		SkillMarks.add(target, "sorcerer_burn", {duration = Sorcerer.BURN_TIME})
		local perTick = total / Sorcerer.BURN_TICKS
		local t = CreateTimer()
		local tick = 0
		TimerStart(t, Sorcerer.BURN_TIME / Sorcerer.BURN_TICKS, true, function()
			tick = tick + 1
			if UnitAlive(target) then
				Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
			end
			if tick >= Sorcerer.BURN_TICKS or not UnitAlive(target) then
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	local function areaOf(caster, id, level)
		return BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
	end

	local function flamestrike(caster, _, level, x, y)
		local row = SkillScaling.row("A2S1")
		attunement[caster] = Sorcerer.FIRE
		local since = flameStarts[caster] or Clock.now()
		flameStarts[caster] = nil
		local radius = areaOf(caster, row.id, level)
		local mark = AddSpecialEffect(FLAME_TARGET, x, y)
		local t = CreateTimer()
		TimerStart(t, Sorcerer.FLAME_DELAY, false, function()
			DestroyTimer(t)
			DestroyEffect(mark)
			if GetUnitTypeId(caster) == 0 then
				return
			end
			DestroyEffect(AddSpecialEffect(FLAME_EFFECT, x, y))
			local embers = AddSpecialEffect(FLAME_EMBERS, x, y)
			local fade = CreateTimer()
			TimerStart(fade, Sorcerer.BURN_TIME, false, function()
				DestroyTimer(fade)
				DestroyEffect(embers)
			end)
			local impact = SkillScaling.amount(caster, row, level)
			local burnTotal = SkillScaling.amount(caster, row, level, "second")
			local list = Targets.near(x, y, radius, Targets.enemiesOf(caster))
			for i = 1, #list do
				local u = list[i].unit
				local cold = chilled(u) or Sorcerer.chilledSince(chillEnds[u], since)
				Damage.deal(caster, u, impact * Sorcerer.shock(Sorcerer.FIRE, false, cold), Damage.ELEMENTAL)
				if UnitAlive(u) then
					burn(caster, u, burnTotal)
				end
			end
		end)
	end

	local function frostNova(caster, target, level)
		if target == nil or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2S3")
		attunement[caster] = Sorcerer.FROST
		local amount = SkillScaling.amount(caster, row, level)
		local list = Targets.near(GetUnitX(target), GetUnitY(target), areaOf(caster, row.id, level), Targets.enemiesOf(caster))
		local hitMain = false
		for i = 1, #list do
			local u = list[i].unit
			local main = u == target and Sorcerer.NOVA_MAIN or 1.00
			hitMain = hitMain or u == target
			Damage.deal(caster, u, amount * main * Sorcerer.shock(Sorcerer.FROST, burning(u), false), Damage.ELEMENTAL)
			chill(u)
		end
		if not hitMain and UnitAlive(target) then
			Damage.deal(caster, target, amount * Sorcerer.NOVA_MAIN * Sorcerer.shock(Sorcerer.FROST, burning(target), false), Damage.ELEMENTAL)
			chill(target)
		end
	end

	local function elementalBurst(caster, _, level)
		local row = SkillScaling.row("A2S2")
		local element = attunement[caster]
		attunement[caster] = nil
		local multiplier, burnShare = Sorcerer.burst(element)
		local amount = SkillScaling.amount(caster, row, level) * multiplier
		local x, y = GetUnitX(caster), GetUnitY(caster)
		local list = Targets.near(x, y, areaOf(caster, row.id, level), Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			Damage.deal(caster, u, amount, Damage.ELEMENTAL)
			if burnShare > 0 and UnitAlive(u) then
				burn(caster, u, amount * burnShare)
			end
			if element == Sorcerer.FROST and UnitAlive(u) then
				Sorcerer.lastStun = DummyCast.target(caster, BURST_STUN, 1, "creepthunderbolt", u)
			end
		end
	end

	local function alliedHeroesNear(hero)
		local owner = GetOwningPlayer(hero)
		local count = 0
		for i = 1, 7 do
			local other = udg_HeroPlayer[i]
			if other ~= nil and other ~= hero and UnitAlive(other) and not IsUnitEnemy(other, owner) then
				local dx, dy = GetUnitX(other) - GetUnitX(hero), GetUnitY(other) - GetUnitY(hero)
				if dx * dx + dy * dy <= Sorcerer.AURA_RANGE * Sorcerer.AURA_RANGE then
					count = count + 1
				end
			end
		end
		return count
	end

	local function telegraph(x, y, radius)
		local style = BossFx.STYLES.red
		local points = BossGeo.ringPoints(x, y, radius, BossFx.RING_SPACING)
		local list = {}
		for i = 1, #points do
			list[i] = AddSpecialEffect(style.model, points[i].x, points[i].y)
			BlzSetSpecialEffectScale(list[i], style.scale)
		end
		return list
	end

	-- Missile models explode on death; hidden first, the ring just vanishes.
	local function clearTelegraph(list)
		for i = 1, #list do
			BlzSetSpecialEffectAlpha(list[i], 0)
			DestroyEffect(list[i])
		end
	end

	-- Only enemies inside the circle when it lands are hit.
	local function meteor(caster, _, level, x, y)
		local row = SkillScaling.row("A2S5")
		attunement[caster] = Sorcerer.FIRE
		local radius = areaOf(caster, row.id, level)
		local ring = telegraph(x, y, radius)
		local falling = AddSpecialEffect(METEOR_EFFECT, x, y)
		local t = CreateTimer()
		TimerStart(t, Sorcerer.METEOR_DELAY, false, function()
			DestroyTimer(t)
			clearTelegraph(ring)
			DestroyEffect(falling)
			if GetUnitTypeId(caster) == 0 then
				return
			end
			local impact = SkillScaling.amount(caster, row, level)
			local list = Targets.near(x, y, radius, Targets.enemiesOf(caster))
			for i = 1, #list do
				local u = list[i].unit
				Damage.deal(caster, u, impact, Damage.ELEMENTAL)
				if UnitAlive(u) then
					DummyCast.target(caster, METEOR_STUN, 1, "creepthunderbolt", u)
				end
			end
			local perTick = impact * Sorcerer.METEOR_BURN / Sorcerer.METEOR_BURN_TICKS
			Zones.start({
				owner = caster, x = x, y = y, radius = radius, duration = Sorcerer.METEOR_BURN_TIME,
				interval = Sorcerer.METEOR_BURN_TIME / Sorcerer.METEOR_BURN_TICKS, tag = "meteor_fire", effect = GROUND_FIRE,
				onTick = function(zone)
					if GetUnitTypeId(caster) == 0 then
						return
					end
					local inside = Zones.units(zone, Targets.enemiesOf(caster))
					for i = 1, #inside do
						Damage.deal(caster, inside[i].unit, perTick, Damage.ELEMENTAL)
					end
				end,
			})
		end)
	end

	local function onFlameCast(event, state)
		if state.id ~= FLAMESTRIKE then
			return
		end
		if event == "start" then
			flameStarts[state.caster] = state.started
		elseif event == "interrupt" then
			flameStarts[state.caster] = nil
		end
	end

	Spells.register("A2S1", flamestrike, {castTime = SkillScaling.row("A2S1").castTime})
	Cast.on(onFlameCast)
	Spells.register("A2S5", meteor, {castTime = SkillScaling.row("A2S5").castTime})
	Spells.register("A2S2", elementalBurst)
	Spells.register("A2S3", frostNova)

	function Sorcerer.init()
		Stats.addSource(function(unit, totals)
			local level = GetUnitAbilityLevel(unit, ARCANE_AURA)
			if level > 0 then
				totals.spellPower = totals.spellPower + Sorcerer.auraPower(level, alliedHeroesNear(unit))
			end
		end)
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			attunement[u] = nil
			chillEnds[u] = nil
			flameStarts[u] = nil
		end)
		TimerStart(CreateTimer(), 1.00, true, function()
			for i = 1, 7 do
				local hero = udg_HeroPlayer[i]
				if hero ~= nil and GetUnitAbilityLevel(hero, ARCANE_AURA) > 0 then
					Stats.refresh(hero)
				end
			end
		end)
	end
end

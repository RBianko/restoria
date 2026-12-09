Keeper = {
	BLOOM_TIME = 8.00,
	BLOOM_TICK = 1.00,
	MAX_STACKS = 3,
	LOW_LIFE = 0.35,
	BARK_TIME = 10.00,
	BARK_HEAL = 1.25,
	THORN_SHARE = 0.40,
	THORN_RANGE = 700.00,
	GROVE_RANGE = 400.00,
	TREANT_LIFE_INT = 8.00,
	TREANT_ATTACK_INT = 0.25,
	SWARM_SILENCE = "A2K6",
	THORN_ROOT = "A3D1",
}

do
	local BLOOM_BUFF = FourCC("B2K1")
	local BARK_REDUCTION = {0.15, 0.18, 0.21, 0.24, 0.27}
	local GROVE_TIME = {30, 35, 40}
	local TREANT_LIFE = {600, 700, 800}
	local TREANT_ATTACK = {24, 26, 28}
	local BLOOM_EFFECT = "Abilities\\Spells\\NightElf\\Tranquility\\TranquilityTarget.mdl"
	local BARK_EFFECT = "Abilities\\Spells\\NightElf\\Barkskin\\BarkSkinTarget.mdl"
	local THORN_EFFECT = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl"
	local GROVE_EFFECT = "Abilities\\Spells\\NightElf\\Rejuvenation\\RejuvenationTarget.mdl"
	local SWARM_EFFECT = "Abilities\\Spells\\Undead\\CarrionSwarm\\CarrionSwarmDamage.mdl"
	local blooms = {}
	local barks = {}
	local treants = {}
	local swarms = {}

	-- Each cast adds a stack up to the cap and restarts the time; the latest cast sets the amounts.
	function Keeper.addStack(state, now, perTick, bloom)
		state.stacks = math.min(Keeper.MAX_STACKS, (state.stacks or 0) + 1)
		state.ends = now + Keeper.BLOOM_TIME
		state.perTick, state.bloom = perTick, bloom
		return state
	end

	function Keeper.dropsLow(life, amount, maxLife)
		return life - amount < maxLife * Keeper.LOW_LIFE
	end

	function Keeper.treantStats(level, int)
		return TREANT_LIFE[level] + Keeper.TREANT_LIFE_INT * int, TREANT_ATTACK[level] + Keeper.TREANT_ATTACK_INT * int
	end

	function Keeper.groveTime(level)
		return GROVE_TIME[level]
	end

	function Keeper.barkReduction(level)
		return BARK_REDUCTION[level]
	end

	function Keeper.bloomOf(unit)
		return blooms[unit]
	end

	function Keeper.barked(unit)
		local bark = barks[unit]
		return bark ~= nil and bark.ends > Clock.now()
	end

	local function healFactor(unit)
		return Keeper.barked(unit) and Keeper.BARK_HEAL or 1.00
	end

	local function stop(target, state)
		if blooms[target] == state then
			blooms[target] = nil
		end
		PauseTimer(state.timer)
		DestroyTimer(state.timer)
	end

	local function bloom(target, state)
		stop(target, state)
		if UnitAlive(target) then
			DestroyEffect(AddSpecialEffectTarget(BLOOM_EFFECT, target, "origin"))
			Heal.apply(state.keeper, target, state.stacks * state.bloom * healFactor(target))
			UnitRemoveAbility(target, BLOOM_BUFF)
		end
	end

	local function tick(target, state)
		if blooms[target] ~= state then
			return
		end
		if not UnitAlive(target) then
			stop(target, state)
			return
		end
		Heal.apply(state.keeper, target, state.stacks * state.perTick * healFactor(target), Heal.NO_CRIT)
		if Clock.now() >= state.ends - 0.05 then
			bloom(target, state)
		end
	end

	local function lifebloom(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2K1")
		local state = blooms[target]
		if state == nil then
			state = {stacks = 0, timer = CreateTimer()}
			blooms[target] = state
			TimerStart(state.timer, Keeper.BLOOM_TICK, true, function()
				tick(target, state)
			end)
		end
		state.keeper = caster
		local ticks = Keeper.BLOOM_TIME / Keeper.BLOOM_TICK
		Keeper.addStack(state, Clock.now(), SkillScaling.amount(caster, row, level) / ticks, SkillScaling.amount(caster, row, level, "second"))
	end

	-- The hit has not landed yet, so a bloom from it can still save the ally.
	local function onAfterDamage(event)
		local target = event.target
		local state = target ~= nil and blooms[target] or nil
		if state == nil or event.amount <= 0 then
			return
		end
		if Keeper.dropsLow(GetWidgetLife(target), event.amount, GetUnitState(target, UNIT_STATE_MAX_LIFE)) then
			bloom(target, state)
		end
	end

	local function thornbind(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2K3"), level)
		if not (Cast.takeControl(caster, target) and DummyCast.target(caster, Keeper.THORN_ROOT, 1, "entanglingroots", target)) then
			DestroyEffect(AddSpecialEffectTarget(THORN_EFFECT, target, "origin"))
		end
		local _, landed = Damage.deal(caster, target, amount, Damage.ELEMENTAL)
		local ally = Targets.mostInjuredHero(caster, Keeper.THORN_RANGE)
		if ally ~= nil and landed ~= nil and landed > 0 then
			Heal.apply(caster, ally, landed * Keeper.THORN_SHARE, Heal.NO_CRIT)
		end
	end

	local function endBark(unit)
		local bark = barks[unit]
		if bark == nil then
			return
		end
		barks[unit] = nil
		DestroyTimer(bark.timer)
		DestroyEffect(bark.effect)
	end

	local function barkskin(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local bark = barks[target]
		if bark == nil then
			bark = {timer = CreateTimer(), effect = AddSpecialEffectTarget(BARK_EFFECT, target, "chest")}
			barks[target] = bark
		end
		bark.ends = Clock.now() + Keeper.BARK_TIME
		bark.reduction = BARK_REDUCTION[level]
		TimerStart(bark.timer, Keeper.BARK_TIME, false, function()
			endBark(target)
		end)
	end

	local function onBeforeDamage(event)
		local target = event.target
		if target ~= nil and Keeper.barked(target) then
			event.amount = event.amount * (1.00 - barks[target].reduction)
		end
	end

	function Keeper.treantOf(keeper)
		return treants[keeper]
	end

	local function grove(caster, _, level, x, y)
		local old = treants[caster]
		if old ~= nil and UnitAlive(old) then
			KillUnit(old)
		end
		local life, attack = Keeper.treantStats(level, GetHeroInt(caster, true))
		local duration = GROVE_TIME[level]
		local treant = Zones.summon(GetOwningPlayer(caster), "n2K1", x, y, duration, {life = life, damage = attack})
		treants[caster] = treant
		local row = SkillScaling.row("A2K2")
		local radius = Keeper.GROVE_RANGE
		local landing = SkillScaling.amount(caster, row, level, "second")
		local near = Targets.near(x, y, radius, Targets.alliesOf(caster))
		for i = 1, #near do
			local u = near[i].unit
			if u ~= treant and GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
				DestroyEffect(AddSpecialEffectTarget(GROVE_EFFECT, u, "origin"))
				Heal.apply(caster, u, landing)
			end
		end
		Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = duration, interval = 1.00, follow = treant, tag = "grove",
			onTick = function(zone)
				local per = SkillScaling.amount(caster, row, level)
				local list = Zones.units(zone, Targets.alliesOf(caster))
				for i = 1, #list do
					local u = list[i].unit
					if GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
						DestroyEffect(AddSpecialEffectTarget(GROVE_EFFECT, u, "origin"))
						Heal.apply(caster, u, per, Heal.NO_CRIT)
					end
				end
			end,
		})
	end

	function Keeper.swarmOf(unit)
		return swarms[unit]
	end

	local function endSwarm(target, state)
		if swarms[target] == state then
			swarms[target] = nil
		end
		PauseTimer(state.timer)
		DestroyTimer(state.timer)
	end

	-- One swarm per enemy: a new one replaces the old.
	local function insectSwarm(caster, _, level, x, y)
		local row = SkillScaling.row("A2K5")
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local perTick = SkillScaling.amount(caster, row, level) / row.ticks
		local list = Targets.near(x, y, radius, Targets.enemiesOf(caster))
		if #list > 0 then
			DummyCast.point(caster, Keeper.SWARM_SILENCE, 1, "silence", x, y)
		end
		for i = 1, #list do
			local target = list[i].unit
			local old = swarms[target]
			if old ~= nil then
				endSwarm(target, old)
			end
			local state = {timer = CreateTimer(), done = 0}
			swarms[target] = state
			TimerStart(state.timer, row.duration / row.ticks, true, function()
				state.done = state.done + 1
				local live = UnitAlive(target) and GetUnitTypeId(caster) ~= 0
				if live then
					DestroyEffect(AddSpecialEffectTarget(SWARM_EFFECT, target, "chest"))
					Damage.deal(caster, target, perTick, Damage.ELEMENTAL, Damage.NO_CRIT)
				end
				if state.done >= row.ticks or not live then
					endSwarm(target, state)
				end
			end)
		end
	end

	Spells.register("A2K1", lifebloom)
	Spells.register("A2K2", grove, {castTime = SkillScaling.row("A2K2").castTime})
	Spells.register("A2K3", thornbind, {castTime = SkillScaling.row("A2K3").castTime, filler = SkillScaling.row("A2K3").filler})
	Spells.register("A2K4", barkskin)
	Spells.register("A2K5", insectSwarm)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Keeper.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			local state = blooms[unit]
			if state ~= nil then
				stop(unit, state)
			end
			endBark(unit)
			treants[unit] = nil
			if swarms[unit] ~= nil then
				endSwarm(unit, swarms[unit])
			end
		end)
	end
end

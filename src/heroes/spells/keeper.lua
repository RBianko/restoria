Keeper = {
	BLOOM_TIME = 8.00,
	BLOOM_TICK = 1.00,
	MAX_STACKS = 3,
	LOW_LIFE = 0.35,
	BARK_TIME = 10.00,
	BARK_HEAL = 1.25,
	THORN_SHARE = 0.50,
	THORN_RANGE = 700.00,
	GROVE_RANGE = 400.00,
	TREANT_LIFE_INT = 6.00,
	TREANT_ATTACK_INT = 0.25,
}

do
	local BLOOM_BUFF = FourCC("B2K1")
	local BARK_REDUCTION = {0.15, 0.18, 0.21, 0.24, 0.27}
	local GROVE_TIME = {25, 30, 35, 40, 45}
	local TREANT_LIFE = {400, 450, 500, 550, 600}
	local TREANT_ATTACK = {20, 22, 24, 26, 28}
	local BLOOM_EFFECT = "Abilities\\Spells\\NightElf\\Tranquility\\TranquilityTarget.mdl"
	local BARK_EFFECT = "Abilities\\Spells\\NightElf\\Barkskin\\BarkSkinTarget.mdl"
	local THORN_EFFECT = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl"
	local GROVE_EFFECT = "Abilities\\Spells\\NightElf\\Rejuvenation\\RejuvenationTarget.mdl"
	local blooms = {}
	local barks = {}
	local treants = {}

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
		Heal.apply(state.keeper, target, state.stacks * state.perTick * healFactor(target))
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
		DestroyEffect(AddSpecialEffectTarget(THORN_EFFECT, target, "origin"))
		local _, landed = Damage.deal(caster, target, amount, Damage.ELEMENTAL)
		local ally = Targets.mostInjuredHero(caster, Keeper.THORN_RANGE)
		if ally ~= nil and landed ~= nil and landed > 0 then
			Heal.apply(caster, ally, landed * Keeper.THORN_SHARE)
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
		Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = duration, interval = 1.00, follow = treant, tag = "grove",
			onTick = function(zone)
				local per = SkillScaling.amount(caster, row, level)
				local list = Zones.units(zone, Targets.alliesOf(caster))
				for i = 1, #list do
					local u = list[i].unit
					if GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
						DestroyEffect(AddSpecialEffectTarget(GROVE_EFFECT, u, "origin"))
						Heal.apply(caster, u, per)
					end
				end
			end,
		})
	end

	Spells.register("A2K1", lifebloom)
	Spells.register("A2K2", grove)
	Spells.register("A2K3", thornbind)
	Spells.register("A2K4", barkskin)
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
		end)
	end
end

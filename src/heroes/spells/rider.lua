Rider = {
	MAX_STACKS = 5,
	WINDOW = 3.00,
	WHIRL_STEP = 0.50,
}

do
	local MOMENTUM = FourCC("A2R1")
	local CLEAVE = FourCC("A2R3")
	local cleaveFactor = nil
	local WHIRL_EFFECT = "Abilities\\Spells\\NightElf\\Cyclone\\CycloneTarget.mdl"
	local CRUSH_EFFECT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local states = {}
	local whirls = {}

	-- The attack that finds the stacks full is the Crushing Blow; it resets them instead of adding one.
	function Rider.step(state, now)
		if state.at == nil or now - state.at > Rider.WINDOW then
			state.stacks = 0
		end
		state.at = now
		if state.stacks >= Rider.MAX_STACKS then
			state.stacks = 0
			return true
		end
		state.stacks = state.stacks + 1
		return false
	end

	function Rider.take(state, now)
		local stacks = 0
		if state.at ~= nil and now - state.at <= Rider.WINDOW then
			stacks = state.stacks
		end
		state.stacks = 0
		return stacks
	end

	function Rider.trampleMultiplier(stacks, perStack)
		return 1.00 + perStack * stacks
	end

	local function stateOf(unit)
		local state = states[unit]
		if state == nil then
			state = {stacks = 0}
			states[unit] = state
		end
		return state
	end

	function Rider.stacks(unit)
		local state = states[unit]
		if state == nil or state.at == nil or Clock.now() - state.at > Rider.WINDOW then
			return 0
		end
		return state.stacks
	end

	-- Stock cleave splashes the original hit only, so the bonus reaches the cleave targets by script.
	local function crush(rider, target, level)
		local row = SkillScaling.row("A2R1")
		local bonus = SkillScaling.amount(rider, row, level)
		DestroyEffect(AddSpecialEffectTarget(CRUSH_EFFECT, target, "origin"))
		Damage.deal(rider, target, bonus, Damage.PHYSICAL)
		local cleave = GetUnitAbilityLevel(rider, CLEAVE)
		if cleave == 0 then
			return
		end
		local ability = BlzGetUnitAbility(rider, CLEAVE)
		local factor = BlzGetAbilityRealLevelField(ability, cleaveFactor, cleave - 1)
		local radius = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_AREA_OF_EFFECT, cleave - 1)
		local list = Targets.near(GetUnitX(target), GetUnitY(target), radius, Targets.enemiesOf(rider))
		for i = 1, #list do
			if list[i].unit ~= target then
				Damage.deal(rider, list[i].unit, bonus * factor, Damage.PHYSICAL)
			end
		end
	end

	local function onDamage(event)
		if not event.isAttack or event.source == nil then
			return
		end
		local level = GetUnitAbilityLevel(event.source, MOMENTUM)
		if level == 0 or not IsUnitEnemy(event.target, GetOwningPlayer(event.source)) then
			return
		end
		if Rider.step(stateOf(event.source), Clock.now()) then
			crush(event.source, event.target, level)
		end
	end

	local function trample(caster, _, level)
		local row = SkillScaling.row("A2R2")
		local stacks = Rider.take(stateOf(caster), Clock.now())
		local amount = SkillScaling.amount(caster, row, level) * Rider.trampleMultiplier(stacks, row.perStack)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), radius, Targets.enemiesOf(caster))
		for i = 1, #list do
			Damage.deal(caster, list[i].unit, amount, Damage.PHYSICAL)
			UnitDeltas.timed(list[i].unit, "armor", row.armor[level], row.shred)
		end
	end

	function Rider.whirlPulses(duration)
		return math.floor(duration / Rider.WHIRL_STEP + 0.5)
	end

	function Rider.whirling(unit)
		return whirls[unit] ~= nil
	end

	-- No stock spin (Bladestorm makes the hero spell immune): an effect shows it, the pulses are the damage.
	local function whirlwind(caster, _, level)
		local row = SkillScaling.row("A2R4")
		local ability = BlzGetUnitAbility(caster, row.id)
		local radius = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local pulses = Rider.whirlPulses(BlzGetAbilityRealLevelField(ability, ABILITY_RLF_DURATION_HERO, level - 1))
		local old = whirls[caster]
		if old ~= nil then
			PauseTimer(old.timer)
			DestroyTimer(old.timer)
			DestroyEffect(old.effect)
		end
		local t = CreateTimer()
		local whirl = {timer = t, effect = AddSpecialEffectTarget(WHIRL_EFFECT, caster, "origin")}
		whirls[caster] = whirl
		local done = 0
		TimerStart(t, Rider.WHIRL_STEP, true, function()
			done = done + 1
			if UnitAlive(caster) then
				local amount = SkillScaling.amount(caster, row, level)
				local list = Targets.near(GetUnitX(caster), GetUnitY(caster), radius, Targets.enemiesOf(caster))
				for i = 1, #list do
					Damage.deal(caster, list[i].unit, amount, Damage.PHYSICAL, Damage.NO_CRIT)
				end
			end
			if done >= pulses or not UnitAlive(caster) then
				PauseTimer(t)
				DestroyTimer(t)
				DestroyEffect(whirl.effect)
				if whirls[caster] == whirl then
					whirls[caster] = nil
				end
			end
		end)
	end

	Spells.register("A2R2", trample)
	Spells.register("A2R4", whirlwind)
	Damage.onAfter(onDamage)

	function Rider.init()
		cleaveFactor = ConvertAbilityRealLevelField(FourCC("nca1"))
		OnUnitDeindex(function()
			states[GetIndexedUnit()] = nil
		end)
	end
end

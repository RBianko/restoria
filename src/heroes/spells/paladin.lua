Paladin = {
	BRAND_TIME = 5.00,
}

do
	local BRAND = FourCC("A2L3")
	local BRAND_MARK = "paladin_brand"
	local CHANCE = {20, 22, 24, 26, 28}
	local HOLY_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local BRAND_EFFECT = "Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl"
	local seals = {}

	function Paladin.chance(level)
		return CHANCE[level]
	end

	-- Tests replace it to force or block the brand.
	function Paladin.roll(chance)
		return GetRandomInt(1, 100) <= chance
	end

	local function valid(target)
		return target ~= nil and UnitAlive(target) and not IsUnitType(target, UNIT_TYPE_STRUCTURE)
	end

	local function holyShock(caster, target, level)
		if not valid(target) then
			return
		end
		local row = SkillScaling.row("A2L1")
		DestroyEffect(AddSpecialEffectTarget(HOLY_EFFECT, target, "origin"))
		if IsUnitEnemy(target, GetOwningPlayer(caster)) then
			Damage.deal(caster, target, SkillScaling.amount(caster, row, level), Damage.ELEMENTAL)
		else
			Heal.apply(caster, target, SkillScaling.amount(caster, row, level, "second"))
		end
	end

	function Paladin.sealOf(unit)
		return seals[unit]
	end

	-- One Seal per unit: a new one replaces the old.
	local function seal(caster, target, level)
		if not valid(target) then
			return
		end
		local row = SkillScaling.row("A2L2")
		local enemy = IsUnitEnemy(target, GetOwningPlayer(caster))
		local total = enemy and SkillScaling.amount(caster, row, level) or SkillScaling.amount(caster, row, level, "second")
		local perTick = total / row.ticks
		local old = seals[target]
		if old ~= nil then
			PauseTimer(old.timer)
			DestroyTimer(old.timer)
		end
		local state = {timer = CreateTimer(), done = 0, enemy = enemy}
		seals[target] = state
		TimerStart(state.timer, row.duration / row.ticks, true, function()
			state.done = state.done + 1
			local live = UnitAlive(target) and GetUnitTypeId(caster) ~= 0
			if live then
				if enemy then
					Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
				else
					Heal.apply(caster, target, perTick)
				end
			end
			if state.done >= row.ticks or not live then
				PauseTimer(state.timer)
				DestroyTimer(state.timer)
				if seals[target] == state then
					seals[target] = nil
				end
			end
		end)
	end

	local function isPlayerHero(unit)
		return unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	-- The brand pays out to another allied hero's attack; the attack that brands never pays itself.
	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if not event.isAttack or source == nil or target == nil or not IsUnitEnemy(target, GetOwningPlayer(source)) then
			return
		end
		local mark = SkillMarks.get(target, BRAND_MARK)
		if mark ~= nil and mark.owner ~= source and isPlayerHero(source) and GetUnitTypeId(mark.owner) ~= 0
			and not IsUnitEnemy(source, GetOwningPlayer(mark.owner)) then
			SkillMarks.consume(target, BRAND_MARK, mark.owner)
			Heal.apply(mark.owner, source, SkillScaling.amount(mark.owner, SkillScaling.row("A2L3"), mark.data.level))
		end
		local level = GetUnitAbilityLevel(source, BRAND)
		if level > 0 and Paladin.roll(CHANCE[level]) then
			SkillMarks.add(target, BRAND_MARK, {owner = source, max = 1, duration = Paladin.BRAND_TIME, data = {level = level}})
			DestroyEffect(AddSpecialEffectTarget(BRAND_EFFECT, target, "overhead"))
		end
	end

	function Paladin.branded(unit)
		return SkillMarks.get(unit, BRAND_MARK) ~= nil
	end

	Spells.register("A2L1", holyShock)
	Spells.register("A2L2", seal)
	Damage.onAfter(onAfterDamage)

	function Paladin.init()
		OnUnitDeindex(function()
			seals[GetIndexedUnit()] = nil
		end)
	end
end

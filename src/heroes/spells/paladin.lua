Paladin = {
	BRAND_TIME = 5.00,
	AEGIS_TIME = {3.00, 3.50, 4.00},
}

do
	local BRAND = FourCC("A2L3")
	local BRAND_MARK = "paladin_brand"
	local CHANCE = {20, 22, 24, 26, 28}
	local HOLY_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local BRAND_EFFECT = "Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl"
	local AEGIS_EFFECT = "Abilities\\Spells\\Human\\DivineShield\\DivineShieldTarget.mdl"
	local AEGIS_HEAL_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local seals = {}
	local aegises = {}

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
					Damage.deal(caster, target, perTick, Damage.ELEMENTAL, Damage.NO_CRIT)
				else
					Heal.apply(caster, target, perTick, Heal.NO_CRIT)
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

	function Paladin.aegisLeft(unit)
		local aegis = aegises[unit]
		return aegis ~= nil and math.max(0, aegis.ends - Clock.now()) or 0
	end

	local function endAegis(target, aegis)
		if aegises[target] == aegis then
			aegises[target] = nil
		end
		DestroyTimer(aegis.timer)
		DestroyEffect(aegis.effect)
	end

	-- The heal comes when the immunity ends, with the Paladin's INT at that moment; a recast restarts it.
	local function divineAegis(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) or not IsUnitType(target, UNIT_TYPE_HERO) then
			return
		end
		local old = aegises[target]
		if old ~= nil then
			endAegis(target, old)
		end
		local duration = Paladin.AEGIS_TIME[level]
		local aegis = {ends = Clock.now() + duration, timer = CreateTimer(), effect = AddSpecialEffectTarget(AEGIS_EFFECT, target, "origin")}
		aegises[target] = aegis
		TimerStart(aegis.timer, duration, false, function()
			endAegis(target, aegis)
			if UnitAlive(target) and GetUnitTypeId(caster) ~= 0 then
				DestroyEffect(AddSpecialEffectTarget(AEGIS_HEAL_EFFECT, target, "origin"))
				Heal.apply(caster, target, SkillScaling.amount(caster, SkillScaling.row("A2L4"), level))
			end
		end)
	end

	local function onBeforeDamage(event)
		if event.target ~= nil and Paladin.aegisLeft(event.target) > 0 then
			event.amount = 0
		end
	end

	Spells.register("A2L1", holyShock)
	Spells.register("A2L2", seal)
	Spells.register("A2L4", divineAegis)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Paladin.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			seals[unit] = nil
			if aegises[unit] ~= nil then
				endAegis(unit, aegises[unit])
			end
		end)
	end
end

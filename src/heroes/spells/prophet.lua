Prophet = {
	SANCTUARY_TIME = 6.00,
	WELLSPRING_TIME = 10.00,
	REGEN_STEP = 0.50,
	CHANNEL_TIME = 3.00,
	REVIVE_SHARE = {0.30, 0.40, 0.50},
}

do
	local WELLSPRING = FourCC("A2P2")
	local RESURRECTION = FourCC("A2P3")
	local SANCTUARY_EFFECT = "Abilities\\Spells\\NightElf\\Tranquility\\Tranquility.mdl"
	local REVIVE_EFFECT = "Abilities\\Spells\\Human\\Resurrect\\ResurrectTarget.mdl"
	local REDUCTION = {0.10, 0.12, 0.14, 0.16, 0.18}
	local REGEN = {3, 4, 5, 6, 7}
	local CAP = {150, 200, 250, 300, 350}
	local NOVA_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local NOVA_CASTER = "Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl"
	local REVIVE_SHARE = Prophet.REVIVE_SHARE
	local springs = {}

	function Prophet.refund(cost, cap)
		return math.max(0, math.min(cost, cap))
	end

	-- Every spell within the spring's time is refunded until the budget is spent.
	function Prophet.spend(spring, cost)
		local refund = Prophet.refund(cost, spring.left)
		spring.left = spring.left - refund
		return refund
	end

	function Prophet.reduction(level)
		return REDUCTION[level]
	end

	local function sanctuary(caster, _, level, x, y)
		local row = SkillScaling.row("A2P1")
		local amount = SkillScaling.amount(caster, row, level)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = Prophet.SANCTUARY_TIME, interval = 1.00,
			tag = "sanctuary", effect = SANCTUARY_EFFECT, data = {reduction = REDUCTION[level]},
			onTick = function(zone)
				local list = Zones.units(zone, Targets.alliesOf(caster))
				for i = 1, #list do
					Heal.apply(caster, list[i].unit, amount, Heal.NO_CRIT)
				end
			end,
		})
	end

	local function onBeforeDamage(event)
		if event.target == nil then
			return
		end
		local zone = Zones.covering(event.target, "sanctuary", true)
		if zone ~= nil then
			event.amount = event.amount * (1.00 - zone.data.reduction)
		end
	end

	function Prophet.springOf(unit)
		for i = 1, #springs do
			if springs[i].unit == unit then
				return springs[i]
			end
		end
		return nil
	end

	local function wellspring(caster, target, level)
		if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local spring = Prophet.springOf(target)
		if spring == nil then
			spring = {unit = target}
			springs[#springs + 1] = spring
		end
		spring.ends = Clock.now() + Prophet.WELLSPRING_TIME
		spring.regen = REGEN[level]
		spring.cap = CAP[level]
		spring.left = CAP[level]
	end

	local function tickSprings()
		local now = Clock.now()
		for i = #springs, 1, -1 do
			local spring = springs[i]
			if spring.ends <= now or not UnitAlive(spring.unit) then
				table.remove(springs, i)
			else
				local mana = GetUnitState(spring.unit, UNIT_STATE_MANA)
				SetUnitState(spring.unit, UNIT_STATE_MANA, mana + spring.regen * Prophet.REGEN_STEP)
			end
		end
	end

	local function onSpell(caster, abilityId, _, level)
		if abilityId == WELLSPRING then
			return
		end
		local spring = Prophet.springOf(caster)
		if spring == nil or spring.left <= 0 or spring.ends <= Clock.now() then
			return
		end
		local cost = level > 0 and BlzGetUnitAbilityManaCost(caster, abilityId, level - 1) or 0
		local refund = Prophet.spend(spring, cost)
		if refund <= 0 then
			return
		end
		SetUnitState(caster, UNIT_STATE_MANA, GetUnitState(caster, UNIT_STATE_MANA) + refund)
	end

	function Prophet.deadHeroesNear(caster, x, y, radius)
		local owner = GetOwningPlayer(caster)
		local out = {}
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and GetUnitTypeId(hero) ~= 0 and not UnitAlive(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - x, GetUnitY(hero) - y
				if dx * dx + dy * dy <= radius * radius then
					out[#out + 1] = hero
				end
			end
		end
		return out
	end

	local function revive(caster, level, x, y, radius)
		local heroes = Prophet.deadHeroesNear(caster, x, y, radius)
		for i = 1, #heroes do
			local hero = heroes[i]
			local hx, hy = GetUnitX(hero), GetUnitY(hero)
			if ReviveHero(hero, hx, hy, false) then
				SetWidgetLife(hero, math.max(1.00, GetUnitState(hero, UNIT_STATE_MAX_LIFE) * REVIVE_SHARE[level]))
				SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA) * REVIVE_SHARE[level])
				DestroyEffect(AddSpecialEffectTarget(REVIVE_EFFECT, hero, "origin"))
				Respawn.revived(hero)
			end
		end
	end

	local function resurrection(caster, _, level, x, y)
		if not UnitAlive(caster) then
			return
		end
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, RESURRECTION), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		revive(caster, level, x, y, radius)
	end

	local function holyNova(caster, _, level)
		local row = SkillScaling.row("A2P4")
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(NOVA_CASTER, x, y))
		local heal = SkillScaling.amount(caster, row, level, "second")
		local allies = Targets.near(x, y, radius, Targets.alliesOf(caster))
		for i = 1, #allies do
			local u = allies[i].unit
			if GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
				DestroyEffect(AddSpecialEffectTarget(NOVA_EFFECT, u, "origin"))
				Heal.apply(caster, u, heal)
			end
		end
		local damage = SkillScaling.amount(caster, row, level)
		local enemies = Targets.near(x, y, radius, Targets.enemiesOf(caster))
		for i = 1, #enemies do
			DestroyEffect(AddSpecialEffectTarget(NOVA_EFFECT, enemies[i].unit, "origin"))
			Damage.deal(caster, enemies[i].unit, damage, Damage.ELEMENTAL)
		end
	end

	Spells.register("A2P1", sanctuary)
	Spells.register("A2P2", wellspring)
	Spells.register("A2P3", resurrection, {castTime = Prophet.CHANNEL_TIME})
	Spells.register("A2P4", holyNova)
	Damage.onBefore(onBeforeDamage)
	Spells.onCast(onSpell)

	function Prophet.init()
		TimerStart(CreateTimer(), Prophet.REGEN_STEP, true, tickSprings)
	end
end

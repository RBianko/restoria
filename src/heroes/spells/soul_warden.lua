SoulWarden = {
	LEAP_TIME = 0.35,
	LEAP_HEIGHT = 160.00,
	BOUND_TIME = 6.00,
	MAUL_RANGE = 300.00,
	MAUL_SPLASH = 0.60,
	FORM_TIME = 15.00,
	FORM_SCALE = 1.30,
	FORM_BLOCK = 40,
}

do
	local BOUND = "spirit_bound"
	local BOUND_REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local FORM_REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local LEAP_EFFECT = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local BOUND_EFFECT = "Abilities\\Spells\\NightElf\\SpiritOfVengeance\\SpiritOfVengeanceBirthMissile.mdl"
	local MAUL_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local forms = {}

	-- Spirit Bound: a bound source hits anyone but a Warden that bound it for less.
	function SoulWarden.boundFactor(reduction, targetBoundIt)
		if reduction == nil or targetBoundIt then
			return 1.00
		end
		return 1.00 - reduction
	end

	function SoulWarden.formReduction(level)
		return FORM_REDUCTION[level]
	end

	function SoulWarden.boundReduction(level)
		return BOUND_REDUCTION[level]
	end

	function SoulWarden.inForm(unit)
		local form = forms[unit]
		return form ~= nil and form.ends > Clock.now()
	end

	function SoulWarden.blockChance(unit)
		if SoulWarden.inForm(unit) then
			return SoulWarden.FORM_BLOCK
		end
		return HeroPassives.BLOCK_CHANCE
	end

	local function bind(warden, target, level)
		local mark = SkillMarks.add(target, BOUND, {owner = warden, max = 1, duration = SoulWarden.BOUND_TIME})
		mark.data.reduction = BOUND_REDUCTION[level]
		DestroyEffect(AddSpecialEffectTarget(BOUND_EFFECT, target, "overhead"))
	end

	local function areaOf(caster, id, level, fallback)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		return radius > 0 and radius or fallback
	end

	local function spiritLeap(caster, _, level, x, y)
		local row = SkillScaling.row("A2U1")
		local radius = areaOf(caster, row.id, level, 200.00)
		Dash.move(caster, x, y, {duration = SoulWarden.LEAP_TIME, height = SoulWarden.LEAP_HEIGHT, onLand = function(unit, lx, ly)
			DestroyEffect(AddSpecialEffect(LEAP_EFFECT, lx, ly))
			local amount = SkillScaling.amount(unit, row, level)
			local list = Targets.near(lx, ly, radius, Targets.enemiesOf(unit))
			for i = 1, #list do
				local u = list[i].unit
				Damage.deal(unit, u, amount, Damage.PHYSICAL)
				if UnitAlive(u) then
					bind(unit, u, level)
				end
			end
		end})
	end

	local function maul(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2U2"), level)
		DestroyEffect(AddSpecialEffectTarget(MAUL_EFFECT, target, "origin"))
		Damage.deal(caster, target, amount, Damage.PHYSICAL)
		if not SoulWarden.inForm(caster) then
			return
		end
		local enemies = Targets.enemiesOf(caster)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), SoulWarden.MAUL_RANGE, function(u)
			return u ~= target and enemies(u) and SkillMarks.get(u, BOUND, caster) ~= nil
		end)
		for i = 1, #list do
			Damage.deal(caster, list[i].unit, amount * SoulWarden.MAUL_SPLASH, Damage.PHYSICAL)
		end
	end

	-- SetUnitScale alone leaves UNIT_RF_SCALING_VALUE at the object value, so the next read would lose the form.
	local function setScale(unit, scale)
		SetUnitScale(unit, scale, scale, scale)
		BlzSetUnitRealField(unit, UNIT_RF_SCALING_VALUE, scale)
	end

	local function endForm(unit)
		local form = forms[unit]
		if form == nil then
			return
		end
		forms[unit] = nil
		DestroyTimer(form.timer)
		if GetUnitTypeId(unit) ~= 0 then
			setScale(unit, form.scale)
		end
	end

	local function spiritForm(caster, _, level)
		local form = forms[caster]
		if form == nil then
			local scale = BlzGetUnitRealField(caster, UNIT_RF_SCALING_VALUE)
			form = {scale = scale, timer = CreateTimer()}
			forms[caster] = form
			setScale(caster, scale * SoulWarden.FORM_SCALE)
		end
		form.ends = Clock.now() + SoulWarden.FORM_TIME
		form.reduction = FORM_REDUCTION[level]
		TimerStart(form.timer, SoulWarden.FORM_TIME, false, function()
			endForm(caster)
		end)
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target == nil then
			return
		end
		if SoulWarden.inForm(target) then
			event.amount = event.amount * (1.00 - forms[target].reduction)
		end
		if source == nil then
			return
		end
		local mark = SkillMarks.get(source, BOUND)
		if mark ~= nil then
			event.amount = event.amount * SoulWarden.boundFactor(mark.data.reduction, SkillMarks.get(source, BOUND, target) ~= nil)
		end
	end

	Spells.register("A2U1", spiritLeap)
	Spells.register("A2U2", maul)
	Spells.register("A2U3", spiritForm)
	Damage.onBefore(onBeforeDamage)

	function SoulWarden.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			if forms[unit] ~= nil then
				DestroyTimer(forms[unit].timer)
				forms[unit] = nil
			end
		end)
	end
end

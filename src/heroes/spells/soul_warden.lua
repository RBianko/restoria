SoulWarden = {
	LEAP_TIME = 0.35,
	LEAP_HEIGHT = 160.00,
	BOUND_TIME = 6.00,
	REND_TIME = 6.00,
	MAUL_RANGE = 300.00,
	MAUL_SPLASH = 0.60,
	MAUL_STUN = "A2U8",
	BLEED_SHARE = 0.40,
	BLEED_RENT = 1.50,
	BLEED_TICKS = 4,
	FORM_TIME = 15.00,
	FORM_SCALE = 1.30,
	FORM_BLOCK = 0.15,
	FORM_WOLF_SPEED = 0.25,
	FORM_WOLF_MOVE = 0.15,
	BLOCK_FLAT = 20.00,
	BLOCK_STR = 0.25,
	PRIMAL_SHARE = 0.25,
	BEAST_TAUNT = 300.00,
	BEAST_TAUNT_STEP = 3.00,
	BEAST_LEASH = 700.00,
	BEAST_DURATION = {20.00, 25.00, 30.00},
	BEAR = "n6U1",
	WOLF = "n6U2",
}

do
	local PRIMAL = FourCC("A2U4")
	local BOUND = "spirit_bound"
	local REND = "spirit_rend"
	local BEAR_AURA = FourCC("A2U6")
	local WOLF_AURA = FourCC("A2U7")
	local BOUND_REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local REND_BONUS = {0.15, 0.17, 0.19, 0.21, 0.23}
	local FORM_REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local FORM_LIFESTEAL = {0.15, 0.17, 0.19, 0.21, 0.23}
	local BLOCK_CHANCE = {0.25, 0.27, 0.29, 0.31, 0.33}
	local WOLF_SPEED = {0.10, 0.12, 0.14, 0.16, 0.18}
	local DODGE_CHANCE = {0.08, 0.09, 0.10, 0.11, 0.12}
	local LEAP_EFFECT = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local BOUND_EFFECT = "Abilities\\Spells\\NightElf\\SpiritOfVengeance\\SpiritOfVengeanceBirthMissile.mdl"
	local REND_EFFECT = "Objects\\Spawnmodels\\Critters\\Albatross\\CritterBloodAlbatross.mdl"
	local MAUL_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local BEAST_EFFECT = "Abilities\\Spells\\Orc\\FeralSpirit\\feralspirittarget.mdl"
	local ORDER_ATTACK = 851983
	local forms = {}
	local modes = {}
	local beasts = {}

	function SoulWarden.roll(chance)
		return GetRandomInt(1, 100) <= chance
	end

	-- Primal Balance: base damage that makes every STR, AGI and INT point worth PRIMAL_SHARE attack, minus what the engine gives for the primary.
	function SoulWarden.primalDelta(str, agi, int, engineBonus)
		return math.floor(SoulWarden.PRIMAL_SHARE * (str + agi + int)) - engineBonus
	end

	function SoulWarden.modeOf(str, agi)
		return str >= agi and "bear" or "wolf"
	end

	function SoulWarden.mode(unit)
		return SoulWarden.modeOf(GetHeroStr(unit, true), GetHeroAgi(unit, true))
	end

	function SoulWarden.speedDelta(cooldown, bonus)
		return cooldown / (1.00 + bonus) - cooldown
	end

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

	function SoulWarden.rendBonus(level)
		return REND_BONUS[level]
	end

	function SoulWarden.formLifesteal(level)
		return FORM_LIFESTEAL[level]
	end

	function SoulWarden.wolfSpeed(level)
		return WOLF_SPEED[level]
	end

	function SoulWarden.dodgeChance(level)
		return DODGE_CHANCE[level]
	end

	function SoulWarden.block(str)
		return SoulWarden.BLOCK_FLAT + SoulWarden.BLOCK_STR * str
	end

	-- Primal Balance: dodge in Wolf mode, block in Bear mode (more while a Spirit Form cast in Bear mode lasts).
	function SoulWarden.primalStats(level, mode, bearForm, str)
		if level <= 0 then
			return 0.00, 0.00, 0.00
		end
		if mode == "wolf" then
			return DODGE_CHANCE[level], 0.00, 0.00
		end
		return 0.00, BLOCK_CHANCE[level] + (bearForm and SoulWarden.FORM_BLOCK or 0.00), SoulWarden.block(str)
	end

	function SoulWarden.formOf(unit)
		local form = forms[unit]
		if form ~= nil and form.ends > Clock.now() then
			return form
		end
		return nil
	end

	function SoulWarden.inForm(unit)
		return SoulWarden.formOf(unit) ~= nil
	end

	function SoulWarden.blockChance(unit)
		local level = GetUnitAbilityLevel(unit, PRIMAL)
		if level == 0 then
			return 0
		end
		local form = SoulWarden.formOf(unit)
		return math.floor(100 * (BLOCK_CHANCE[level] + ((form ~= nil and form.mode == "bear") and SoulWarden.FORM_BLOCK or 0)) + 0.5)
	end

	function SoulWarden.beastsOf(unit)
		local list = beasts[unit]
		return list ~= nil and list.units or {}
	end

	local function floating(unit, text, r, g, b)
		local tag = CreateTextTag()
		SetTextTagText(tag, text, 0.023)
		SetTextTagPosUnit(tag, unit, 40.00)
		SetTextTagColor(tag, r, g, b, 255)
		SetTextTagVelocity(tag, 0.00, 0.03)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.00)
		SetTextTagFadepoint(tag, 1.00)
	end

	local function showMode(hero, mode)
		local shown = modes[hero]
		if shown == mode then
			return
		end
		if shown ~= nil then
			UnitRemoveAbility(hero, shown == "bear" and BEAR_AURA or WOLF_AURA)
		end
		modes[hero] = mode
		if mode == nil then
			return
		end
		UnitAddAbility(hero, mode == "bear" and BEAR_AURA or WOLF_AURA)
		if mode == "bear" then
			floating(hero, "Bear mode", 200, 150, 80)
		else
			floating(hero, "Wolf mode", 140, 200, 255)
		end
	end

	function SoulWarden.refresh(hero)
		local level = GetUnitAbilityLevel(hero, PRIMAL)
		if level == 0 then
			if modes[hero] ~= nil or UnitDeltas.get(hero, "A2U4", "baseDamage") ~= 0 then
				UnitDeltas.set(hero, "A2U4", "baseDamage", 0)
				UnitDeltas.set(hero, "A2U4", "attackCooldown", 0)
				UnitDeltas.set(hero, "A2U4", "moveSpeed", 0)
				showMode(hero, nil)
			end
			return
		end
		local str, agi, int = GetHeroStr(hero, true), GetHeroAgi(hero, true), GetHeroInt(hero, true)
		local mode = SoulWarden.modeOf(str, agi)
		UnitDeltas.set(hero, "A2U4", "baseDamage", SoulWarden.primalDelta(str, agi, int, math.floor(Stats.primaryAttributeDamage(hero))))
		local speed, move = 0.00, 0.00
		if mode == "wolf" then
			speed = WOLF_SPEED[level]
		end
		local form = SoulWarden.formOf(hero)
		if form ~= nil and form.mode == "wolf" then
			speed = speed + SoulWarden.FORM_WOLF_SPEED
			move = SoulWarden.FORM_WOLF_MOVE
		end
		UnitDeltas.set(hero, "A2U4", "attackCooldown", SoulWarden.speedDelta(UnitDeltas.base(hero, "attackCooldown"), speed))
		UnitDeltas.set(hero, "A2U4", "moveSpeed", UnitDeltas.base(hero, "moveSpeed") * move)
		showMode(hero, mode)
	end

	local function bind(warden, target, level)
		local mark = SkillMarks.add(target, BOUND, {owner = warden, max = 1, duration = SoulWarden.BOUND_TIME})
		mark.data.reduction = BOUND_REDUCTION[level]
		DestroyEffect(AddSpecialEffectTarget(BOUND_EFFECT, target, "overhead"))
	end

	local function rend(warden, target, level)
		local mark = SkillMarks.add(target, REND, {owner = warden, max = 1, duration = SoulWarden.REND_TIME})
		mark.data.bonus = REND_BONUS[level]
		DestroyEffect(AddSpecialEffectTarget(REND_EFFECT, target, "chest"))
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
			local mode = SoulWarden.mode(unit)
			local list = Targets.near(lx, ly, radius, Targets.enemiesOf(unit))
			for i = 1, #list do
				local u = list[i].unit
				Damage.deal(unit, u, amount, Damage.PHYSICAL)
				if UnitAlive(u) then
					if mode == "bear" then
						bind(unit, u, level)
					else
						rend(unit, u, level)
					end
				end
			end
		end})
	end

	local function bleed(caster, target, total)
		local tick = total / SoulWarden.BLEED_TICKS
		local done = 0
		local t = CreateTimer()
		TimerStart(t, 1.00, true, function()
			done = done + 1
			if UnitAlive(target) and GetUnitTypeId(caster) ~= 0 then
				Damage.deal(caster, target, tick, Damage.PHYSICAL, Damage.NO_CRIT)
			end
			if done >= SoulWarden.BLEED_TICKS or not UnitAlive(target) then
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	local function maul(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2U2"), level)
		local mode = SoulWarden.mode(caster)
		local rent = SkillMarks.get(target, REND, caster) ~= nil
		DestroyEffect(AddSpecialEffectTarget(MAUL_EFFECT, target, "origin"))
		Damage.deal(caster, target, amount, Damage.PHYSICAL)
		if mode == "wolf" then
			if UnitAlive(target) then
				bleed(caster, target, amount * SoulWarden.BLEED_SHARE * (rent and SoulWarden.BLEED_RENT or 1.00))
			end
			return
		end
		if UnitAlive(target) then
			DummyCast.target(caster, SoulWarden.MAUL_STUN, 1, "creepthunderbolt", target)
		end
		local form = SoulWarden.formOf(caster)
		if form == nil or form.mode ~= "bear" then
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
			if form.scaled then
				setScale(unit, form.scale)
			end
			SoulWarden.refresh(unit)
		end
	end

	local function spiritForm(caster, _, level)
		local form = forms[caster]
		if form == nil then
			form = {scale = BlzGetUnitRealField(caster, UNIT_RF_SCALING_VALUE), timer = CreateTimer()}
			forms[caster] = form
		end
		form.mode = SoulWarden.mode(caster)
		form.level = level
		form.ends = Clock.now() + SoulWarden.FORM_TIME
		if form.mode == "bear" and not form.scaled then
			form.scaled = true
			setScale(caster, form.scale * SoulWarden.FORM_SCALE)
		elseif form.mode == "wolf" and form.scaled then
			form.scaled = false
			setScale(caster, form.scale)
		end
		TimerStart(form.timer, SoulWarden.FORM_TIME, false, function()
			endForm(caster)
		end)
		SoulWarden.refresh(caster)
	end

	local function clearBeasts(warden)
		local list = beasts[warden]
		if list == nil then
			return
		end
		beasts[warden] = nil
		DestroyTimer(list.timer)
		for i = 1, #list.units do
			if UnitAlive(list.units[i]) then
				KillUnit(list.units[i])
			end
		end
	end

	local function taunt(bear)
		local list = Targets.near(GetUnitX(bear), GetUnitY(bear), SoulWarden.BEAST_TAUNT, Targets.enemiesOf(bear))
		for i = 1, #list do
			local u = list[i].unit
			if not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
				IssueTargetOrderById(u, ORDER_ATTACK, bear)
			end
		end
	end

	function SoulWarden.beastStats(mode, str, agi)
		if mode == "bear" then
			return {life = 1500 + 15 * str, damage = 30 + 0.3 * str}, 1
		end
		return {life = 600 + 6 * agi, damage = 40 + 0.4 * agi}, 2
	end

	local function spiritBeast(caster, _, level)
		clearBeasts(caster)
		local mode = SoulWarden.mode(caster)
		local stats, count = SoulWarden.beastStats(mode, GetHeroStr(caster, true), GetHeroAgi(caster, true))
		local code = mode == "bear" and SoulWarden.BEAR or SoulWarden.WOLF
		local duration = SoulWarden.BEAST_DURATION[level]
		local list = {mode = mode, units = {}, timer = CreateTimer(), steps = 0}
		beasts[caster] = list
		local facing = GetUnitFacing(caster) * bj_DEGTORAD
		for i = 1, count do
			local side = count == 1 and 0 or (i == 1 and -1 or 1)
			local x = GetUnitX(caster) + 120 * Cos(facing) - 80 * side * Sin(facing)
			local y = GetUnitY(caster) + 120 * Sin(facing) + 80 * side * Cos(facing)
			-- One average point of the unit's 1d1 dice is part of the attack.
			local u = Zones.summon(GetOwningPlayer(caster), code, x, y, duration, {life = stats.life, damage = stats.damage - 1})
			DestroyEffect(AddSpecialEffect(BEAST_EFFECT, x, y))
			list.units[#list.units + 1] = u
		end
		if mode == "bear" then
			taunt(list.units[1])
		end
		TimerStart(list.timer, 1.00, true, function()
			list.steps = list.steps + 1
			local alive = 0
			for i = 1, #list.units do
				local u = list.units[i]
				if UnitAlive(u) then
					alive = alive + 1
					local dx, dy = GetUnitX(u) - GetUnitX(caster), GetUnitY(u) - GetUnitY(caster)
					if dx * dx + dy * dy > SoulWarden.BEAST_LEASH * SoulWarden.BEAST_LEASH then
						IssuePointOrder(u, "attack", GetUnitX(caster), GetUnitY(caster))
					end
					if list.mode == "bear" and list.steps % math.floor(SoulWarden.BEAST_TAUNT_STEP + 0.5) == 0 then
						taunt(u)
					end
				end
			end
			if alive == 0 or not UnitAlive(caster) then
				clearBeasts(caster)
			end
		end)
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target == nil then
			return
		end
		local form = SoulWarden.formOf(target)
		if form ~= nil and form.mode == "bear" then
			event.amount = event.amount * (1.00 - FORM_REDUCTION[form.level])
		end
		if source == nil then
			return
		end
		local mark = SkillMarks.get(source, BOUND)
		if mark ~= nil then
			event.amount = event.amount * SoulWarden.boundFactor(mark.data.reduction, SkillMarks.get(source, BOUND, target) ~= nil)
		end
		local rent = SkillMarks.get(target, REND, source)
		if rent ~= nil then
			event.amount = event.amount * (1.00 + rent.data.bonus)
		end
	end

	local function onPrimalBalance(event)
		local target = event.target
		if not event.isAttack or target == nil or event.amount <= 0 then
			return
		end
		local level = GetUnitAbilityLevel(target, PRIMAL)
		if level > 0 and SoulWarden.mode(target) == "wolf" and SoulWarden.roll(math.floor(100 * DODGE_CHANCE[level] + 0.5)) then
			event.amount = 0.00
			floating(target, "dodge", 140, 200, 255)
		end
	end

	local function primalBalanceStats(unit, totals)
		local level = GetUnitAbilityLevel(unit, PRIMAL)
		if level == 0 then
			return
		end
		local str = GetHeroStr(unit, true)
		local form = SoulWarden.formOf(unit)
		local _, chance, amount = SoulWarden.primalStats(level, SoulWarden.modeOf(str, GetHeroAgi(unit, true)), form ~= nil and form.mode == "bear", str)
		totals.blockChance = totals.blockChance + chance
		totals.blockAmount = totals.blockAmount + amount
	end

	local function onAfterDamage(event)
		local source = event.source
		if not event.isAttack or source == nil or event.amount <= 0 then
			return
		end
		local form = SoulWarden.formOf(source)
		if form ~= nil and form.mode == "wolf" then
			Heal.apply(source, source, event.amount * FORM_LIFESTEAL[form.level], Heal.NO_CRIT)
		end
	end

	Spells.register("A2U1", spiritLeap)
	Spells.register("A2U2", maul)
	Spells.register("A2U3", spiritForm)
	Spells.register("A2U5", spiritBeast)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function SoulWarden.init()
		Damage.onBefore(onPrimalBalance)
		Stats.addSource(primalBalanceStats, {live = true})
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			if forms[unit] ~= nil then
				DestroyTimer(forms[unit].timer)
				forms[unit] = nil
			end
			modes[unit] = nil
			if beasts[unit] ~= nil then
				clearBeasts(unit)
			end
		end)
	end
end

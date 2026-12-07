Fallen = {
	WRATH_STRIKE = 0.30,
	WARD_HEAL = 2.00,
	PER_SOUL = 0.15,
	HP_COST = 0.15,
	SOUL_WINDOW = 3.00,
	SOUL_LIFE = 60.00,
	SOUL_BONUS = 0.01,
	WRATH_TAKEN = 0.12,
	RAGE_DURATION = {8.00, 9.00, 10.00},
	RAGE_HEAL = {0.30, 0.40, 0.50},
}

do
	local STANCE = FourCC("A2F2")
	local PACT = FourCC("A2F3")
	local HARVEST = FourCC("A2F4")
	local WRATH = FourCC("B2F1")
	local PACT_BUFF = FourCC("B2F2")
	local SOULS = "fallen_soul"
	local STRIKE_EFFECT = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local SOUL_EFFECT = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local RAGE_EFFECT = "Abilities\\Spells\\Undead\\UnholyFrenzy\\UnholyFrenzyTarget.mdl"
	local WRATH_ATTACK = {0.15, 0.18, 0.21, 0.24, 0.27}
	local WRATH_SPEED = {0.15, 0.17, 0.19, 0.21, 0.23}
	local WRATH_MOVE = {0.10, 0.12, 0.14, 0.16, 0.18}
	local WRATH_SELF_HIT = {0.10, 0.12, 0.14, 0.16, 0.18}
	local WARD_REDUCTION = {0.12, 0.15, 0.18, 0.21, 0.24}
	local WARD_LEECH = {0.10, 0.12, 0.14, 0.16, 0.18}
	local LIFESTEAL = {0.20, 0.25, 0.30, 0.35, 0.40}
	local MAX_SOULS = {3, 4, 5, 6, 7}
	local lastHit = {}
	local rages = {}

	-- Returns the damage and the self-heal of one Dark Strike.
	function Fallen.strike(damage, heal, wrath, souls)
		local soul = 1.00 + Fallen.PER_SOUL * souls
		if wrath then
			return damage * (1.00 + Fallen.WRATH_STRIKE) * soul, heal * soul
		end
		return damage * soul, heal * Fallen.WARD_HEAL * soul
	end

	function Fallen.pactLife(life)
		return math.max(1.00, life * (1.00 - Fallen.HP_COST))
	end

	-- The Wrath self-hit is a life cost, never a kill.
	function Fallen.selfHitLife(life, dealt, share)
		return math.max(1.00, life - dealt * share)
	end

	function Fallen.soulFrom(hit, now)
		return hit ~= nil and now - hit.at <= Fallen.SOUL_WINDOW
	end

	function Fallen.speeds(level, wrath, souls)
		local attack, move = Fallen.SOUL_BONUS * souls, Fallen.SOUL_BONUS * souls
		if level > 0 and wrath then
			attack, move = attack + WRATH_SPEED[level], move + WRATH_MOVE[level]
		end
		return attack, move
	end

	function Fallen.rageFloor(amount, life)
		return math.min(amount, math.max(life - 1.00, 0.00))
	end

	function Fallen.wrathBonus(level)
		return WRATH_ATTACK[level]
	end

	function Fallen.wrathSpeed(level)
		return WRATH_SPEED[level]
	end

	function Fallen.wrathMove(level)
		return WRATH_MOVE[level]
	end

	function Fallen.selfHit(level)
		return WRATH_SELF_HIT[level]
	end

	function Fallen.wardReduction(level)
		return WARD_REDUCTION[level]
	end

	function Fallen.wardLeech(level)
		return WARD_LEECH[level]
	end

	function Fallen.lifesteal(level)
		return LIFESTEAL[level]
	end

	function Fallen.maxSouls(level)
		return MAX_SOULS[level]
	end

	function Fallen.inWrath(unit)
		return GetUnitAbilityLevel(unit, WRATH) > 0
	end

	function Fallen.souls(unit)
		return SkillMarks.stacks(unit, SOULS)
	end

	function Fallen.raging(unit)
		local rage = rages[unit]
		return rage ~= nil and rage.ends > Clock.now()
	end

	function Fallen.rageTaken(unit)
		local rage = rages[unit]
		return rage ~= nil and rage.taken or 0
	end

	function Fallen.refresh(hero)
		local level = GetUnitAbilityLevel(hero, STANCE)
		local attack, move = Fallen.speeds(level, level > 0 and Fallen.inWrath(hero), Fallen.souls(hero))
		if attack == 0 and UnitDeltas.get(hero, "A2F2", "attackCooldown") == 0 and UnitDeltas.get(hero, "A2F2", "moveSpeed") == 0 then
			return
		end
		local cooldown = UnitDeltas.base(hero, "attackCooldown")
		UnitDeltas.set(hero, "A2F2", "attackCooldown", cooldown / (1.00 + attack) - cooldown)
		UnitDeltas.set(hero, "A2F2", "moveSpeed", UnitDeltas.base(hero, "moveSpeed") * move)
	end

	-- Ward is the stance whenever Wrath (the toggle buff) is off.
	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target ~= nil then
			local level = GetUnitAbilityLevel(target, STANCE)
			if level > 0 then
				if Fallen.inWrath(target) then
					event.amount = event.amount * (1.00 + Fallen.WRATH_TAKEN)
				else
					event.amount = event.amount * (1.00 - WARD_REDUCTION[level])
				end
			end
		end
		if event.isAttack and source ~= nil then
			local level = GetUnitAbilityLevel(source, STANCE)
			if level > 0 and Fallen.inWrath(source) then
				event.amount = event.amount * (1.00 + WRATH_ATTACK[level])
			end
			local souls = Fallen.souls(source)
			if souls > 0 then
				event.amount = event.amount * (1.00 + Fallen.SOUL_BONUS * souls)
			end
		end
	end

	-- What he would have taken counts for the heal-back, the floor only keeps him alive.
	local function onFinalDamage(event)
		local target = event.target
		if target == nil or not Fallen.raging(target) or event.amount <= 0 then
			return
		end
		rages[target].taken = rages[target].taken + event.amount
		event.amount = Fallen.rageFloor(event.amount, GetWidgetLife(target))
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if source == nil or target == nil or event.amount <= 0 then
			return
		end
		local ward = GetUnitAbilityLevel(target, STANCE)
		if ward > 0 and not Fallen.inWrath(target) and UnitAlive(target) then
			Heal.apply(target, target, event.amount * WARD_LEECH[ward], Heal.NO_CRIT)
		end
		if event.isAttack then
			local wrath = GetUnitAbilityLevel(source, STANCE)
			if wrath > 0 and Fallen.inWrath(source) and UnitAlive(source) then
				SetWidgetLife(source, Fallen.selfHitLife(GetWidgetLife(source), event.amount, WRATH_SELF_HIT[wrath]))
			end
			if GetUnitAbilityLevel(source, PACT_BUFF) > 0 then
				local level = GetUnitAbilityLevel(source, PACT)
				if level > 0 then
					Heal.apply(source, source, event.amount * LIFESTEAL[level], Heal.NO_CRIT)
				end
			end
		end
		if GetUnitAbilityLevel(source, HARVEST) > 0 and IsUnitEnemy(target, GetOwningPlayer(source)) then
			lastHit[target] = {fallen = source, at = Clock.now()}
		end
	end

	local function showSoul(fallen, souls)
		local tag = CreateTextTag()
		SetTextTagText(tag, "+1 soul (" .. souls .. ")", 0.023)
		SetTextTagPosUnit(tag, fallen, 40.00)
		SetTextTagColor(tag, 170, 140, 255, 255)
		SetTextTagVelocity(tag, 0.00, 0.03)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.00)
		SetTextTagFadepoint(tag, 1.00)
	end

	local function dropRage(unit)
		if rages[unit] ~= nil then
			DestroyTimer(rages[unit].timer)
			DestroyEffect(rages[unit].effect)
			rages[unit] = nil
		end
	end

	local function onDeath(dying)
		dropRage(dying)
		local hit = lastHit[dying]
		lastHit[dying] = nil
		if not Fallen.soulFrom(hit, Clock.now()) then
			return
		end
		local fallen = hit.fallen
		local level = GetUnitAbilityLevel(fallen, HARVEST)
		if level == 0 or not UnitAlive(fallen) then
			return
		end
		local mark = SkillMarks.add(fallen, SOULS, {stacks = 1, max = MAX_SOULS[level], duration = Fallen.SOUL_LIFE, onExpire = function()
			Fallen.refresh(fallen)
		end})
		DestroyEffect(AddSpecialEffectTarget(SOUL_EFFECT, fallen, "chest"))
		showSoul(fallen, mark.stacks)
		Fallen.refresh(fallen)
	end

	local function darkStrike(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2F1")
		local souls = SkillMarks.consume(caster, SOULS)
		Fallen.refresh(caster)
		local damage, heal = Fallen.strike(SkillScaling.amount(caster, row, level), SkillScaling.amount(caster, row, level, "second"),
			Fallen.inWrath(caster), souls)
		DestroyEffect(AddSpecialEffectTarget(STRIKE_EFFECT, target, "chest"))
		Damage.deal(caster, target, damage, Damage.PHYSICAL)
		Heal.apply(caster, caster, heal)
	end

	-- The life price is not damage: nothing reacts to it and it never kills.
	local function bloodPact(caster)
		SetWidgetLife(caster, Fallen.pactLife(GetWidgetLife(caster)))
	end

	local function endRage(unit)
		local rage = rages[unit]
		if rage == nil then
			return
		end
		rages[unit] = nil
		DestroyTimer(rage.timer)
		DestroyEffect(rage.effect)
		if UnitAlive(unit) and rage.taken > 0 then
			Heal.apply(unit, unit, rage.taken * Fallen.RAGE_HEAL[rage.level], Heal.NO_CRIT)
		end
	end

	local function deathlessRage(caster, _, level)
		endRage(caster)
		local rage = {level = level, taken = 0.00, ends = Clock.now() + Fallen.RAGE_DURATION[level], timer = CreateTimer(),
			effect = AddSpecialEffectTarget(RAGE_EFFECT, caster, "overhead")}
		rages[caster] = rage
		TimerStart(rage.timer, Fallen.RAGE_DURATION[level], false, function()
			endRage(caster)
		end)
	end

	local function onOrder(unit)
		local order = GetIssuedOrderId()
		if (order ~= OrderId("immolation") and order ~= OrderId("unimmolation")) or GetUnitAbilityLevel(unit, STANCE) == 0 then
			return
		end
		local t = CreateTimer()
		TimerStart(t, 0.10, false, function()
			DestroyTimer(t)
			Fallen.refresh(unit)
		end)
	end

	Spells.register("A2F1", darkStrike)
	Spells.register("A2F3", bloodPact)
	Spells.register("A2F5", deathlessRage)
	Damage.onBefore(onBeforeDamage)
	Damage.onFinal(onFinalDamage)
	Damage.onAfter(onAfterDamage)
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
	Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_ORDER, onOrder)

	function Fallen.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			lastHit[unit] = nil
			dropRage(unit)
		end)
	end
end

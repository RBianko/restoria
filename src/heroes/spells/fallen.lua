Fallen = {
	WRATH_STRIKE = 0.30,
	WARD_HEAL = 2.00,
	PER_SOUL = 0.15,
	HP_COST = 0.15,
	SOUL_WINDOW = 3.00,
	SOUL_LIFE = 20.00,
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
	local WRATH_ATTACK = {0.15, 0.18, 0.21, 0.24, 0.27}
	local WARD_REDUCTION = {0.12, 0.15, 0.18, 0.21, 0.24}
	local LIFESTEAL = {0.20, 0.25, 0.30, 0.35, 0.40}
	local MAX_SOULS = {3, 4, 5, 6, 7}
	local lastHit = {}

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

	function Fallen.soulFrom(hit, now)
		return hit ~= nil and now - hit.at <= Fallen.SOUL_WINDOW
	end

	function Fallen.wrathBonus(level)
		return WRATH_ATTACK[level]
	end

	function Fallen.wardReduction(level)
		return WARD_REDUCTION[level]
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

	-- Ward is the stance whenever Wrath (the toggle buff) is off.
	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target ~= nil then
			local level = GetUnitAbilityLevel(target, STANCE)
			if level > 0 and not Fallen.inWrath(target) then
				event.amount = event.amount * (1.00 - WARD_REDUCTION[level])
			end
		end
		if event.isAttack and source ~= nil then
			local level = GetUnitAbilityLevel(source, STANCE)
			if level > 0 and Fallen.inWrath(source) then
				event.amount = event.amount * (1.00 + WRATH_ATTACK[level])
			end
		end
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if source == nil or target == nil or event.amount <= 0 then
			return
		end
		if event.isAttack and GetUnitAbilityLevel(source, PACT_BUFF) > 0 then
			local level = GetUnitAbilityLevel(source, PACT)
			if level > 0 then
				Heal.apply(source, source, event.amount * LIFESTEAL[level])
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

	local function onDeath(dying)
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
		local mark = SkillMarks.add(fallen, SOULS, {stacks = 1, max = MAX_SOULS[level], duration = Fallen.SOUL_LIFE})
		DestroyEffect(AddSpecialEffectTarget(SOUL_EFFECT, fallen, "chest"))
		showSoul(fallen, mark.stacks)
	end

	local function darkStrike(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2F1")
		local souls = SkillMarks.consume(caster, SOULS)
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

	Spells.register("A2F1", darkStrike)
	Spells.register("A2F3", bloodPact)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)

	function Fallen.init()
		OnUnitDeindex(function()
			lastHit[GetIndexedUnit()] = nil
		end)
	end
end

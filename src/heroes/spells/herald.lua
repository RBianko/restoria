Herald = {
	AMBUSH_WINDOW = 3.00,
	EXPOSE_TIME = 6.00,
	EXPOSE_BONUS = 0.10,
	CRESCENDO_TIME = 4.00,
	CRIT_BASE = 1.60,
	CRIT_AGI = 0.003,
	RALLY_RANGE = 400.00,
}

do
	local AMBUSH = FourCC("A2H1")
	local WAR_SONG = FourCC("A2H2")
	local PRECISION = FourCC("A2H3")
	local CRESCENDO = FourCC("A2H5")
	local RALLYING_VERSE = FourCC("A2H4")
	local FINALE_AURA = FourCC("A2H7")
	local FINALE_TIME = {10.00, 12.00, 14.00}
	local WIND_WALK_BUFF = FourCC("BOwk")
	local EXPOSED = "exposed"
	local RALLIED = "rallied"
	local CRIT_CHANCE = {0.15, 0.18, 0.21, 0.24, 0.27}
	local RALLY_BONUS = {0.15, 0.20, 0.25, 0.30, 0.35}
	local RALLY_TIME = {4, 5, 6, 7, 8}
	local AMBUSH_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local RALLY_EFFECT = "Abilities\\Spells\\Other\\GeneralAuraTarget\\GeneralAuraTarget.mdl"
	local pending = {}
	local crescendos = {}
	local finales = {}

	function Herald.critMultiplier(agi)
		return Herald.CRIT_BASE + Herald.CRIT_AGI * agi
	end

	function Herald.critChance(level)
		return CRIT_CHANCE[level]
	end

	function Herald.rally(level)
		return RALLY_BONUS[level], RALLY_TIME[level]
	end

	-- Multiplier of one attack: the Herald crits a target he Exposed (or by chance), allies hit it 10 % harder.
	function Herald.attackFactor(exposedBySource, exposedByAlly, crit, critMultiplier)
		if exposedBySource or crit then
			return critMultiplier
		end
		if exposedByAlly then
			return 1.00 + Herald.EXPOSE_BONUS
		end
		return 1.00
	end

	local function showCrit(target, amount)
		local tag = CreateTextTag()
		SetTextTagText(tag, I2S(R2I(amount + 0.50)) .. "!", 0.026)
		SetTextTagPosUnit(tag, target, 40.00)
		SetTextTagColor(tag, 255, 40, 40, 255)
		SetTextTagVelocity(tag, 0.00, 0.04)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.00)
		SetTextTagFadepoint(tag, 1.20)
	end

	function Herald.crescendoOn(unit)
		return crescendos[unit] ~= nil
	end

	local function endCrescendo(unit)
		local c = crescendos[unit]
		if c == nil then
			return
		end
		crescendos[unit] = nil
		DestroyTimer(c.timer)
		if c.added and GetUnitTypeId(unit) ~= 0 then
			UnitRemoveAbility(unit, CRESCENDO)
		end
	end

	-- A second, hidden copy of the aura with its own buff doubles War Song; only a copy added here is removed.
	local function crescendo(herald, duration)
		local level = GetUnitAbilityLevel(herald, WAR_SONG)
		if level == 0 then
			return
		end
		local now = Clock.now()
		local c = crescendos[herald]
		if c == nil then
			c = {timer = CreateTimer(), added = UnitAddAbility(herald, CRESCENDO), ends = now}
			crescendos[herald] = c
		end
		if c.added then
			SetUnitAbilityLevel(herald, CRESCENDO, level)
		end
		c.ends = math.max(c.ends, now + duration)
		TimerStart(c.timer, c.ends - now, false, function()
			endCrescendo(herald)
		end)
	end

	-- Wind Walk breaks when the attack lands, so the buff is read when the attack starts.
	local function onAttacked(target)
		local attacker = GetAttacker()
		local level = GetUnitAbilityLevel(attacker, AMBUSH)
		if level > 0 and GetUnitAbilityLevel(attacker, WIND_WALK_BUFF) > 0 then
			pending[attacker] = {target = target, level = level, at = Clock.now()}
		end
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if source == nil or target == nil then
			return
		end
		local rallied = SkillMarks.get(source, RALLIED)
		if rallied ~= nil then
			event.amount = event.amount * (1.00 + rallied.data.bonus)
		end
		if not event.isAttack then
			return
		end
		local bySource = SkillMarks.get(target, EXPOSED, source) ~= nil
		local exposed = SkillMarks.get(target, EXPOSED)
		local byAlly = exposed ~= nil and not bySource and IsUnitAlly(source, GetOwningPlayer(exposed.owner))
		local level = GetUnitAbilityLevel(source, PRECISION)
		local finale = finales[source] ~= nil
		local crit = finale or (level > 0 and GetRandomReal(0.00, 1.00) < CRIT_CHANCE[level])
		local isHerald = bySource or level > 0 or finale
		local factor = Herald.attackFactor(bySource, byAlly, crit, isHerald and Herald.critMultiplier(GetHeroAgi(source, true)) or 1.00)
		if factor ~= 1.00 then
			event.amount = event.amount * factor
			if bySource or crit then
				showCrit(target, event.amount)
			end
		end
	end

	local function onAfterDamage(event)
		local hit = pending[event.source]
		if hit == nil or not event.isAttack or hit.target ~= event.target then
			return
		end
		pending[event.source] = nil
		if Clock.now() - hit.at > Herald.AMBUSH_WINDOW or not UnitAlive(event.target) then
			return
		end
		local herald, target = event.source, event.target
		DestroyEffect(AddSpecialEffectTarget(AMBUSH_EFFECT, target, "origin"))
		Damage.deal(herald, target, SkillScaling.amount(herald, SkillScaling.row("A2H1"), hit.level), Damage.PHYSICAL)
		if UnitAlive(target) then
			SkillMarks.add(target, EXPOSED, {owner = herald, max = 1, duration = Herald.EXPOSE_TIME})
		end
		crescendo(herald, Herald.CRESCENDO_TIME)
	end

	local function rallyingVerse(caster, _, level)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), Herald.RALLY_RANGE, Targets.alliesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			UnitRemoveBuffs(u, false, true)
			local mark = SkillMarks.add(u, RALLIED, {owner = caster, max = 1, duration = RALLY_TIME[level]})
			mark.data.bonus = RALLY_BONUS[level]
			DestroyEffect(AddSpecialEffectTarget(RALLY_EFFECT, u, "origin"))
		end
	end

	function Herald.finaleLeft(unit)
		local f = finales[unit]
		return f ~= nil and math.max(0.00, f.ends - Clock.now()) or 0.00
	end

	local function endFinale(unit)
		local f = finales[unit]
		if f == nil then
			return
		end
		finales[unit] = nil
		DestroyTimer(f.timer)
		if f.added and GetUnitTypeId(unit) ~= 0 then
			UnitRemoveAbility(unit, FINALE_AURA)
		end
	end

	-- War Song x 3 = its own aura, the Crescendo copy kept up for the whole finale, and a third copy.
	local function finalCrescendo(herald, _, level)
		local duration = FINALE_TIME[level]
		endFinale(herald)
		local song = GetUnitAbilityLevel(herald, WAR_SONG)
		local f = {timer = CreateTimer(), ends = Clock.now() + duration, added = song > 0 and UnitAddAbility(herald, FINALE_AURA)}
		if f.added then
			SetUnitAbilityLevel(herald, FINALE_AURA, song)
		end
		finales[herald] = f
		TimerStart(f.timer, duration, false, function()
			endFinale(herald)
		end)
		crescendo(herald, duration)
		local verse = GetUnitAbilityLevel(herald, RALLYING_VERSE)
		if verse > 0 then
			rallyingVerse(herald, nil, verse)
		end
	end

	Spells.register("A2H4", rallyingVerse)
	Spells.register("A2H6", finalCrescendo)
	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Herald.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			pending[unit] = nil
			endCrescendo(unit)
			endFinale(unit)
		end)
	end
end

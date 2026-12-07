do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local bonus = {}
	Stats.addSource(function(unit, totals)
		local b = bonus[unit]
		if b ~= nil then
			for stat, value in pairs(b) do
				totals[stat] = totals[stat] + value
			end
		end
	end, {live = true})

	local events = {}
	Damage.onAfter(function(e)
		events[#events + 1] = {source = e.source, target = e.target, amount = e.amount, kind = e.kind, isAttack = e.isAttack, crit = e.crit}
	end)
	local heals = {}
	Heal.onApplied(function(source, target, healed)
		heals[#heals + 1] = {source = source, target = target, healed = healed}
	end)

	local avoided = {}
	Damage.onAvoided(function(e)
		avoided[#avoided + 1] = {source = e.source, target = e.target, amount = e.amount, kind = e.avoided}
	end)

	local castLog = {}
	Cast.on(function(event, state, reason)
		castLog[#castLog + 1] = {event = event, caster = state.caster, id = state.id, time = state.time, reason = reason, at = Clock.now()}
	end)

	local spawned = {}
	local originalRandom = CombatStats.random

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	-- Every roll returns the values in turn, the last one forever.
	local function forceRolls(...)
		local values = {...}
		local i = 0
		CombatStats.random = function()
			i = math.min(i + 1, #values)
			return values[i]
		end
	end

	local function withHero(code, level, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		spawned[#spawned + 1] = hero
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		BlzSetUnitMaxMana(hero, 1000)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		CombatStats.random = originalRandom
		for u in pairs(bonus) do
			bonus[u] = nil
		end
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
		if not ok then
			error(err, 0)
		end
	end

	local function dummy(owner, dx, dy, opts)
		opts = opts or {}
		local x, y = spot()
		local u = CreateUnit(owner, FourCC(opts.code or "hfoo"), x + dx, y + (dy or 0), 180)
		BlzSetUnitMaxHP(u, opts.maxLife or 1000000)
		SetWidgetLife(u, opts.life or opts.maxLife or 1000000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		BlzSetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE, 4)
		BlzSetUnitArmor(u, 0)
		if not opts.awake then
			PauseUnit(u, true)
		end
		spawned[#spawned + 1] = u
		return u
	end

	local function fixedAttack(u, damage)
		BlzSetUnitBaseDamage(u, damage, 0)
		BlzSetUnitDiceNumber(u, 1, 0)
		BlzSetUnitDiceSides(u, 1, 0)
	end

	local function learn(hero, code, level)
		local id = FourCC(code)
		if GetUnitAbilityLevel(hero, id) == 0 then
			UnitAddAbility(hero, id)
		end
		SetUnitAbilityLevel(hero, id, level)
		AT_Equal(GetUnitAbilityLevel(hero, id), level, code .. " level")
		return id
	end

	local function hits(since, source, target, attacks)
		local list = {}
		for i = since + 1, #events do
			local e = events[i]
			if e.source == source and (target == nil or e.target == target) and e.isAttack == (attacks == true) and e.amount > 0.001 then
				list[#list + 1] = e
			end
		end
		return list
	end

	local function attacksOn(attacker, target, count, timeout)
		local since = #events
		IssueTargetOrder(attacker, "attack", target)
		AT_WaitUntil(function() return #hits(since, attacker, target, true) >= count end, timeout or 10, 0.05)
		IssueImmediateOrder(attacker, "stop")
		return hits(since, attacker, target, true)
	end

	local function deal(source, target, amount, kind, opts)
		local since = #events
		Damage.deal(source, target, amount, kind, opts)
		local list = hits(since, source, target, false)
		AT_Equal(#list, 1, "one event for the hit")
		return list[1]
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.5)
	end

	AT_Test("cs_physical_crit", function()
		withHero("H001", 20, function(hero)
			local target = dummy(AGGRO, 150)
			bonus[hero] = {critChance = 0.20}
			forceRolls(0.99)
			local plain = deal(hero, target, 100, Damage.PHYSICAL)
			AT_Check(near(plain.amount, 100, 0.01) and not plain.crit, "a roll over 20 % is a plain hit: " .. plain.amount)
			forceRolls(0.00)
			local crit = deal(hero, target, 100, Damage.PHYSICAL)
			AT_Check(near(crit.amount, 150, 0.01) and crit.crit, "a physical crit is x1.5: " .. crit.amount)
			bonus[hero].critDamage = 0.40
			crit = deal(hero, target, 100, Damage.PHYSICAL)
			AT_Check(near(crit.amount, 190, 0.01), "with +40 % crit damage x1.9: " .. crit.amount)
			local magic = deal(hero, target, 100, Damage.ELEMENTAL)
			AT_Check(near(magic.amount, 100, 0.01) and not magic.crit, "crit chance never crits a magic hit")

			fixedAttack(hero, 60)
			forceRolls(0.99)
			local attacks = attacksOn(hero, target, 2)
			AT_Check(#attacks >= 2 and not attacks[1].crit, "plain attacks")
			local base = attacks[1].amount
			forceRolls(0.00)
			attacks = attacksOn(hero, target, 2)
			AT_Check(#attacks >= 2, "no attack landed")
			for _, e in ipairs(attacks) do
				AT_Check(e.crit and near(e.amount, base * 1.9, 0.5), "attack crit " .. e.amount .. ", plain " .. base .. " x 1.9")
			end
			AT_Log("INFO cs_physical_crit: attack " .. string.format("%.1f -> %.1f", base, attacks[1].amount))
		end)
	end)

	AT_Test("cs_spell_crit", function()
		withHero("H001", 20, function(hero)
			local target = dummy(AGGRO, 150)
			bonus[hero] = {spellCritChance = 0.10}
			forceRolls(0.00)
			local crit = deal(hero, target, 100, Damage.ELEMENTAL)
			AT_Check(near(crit.amount, 150, 0.01) and crit.crit, "a spell crit is x1.5: " .. crit.amount)
			bonus[hero].spellCritDamage = 0.30
			crit = deal(hero, target, 100, Damage.ELEMENTAL)
			AT_Check(near(crit.amount, 180, 0.01), "with +30 % spell crit damage x1.8: " .. crit.amount)
			local physical = deal(hero, target, 100, Damage.PHYSICAL)
			AT_Check(near(physical.amount, 100, 0.01) and not physical.crit, "spell crit chance never crits a physical hit")
			forceRolls(0.11)
			local plain = deal(hero, target, 100, Damage.ELEMENTAL)
			AT_Check(near(plain.amount, 100, 0.01) and not plain.crit, "a roll over 10 % is plain")
		end)
	end)

	AT_Test("cs_heal_crit", function()
		withHero("H001", 20, function(hero)
			local ally = dummy(P, 150, 0, {life = 1000})
			bonus[hero] = {spellCritChance = 0.10}
			forceRolls(0.00)
			local since = #heals
			local healed, crit = Heal.apply(hero, ally, 100)
			AT_Check(crit and near(healed, 150, 0.01), "a heal crit is x1.5: " .. healed)
			bonus[hero].spellCritDamage = 0.50
			healed, crit = Heal.apply(hero, ally, 100)
			AT_Check(crit and near(healed, 200, 0.01), "with +50 % spell crit damage x2: " .. healed)
			bonus[hero] = {critChance = 1.00}
			healed, crit = Heal.apply(hero, ally, 100)
			AT_Check(not crit and near(healed, 100, 0.01), "crit chance never crits a heal: " .. healed)
			AT_Equal(#heals - since, 3, "three heals")
		end)
	end)

	AT_Test("cs_tick_never_crits", function()
		withHero("H00J", 20, function(hero)
			local row = SkillScaling.row("A01I")
			learn(hero, "A01I", 3)
			local target = dummy(AGGRO, 300)
			bonus[hero] = {spellCritChance = 1.00, critChance = 1.00}
			forceRolls(0.00)
			local perTick = SkillScaling.amount(hero, row, 3) / row.ticks
			local since = #events
			SetUnitState(hero, UNIT_STATE_MANA, 1000)
			AT_Check(IssueTargetOrder(hero, "acidbomb", target), "Curse order rejected")
			AT_WaitUntil(function() return #hits(since, hero, target) >= row.ticks end, row.duration + 3, 0.1)
			local ticks = hits(since, hero, target)
			AT_Equal(#ticks, row.ticks, "Curse ticks")
			for _, e in ipairs(ticks) do
				AT_Check(not e.crit and near(e.amount, perTick, 0.5), "tick " .. e.amount .. " crit " .. tostring(e.crit) .. ", per tick " .. perTick)
			end
			local direct = deal(hero, target, 100, Damage.ELEMENTAL)
			AT_Check(direct.crit, "the same hero crits a direct hit")
			local tick = deal(hero, target, 100, Damage.ELEMENTAL, Damage.NO_CRIT)
			AT_Check(not tick.crit and near(tick.amount, 100, 0.01), "Damage.NO_CRIT")
			local healed, crit = Heal.apply(hero, hero, 100, Heal.NO_CRIT)
			AT_Check(not crit, "Heal.NO_CRIT")
		end)
	end)

	AT_Test("cs_area_rolls_per_target", function()
		withHero("H00I", 20, function(hero)
			local row = SkillScaling.row("A01N")
			learn(hero, "A01N", 1)
			local targets = {dummy(AGGRO, 120, 0), dummy(AGGRO, 0, 120), dummy(AGGRO, -120, 0)}
			bonus[hero] = {critChance = 0.50}
			-- The hero may also auto-attack meanwhile, so only the alternation inside the one Arrow Fan cast is checked.
			local calls = 0
			CombatStats.random = function()
				calls = calls + 1
				return calls % 2 == 1 and 0.00 or 0.99
			end
			local amount = SkillScaling.amount(hero, row, 1)
			local since = #events
			SetUnitState(hero, UNIT_STATE_MANA, 1000)
			AT_Check(IssueImmediateOrder(hero, "fanofknives"), "Arrow Fan order rejected")
			AT_WaitUntil(function() return #hits(since, hero) >= 3 end, 3, 0.05)
			local list = hits(since, hero)
			AT_Equal(#list, 3, "three targets hit")
			local crits = 0
			for _, e in ipairs(list) do
				if e.crit then
					crits = crits + 1
					AT_Check(near(e.amount, amount * 1.5, 0.5), "crit target " .. e.amount)
				else
					AT_Check(near(e.amount, amount, 0.5), "plain target " .. e.amount)
				end
			end
			for i = 2, #list do
				AT_Check(list[i].crit ~= list[i - 1].crit, "alternating rolls give alternating targets: each target rolls on its own")
			end
			AT_Check(crits == 1 or crits == 2, "crit targets " .. crits .. " of 3")
			for _, t in ipairs(targets) do
				AT_Check(#hits(since, hero, t) == 1, "each target hit once")
			end
		end)
	end)

	local function attackers(hero, count, cooldown)
		local list = {}
		for i = 1, count do
			local angle = i * (360 / count) * bj_DEGTORAD
			local u = dummy(AGGRO, 90 * math.cos(angle), 90 * math.sin(angle), {awake = true})
			BlzSetUnitAttackCooldown(u, cooldown or 0.3, 0)
			BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_DAMAGE_POINT, 0, 0.1)
			BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_BACKSWING_POINT, 0, 0.1)
			fixedAttack(u, 20)
			IssueTargetOrder(u, "attack", hero)
			list[#list + 1] = u
		end
		return list
	end

	local function avoidedSince(since, hero, kind)
		local n = 0
		for i = since + 1, #avoided do
			if avoided[i].target == hero and (kind == nil or avoided[i].kind == kind) then
				n = n + 1
			end
		end
		return n
	end

	local function landedOn(since, hero)
		local n = 0
		for i = since + 1, #events do
			local e = events[i]
			if e.target == hero and e.isAttack then
				n = n + 1
			end
		end
		return n
	end

	local function tank(hero)
		SetUnitInvulnerable(hero, false)
		BlzSetUnitMaxHP(hero, 1000000)
		SetWidgetLife(hero, 1000000)
		IssueImmediateOrder(hero, "holdposition")
	end

	AT_Test("cs_dodge_parry_auto_attacks", function()
		withHero("H001", 20, function(hero)
			tank(hero)
			bonus[hero] = {dodge = 0.30}
			forceRolls(0.00)
			local melee = attackers(hero, 1, 0.5)[1]
			local since, sinceEvents, life = #avoided, #events, GetWidgetLife(hero)
			AT_Check(AT_WaitUntil(function() return avoidedSince(since, hero, "dodge") >= 3 end, 6, 0.05), "no dodged attacks")
			AT_Equal(landedOn(sinceEvents, hero), 0, "a dodged attack reaches no onAfter handler")
			AT_Check(math.abs(GetWidgetLife(hero) - life) < 0.5, "dodged attacks dealt " .. (life - GetWidgetLife(hero)))
			for i = since + 1, #avoided do
				AT_Equal(avoided[i].amount, 0, "an avoided attack lands 0")
			end
			bonus[hero] = {parry = 0.30}
			since = #avoided
			AT_Check(AT_WaitUntil(function() return avoidedSince(since, hero, "parry") >= 3 end, 6, 0.05), "no parried attacks")
			AT_Equal(avoidedSince(since, hero, "dodge"), 0, "no dodge without the stat")
			forceRolls(0.99)
			sinceEvents = #events
			AT_Check(AT_WaitUntil(function() return landedOn(sinceEvents, hero) >= 2 end, 6, 0.05), "attacks did not land after the rolls failed")
			IssueImmediateOrder(melee, "stop")
			PauseUnit(melee, true)

			bonus[hero] = {dodge = 0.30, parry = 0.30}
			forceRolls(0.00)
			since, sinceEvents = #avoided, #events
			Damage.deal(melee, hero, 100, Damage.PHYSICAL)
			Damage.deal(melee, hero, 100, Damage.ELEMENTAL)
			AT_Equal(avoidedSince(since, hero), 0, "skills are never avoided")
			AT_Equal(#events - sinceEvents, 2, "both skill hits landed")
			AT_Check(events[#events].amount > 0 and events[#events - 1].amount > 0, "skill hits deal damage")
		end)
	end)

	AT_Test("cs_ranged_attack_dodged", function()
		withHero("H001", 20, function(hero)
			tank(hero)
			bonus[hero] = {dodge = 0.30}
			forceRolls(0.00)
			local archer = dummy(AGGRO, 500, 0, {code = "earc", awake = true})
			IssueTargetOrder(archer, "attack", hero)
			local since, sinceEvents = #avoided, #events
			AT_Check(AT_WaitUntil(function() return avoidedSince(since, hero, "dodge") >= 2 end, 8, 0.05), "no dodged ranged attacks")
			AT_Equal(landedOn(sinceEvents, hero), 0, "no ranged attack landed")
		end)
	end)

	AT_Test("cs_avoid_cap", function()
		withHero("H001", 20, function(hero)
			tank(hero)
			bonus[hero] = {dodge = 0.60, parry = 0.60}
			local d, p = CombatStats.avoidChances(0.60, 0.60)
			AT_Check(math.abs(1 - (1 - d) * (1 - p) - CombatStats.AVOID_CAP) < 0.0001, "capped chances " .. d .. " " .. p)
			attackers(hero, 6)
			AT_Wait(1.0)
			local since, sinceEvents = #avoided, #events
			AT_Wait(12)
			local dodged, parried = avoidedSince(since, hero, "dodge"), avoidedSince(since, hero, "parry")
			local hit = landedOn(sinceEvents, hero)
			local total = dodged + parried + hit
			local share = (dodged + parried) / math.max(1, total)
			AT_Log("INFO cs_avoid_cap: " .. total .. " attacks, " .. dodged .. " dodged, " .. parried .. " parried, avoided " .. string.format("%.3f", share), true)
			AT_Check(total >= 150, "attackers too slow: " .. total)
			AT_Check(share >= 0.40 and share <= 0.60, "avoided share " .. string.format("%.3f", share) .. " not near the 50 % cap")
			AT_Check(dodged > total * 0.15 and parried > total * 0.12, "both dodge and parry happen")
		end)
	end)

	local function castOf(since, hero, event)
		for i = since + 1, #castLog do
			if castLog[i].caster == hero and castLog[i].event == event then
				return castLog[i]
			end
		end
		return nil
	end

	-- Magical Strike A001: a 1.0 s Cast skill with an 8 s cooldown, no cast point on Elfie.
	local function magicalStrike(hero, target)
		local id = FourCC("A001")
		SetUnitState(hero, UNIT_STATE_MANA, 1000)
		BlzEndUnitAbilityCooldown(hero, id)
		local since = #castLog
		AT_Check(IssueTargetOrder(hero, "manaburn", target), "A001 order rejected")
		AT_Check(AT_WaitUntil(function() return castOf(since, hero, "finish") ~= nil end, 3, 0.02), "A001 cast did not finish")
		local start, finish = castOf(since, hero, "start"), castOf(since, hero, "finish")
		return start, finish, BlzGetUnitAbilityCooldownRemaining(hero, id)
	end

	AT_Test("cs_casting_speed", function()
		withHero("H00K", 20, function(hero)
			learn(hero, "A001", 1)
			local target = dummy(AGGRO, 300)
			local cooldown = BlzGetUnitAbilityCooldown(hero, FourCC("A001"), 0)
			local start, finish, left = magicalStrike(hero, target)
			local plain = finish.at - start.at
			AT_Log("INFO cs_casting_speed plain: time " .. string.format("%.2f", start.time) .. ", took " .. string.format("%.2f", plain) .. ", cooldown left " .. string.format("%.2f", left) .. " of " .. cooldown)
			AT_Check(math.abs(start.time - 1.0) < 0.001, "plain cast time " .. start.time)
			bonus[hero] = {castingSpeed = 1.00}
			AT_Wait(0.5)
			start, finish, left = magicalStrike(hero, target)
			local fast = finish.at - start.at
			AT_Log("INFO cs_casting_speed +100 %: time " .. string.format("%.2f", start.time) .. ", took " .. string.format("%.2f", fast) .. ", cooldown left " .. string.format("%.2f", left))
			AT_Check(math.abs(start.time - 0.5) < 0.001, "cast time with +100 % casting speed " .. start.time)
			AT_Check(math.abs(fast - 0.5) <= 0.1 and fast < plain - 0.3, "the cast finished sooner: " .. fast .. " vs " .. plain)
			AT_Check(math.abs(BlzGetUnitAbilityCooldown(hero, FourCC("A001"), 0) - cooldown) < 0.001, "cooldown field unchanged")
			AT_Check(math.abs(left + fast - cooldown) <= 0.25, "the cooldown runs its full " .. cooldown .. " s: " .. left .. " left after " .. fast)
		end)
	end)

	-- A012 has no engine crit left: with every roll failing, 20 attacks land the same amount (an engine crit at 20 % would
	-- show in 99 % of runs); with every roll passing, each attack is x(1.5 + 0.25 x (level - 1)).
	AT_Test("cs_rage_strike", function()
		for _, level in ipairs({1, 5}) do
			withHero("H00B", 20, function(hero)
				learn(hero, "A012", level)
				local multiplier = 1.5 + 0.25 * (level - 1)
				AT_Check(near(Stats.get(hero, "critChance"), 0.20, 0.0001), "Rage Strike crit chance " .. Stats.get(hero, "critChance"))
				AT_Check(near(Stats.get(hero, "critDamage"), multiplier - 1.5, 0.0001), "Rage Strike crit damage " .. Stats.get(hero, "critDamage"))
				local ability = BlzGetUnitAbility(hero, FourCC("A012"))
				AT_Check(near(BlzGetAbilityRealLevelField(ability, ConvertAbilityRealLevelField(FourCC("Ocr1")), level - 1), 0, 0.001), "engine crit chance 0")
				fixedAttack(hero, 60)
				BlzSetUnitAttackCooldown(hero, 0.3, 0)
				local target = dummy(AGGRO, 120)
				forceRolls(0.99)
				local plain = attacksOn(hero, target, 20, 20)
				AT_Check(#plain >= 20, "attacks landed: " .. #plain)
				local low, high = math.huge, 0
				for _, e in ipairs(plain) do
					low, high = math.min(low, e.amount), math.max(high, e.amount)
					AT_Check(not e.crit, "a scripted crit with every roll failing")
				end
				AT_Check(high - low < 0.5, "an engine crit is left: attacks from " .. low .. " to " .. high)
				forceRolls(0.00)
				local crits = attacksOn(hero, target, 3)
				for _, e in ipairs(crits) do
					AT_Check(e.crit and near(e.amount, low * multiplier, 0.5), "level " .. level .. " crit " .. e.amount .. ", expected " .. low * multiplier)
				end
				local skill = deal(hero, target, 100, Damage.PHYSICAL)
				AT_Check(skill.crit and near(skill.amount, 100 * multiplier, 0.01), "a physical skill crits x" .. multiplier .. ": " .. skill.amount)
				AT_Log("INFO cs_rage_strike level " .. level .. ": attack " .. string.format("%.1f -> %.1f", low, crits[1] and crits[1].amount or -1))
			end)
		end
	end)

	AT_Test("cs_crit_number_screenshot", function()
		withHero("H001", 20, function(hero)
			local target = dummy(AGGRO, 200)
			SetUnitX(hero, GetUnitX(target) - 200)
			bonus[hero] = {critChance = 0.20, critDamage = 0.50}
			ClearSelection()
			SetCameraPosition(GetUnitX(target), GetUnitY(target))
			ClearTextMessages()
			AT_Wait(0.5)
			forceRolls(0.99)
			Damage.deal(hero, target, 120, Damage.PHYSICAL)
			AT_Wait(0.4)
			forceRolls(0.00)
			Damage.deal(hero, target, 120, Damage.PHYSICAL)
			AT_Wait(0.3)
			AT_Log("INFO SCREENSHOT crit_number")
			AT_Wait(1.5)
		end)
	end)
end

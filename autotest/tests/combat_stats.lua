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
		events[#events + 1] = {source = e.source, target = e.target, amount = e.amount, kind = e.kind, isAttack = e.isAttack, crit = e.crit, blocked = e.blocked}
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

	local spotAt = nil
	local function spot()
		if spotAt ~= nil then
			return spotAt[1], spotAt[2]
		end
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

	local function attacksLanded(since, hero)
		local list = {}
		for i = since + 1, #events do
			local e = events[i]
			if e.target == hero and e.isAttack then
				list[#list + 1] = e
			end
		end
		return list
	end

	-- Records the text of every damage printer tag while fn runs.
	local function withTags(fn)
		local texts = {}
		local original = CreateTextTagUnitBJ
		CreateTextTagUnitBJ = function(text, u, z, ...)
			texts[#texts + 1] = {text = text, unit = u, z = z}
			return original(text, u, z, ...)
		end
		local ok, err = pcall(fn, texts)
		CreateTextTagUnitBJ = original
		if not ok then
			error(err, 0)
		end
	end

	local function tagsOn(texts, unit, text)
		local n = 0
		for _, t in ipairs(texts) do
			if t.unit == unit and t.text == text then
				n = n + 1
			end
		end
		return n
	end

	AT_Test("cs_block_auto_attacks", function()
		withHero("H001", 20, function(hero)
			tank(hero)
			local melee = attackers(hero, 1, 0.5)[1]
			forceRolls(0.99)
			local since = #events
			AT_Check(AT_WaitUntil(function() return #attacksLanded(since, hero) >= 2 end, 6, 0.05), "no plain attacks")
			local plain = attacksLanded(since, hero)[2].amount
			AT_Check(attacksLanded(since, hero)[2].blocked == nil, "a hit without the stat is marked blocked")
			bonus[hero] = {blockChance = 0.25, blockAmount = 5}
			withTags(function(texts)
				forceRolls(0.2499)
				since = #events
				AT_Check(AT_WaitUntil(function() return #attacksLanded(since, hero) >= 2 end, 6, 0.05), "no blocked attacks")
				local list = attacksLanded(since, hero)
				AT_Log("INFO cs_block: plain " .. plain .. ", blocked " .. list[2].amount)
				for _, e in ipairs(list) do
					AT_Check(math.abs(plain - 5 - e.amount) < 0.05 and math.abs(e.blocked - 5) < 0.05, "a blocked hit " .. e.amount .. ", plain " .. plain)
				end
				AT_Check(tagsOn(texts, hero, "Block") >= #list, "a blocked hit floats Block: " .. tagsOn(texts, hero, "Block") .. " of " .. #list)
				forceRolls(0.2501)
				local blocks = tagsOn(texts, hero, "Block")
				since = #events
				AT_Check(AT_WaitUntil(function() return #attacksLanded(since, hero) >= 2 end, 6, 0.05), "no attacks after the roll failed")
				for _, e in ipairs(attacksLanded(since, hero)) do
					AT_Check(math.abs(plain - e.amount) < 0.05 and e.blocked == nil, "a roll over the chance blocks nothing: " .. e.amount)
				end
				AT_Equal(tagsOn(texts, hero, "Block"), blocks, "no Block tag on an unblocked hit")
			end)

			bonus[hero] = {blockChance = 1.50, blockAmount = 1000}
			forceRolls(0.999)
			since = #events
			AT_Check(AT_WaitUntil(function() return #attacksLanded(since, hero) >= 2 end, 6, 0.05), "no attacks at a chance over 100 %")
			for _, e in ipairs(attacksLanded(since, hero)) do
				AT_Check(math.abs(e.amount - CombatStats.BLOCK_MINIMUM) < 0.01, "a block chance over 100 % blocks every hit down to the floor: " .. e.amount)
			end

			bonus[hero] = {dodge = 1.00, blockChance = 1.00, blockAmount = 5}
			withTags(function(texts)
				forceRolls(0.00)
				local sinceAvoided = #avoided
				since = #events
				AT_Check(AT_WaitUntil(function() return avoidedSince(sinceAvoided, hero, "dodge") >= 2 end, 6, 0.05), "no dodged attacks")
				AT_Equal(#attacksLanded(since, hero), 0, "a dodged attack landed")
				AT_Equal(tagsOn(texts, hero, "Block"), 0, "a dodged attack is never blocked")
				AT_Check(tagsOn(texts, hero, "Dodge") >= 2, "a dodged attack floats Dodge")
			end)
			IssueImmediateOrder(melee, "stop")
			PauseUnit(melee, true)
			bonus[hero] = {blockChance = 1.00, blockAmount = 5}
			since = #events
			Damage.deal(melee, hero, 100, Damage.PHYSICAL)
			AT_Check(#events > since and events[#events].blocked == nil, "a skill is never blocked")
		end)
	end)

	-- Primal Balance A2U4 in Wolf mode: its dodge is the dodge stat, rolled by the avoid rule under the 50 % cap.
	AT_Test("cs_wolf_dodge_stat", function()
		withHero("H00X", 45, function(hero)
			tank(hero)
			learn(hero, "A2U4", 5)
			SetHeroAgi(hero, GetHeroStr(hero, true) + 20, true)
			HeroPassives.refresh(hero)
			AT_Equal(SoulWarden.mode(hero), "wolf", "Wolf mode")
			AT_Check(math.abs(Stats.get(hero, "dodge") - 0.12) < 0.0001, "Wolf L5 dodge 12 %: " .. Stats.get(hero, "dodge"))
			AT_Equal(Stats.get(hero, "blockChance"), 0, "no block in Wolf mode")
			local melee = attackers(hero, 1, 0.5)[1]
			withTags(function(texts)
				forceRolls(0.1199)
				local sinceAvoided, sinceEvents, life = #avoided, #events, GetWidgetLife(hero)
				AT_Check(AT_WaitUntil(function() return avoidedSince(sinceAvoided, hero, "dodge") >= 2 end, 6, 0.05), "the wolf did not dodge")
				AT_Equal(landedOn(sinceEvents, hero), 0, "a dodged attack reaches no onAfter handler")
				AT_Check(math.abs(GetWidgetLife(hero) - life) < 0.5, "dodged attacks dealt " .. (life - GetWidgetLife(hero)))
				AT_Check(tagsOn(texts, hero, "Dodge") >= 2, "a dodge floats the standard Dodge tag")
			end)
			forceRolls(0.1201)
			local sinceEvents = #events
			AT_Check(AT_WaitUntil(function() return landedOn(sinceEvents, hero) >= 2 end, 6, 0.05), "a roll over 12 % was dodged")

			-- Stands in for dodge items: the stat sums items and sources the same way.
			bonus[hero] = {dodge = 0.50}
			local dodge = Stats.get(hero, "dodge")
			local capped = CombatStats.avoidChances(dodge, Stats.get(hero, "parry"))
			AT_Log("INFO cs_wolf_dodge_stat: dodge " .. dodge .. ", capped " .. capped)
			AT_Check(math.abs(dodge - 0.62) < 0.0001 and math.abs(capped - CombatStats.AVOID_CAP) < 0.0001, "wolf and item dodge add up and stay under the cap")
			forceRolls(0.4999)
			local sinceAvoided = #avoided
			AT_Check(AT_WaitUntil(function() return avoidedSince(sinceAvoided, hero, "dodge") >= 2 end, 6, 0.05), "no dodge under the cap")
			forceRolls(0.5001)
			sinceAvoided, sinceEvents = #avoided, #events
			AT_Check(AT_WaitUntil(function() return landedOn(sinceEvents, hero) >= 3 end, 6, 0.05), "a roll over the 50 % cap was dodged")
			AT_Equal(avoidedSince(sinceAvoided, hero), 0, "dodged over the cap")
			IssueImmediateOrder(melee, "stop")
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
			AT_Log("INFO cs_casting_speed +100 % (cap 50 %): time " .. string.format("%.2f", start.time) .. ", took " .. string.format("%.2f", fast) .. ", cooldown left " .. string.format("%.2f", left))
			AT_Check(math.abs(start.time - 1.0 / (1.0 + Cast.SPEED_CAP)) < 0.001, "cast time with +100 % casting speed, capped at 50 % " .. start.time)
			AT_Check(math.abs(fast - start.time) <= 0.1 and fast < plain - 0.2, "the cast finished sooner: " .. fast .. " vs " .. plain)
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

	local function tileName(id)
		return string.char((id >> 24) & 255, (id >> 16) & 255, (id >> 8) & 255, id & 255)
	end

	local function emptyAround(x, y, radius)
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, x, y, radius, nil)
		local empty = FirstOfGroup(g) == nil
		DestroyGroup(g)
		return empty
	end

	local function noTrees(x, y, radius)
		local r = Rect(x - radius, y - radius, x + radius, y + radius)
		local n = 0
		EnumDestructablesInRect(r, nil, function()
			n = n + 1
		end)
		RemoveRect(r)
		return n == 0
	end

	local function tileCounts(box)
		local counts = {}
		for x = box[1], box[3], 512 do
			for y = box[2], box[4], 512 do
				local t = tileName(GetTerrainType(x, y))
				counts[t] = (counts[t] or 0) + 1
			end
		end
		local parts = {}
		for t, n in pairs(counts) do
			parts[#parts + 1] = t .. "=" .. n
		end
		table.sort(parts)
		return table.concat(parts, " ")
	end

	-- First walkable point in the boxes whose tile and the tiles 200 around it match the pattern, with no unit or tree near.
	local function findTile(boxes, pattern)
		local tiles, walk, units = 0, 0, 0
		for _, box in ipairs(boxes) do
			for x = box[1] + 300, box[3] - 300, 192 do
				for y = box[2] + 300, box[4] - 300, 192 do
					local tileOk, walkOk = true, true
					for _, d in ipairs({{0, 0}, {200, 0}, {-200, 0}, {0, 200}, {0, -200}}) do
						local px, py = x + d[1], y + d[2]
						tileOk = tileOk and tileName(GetTerrainType(px, py)):find(pattern) ~= nil
						walkOk = walkOk and not IsTerrainPathable(px, py, PATHING_TYPE_WALKABILITY)
					end
					if tileOk then
						tiles = tiles + 1
						if walkOk then
							walk = walk + 1
							if emptyAround(x, y, 500) then
								units = units + 1
								if noTrees(x, y, 350) then
									return x, y, tileName(GetTerrainType(x, y))
								end
							end
						end
					end
				end
			end
		end
		AT_Log("INFO findTile " .. pattern .. ": tile " .. tiles .. ", walkable " .. walk .. ", no unit " .. units, true)
		return nil
	end

	local GRASS_BOXES = {{-2560, -768, 2816, 5632}, {-2304, -9984, 1792, -6144}, {-5376, -12800, -1024, -5888}, {-19968, -7680, -10240, -1024}}
	local SNOW_BOXES = {{-17664, -20320, -10336, -14500}, {-20608, -10496, -17664, -8448}, {-21792, -20320, -10336, -7520}}

	local function showCritNumbers(name, x, y, tile)
		spotAt = {x, y}
		local ok, err = pcall(withHero, "H001", 20, function(hero)
			local physical = dummy(AGGRO, 150, 120)
			local magic = dummy(AGGRO, 150, -120)
			local ally = dummy(P, -150, 0, {maxLife = 1000, life = 300})
			SetUnitX(hero, x - 50)
			SetUnitY(hero, y)
			PauseUnit(hero, true)
			SetCameraPosition(x, y)
			-- The zone title of the new spot fades out after 6.9 s.
			AT_Wait(7.0)
			bonus[hero] = {critChance = 0.20, critDamage = 0.50, spellCritChance = 0.20, spellCritDamage = 0.50}
			ClearSelection()
			SetCameraPosition(x, y)
			ClearTextMessages()
			AT_Wait(0.5)
			forceRolls(0.99)
			Damage.deal(hero, physical, 120, Damage.PHYSICAL)
			Damage.deal(hero, magic, 120, Damage.ELEMENTAL)
			Heal.apply(hero, ally, 120)
			AT_Wait(0.45)
			forceRolls(0.00)
			Damage.deal(hero, physical, 120, Damage.PHYSICAL)
			Damage.deal(hero, magic, 120, Damage.ELEMENTAL)
			Heal.apply(hero, ally, 120)
			AT_Wait(0.3)
			AT_Log("INFO " .. name .. " at " .. R2I(x) .. ", " .. R2I(y) .. " on " .. tostring(tile))
			AT_Log("INFO SCREENSHOT " .. name)
			AT_Wait(1.5)
		end)
		spotAt = nil
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("cs_crit_number_screenshot", function()
		local x, y, tile = findTile(GRASS_BOXES, "gr")
		if x == nil then
			x, y = GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
		end
		showCritNumbers("crit_number", x, y, tile)
		local sx, sy, stile = findTile(SNOW_BOXES, "^cWc")
		if sx == nil then
			for _, box in ipairs(SNOW_BOXES) do
				AT_Log("INFO tiles " .. tileCounts(box), true)
			end
		end
		AT_Check(sx ~= nil, "no snow spot found")
		showCritNumbers("crit_number_snow", sx, sy, stile)
	end)

	AT_Test("cs_dodge_parry_tag_screenshot", function()
		local x, y = findTile(GRASS_BOXES, "gr")
		if x ~= nil then
			spotAt = {x, y}
		end
		local ok, err = pcall(withHero, "H001", 20, function(hero)
			tank(hero)
			bonus[hero] = {dodge = 0.30, parry = 0.30}
			-- Rolls per attack: dodge; dodge fails then parry; both fail (a hit), so the three tags alternate.
			local cycle = {0.00, 0.99, 0.00, 0.99, 0.99}
			local i = 0
			CombatStats.random = function()
				i = i % #cycle + 1
				return cycle[i]
			end
			ClearSelection()
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			AT_Wait(7.0)
			ClearTextMessages()
			local attacker = attackers(hero, 1, 0.45)[1]
			local since, sinceEvents = #avoided, #events
			AT_Check(AT_WaitUntil(function() return avoidedSince(since, hero, "parry") >= 2 and avoidedSince(since, hero, "dodge") >= 2 and landedOn(sinceEvents, hero) >= 1 end, 8, 0.05), "no mix of dodge, parry and hits")
			AT_Log("INFO SCREENSHOT dodge_parry_tag")
			AT_Wait(1.0)
			IssueImmediateOrder(attacker, "stop")
		end)
		spotAt = nil
		if not ok then
			error(err, 0)
		end
	end)

	AT_Test("cs_block_tag_screenshot", function()
		local x, y = findTile(GRASS_BOXES, "gr")
		if x ~= nil then
			spotAt = {x, y}
		end
		local ok, err = pcall(withHero, "H00D", 35, function(hero)
			tank(hero)
			learn(hero, "A01B", 2)
			AT_Check(math.abs(Stats.get(hero, "blockChance") - 0.25) < 0.0001, "Druid Armour block chance " .. Stats.get(hero, "blockChance"))
			forceRolls(0.00)
			ClearSelection()
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			AT_Wait(7.0)
			ClearTextMessages()
			local attacker = attackers(hero, 1, 0.9)[1]
			withTags(function(texts)
				local since = #events
				AT_Check(AT_WaitUntil(function() return #attacksLanded(since, hero) >= 2 end, 8, 0.02), "no blocked attacks")
				local e = attacksLanded(since, hero)[2]
				AT_Log("INFO block_tag: hit " .. e.amount .. ", blocked " .. tostring(e.blocked))
				AT_Check(e.blocked ~= nil, "the hit was not blocked")
				local number = I2S(R2I(e.amount))
				local blockZ, numberZ = nil, nil
				for _, t in ipairs(texts) do
					if t.unit == hero and t.text == "Block" then
						blockZ = t.z
					elseif t.unit == hero and t.text == number then
						numberZ = t.z
					end
				end
				AT_Check(blockZ ~= nil and numberZ ~= nil, "no Block tag or number on the hero")
				AT_Check(blockZ >= numberZ + 40, "the Block tag starts on the number: z " .. tostring(blockZ) .. " vs " .. tostring(numberZ))
				AT_Wait(0.25)
				AT_Log("INFO SCREENSHOT block_tag")
				AT_Wait(1.0)
			end)
			IssueImmediateOrder(attacker, "stop")
		end)
		spotAt = nil
		if not ok then
			error(err, 0)
		end
	end)

	local function keys(set)
		local list = {}
		for k in pairs(set) do
			list[#list + 1] = k
		end
		table.sort(list)
		return table.concat(list, " ")
	end

	-- Probe: what the attacker's own engine effects still do on an attack the hero dodged (its damage set to 0).
	AT_Test("cs_avoided_attack_engine_effects", function()
		withHero("H001", 20, function(hero)
			tank(hero)
			bonus[hero] = {dodge = 1.00}
			forceRolls(0.00)
			local buddy = dummy(P, 0, 110)
			ClearSelection()
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			local probes = {
				{code = "ACbh", name = "bash", fields = {Hbh1 = 100}},
				{code = "ACvs", name = "envenomed_weapons"},
				{code = "Aspo", name = "slow_poison"},
				{code = "AIob", name = "orb_of_frost"},
				{code = "ACct", name = "critical_strike", fields = {Ocr1 = 100, Ocr2 = 3}, shot = "avoided_engine_crit"},
				{code = "ACce", name = "cleave"},
			}
			for _, probe in ipairs(probes) do
				UnitRemoveBuffs(hero, true, true)
				AT_Wait(0.3)
				local base = UnitCountBuffsEx(hero, true, true, true, true, true, true, false)
				local a = dummy(AGGRO, 90, 0, {awake = true})
				fixedAttack(a, 20)
				BlzSetUnitAttackCooldown(a, 0.6, 0)
				local id = FourCC(probe.code)
				AT_Check(UnitAddAbility(a, id), probe.code .. " not added")
				for field, value in pairs(probe.fields or {}) do
					BlzSetAbilityRealLevelField(BlzGetUnitAbility(a, id), ConvertAbilityRealLevelField(FourCC(field)), 0, value)
				end
				IncUnitAbilityLevel(a, id)
				DecUnitAbilityLevel(a, id)
				local sinceAv, sinceEv = #avoided, #events
				local heroLife, buddyLife = GetWidgetLife(hero), GetWidgetLife(buddy)
				IssueTargetOrder(a, "attack", hero)
				local stunned, buffs, shot, seen = false, 0, false, {}
				local deadline = AT_Now() + 6
				while AT_Now() < deadline and avoidedSince(sinceAv, hero) < 4 do
					stunned = stunned or IsUnitType(hero, UNIT_TYPE_STUNNED) or GetUnitAbilityLevel(hero, FourCC("BPSE")) > 0
					buffs = math.max(buffs, UnitCountBuffsEx(hero, true, true, true, true, true, true, false) - base)
					for _, b in ipairs({"BPSE", "Bpoi", "Bpsd", "Bspo", "Bfro"}) do
						if GetUnitAbilityLevel(hero, FourCC(b)) > 0 then
							seen[b] = true
						end
					end
					if probe.shot ~= nil and not shot and avoidedSince(sinceAv, hero) >= 2 then
						AT_Wait(0.15)
						AT_Log("INFO SCREENSHOT " .. probe.shot)
						shot = true
					end
					AT_Wait(0.05)
				end
				AT_Wait(0.3)
				buffs = math.max(buffs, UnitCountBuffsEx(hero, true, true, true, true, true, true, false) - base)
				IssueImmediateOrder(a, "stop")
				PauseUnit(a, true)
				local attackHits, otherHits, otherSum, buddyHits = 0, 0, 0, 0
				for i = sinceEv + 1, #events do
					local e = events[i]
					if e.source == a and e.target == hero then
						if e.isAttack then
							attackHits = attackHits + 1
						else
							otherHits, otherSum = otherHits + 1, otherSum + e.amount
						end
					elseif e.source == a and e.target == buddy then
						buddyHits = buddyHits + 1
					end
				end
				AT_Log("INFO cs_avoided " .. probe.name .. ": dodged " .. avoidedSince(sinceAv, hero) .. ", attack hits " .. attackHits
					.. ", other hits " .. otherHits .. " (" .. string.format("%.1f", otherSum) .. "), hero life " .. string.format("%.1f", GetWidgetLife(hero) - heroLife)
					.. ", stunned " .. tostring(stunned) .. ", extra buffs " .. buffs .. " (" .. keys(seen) .. "), neighbour hits " .. buddyHits
					.. " (life " .. string.format("%.1f", GetWidgetLife(buddy) - buddyLife) .. ")", true)
				AT_Check(avoidedSince(sinceAv, hero) >= 4, probe.name .. ": attacks not dodged")
				AT_Equal(attackHits, 0, probe.name .. ": a dodged attack landed")
				ShowUnit(a, false)
			end
			UnitRemoveBuffs(hero, true, true)
		end)
	end)
end

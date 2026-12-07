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
			AT_Equal(crits, 2, "rolls 0, 0.99, 0: two of three targets crit")
			AT_Equal(calls, 3, "one roll per target")
			local _ = targets
		end)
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

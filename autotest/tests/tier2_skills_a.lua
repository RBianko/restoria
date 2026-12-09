do
	local T = Tier2Test
	local P, AGGRO, events, heals = T.P, T.AGGRO, T.events, T.heals
	local withHero, dummy, learn, ready, hits, sum, near, healsOn = T.withHero, T.dummy, T.learn, T.ready, T.hits, T.sum, T.near, T.healsOn

	local function castTarget(hero, code, order, target)
		ready(hero, code)
		AT_Check(IssueTargetOrder(hero, order, target), code .. ": '" .. order .. "' rejected")
	end

	local function castPoint(hero, code, order, x, y)
		ready(hero, code)
		AT_Check(IssuePointOrder(hero, order, x, y), code .. ": '" .. order .. "' rejected")
	end

	local function castNow(hero, code, order)
		IssueImmediateOrder(hero, "stop")
		ready(hero, code)
		AT_Check(IssueImmediateOrder(hero, order), code .. ": '" .. order .. "' rejected")
	end

	local function eventOn(since, source, target)
		for i = since + 1, #events do
			if events[i].source == source and events[i].target == target then
				return events[i]
			end
		end
		return nil
	end

	local function healsTo(since, source, target)
		local list = {}
		for i = since + 1, #heals do
			local h = heals[i]
			if h.source == source and h.target == target then
				list[#list + 1] = h
			end
		end
		return list
	end

	local function sturdy(hero)
		BlzSetUnitMaxHP(hero, 100000)
		SetWidgetLife(hero, 100000)
		BlzSetUnitMaxMana(hero, 1000)
		SetUnitState(hero, UNIT_STATE_MANA, 1000)
	end

	local function fixedAttack(hero, damage)
		BlzSetUnitBaseDamage(hero, damage, 0)
		BlzSetUnitDiceNumber(hero, 1, 0)
		BlzSetUnitDiceSides(hero, 1, 0)
		BlzSetUnitAttackCooldown(hero, 0.6, 0)
	end

	-- Between scripted attacks the target is invulnerable, or the idle hero would keep hitting it.
	local function attackTimes(hero, target, count)
		local since = #events
		SetUnitInvulnerable(target, false)
		IssueTargetOrder(hero, "attack", target)
		AT_WaitUntil(function() return #hits(since, hero, target, true) >= count end, 10, 0.05)
		IssueImmediateOrder(hero, "stop")
		SetUnitInvulnerable(target, true)
		return hits(since, hero, target, true)
	end

	local function withAlly(code, dx, fn)
		local P2 = Player(1)
		SetPlayerAllianceStateBJ(P, P2, bj_ALLIANCE_ALLIED)
		SetPlayerAllianceStateBJ(P2, P, bj_ALLIANCE_ALLIED)
		local x, y = T.remoteSpot()
		local ally = CreateUnit(P2, FourCC(code), x + dx, y, 0)
		T.spawned[#T.spawned + 1] = ally
		BlzSetUnitMaxHP(ally, 100000)
		SetWidgetLife(ally, 50000)
		BlzSetUnitRealField(ally, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		local previous = udg_HeroPlayer[2]
		udg_HeroPlayer[2] = ally
		local ok, err = pcall(fn, ally)
		udg_HeroPlayer[2] = previous
		if not ok then
			error(err, 0)
		end
	end

	local function field(hero, code, name, level)
		local id = FourCC(code)
		if GetUnitAbilityLevel(hero, id) == 0 then
			UnitAddAbility(hero, id)
		end
		return BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, id), ConvertAbilityRealLevelField(FourCC(name)), level - 1)
	end

	Tier2TestA = {castTarget = castTarget, castPoint = castPoint, castNow = castNow, eventOn = eventOn, healsTo = healsTo,
		sturdy = sturdy, fixedAttack = fixedAttack, attackTimes = attackTimes, withAlly = withAlly, field = field}

	-- Fallen
	local function wrath(hero, on)
		IssueImmediateOrder(hero, on and "immolation" or "unimmolation")
		AT_Check(AT_WaitUntil(function() return Fallen.inWrath(hero) == on end, 2), "Wrath stance " .. tostring(on))
	end

	AT_Test("balance_skill_A2F1_dark_strike", function()
		local row = SkillScaling.row("A2F1")
		for level = 1, 2 do
			withHero("H000", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2F1", level)
				learn(hero, "A2F2", 1)
				local enemy = dummy(AGGRO, 120)
				local function strike(label)
					local damage, heal = SkillScaling.amount(hero, row, level), SkillScaling.amount(hero, row, level, "second")
					local since, healSince = #events, #heals
					castTarget(hero, "A2F1", "thunderbolt", enemy)
					AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), label .. ": Dark Strike did not hit")
					AT_Wait(0.2)
					local got, healed = hits(since, hero, enemy), healsTo(healSince, hero, hero)
					AT_Log("INFO A2F1 level " .. level .. " " .. label .. ": " .. string.format("%.1f", sum(got)) .. ", heal "
						.. string.format("%.1f", healed[1] and healed[1].amount or -1) .. ", formula " .. string.format("%.1f / %.1f", damage, heal))
					AT_Equal(#got, 1, label .. ": one hit (a stock hit would add one)")
					AT_Equal(got[1].kind, Damage.PHYSICAL, label .. ": physical")
					AT_Equal(#healed, 1, label .. ": one self-heal")
					return sum(got), healed[1] and healed[1].amount or 0, damage, heal
				end
				local got, healed, damage, heal = strike("Ward")
				AT_Check(near(got, damage) and near(healed, heal * 2), "Ward: damage x 1, heal x 2")
				wrath(hero, true)
				AT_Wait(1.0)
				got, healed, damage, heal = strike("Wrath")
				AT_Check(near(got, damage * 1.3) and near(healed, heal), "Wrath: damage x 1.3, heal x 1")
				SkillMarks.add(hero, "fallen_soul", {stacks = 2, max = 3, duration = 20})
				AT_Equal(Fallen.souls(hero), 2, "two souls set up")
				AT_Wait(1.0)
				got, healed, damage, heal = strike("Wrath, 2 souls")
				AT_Check(near(got, damage * 1.3 * 1.3) and near(healed, heal * 1.3), "two souls: +30 % to both")
				AT_Equal(Fallen.souls(hero), 0, "the strike spent the souls")
				wrath(hero, false)
			end)
		end
	end)

	AT_Test("balance_skill_A2F2_fallen_stance", function()
		for level = 1, 2 do
			withHero("H000", 45, function(hero)
				sturdy(hero)
				SetUnitInvulnerable(hero, false)
				fixedAttack(hero, 99)
				local enemy = dummy(AGGRO, 600)
				local target = dummy(AGGRO, 120)
				local function hitOnHero()
					local since = #events
					Damage.deal(enemy, hero, 100, Damage.ELEMENTAL)
					return eventOn(since, enemy, hero).amount
				end
				local plainHit = hitOnHero()
				local plainAttack = attackTimes(hero, target, 1)[1].amount
				learn(hero, "A2F2", level)
				local wardHit = hitOnHero()
				local wardAttack = attackTimes(hero, target, 1)[1].amount
				wrath(hero, true)
				AT_Check(GetUnitState(hero, UNIT_STATE_MANA) > 0, "Wrath keeps mana")
				local wrathHit = hitOnHero()
				local wrathAttack = attackTimes(hero, target, 1)[1].amount
				AT_Log("INFO A2F2 level " .. level .. ": hit " .. string.format("%.1f / %.1f / %.1f", plainHit, wardHit, wrathHit)
					.. ", attack " .. string.format("%.1f / %.1f / %.1f", plainAttack, wardAttack, wrathAttack))
				AT_Check(near(wardHit, plainHit * (1 - Fallen.wardReduction(level)), 0.05), "Ward reduces damage taken")
				AT_Check(near(wardAttack, plainAttack, 0.05), "Ward leaves attacks alone")
				AT_Check(near(wrathHit, plainHit * (1 + Fallen.WRATH_TAKEN), 0.05), "Wrath takes 12 % more damage")
				AT_Check(near(wrathAttack, plainAttack * (1 + Fallen.wrathBonus(level)), 0.05), "Wrath attacks hit harder")
				wrath(hero, false)
			end)
		end
	end)

	AT_Test("balance_skill_A2F3_blood_pact", function()
		for level = 1, 2 do
			withHero("H000", 45, function(hero)
				sturdy(hero)
				BlzSetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
				SetWidgetLife(hero, 80000)
				fixedAttack(hero, 199)
				learn(hero, "A2F3", level)
				local target = dummy(AGGRO, 120)
				SetUnitInvulnerable(target, true)
				castNow(hero, "A2F3", "berserk")
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("B2F2")) > 0 end, 2), "no Blood Pact buff")
				AT_Wait(0.1)
				AT_Check(near(GetWidgetLife(hero), 80000 * 0.85, 30), "life after the price: " .. GetWidgetLife(hero))
				local healSince = #heals
				local attacks = attackTimes(hero, target, 3)
				AT_Wait(0.1)
				local healed = healsTo(healSince, hero, hero)
				AT_Log("INFO A2F3 level " .. level .. ": " .. #attacks .. " attacks, " .. #healed .. " heals, first "
					.. string.format("%.1f of %.1f", healed[1] and healed[1].amount or -1, attacks[1] and attacks[1].amount or -1))
				AT_Check(#attacks >= 3 and #healed >= 3, "every attack heals")
				for i = 1, math.min(#attacks, #healed) do
					AT_Check(near(healed[i].amount, attacks[i].amount * Fallen.lifesteal(level), 0.1), "lifesteal " .. healed[i].amount .. " of " .. attacks[i].amount)
				end
			end)
		end
	end)

	AT_Test("tier2_fallen_soul_harvest", function()
		withHero("H000", 45, function(hero)
			sturdy(hero)
			-- An idle hero would attack the hostile dummies and refresh their last hit.
			PauseUnit(hero, true)
			learn(hero, "A2F4", 1)
			local function victim(dx, dy)
				local u = dummy(AGGRO, dx, dy, {maxLife = 50})
				return u
			end
			Damage.deal(hero, victim(200, 0), 200, Damage.PHYSICAL)
			Damage.deal(hero, victim(200, 100), 200, Damage.PHYSICAL)
			AT_Wait(0.3)
			AT_Equal(Fallen.souls(hero), 2, "two kills, two souls")
			local late = victim(200, -100)
			Damage.deal(hero, late, 10, Damage.PHYSICAL)
			AT_Wait(3.5)
			KillUnit(late)
			AT_Wait(0.2)
			AT_Equal(Fallen.souls(hero), 2, "a death 3.5 s after the last hit gives nothing")
			local helped = victim(300, 0)
			Damage.deal(hero, helped, 10, Damage.PHYSICAL)
			AT_Wait(1.0)
			KillUnit(helped)
			AT_Wait(0.2)
			AT_Equal(Fallen.souls(hero), 3, "a kill by someone else within 3 s counts")
			Damage.deal(hero, victim(300, 100), 200, Damage.PHYSICAL)
			AT_Wait(0.2)
			AT_Equal(Fallen.souls(hero), Fallen.maxSouls(1), "capped at 3")
			local life = Fallen.SOUL_LIFE
			Fallen.SOUL_LIFE = 1.0
			Damage.deal(hero, victim(300, -100), 200, Damage.PHYSICAL)
			Fallen.SOUL_LIFE = life
			AT_Wait(1.5)
			AT_Equal(Fallen.souls(hero), 0, "souls fade together after the last one's time")
			PauseUnit(hero, false)
		end)
	end)

	-- Paladin
	AT_Test("balance_skill_A2L1_holy_shock", function()
		local row = SkillScaling.row("A2L1")
		for level = 1, 2 do
			withHero("H00P", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2L1", level)
				withAlly("H001", 300, function(ally)
					local heal, damage = SkillScaling.amount(hero, row, level, "second"), SkillScaling.amount(hero, row, level)
					local since = #heals
					castTarget(hero, "A2L1", "holybolt", ally)
					AT_Check(AT_WaitUntil(function() return #healsTo(since, hero, ally) >= 1 end, 3), "Holy Shock did not heal the ally")
					local healed = healsTo(since, hero, ally)
					AT_Log("INFO A2L1 level " .. level .. ": heal " .. string.format("%.1f", healed[1].amount) .. ", formula " .. string.format("%.1f", heal))
					AT_Equal(#healed, 1, "one heal")
					AT_Check(near(healed[1].amount, heal), "Holy Shock heal " .. healed[1].amount)
					local enemy = dummy(AGGRO, 400)
					local before = #events
					castTarget(hero, "A2L1", "holybolt", enemy)
					AT_Check(AT_WaitUntil(function() return #hits(before, hero, enemy) >= 1 end, 3), "Holy Shock did not hit the enemy")
					AT_Wait(0.2)
					local got = hits(before, hero, enemy)
					AT_Log("INFO A2L1 level " .. level .. ": damage " .. string.format("%.1f", sum(got)) .. ", formula " .. string.format("%.1f", damage))
					AT_Equal(#got, 1, "one hit")
					AT_Check(near(sum(got), damage), "Holy Shock damage " .. sum(got))
					AT_Equal(got[1].kind, Damage.ELEMENTAL, "holy damage is elemental")
					since = #heals
					castTarget(hero, "A2L1", "holybolt", hero)
					AT_Check(AT_WaitUntil(function() return #healsTo(since, hero, hero) >= 1 end, 3), "Holy Shock on self")
				end)
			end)
		end
	end)

	AT_Test("balance_skill_A2L2_seal", function()
		local row = SkillScaling.row("A2L2")
		for level = 1, 2 do
			withHero("H00P", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2L2", level)
				withAlly("H001", 300, function(ally)
					local enemy = dummy(AGGRO, 400)
					local damage, heal = SkillScaling.amount(hero, row, level), SkillScaling.amount(hero, row, level, "second")
					local since, healSince = #events, #heals
					castTarget(hero, "A2L2", "innerfire", enemy)
					AT_Wait(0.5)
					castTarget(hero, "A2L2", "innerfire", ally)
					AT_Wait(6.8)
					local got, healed = hits(since, hero, enemy), healsTo(healSince, hero, ally)
					local healTotal = 0
					for _, h in ipairs(healed) do
						healTotal = healTotal + h.amount
					end
					AT_Log("INFO A2L2 level " .. level .. ": DoT " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", HoT "
						.. string.format("%.1f", healTotal) .. " in " .. #healed .. ", formula " .. string.format("%.1f / %.1f", damage, heal))
					AT_Equal(#got, 6, "six DoT ticks")
					AT_Check(near(sum(got), damage), "Seal DoT total " .. sum(got))
					AT_Equal(got[1].kind, Damage.ELEMENTAL, "holy damage is elemental")
					AT_Equal(#healed, 6, "six HoT ticks")
					AT_Check(near(healTotal, heal), "Seal HoT total " .. healTotal)
					since = #events
					castTarget(hero, "A2L2", "innerfire", enemy)
					AT_Wait(2.3)
					castTarget(hero, "A2L2", "innerfire", enemy)
					AT_Wait(6.8)
					local twice = hits(since, hero, enemy)
					AT_Log("INFO A2L2 recast after 2 s: " .. #twice .. " ticks")
					AT_Equal(#twice, 8, "a recast replaces the Seal: 2 ticks of the first, 6 of the second")
				end)
			end)
		end
	end)

	AT_Test("balance_skill_A2L3_brand_of_light", function()
		local row = SkillScaling.row("A2L3")
		local roll = Paladin.roll
		for level = 1, 2 do
			withHero("H00P", 45, function(hero)
				sturdy(hero)
				fixedAttack(hero, 50)
				learn(hero, "A2L3", level)
				withAlly("H001", 250, function(ally)
					local enemy = dummy(AGGRO, 120)
					SetUnitInvulnerable(enemy, true)
					-- The idle ally would hit the target between the Paladin's attacks and use the brand.
					PauseUnit(ally, true)
					local ok, err = pcall(function()
						Paladin.roll = function() return true end
						attackTimes(hero, enemy, 1)
						AT_Check(Paladin.branded(enemy), "the Paladin's attack brands")
						Paladin.roll = function() return false end
						attackTimes(hero, enemy, 1)
						AT_Check(Paladin.branded(enemy), "the Paladin's own attack does not use his brand")
						local since = #heals
						SetUnitInvulnerable(enemy, false)
						PauseUnit(ally, false)
						IssueTargetOrder(ally, "attack", enemy)
						AT_Check(AT_WaitUntil(function() return #healsTo(since, hero, ally) >= 1 end, 6), "the ally's attack did not use the brand")
						IssueImmediateOrder(ally, "stop")
						SetUnitInvulnerable(enemy, true)
						local healed = healsTo(since, hero, ally)
						local expected = SkillScaling.amount(hero, row, level)
						AT_Log("INFO A2L3 level " .. level .. ": brand heal " .. string.format("%.1f", healed[1].amount) .. ", formula " .. string.format("%.1f", expected))
						AT_Check(near(healed[1].amount, expected), "brand heal " .. healed[1].amount)
						AT_Check(not Paladin.branded(enemy), "the brand is used up")
					end)
					Paladin.roll = roll
					if not ok then
						error(err, 0)
					end
				end)
				HeroPassives.refresh(hero)
				local str, int = GetHeroStr(hero, false), GetHeroInt(hero, false)
				AT_Equal(GetHeroStr(hero, true) - str, HeroPassives.brandBonus(level, str), "STR bonus")
				AT_Equal(GetHeroInt(hero, true) - int, HeroPassives.brandBonus(level, int), "INT bonus")
			end)
		end
	end)

	AT_Test("tier2_paladin_object_data", function()
		withHero("H00P", 45, function(hero)
			for _, code in ipairs({"A04I", "A047", "A04H", "A04G"}) do
				AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, "H00P has no old " .. code)
			end
			AT_Check(GetHeroStr(hero, false) > GetHeroInt(hero, false), "Paladin is a STR hero")
		end)
	end)

	AT_Test("balance_skill_A2L4_divine_aegis", function()
		local row = SkillScaling.row("A2L4")
		local id = FourCC("A2L4")
		local cooldowns = {120, 105, 90}
		local function landed(source, target)
			local since = #events
			Damage.deal(source, target, 100, Damage.ELEMENTAL)
			local e = eventOn(since, source, target)
			return e and e.amount or 0
		end
		for level = 1, 3 do
			withHero("H00P", 55, function(hero)
				sturdy(hero)
				withAlly("H001", 300, function(ally)
					SetWidgetLife(ally, 20000)
					if level == 1 then
						Ultimates.set(hero, 0)
						ready(hero, "A2L4")
						AT_Check(not IssueTargetOrder(hero, "antimagicshell", ally), "Divine Aegis cast while locked")
					end
					Ultimates.set(hero, level)
					AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), cooldowns[level], 0.01), "cooldown at " .. level .. ": " .. BlzGetUnitAbilityCooldown(hero, id, level - 1))
					AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), 150, "mana at " .. level)
					local enemy = dummy(AGGRO, 600)
					local plain = landed(enemy, ally)
					local target = level == 3 and hero or ally
					if target == hero then
						SetUnitInvulnerable(hero, false)
						plain = landed(enemy, hero)
					end
					local since = #heals
					castTarget(hero, "A2L4", "antimagicshell", target)
					AT_Check(AT_WaitUntil(function() return Paladin.aegisLeft(target) > 0 end, 2), "no aegis on the target")
					local started = Clock.now()
					local life = GetWidgetLife(target)
					local shielded = landed(enemy, target)
					AT_Check(shielded <= 0.001 and GetWidgetLife(target) >= life, "a hit under the aegis landed " .. shielded)
					local duration = Paladin.AEGIS_TIME[level]
					AT_Check(AT_WaitUntil(function() return #healsTo(since, hero, target) >= 1 end, duration + 1.0, 0.05), "no heal at the end")
					local lasted = Clock.now() - started
					local healed = healsTo(since, hero, target)
					local expected = SkillScaling.amount(hero, row, level)
					AT_Log("INFO A2L4 level " .. level .. ": immune " .. string.format("%.2f", lasted) .. " s, heal " .. string.format("%.1f", healed[1].amount) .. ", formula " .. string.format("%.1f", expected))
					AT_Check(near(lasted, duration, 0.3), "aegis lasted " .. lasted .. " s, expected " .. duration)
					AT_Equal(#healed, 1, "one heal")
					AT_Check(near(healed[1].amount, expected, 1.0), "aegis heal " .. healed[1].amount)
					AT_Check(near(landed(enemy, target), plain, 0.05), "damage lands again after the aegis")
					SetUnitInvulnerable(hero, true)
				end)
			end)
		end
	end)

	-- Overlord
	local function lifeLost(u)
		return BlzGetUnitMaxHP(u) - GetWidgetLife(u)
	end

	AT_Test("balance_skill_A2O1_soul_siphon", function()
		local row = SkillScaling.row("A2O1")
		for level = 1, 2 do
			withHero("H003", 45, function(hero)
				sturdy(hero)
				SetWidgetLife(hero, 50000)
				learn(hero, "A2O1", level)
				local enemy = dummy(AGGRO, 400)
				local total = SkillScaling.amount(hero, row, level)
				local since, healSince = #events, #heals
				castTarget(hero, "A2O1", "drain", enemy)
				AT_Wait(4.8)
				local got, healed = hits(since, hero, enemy), healsTo(healSince, hero, hero)
				AT_Log("INFO A2O1 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", life lost "
					.. string.format("%.1f", lifeLost(enemy)) .. ", heals " .. #healed .. ", formula " .. string.format("%.1f", total))
				AT_Equal(#got, 8, "eight ticks in a full channel")
				AT_Check(near(sum(got), total), "Soul Siphon total " .. sum(got))
				AT_Check(near(lifeLost(enemy), sum(got), 1.0), "no stock drain on top: life lost " .. lifeLost(enemy))
				AT_Equal(got[1].kind, Damage.ELEMENTAL, "elemental")
				AT_Equal(#healed, 8, "a self-heal per tick")
				AT_Check(near(healed[1].amount, total / 8 * 0.4), "self-heal 40 % of a tick: " .. healed[1].amount)
				AT_Check(GetUnitCurrentOrder(hero) ~= OrderId("drain"), "the Overlord still channels after the 8th pulse")
				since = #events
				castTarget(hero, "A2O1", "drain", enemy)
				AT_Wait(1.2)
				IssueImmediateOrder(hero, "stop")
				AT_Wait(2.0)
				local stopped = #hits(since, hero, enemy)
				AT_Log("INFO A2O1 stopped after 1.2 s: " .. stopped .. " ticks")
				AT_Check(stopped >= 1 and stopped <= 3, "a stopped channel stops ticking: " .. stopped)
			end)
		end
	end)

	AT_Test("tier2_overlord_siphon_breaks_at_range", function()
		withHero("H003", 45, function(hero)
			sturdy(hero)
			learn(hero, "A2O1", 1)
			local enemy = dummy(AGGRO, 400)
			local since = #events
			castTarget(hero, "A2O1", "drain", enemy)
			AT_Wait(1.2)
			SetUnitPosition(enemy, GetUnitX(hero) + 950, GetUnitY(hero))
			AT_Wait(2.5)
			local count = #hits(since, hero, enemy)
			AT_Log("INFO A2O1 target moved to 950: " .. count .. " ticks, order " .. GetUnitCurrentOrder(hero))
			AT_Check(count >= 1 and count <= 3, "ticks stop beyond 800: " .. count)
		end)
	end)

	AT_Test("balance_skill_A2O2_hex_of_decay", function()
		local row = SkillScaling.row("A2O2")
		withHero("H003", 45, function(hero)
			sturdy(hero)
			learn(hero, "A2O2", 2)
			local enemy = dummy(AGGRO, 400)
			local total = SkillScaling.amount(hero, row, 2)
			local since = #events
			castTarget(hero, "A2O2", "shadowstrike", enemy)
			AT_Wait(0.6)
			-- The ranged Overlord would keep shooting the dummy and add attack damage to the life lost.
			PauseUnit(hero, true)
			AT_Wait(12.2)
			PauseUnit(hero, false)
			local got = hits(since, hero, enemy)
			AT_Log("INFO A2O2 level 2: " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", life lost " .. string.format("%.1f", lifeLost(enemy)) .. ", formula " .. string.format("%.1f", total))
			AT_Equal(#got, 12, "twelve ticks")
			AT_Check(near(sum(got), total), "Hex total " .. sum(got))
			AT_Check(near(lifeLost(enemy), sum(got), 1.0), "no stock Shadow Strike damage on top")
			AT_Equal(got[1].kind, Damage.ELEMENTAL, "elemental")
		end)
	end)

	AT_Test("tier2_overlord_hex_jumps", function()
		local row = SkillScaling.row("A2O2")
		withHero("H003", 45, function(hero)
			sturdy(hero)
			learn(hero, "A2O2", 1)
			local first = dummy(AGGRO, 400)
			local second = dummy(AGGRO, 400, 250)
			local far = dummy(AGGRO, 400, -700)
			local perTick = SkillScaling.amount(hero, row, 1) / 12
			local since = #events
			castTarget(hero, "A2O2", "shadowstrike", first)
			AT_Wait(4.5)
			local before = #hits(since, hero, first)
			KillUnit(first)
			AT_Wait(8.6)
			local moved = hits(since, hero, second)
			AT_Log("INFO A2O2 jump: " .. before .. " ticks on the first, " .. #moved .. " on the second, " .. #hits(since, hero, far) .. " on the far one")
			AT_Equal(before + #moved, 12, "the jumped hex keeps the remaining ticks")
			AT_Check(#moved >= 7, "the second enemy takes the rest")
			AT_Check(near(moved[1].amount, perTick), "same tick size after the jump")
			AT_Equal(#hits(since, hero, far), 0, "the far enemy is untouched")
			local lonely = dummy(AGGRO, 400, 0)
			since = #events
			castTarget(hero, "A2O2", "shadowstrike", lonely)
			AT_Wait(2.5)
			KillUnit(lonely)
			KillUnit(second)
			AT_Wait(2.0)
			AT_Equal(Overlord.hexOf(far, hero), nil, "no enemy within 450: the hex ends")
		end)
	end)

	AT_Test("balance_skill_A2O3_dread_radiance", function()
		local row = SkillScaling.row("A2O3")
		for level = 1, 2 do
			withHero("H003", 45, function(hero)
				learn(hero, "A2O3", level)
				local near1, near2 = dummy(AGGRO, 250), dummy(AGGRO, 0, 250)
				local outside = dummy(AGGRO, -400)
				local since = #events
				AT_Wait(3.3)
				local a, b = hits(since, hero, near1), hits(since, hero, near2)
				local expected = SkillScaling.amount(hero, row, level)
				AT_Log("INFO A2O3 level " .. level .. ": " .. #a .. " and " .. #b .. " ticks of " .. string.format("%.1f", a[1] and a[1].amount or -1) .. ", formula " .. string.format("%.1f", expected))
				AT_Check(#a >= 3 and #a <= 4 and #b >= 3 and #b <= 4, "a tick per second")
				AT_Check(near(a[1].amount, expected), "Dread Radiance tick " .. (a[1] and a[1].amount or -1))
				AT_Equal(a[1].kind, Damage.ELEMENTAL, "elemental")
				AT_Equal(#hits(since, hero, outside), 0, "an enemy at 400 is outside")
			end)
		end
	end)

	AT_Test("tier2_overlord_object_data", function()
		withHero("H003", 45, function(hero)
			for level = 1, 5 do
				for i = 1, 5 do
					AT_Check(near(field(hero, "A2O2", "Esh" .. i, level), 0, 0.001), "Hex stock Esh" .. i .. " 0 at " .. level)
				end
				AT_Check(near(field(hero, "A2O3", "Eev1", level), 0, 0.001), "Dread Radiance evasion 0 at " .. level)
			end
		end)
	end)

	-- Warcrafter
	local function landed(source, target, amount)
		local since = #events
		Damage.deal(source, target, amount, Damage.ELEMENTAL)
		local e = eventOn(since, source, target)
		return e and e.amount or -1
	end

	AT_Test("balance_skill_A2W1_war_banner", function()
		for level = 1, 2 do
			withHero("H2W0", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2W1", level)
				local x, y = T.remoteSpot()
				local friend = dummy(P, 300, 100)
				local stranger = dummy(P, -900, 0)
				local enemy = dummy(AGGRO, 150, -150)
				local armor = BlzGetUnitArmor(friend)
				local plain = landed(stranger, enemy, 100)
				castPoint(hero, "A2W1", "healingward", x + 200, y)
				AT_Check(AT_WaitUntil(function() return Zones.covering(hero, "war_banner", true) ~= nil end, 2), "no banner zone")
				AT_Wait(1.5)
				local inside, outside = landed(hero, enemy, 100), landed(stranger, enemy, 100)
				local gained = BlzGetUnitArmor(friend) - armor
				AT_Log("INFO A2W1 level " .. level .. ": inside " .. string.format("%.1f", inside) .. ", outside " .. string.format("%.1f", outside)
					.. " (plain " .. string.format("%.1f", plain) .. "), armor +" .. string.format("%.2f", gained))
				AT_Check(near(inside, plain * (1 + Warcrafter.bannerBonus(level)), 0.05), "banner damage bonus")
				AT_Check(near(outside, plain, 0.05), "no bonus at 1100 from the banner")
				AT_Check(near(gained, ({3, 4})[level], 0.01), "banner armor aura +" .. ({3, 4})[level] .. ", got " .. gained)
				AT_Wait(11.0)
				AT_Equal(Zones.covering(hero, "war_banner", true), nil, "the banner is gone after 12 s")
				AT_Check(near(landed(hero, enemy, 100), plain, 0.05), "no bonus after the banner")
			end)
		end
	end)

	AT_Test("balance_skill_A2W2_thunder_cloud", function()
		local row = SkillScaling.row("A2W2")
		for level = 1, 2 do
			withHero("H2W0", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2W2", level)
				local enemy = dummy(AGGRO, 400, 0)
				local outside = dummy(AGGRO, 400, 400)
				local default = GetUnitDefaultMoveSpeed(enemy)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castPoint(hero, "A2W2", "monsoon", GetUnitX(enemy), GetUnitY(enemy))
				AT_Wait(1.5)
				local speed = GetUnitMoveSpeed(enemy)
				AT_Log("INFO A2W2 level " .. level .. ": move speed " .. speed .. " of " .. default .. ", buff " .. GetUnitAbilityLevel(enemy, FourCC("B2W2"))
					.. "/" .. GetUnitAbilityLevel(enemy, FourCC("Basl")))
				AT_Check(speed < default, "enemy inside is slowed")
				AT_Wait(5.0)
				local got = hits(since, hero, enemy)
				AT_Log("INFO A2W2 level " .. level .. ": " .. #got .. " zaps of " .. string.format("%.1f", got[1] and got[1].amount or -1) .. ", formula " .. string.format("%.1f", expected))
				AT_Equal(#got, 6, "six zaps on the only enemy inside")
				AT_Check(near(got[1].amount, expected), "zap " .. (got[1] and got[1].amount or -1))
				AT_Equal(got[1].kind, Damage.ELEMENTAL, "elemental")
				AT_Equal(#hits(since, hero, outside), 0, "an enemy 400 away is not zapped")
				AT_Wait(1.0)
				AT_Check(GetUnitMoveSpeed(enemy) >= default - 0.5, "slow gone with the cloud: " .. GetUnitMoveSpeed(enemy))
			end)
		end
	end)

	AT_Test("balance_skill_A2W3_spirit_link", function()
		for level = 1, 2 do
			withHero("H2W0", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2W3", level)
				withAlly("H001", 200, function(ally)
					SetUnitInvulnerable(ally, false)
					local P3 = Player(2)
					SetPlayerAllianceStateBJ(P, P3, bj_ALLIANCE_ALLIED)
					SetPlayerAllianceStateBJ(P3, P, bj_ALLIANCE_ALLIED)
					SetPlayerAllianceStateBJ(Player(1), P3, bj_ALLIANCE_ALLIED)
					SetPlayerAllianceStateBJ(P3, Player(1), bj_ALLIANCE_ALLIED)
					local x, y = T.remoteSpot()
					local third = CreateUnit(P3, FourCC("H001"), x - 200, y, 0)
					T.spawned[#T.spawned + 1] = third
					BlzSetUnitMaxHP(third, 100000)
					SetWidgetLife(third, 50000)
					BlzSetUnitRealField(third, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
					BlzSetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
					local previous = udg_HeroPlayer[3]
					udg_HeroPlayer[3] = third
					local ok, err = pcall(function()
						local enemy = dummy(AGGRO, 600)
						local scale = Difficulty.hostileScale(AGGRO, Player(1), Difficulty.current())
						castNow(hero, "A2W3", "spiritlink")
						AT_Check(AT_WaitUntil(function() return Warcrafter.linkOf(ally) ~= nil end, 2), "no link on the ally")
						AT_Equal(#Warcrafter.linkOf(hero).members, 3, "three linked heroes")
						local lifeHero, lifeThird = GetWidgetLife(hero), GetWidgetLife(third)
						local got = landed(enemy, ally, 300)
						local each = 300 * scale * (1 - Warcrafter.linkReduction(level)) / 3
						AT_Log("INFO A2W3 level " .. level .. ": ally took " .. string.format("%.1f", got) .. ", Warcrafter " .. string.format("%.1f", lifeHero - GetWidgetLife(hero))
							.. ", third " .. string.format("%.1f", lifeThird - GetWidgetLife(third)) .. ", expected " .. string.format("%.1f", each) .. " each")
						AT_Check(near(got, each, 0.1), "the hit target keeps a third")
						AT_Check(near(lifeHero - GetWidgetLife(hero), each, 0.5), "the Warcrafter takes a third")
						AT_Check(near(lifeThird - GetWidgetLife(third), each, 0.5), "the third hero takes a third")
						SetWidgetLife(third, 21)
						got = landed(enemy, ally, 300)
						AT_Check(near(GetWidgetLife(third), 1, 0.5), "a linked hero is never taken below 1 HP: " .. GetWidgetLife(third))
						AT_Check(got > each + 1, "what the low hero cannot take stays on the target")
						SetWidgetLife(third, 50000)
						AT_Wait(Warcrafter.linkTime(level) + 0.3)
						AT_Equal(Warcrafter.linkOf(ally), nil, "the link ended")
						AT_Check(near(landed(enemy, ally, 300), 300 * scale, 0.1), "full hit after the link")
					end)
					udg_HeroPlayer[3] = previous
					if not ok then
						error(err, 0)
					end
				end)
			end)
		end
	end)

	AT_Test("tier2_warcrafter_objects", function()
		AT_Check(IsHeroUnitId(FourCC("H2W0")), "H2W0 is a hero type")
		withHero("H2W0", 45, function(hero)
			AT_Equal(GetUnitName(hero), "Warcrafter", "hero name")
			AT_Check(GetHeroInt(hero, false) > GetHeroStr(hero, false), "Warcrafter is an INT hero")
			local x, y = T.remoteSpot()
			for _, code in ipairs({"n2W1", "n2W2"}) do
				local u = CreateUnit(P, FourCC(code), x, y, 0)
				AT_Check(u ~= nil, code .. " exists")
				T.spawned[#T.spawned + 1] = u
			end
			for level = 1, 5 do
				AT_Check(near(field(hero, "A2W4", "Had1", level), level + 2, 0.001), "banner aura armor at " .. level)
			end
		end)
	end)

	-- The Seer
	AT_Test("balance_skill_A2E1_chain_lightning", function()
		local row = SkillScaling.row("A2E1")
		for level = 1, 2 do
			withHero("H00S", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2E1", level)
				local line = {dummy(AGGRO, 400), dummy(AGGRO, 700), dummy(AGGRO, 1000), dummy(AGGRO, 1300)}
				local amount = SkillScaling.amount(hero, row, level)
				local since = #events
				castTarget(hero, "A2E1", "chainlightning", line[1])
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, line[1]) >= 1 end, row.castTime + 3), "Chain Lightning did not hit")
				AT_Wait(0.3)
				local shares = Seer.chainShares(Seer.bounces(level))
				local got = {}
				for i = 1, 4 do
					got[i] = sum(hits(since, hero, line[i]))
				end
				AT_Log("INFO A2E1 level " .. level .. ": " .. string.format("%.1f / %.1f / %.1f / %.1f", got[1], got[2], got[3], got[4]) .. ", formula " .. string.format("%.1f", amount))
				for i = 1, 4 do
					local expected = shares[i] and amount * shares[i] or 0
					AT_Check(near(got[i], expected), "hit " .. i .. ": " .. got[i] .. ", expected " .. expected)
					AT_Equal(Seer.static(line[i], hero), shares[i] and 1 or 0, "Static on target " .. i)
					AT_Check(near(lifeLost(line[i]), got[i], 1.0), "no stock damage on target " .. i)
				end
				AT_Equal(hits(since, hero, line[1])[1].kind, Damage.ELEMENTAL, "elemental")
			end)
		end
	end)

	AT_Test("balance_skill_A2E2_earthsplitter", function()
		local row = SkillScaling.row("A2E2")
		for level = 1, 2 do
			withHero("H00S", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2E2", level)
				local x, y = T.remoteSpot()
				local plain = dummy(AGGRO, 400)
				local charged = dummy(AGGRO, 650)
				local aside = dummy(AGGRO, 500, 250)
				local beyond = dummy(AGGRO, 950)
				SkillMarks.add(charged, "seer_static", {owner = hero, stacks = 2, max = 3, duration = 8})
				local amount = SkillScaling.amount(hero, row, level)
				local since = #events
				castPoint(hero, "A2E2", "impale", x + 500, y)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, plain) >= 1 end, 3), "Earthsplitter did not hit")
				AT_Wait(1.0)
				local a, b = sum(hits(since, hero, plain)), sum(hits(since, hero, charged))
				AT_Log("INFO A2E2 level " .. level .. ": " .. string.format("%.1f, with 2 Static %.1f", a, b) .. ", formula " .. string.format("%.1f", amount)
					.. ", life lost " .. string.format("%.1f", lifeLost(plain)))
				AT_Check(near(a, amount), "plain hit " .. a)
				AT_Check(near(b, amount * 1.4), "two Static: x 1.4, got " .. b)
				AT_Equal(Seer.static(charged, hero), 0, "Static spent")
				AT_Equal(#hits(since, hero, aside), 0, "an enemy 250 off the line is missed")
				AT_Equal(#hits(since, hero, beyond), 0, "an enemy 950 away is beyond the line")
				AT_Check(near(lifeLost(plain), a, 1.0), "no stock Impale damage")
			end)
		end
	end)

	AT_Test("balance_skill_A2E3_storm_shield", function()
		local row = SkillScaling.row("A2E3")
		for level = 1, 2 do
			withHero("H00S", 45, function(hero)
				sturdy(hero)
				learn(hero, "A2E3", level)
				withAlly("H001", 200, function(ally)
					local close = dummy(AGGRO, 350)
					local far = dummy(AGGRO, 650)
					local amount = SkillScaling.amount(hero, row, level)
					local since = #events
					castTarget(hero, "A2E3", "lightningshield", ally)
					AT_Check(AT_WaitUntil(function() return Seer.shieldOf(ally) ~= nil end, 2), "no Storm Shield on the ally")
					-- Idle, both would attack the dummy and add attack damage to its life lost.
					PauseUnit(hero, true)
					PauseUnit(ally, true)
					AT_Wait(8.5)
					PauseUnit(hero, false)
					PauseUnit(ally, false)
					local got = hits(since, hero, close)
					AT_Log("INFO A2E3 level " .. level .. ": " .. #got .. " ticks of " .. string.format("%.1f", got[1] and got[1].amount or -1)
						.. ", formula " .. string.format("%.1f", amount) .. ", Static " .. Seer.static(close, hero))
					AT_Equal(#got, 8, "eight ticks")
					AT_Check(near(got[1].amount, amount), "Storm Shield tick " .. (got[1] and got[1].amount or -1))
					AT_Equal(Seer.static(close, hero), 3, "Static every 2 s, capped at 3")
					AT_Equal(#hits(since, hero, far), 0, "an enemy 450 from the ally is outside")
					AT_Check(near(lifeLost(close), sum(got), 1.0), "no stock Lightning Shield damage")
				end)
			end)
		end
	end)

	AT_Test("balance_skill_A2E4_storm_totem", function()
		local row = SkillScaling.row("A2E4")
		withHero("H00S", 45, function(hero)
			sturdy(hero)
			learn(hero, "A2E4", 1)
			learn(hero, "A2E1", 1)
			local x, y = T.remoteSpot()
			local zapped = dummy(AGGRO, 300, 400)
			local chained = dummy(AGGRO, -400, 0)
			local zap = SkillScaling.amount(hero, row, 1)
			local since = #events
			castPoint(hero, "A2E4", "stasistrap", x + 300, y)
			AT_Check(AT_WaitUntil(function() return Seer.totemOf(hero) ~= nil end, 2), "no totem")
			local totem = Seer.totemOf(hero)
			AT_Check(totem.ward ~= nil and GetUnitTypeId(totem.ward) == FourCC("n2E1"), "totem ward n2E1")
			AT_Wait(1.0)
			local chain = SkillScaling.amount(hero, SkillScaling.row("A2E1"), 1)
			local before = #events
			castTarget(hero, "A2E1", "chainlightning", chained)
			AT_Check(AT_WaitUntil(function() return #hits(before, hero, chained) >= 2 end, SkillScaling.row("A2E1").castTime + 3), "no echo from the totem")
			local both = hits(before, hero, chained)
			AT_Log("INFO A2E4 echo: " .. #both .. " hits " .. string.format("%.1f + %.1f", both[1].amount, both[2] and both[2].amount or -1) .. ", formula " .. string.format("%.1f", chain))
			AT_Check(near(both[1].amount, chain) and near(both[2].amount, chain * 0.5), "Chain Lightning and a 50 % echo")
			AT_Wait(14.0)
			local zaps = hits(since, hero, zapped)
			AT_Log("INFO A2E4: " .. #zaps .. " zaps of " .. string.format("%.1f", zaps[1] and zaps[1].amount or -1) .. ", formula " .. string.format("%.1f", zap))
			AT_Equal(#zaps, 10, "ten zaps in 15 s")
			AT_Check(near(zaps[1].amount, zap), "zap " .. (zaps[1] and zaps[1].amount or -1))
			AT_Equal(Seer.totemOf(hero), nil, "the totem is gone")
		end)
	end)

	AT_Test("tier2_seer_object_data", function()
		withHero("H00S", 45, function(hero)
			for level = 1, 5 do
				AT_Check(near(field(hero, "A2E2", "Uim3", level), 0, 0.001), "Earthsplitter stock damage 0 at " .. level)
				AT_Check(near(field(hero, "A2E3", "Lsh1", level), 0, 0.001), "Storm Shield stock damage 0 at " .. level)
			end
		end)
	end)

	AT_Test("tier2_fallen_object_data", function()
		withHero("H000", 45, function(hero)
			AT_Equal(GetHeroStr(hero, false) > GetHeroAgi(hero, false), true, "Fallen is a STR hero")
			for level = 1, 5 do
				AT_Check(near(field(hero, "A2F2", "Eim1", level), 0, 0.001), "Wrath stance damage 0 at " .. level)
				AT_Check(near(field(hero, "A2F2", "Eim2", level), 0, 0.001), "Wrath stance drain 0 at " .. level)
				AT_Check(near(field(hero, "A2F3", "bsk3", level), 0, 0.001), "Blood Pact damage taken 0 at " .. level)
				AT_Check(near(field(hero, "A2F3", "bsk2", level), 0.25 + 0.05 * level, 0.001), "Blood Pact attack speed at " .. level)
				AT_Check(near(field(hero, "A2F4", "Eev1", level), 0, 0.001), "Soul Harvest evasion 0 at " .. level)
			end
		end)
	end)
end

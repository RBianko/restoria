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
				AT_Check(near(wrathHit, plainHit, 0.05), "Wrath takes full damage")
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

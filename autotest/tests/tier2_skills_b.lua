do
	local T = Tier2Test
	local P, AGGRO = T.P, T.AGGRO
	local events, hits, sum, near, dummy, learn, ready = T.events, T.hits, T.sum, T.near, T.dummy, T.learn, T.ready

	local function withHero(code, fn)
		T.withHero(code, 45, function(hero)
			BlzSetUnitMaxMana(hero, 1000)
			fn(hero)
		end)
	end

	local function castPoint(hero, code, order, x, y)
		ready(hero, code)
		AT_Check(IssuePointOrder(hero, order, x, y), code .. ": '" .. order .. "' rejected")
	end

	local function castTarget(hero, code, order, target)
		ready(hero, code)
		AT_Check(IssueTargetOrder(hero, order, target), code .. ": '" .. order .. "' rejected")
	end

	local function castNow(hero, code, order)
		IssueImmediateOrder(hero, "stop")
		ready(hero, code)
		AT_Check(IssueImmediateOrder(hero, order), code .. ": '" .. order .. "' rejected, mana " .. GetUnitState(hero, UNIT_STATE_MANA))
	end

	local function eventOn(since, source, target)
		for i = since + 1, #events do
			if events[i].source == source and events[i].target == target then
				return events[i]
			end
		end
		return nil
	end

	-- The amount a hit of 100 from source lands on target, after every handler.
	local function landed(source, target, kind)
		local since = #events
		Damage.deal(source, target, 100, kind or Damage.ELEMENTAL)
		local e = eventOn(since, source, target)
		return e and e.amount or -1
	end

	local function abilityReal(unit, code, field, level)
		local id = FourCC(code)
		if GetUnitAbilityLevel(unit, id) == 0 then
			UnitAddAbility(unit, id)
		end
		return BlzGetAbilityRealLevelField(BlzGetUnitAbility(unit, id), ConvertAbilityRealLevelField(FourCC(field)), level - 1)
	end

	-- Soul Warden
	AT_Test("balance_skill_A2U1_spirit_leap", function()
		local row = SkillScaling.row("A2U1")
		for level = 1, 2 do
			withHero("H00X", function(hero)
				learn(hero, "A2U1", level)
				local enemy = dummy(AGGRO, 450)
				local side = dummy(AGGRO, 450, 150)
				local far = dummy(AGGRO, 450, 450)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castPoint(hero, "A2U1", "earthquake", GetUnitX(enemy), GetUnitY(enemy))
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "Spirit Leap did not land")
				AT_Wait(0.2)
				local dx, dy = GetUnitX(hero) - GetUnitX(enemy), GetUnitY(hero) - GetUnitY(enemy)
				local got = hits(since, hero, enemy)
				AT_Log("INFO A2U1 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. ", formula " .. string.format("%.1f", expected) .. ", landed " .. string.format("%.0f", math.sqrt(dx * dx + dy * dy)) .. " from the point")
				AT_Check(math.sqrt(dx * dx + dy * dy) < 120, "the Warden did not land at the point")
				AT_Equal(#got, 1, "one hit on the enemy (a stock hit would add one)")
				AT_Check(near(sum(got), expected), "Spirit Leap " .. sum(got) .. ", formula " .. expected)
				AT_Equal(got[1].kind, Damage.PHYSICAL, "physical")
				AT_Equal(#hits(since, hero, side), 1, "enemy within 200 of the landing hit")
				AT_Equal(#hits(since, hero, far), 0, "enemy at 450 hit")
				AT_Check(SkillMarks.get(enemy, "spirit_bound", hero) ~= nil and SkillMarks.get(far, "spirit_bound") == nil, "Spirit Bound on the landing enemies only")
				AT_Check(GetUnitFlyHeight(hero) < 1, "fly height back to 0: " .. GetUnitFlyHeight(hero))
				local friend = dummy(P, 150, 300)
				SetUnitInvulnerable(hero, false)
				local onFriend, fromFree = landed(enemy, friend), landed(far, friend)
				local onWarden, wardenFree = landed(enemy, hero), landed(far, hero)
				AT_Log("INFO A2U1 level " .. level .. " bound: on an ally " .. string.format("%.1f vs %.1f", onFriend, fromFree) .. ", on the Warden " .. string.format("%.1f vs %.1f", onWarden, wardenFree))
				AT_Check(near(onFriend, fromFree * (1 - SoulWarden.boundReduction(level)), 0.05), "a bound enemy hits an ally for less")
				AT_Check(near(onWarden, wardenFree, 0.05), "a bound enemy hits the Warden in full")
			end)
		end
	end)

	AT_Test("balance_skill_A2U2_maul", function()
		local row = SkillScaling.row("A2U2")
		for level = 1, 2 do
			withHero("H00X", function(hero)
				learn(hero, "A2U2", level)
				local enemy = dummy(AGGRO, 120)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castTarget(hero, "A2U2", "parasite", enemy)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "Maul did not hit")
				AT_Wait(0.3)
				local got = hits(since, hero, enemy)
				AT_Log("INFO A2U2 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. ", formula " .. string.format("%.1f", expected))
				AT_Equal(#got, 1, "one Maul hit")
				AT_Check(near(sum(got), expected), "Maul " .. sum(got) .. ", formula " .. expected)
				AT_Equal(got[1].kind, Damage.PHYSICAL, "physical")
			end)
		end
	end)

	AT_Test("tier2_soul_warden_spirit_form_and_maul_splash", function()
		withHero("H00X", function(hero)
			learn(hero, "A2U1", 1)
			learn(hero, "A2U2", 1)
			learn(hero, "A2U3", 1)
			learn(hero, "A01B", 1)
			local enemy = dummy(AGGRO, 450)
			local bound = dummy(AGGRO, 450, 150)
			local free = dummy(AGGRO, 330, -180)
			local scale = BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE)
			castPoint(hero, "A2U1", "earthquake", GetUnitX(enemy), GetUnitY(enemy))
			AT_Check(AT_WaitUntil(function() return SkillMarks.get(bound, "spirit_bound", hero) ~= nil end, 3), "leap did not bind")
			AT_Wait(0.3)
			SetUnitInvulnerable(hero, false)
			local plain = landed(free, hero)
			AT_Equal(SoulWarden.blockChance(hero), HeroPassives.BLOCK_CHANCE, "block chance before the form")
			castNow(hero, "A2U3", "berserk")
			AT_Check(AT_WaitUntil(function() return SoulWarden.inForm(hero) end, 2), "Spirit Form did not start")
			AT_Check(near(BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE), scale * SoulWarden.FORM_SCALE, 0.01), "model scale in the form")
			AT_Equal(SoulWarden.blockChance(hero), 40, "Druid Armour block chance in the form")
			local inForm = landed(free, hero)
			AT_Log("INFO A2U3: hit " .. string.format("%.1f -> %.1f", plain, inForm))
			AT_Check(near(inForm, plain * (1 - SoulWarden.formReduction(1)), 0.05), "form takes 20 % less")
			local maul = SkillScaling.amount(hero, SkillScaling.row("A2U2"), 1)
			local since = #events
			castTarget(hero, "A2U2", "parasite", enemy)
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, bound) >= 1 end, 3), "the bound enemy took no splash")
			AT_Wait(0.2)
			AT_Check(near(sum(hits(since, hero, bound)), maul * SoulWarden.MAUL_SPLASH), "splash " .. sum(hits(since, hero, bound)) .. ", expected " .. maul * SoulWarden.MAUL_SPLASH)
			AT_Equal(#hits(since, hero, free), 0, "an enemy that is not bound took the splash")
			AT_Wait(SoulWarden.FORM_TIME)
			AT_Check(not SoulWarden.inForm(hero), "form still on after 15 s")
			AT_Check(near(BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE), scale, 0.01), "scale back after the form")
		end)
	end)

	AT_Test("tier2_soul_warden_object_data", function()
		withHero("H00X", function(hero)
			for level = 1, 5 do
				for _, field in ipairs({"bsk1", "bsk2", "bsk3"}) do
					AT_Check(near(abilityReal(hero, "A2U3", field, level), 0, 0.001), "Spirit Form " .. field .. " 0 at " .. level)
				end
				AT_Check(near(abilityReal(hero, "A2U3", "adur", level), 15, 0.01), "Spirit Form 15 s at " .. level)
				AT_Check(near(abilityReal(hero, "A2U1", "aare", level), 200, 0.01), "Spirit Leap radius at " .. level)
			end
		end)
	end)
end

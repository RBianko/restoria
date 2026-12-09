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
			learn(hero, "A2U4", 1)
			local enemy = dummy(AGGRO, 450)
			local bound = dummy(AGGRO, 450, 150)
			local free = dummy(AGGRO, 330, -180)
			local scale = BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE)
			castPoint(hero, "A2U1", "earthquake", GetUnitX(enemy), GetUnitY(enemy))
			AT_Check(AT_WaitUntil(function() return SkillMarks.get(bound, "spirit_bound", hero) ~= nil end, 3), "leap did not bind")
			AT_Wait(0.3)
			SetUnitInvulnerable(hero, false)
			local plain = landed(free, hero)
			AT_Check(near(Stats.get(hero, "blockChance"), 0.25, 0.0001), "block chance before the form " .. Stats.get(hero, "blockChance"))
			castNow(hero, "A2U3", "berserk")
			AT_Check(AT_WaitUntil(function() return SoulWarden.inForm(hero) end, 2), "Spirit Form did not start")
			AT_Log("INFO A2U3 scale " .. scale .. " -> " .. BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE))
			AT_Check(near(BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE), scale * SoulWarden.FORM_SCALE, 0.01), "model scale in the form")
			AT_Check(near(Stats.get(hero, "blockChance"), 0.40, 0.0001), "Primal Balance block chance in the form " .. Stats.get(hero, "blockChance"))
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
			AT_Equal(BlzGetUnitIntegerField(hero, UNIT_IF_PRIMARY_ATTRIBUTE), 2, "Wrath's primary attribute is INT")
			for level = 1, 5 do
				AT_Check(near(abilityReal(hero, "A2U4", "Eev1", level), 0, 0.001), "Primal Balance evasion 0 at " .. level)
			end
			for level = 1, 5 do
				for _, field in ipairs({"bsk1", "bsk2", "bsk3"}) do
					AT_Check(near(abilityReal(hero, "A2U3", field, level), 0, 0.001), "Spirit Form " .. field .. " 0 at " .. level)
				end
				AT_Check(near(abilityReal(hero, "A2U3", "adur", level), 15, 0.01), "Spirit Form 15 s at " .. level)
				AT_Check(near(abilityReal(hero, "A2U1", "aare", level), 200, 0.01), "Spirit Leap radius at " .. level)
			end
		end)
	end)

	-- Keeper
	local function ally(dx, dy, life, maxLife)
		local u = dummy(P, dx, dy or 0, {life = life or 1000, maxLife = maxLife, awake = true})
		return u
	end

	-- A second player's hero, allied, registered as udg_HeroPlayer[2] for the duration of fn.
	local function withFriendHero(hero, dx, dy, fn)
		local P2 = Player(1)
		SetPlayerAllianceStateBJ(P, P2, bj_ALLIANCE_ALLIED)
		SetPlayerAllianceStateBJ(P2, P, bj_ALLIANCE_ALLIED)
		local friend = CreateUnit(P2, FourCC("H001"), GetUnitX(hero) + dx, GetUnitY(hero) + (dy or 0), 0)
		T.spawned[#T.spawned + 1] = friend
		SetHeroLevel(friend, 30, false)
		BlzSetUnitMaxHP(friend, 10000)
		BlzSetUnitRealField(friend, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		local previous = udg_HeroPlayer[2]
		udg_HeroPlayer[2] = friend
		local ok, err = pcall(fn, friend)
		udg_HeroPlayer[2] = previous
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("balance_skill_A2K1_lifebloom", function()
		local row = SkillScaling.row("A2K1")
		for level = 1, 2 do
			withHero("H00T", function(hero)
				learn(hero, "A2K1", level)
				local friend = ally(200, 0, 1000, 100000)
				local perTick = SkillScaling.amount(hero, row, level) / 8
				local bloom = SkillScaling.amount(hero, row, level, "second")
				local since = #T.heals
				castTarget(hero, "A2K1", "innerfire", friend)
				AT_Check(AT_WaitUntil(function() return Keeper.bloomOf(friend) ~= nil end, 2), "no Lifebloom on the ally")
				AT_Check(AT_WaitUntil(function() return Keeper.bloomOf(friend) == nil end, 9.5), "Lifebloom did not bloom after 8 s")
				local total, count = T.healsOn(since, hero, friend)
				AT_Log("INFO A2K1 level " .. level .. ": " .. string.format("%.1f", total) .. " in " .. count .. ", formula 8 x " .. string.format("%.1f + %.1f", perTick, bloom))
				AT_Equal(count, 9, "eight ticks and a bloom")
				AT_Check(near(total, 8 * perTick + bloom, 1.0), "Lifebloom healed " .. total .. ", formula " .. (8 * perTick + bloom))
				since = #T.heals
				for i = 1, 3 do
					IssueImmediateOrder(hero, "stop")
					castTarget(hero, "A2K1", "innerfire", friend)
					AT_Wait(0.8)
					local state = Keeper.bloomOf(friend)
					AT_Log("INFO A2K1 cast " .. i .. ": stacks " .. tostring(state and state.stacks) .. ", order " .. GetUnitCurrentOrder(hero) .. ", buff " .. GetUnitAbilityLevel(friend, FourCC("B2K1")) .. ", cd " .. BlzGetUnitAbilityCooldownRemaining(hero, FourCC("A2K1")))
				end
				AT_Equal(Keeper.bloomOf(friend) and Keeper.bloomOf(friend).stacks, 3, "three casts, three stacks")
				local before = #T.heals
				AT_Wait(1.1)
				local tick = T.heals[#T.heals]
				AT_Check(#T.heals > before and tick.target == friend and near(tick.amount, 3 * perTick, 0.5), "a tick with 3 stacks: " .. tostring(tick and tick.amount))
			end)
		end
	end)

	AT_Test("tier2_keeper_lifebloom_blooms_at_low_life", function()
		withHero("H00T", function(hero)
			learn(hero, "A2K1", 1)
			local friend = ally(200, 0, 1000, 1000)
			castTarget(hero, "A2K1", "innerfire", friend)
			AT_Check(AT_WaitUntil(function() return Keeper.bloomOf(friend) ~= nil end, 2), "no Lifebloom on the ally")
			local since = #T.heals
			Damage.deal(hero, friend, 400, Damage.ELEMENTAL)
			AT_Equal(select(2, T.healsOn(since, hero, friend)), 0, "a hit leaving 60 % bloomed")
			Damage.deal(hero, friend, 300, Damage.ELEMENTAL)
			local total, count = T.healsOn(since, hero, friend)
			AT_Log("INFO A2K1 low-life bloom: " .. string.format("%.1f", total) .. " in " .. count .. ", life now " .. string.format("%.0f", GetWidgetLife(friend)))
			AT_Equal(count, 1, "the hit under 35 % blooms once")
			AT_Check(near(total, SkillScaling.amount(hero, SkillScaling.row("A2K1"), 1, "second"), 1.0), "bloom of one stack")
			AT_Equal(Keeper.bloomOf(friend), nil, "Lifebloom ended with the bloom")
			AT_Equal(GetUnitAbilityLevel(friend, FourCC("B2K1")), 0, "buff removed with the early bloom")
		end)
	end)

	AT_Test("balance_skill_A2K3_thornbind", function()
		local row = SkillScaling.row("A2K3")
		for level = 1, 2 do
			withHero("H00T", function(hero)
				learn(hero, "A2K3", level)
				withFriendHero(hero, 250, 0, function(friend)
					SetWidgetLife(friend, 2000)
					local enemy = dummy(AGGRO, 400)
					local expected = SkillScaling.amount(hero, row, level)
					local since, healsSince = #events, #T.heals
					castTarget(hero, "A2K3", "entanglingroots", enemy)
					AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, row.castTime + 3), "Thornbind did not hit")
					AT_Wait(0.3)
					local got = hits(since, hero, enemy)
					local healed = T.healsOn(healsSince, hero, friend)
					AT_Log("INFO A2K3 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. ", formula " .. string.format("%.1f", expected) .. ", heal on the injured hero " .. string.format("%.1f", healed))
					AT_Equal(#got, 1, "one hit (stock roots deal 0)")
					AT_Check(near(sum(got), expected), "Thornbind " .. sum(got) .. ", formula " .. expected)
					AT_Equal(got[1].kind, Damage.ELEMENTAL, "elemental")
					AT_Check(near(healed, sum(got) * Keeper.THORN_SHARE, 1.0), "40 % of the damage heals the injured hero")
					AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(enemy, FourCC("BEer")) > 0 end, 0.6, 0.05), "enemy rooted")
					-- Buff timers stand still on a paused unit.
					PauseUnit(enemy, false)
					AT_Wait(2.2)
					AT_Equal(GetUnitAbilityLevel(enemy, FourCC("BEer")), 0, "root over after 2 s")
				end)
			end)
		end
	end)

	AT_Test("balance_skill_A2K4_barkskin", function()
		for level = 1, 2 do
			withHero("H00T", function(hero)
				learn(hero, "A2K4", level)
				learn(hero, "A2K1", 1)
				local friend = ally(200, 0, 1000, 100000)
				local enemy = dummy(AGGRO, 500)
				local plain = landed(enemy, friend)
				castTarget(hero, "A2K4", "antimagicshell", friend)
				AT_Check(AT_WaitUntil(function() return Keeper.barked(friend) end, 2), "no Barkskin on the ally")
				local barked = landed(enemy, friend)
				AT_Log("INFO A2K4 level " .. level .. ": hit " .. string.format("%.1f -> %.1f", plain, barked))
				AT_Check(near(barked, plain * (1 - Keeper.barkReduction(level)), 0.05), "Barkskin reduction")
				local since = #T.heals
				castTarget(hero, "A2K1", "innerfire", friend)
				AT_Wait(1.8)
				local tick = SkillScaling.amount(hero, SkillScaling.row("A2K1"), 1) / 8
				AT_Check(near(T.healsOn(since, hero, friend), tick * Keeper.BARK_HEAL, 0.5), "Lifebloom tick on a barked ally x 1.25")
				AT_Wait(Keeper.BARK_TIME)
				AT_Check(not Keeper.barked(friend), "Barkskin over after 10 s")
			end)
		end
	end)

	AT_Test("balance_skill_A2K2_grove_guardian", function()
		local row = SkillScaling.row("A2K2")
		local id = FourCC("A2K2")
		local cooldowns = {90, 80, 70}
		for level = 1, 3 do
			withHero("H00T", function(hero)
				local x, y = GetUnitX(hero) + 350, GetUnitY(hero)
				if level == 1 then
					Ultimates.set(hero, 0)
					ready(hero, "A2K2")
					AT_Check(not IssuePointOrder(hero, "forceofnature", x, y), "Grove Guardian cast while locked")
					AT_Wait(0.3)
					AT_Equal(Keeper.treantOf(hero), nil, "a locked ultimate summoned a treant")
				end
				Ultimates.set(hero, level)
				AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), cooldowns[level], 0.01), "cooldown at " .. level .. ": " .. BlzGetUnitAbilityCooldown(hero, id, level - 1))
				AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), 150, "mana at " .. level)
				local inside = ally(350, 250, 1000, 100000)
				local outside = ally(350, 650, 1000, 100000)
				local landingSince = #T.heals
				castPoint(hero, "A2K2", "forceofnature", x, y)
				AT_Check(AT_WaitUntil(function() return Keeper.treantOf(hero) ~= nil end, row.castTime + 3), "no treant")
				local treant = Keeper.treantOf(hero)
				T.spawned[#T.spawned + 1] = treant
				SetUnitInvulnerable(treant, true)
				PauseUnit(treant, true)
				local life, attack = Keeper.treantStats(level, GetHeroInt(hero, true))
				AT_Equal(GetUnitTypeId(treant), FourCC("n2K1"), "treant type")
				AT_Equal(BlzGetUnitMaxHP(treant), math.floor(life + 0.5), "treant HP from INT")
				AT_Equal(BlzGetUnitBaseDamage(treant, 0), math.floor(attack + 0.5), "treant base damage from INT")
				local landing = SkillScaling.amount(hero, row, level, "second")
				local landed, landedCount = T.healsOn(landingSince, hero, inside)
				AT_Log("INFO A2K2 level " .. level .. ": landing heal " .. string.format("%.1f", landed) .. ", formula " .. string.format("%.1f", landing) .. ", treant HP " .. BlzGetUnitMaxHP(treant))
				AT_Equal(landedCount, 1, "one landing heal on the ally at 250")
				AT_Check(near(landed, landing, 0.5), "landing heal " .. landed .. ", formula " .. landing)
				AT_Equal(select(2, T.healsOn(landingSince, hero, outside)), 0, "landing heal on the ally at 650")
				local since = #T.heals
				AT_Wait(6.2)
				local per = SkillScaling.amount(hero, row, level)
				local total, count = T.healsOn(since, hero, inside)
				AT_Log("INFO A2K2 level " .. level .. ": " .. string.format("%.1f", total) .. " in " .. count .. ", formula " .. string.format("%.1f", per) .. " per second")
				AT_Check(count >= 6 and count <= 7, "one tick per second on the ally at 250: " .. count)
				AT_Check(near(total, count * per, 0.5), "grove heal " .. total .. ", formula " .. count .. " x " .. per)
				AT_Equal(select(2, T.healsOn(since, hero, outside)), 0, "ally at 650 healed")
			end)
		end
	end)

	AT_Test("balance_skill_A2K5_insect_swarm", function()
		local row = SkillScaling.row("A2K5")
		local SILENCE = FourCC("BNsi")
		local SPELL = FourCC("A2S6")
		local function caster(dx, dy, awake)
			local u = dummy(AGGRO, dx, dy, {awake = awake})
			UnitAddAbility(u, SPELL)
			BlzSetUnitAbilityManaCost(u, SPELL, 0, 0)
			return u
		end
		for _, level in ipairs({1, 3, 5}) do
			withHero("H00T", function(hero)
				learn(hero, "A2K5", level)
				local e1 = caster(450, 0, true)
				local e2 = caster(450, 150, true)
				local plain = dummy(AGGRO, 380, -60, {awake = true})
				local far = caster(450, 480)
				local victim = dummy(P, 650, 0)
				local total = SkillScaling.amount(hero, row, level)
				local since = #events
				castPoint(hero, "A2K5", "carrionswarm", GetUnitX(e1), GetUnitY(e1) + 75)
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(e1, SILENCE) > 0 end, 2, 0.05), "the enemy at the point is not silenced")
				local silencedAt = Clock.now()
				AT_Check(GetUnitAbilityLevel(e2, SILENCE) > 0, "the second enemy inside is not silenced")
				AT_Equal(GetUnitAbilityLevel(far, SILENCE), 0, "the enemy at 405 is silenced")
				AT_Check(not IssueTargetOrder(e1, "creepthunderbolt", victim), "a silenced enemy could cast")
				IssueImmediateOrder(e1, "stop")
				AT_Log("INFO A2K5 level " .. level .. ": enemy without spells inside, BNsi " .. GetUnitAbilityLevel(plain, SILENCE) .. ", swarm " .. tostring(Keeper.swarmOf(plain) ~= nil))
				AT_WaitUntil(function() return GetUnitAbilityLevel(e1, SILENCE) == 0 end, 4, 0.05)
				local silence = Clock.now() - silencedAt
				AT_Wait(math.max(0, 6.5 - (Clock.now() - silencedAt)))
				local got = hits(since, hero, e1)
				AT_Log("INFO A2K5 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", formula " .. string.format("%.1f", total) .. ", silence " .. string.format("%.2f", silence) .. " s")
				AT_Check(near(silence, 2.0, 0.35), "silence " .. silence .. " s, expected 2")
				AT_Equal(#got, 6, "six ticks")
				AT_Check(near(sum(got), total, 1.0), "Insect Swarm " .. sum(got) .. ", formula " .. total)
				AT_Equal(got[1].kind, Damage.ELEMENTAL, "elemental")
				AT_Equal(#hits(since, hero, e2), 6, "six ticks on the second enemy")
				AT_Equal(#hits(since, hero, plain), 6, "six ticks on the enemy without spells")
				AT_Equal(#hits(since, hero, far), 0, "the enemy outside took damage")
			end)
		end
	end)

	AT_Test("tier2_keeper_object_data", function()
		withHero("H00T", function(hero)
			for level = 1, 5 do
				AT_Check(near(abilityReal(hero, "A2K5", "aare", level), 250, 0.01), "Insect Swarm radius at " .. level)
				AT_Check(near(abilityReal(hero, "A2K5", "acdn", level), 12, 0.01), "Insect Swarm cooldown at " .. level)
				AT_Check(near(abilityReal(hero, Keeper.THORN_ROOT, "Eer1", 1), 0, 0.001), "Thornbind root stock damage 0")
				AT_Check(near(abilityReal(hero, Keeper.THORN_ROOT, "adur", 1), 2, 0.01), "Thornbind root 2 s")
				AT_Check(near(abilityReal(hero, "A2K1", "Inf1", level), 0, 0.001), "Lifebloom stock Inner Fire 0 at " .. level)
				AT_Check(near(abilityReal(hero, "A2K1", "adur", level), 8, 0.01), "Lifebloom 8 s at " .. level)
			end
		end)
	end)

	-- Herald
	-- Lethal Precision rolls through CombatStats.random; 0.99 keeps every attack but the forced ones plain.
	local function noRandomCrits(fn)
		local random = CombatStats.random
		CombatStats.random = function() return 0.99 end
		local ok, err = pcall(fn)
		CombatStats.random = random
		if not ok then
			error(err, 0)
		end
	end

	local function heraldMultiplier(hero)
		return CombatStats.CRIT_BASE + Stats.get(hero, "critDamage")
	end

	local function fixedAttack(u, damage)
		BlzSetUnitBaseDamage(u, damage, 0)
		BlzSetUnitDiceNumber(u, 1, 0)
		BlzSetUnitDiceSides(u, 1, 0)
	end

	-- Attacks until count more attack hits from attacker on target land; the target is invulnerable in between.
	local function attacksOn(attacker, target, count, timeout)
		local since = #events
		SetUnitInvulnerable(target, false)
		IssueTargetOrder(attacker, "attack", target)
		AT_WaitUntil(function() return #hits(since, attacker, target, true) >= count end, timeout or 10, 0.05)
		IssueImmediateOrder(attacker, "stop")
		SetUnitInvulnerable(target, true)
		return hits(since, attacker, target, true), since
	end

	local function ambush(hero, enemy)
		castNow(hero, "A2H1", "windwalk")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("BOwk")) > 0 end, 2), "no Wind Walk buff")
		AT_Wait(0.7)
		return attacksOn(hero, enemy, 1, 6)
	end

	AT_Test("balance_skill_A2H1_ambush", function()
		local row = SkillScaling.row("A2H1")
		for level = 1, 2 do
			withHero("H00Q", function(hero) noRandomCrits(function()
				learn(hero, "A2H1", level)
				learn(hero, "A2H3", 1)
				fixedAttack(hero, 60)
				local enemy = dummy(AGGRO, 120)
				SetUnitInvulnerable(enemy, true)
				local plain = attacksOn(hero, enemy, 1)[1].amount
				local expected = SkillScaling.amount(hero, row, level)
				local _, since = ambush(hero, enemy)
				AT_Wait(0.3)
				local bonus = hits(since, hero, enemy, false)
				AT_Log("INFO A2H1 level " .. level .. ": bonus " .. string.format("%.1f", sum(bonus)) .. " in " .. #bonus .. ", formula " .. string.format("%.1f", expected) .. " (ATK " .. string.format("%.1f", Stats.attackDamage(hero)) .. ")")
				AT_Equal(#bonus, 1, "one Ambush bonus (stock backstab is 0)")
				AT_Check(near(sum(bonus), expected), "Ambush " .. sum(bonus) .. ", formula " .. expected)
				AT_Equal(bonus[1].kind, Damage.PHYSICAL, "physical")
				AT_Check(SkillMarks.get(enemy, "exposed", hero) ~= nil, "target Exposed")
				local crit = attacksOn(hero, enemy, 1)[1].amount
				local multiplier = heraldMultiplier(hero)
				AT_Check(math.abs(multiplier - (1.60 + 0.003 * GetHeroAgi(hero, true))) < 0.001, "Exposed crit x (1.6 + 0.003 x AGI) as before: " .. multiplier)
				AT_Log("INFO A2H1 Exposed crit: " .. string.format("%.1f", crit) .. ", plain " .. string.format("%.1f", plain) .. " x " .. string.format("%.3f", multiplier))
				AT_Check(near(crit, plain * multiplier, 0.5), "the Herald crits his Exposed target")
				AT_Wait(Herald.EXPOSE_TIME)
				AT_Check(SkillMarks.get(enemy, "exposed") == nil, "Exposed over after 6 s")
			end) end)
		end
	end)

	AT_Test("tier2_herald_exposed_ally_bonus_and_crescendo", function()
		withHero("H00Q", function(hero)
			learn(hero, "A2H1", 1)
			learn(hero, "A2H2", 2)
			fixedAttack(hero, 60)
			local enemy = dummy(AGGRO, 120)
			SetUnitInvulnerable(enemy, true)
			local footman = dummy(P, 60, 120, {awake = true})
			fixedAttack(footman, 40)
			local plain = attacksOn(footman, enemy, 1)[1].amount
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(footman, FourCC("B2H1")) > 0 end, 3), "War Song buff on the ally next to the Herald")
			ambush(hero, enemy)
			AT_Wait(0.2)
			AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2H5")), 2, "Crescendo aura at the War Song level")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(footman, FourCC("B2H2")) > 0 end, 2), "no Crescendo buff on the ally")
			local exposed = attacksOn(footman, enemy, 1)[1].amount
			AT_Log("INFO Exposed: ally attack " .. string.format("%.1f -> %.1f", plain, exposed))
			AT_Check(near(exposed, plain * (1 + Herald.EXPOSE_BONUS), 0.3), "an ally's attack on an Exposed target x 1.1")
			AT_Wait(Herald.CRESCENDO_TIME)
			AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2H5")), 0, "Crescendo removed after 4 s")
		end)
	end)

	AT_Test("balance_passive_A2H3_lethal_precision", function()
		withHero("H00Q", function(hero)
			learn(hero, "A2H3", 2)
			fixedAttack(hero, 60)
			BlzSetUnitAttackCooldown(hero, 0.3, 0)
			local enemy = dummy(AGGRO, 120)
			local list = attacksOn(hero, enemy, 30, 20)
			local low, crits, multiplier = math.huge, 0, heraldMultiplier(hero)
			AT_Check(math.abs(multiplier - (1.60 + 0.003 * GetHeroAgi(hero, true))) < 0.001, "crit x (1.6 + 0.003 x AGI) as before: " .. multiplier)
			AT_Check(math.abs(Stats.get(hero, "critChance") - 0.18) < 0.001, "Lethal Precision level 2: 18 % crit chance")
			for _, e in ipairs(list) do
				low = math.min(low, e.amount)
			end
			for _, e in ipairs(list) do
				if e.amount > low * 1.2 then
					crits = crits + 1
					AT_Check(near(e.amount, low * multiplier, 0.5), "crit " .. e.amount .. ", expected " .. low * multiplier)
				end
			end
			AT_Log("INFO A2H3: " .. crits .. " crits in " .. #list .. " attacks (18 %), multiplier " .. string.format("%.3f", multiplier))
			AT_Check(#list >= 30 and crits >= 1 and crits <= 15, "crit count " .. crits .. " of " .. #list)
		end)
	end)

	AT_Test("balance_skill_A2H4_rallying_verse", function()
		for level = 1, 2 do
			withHero("H00Q", function(hero)
				learn(hero, "A2H4", level)
				local friend = dummy(P, 200, 0, {awake = true})
				local far = dummy(P, 600, 0, {awake = true})
				local enemy = dummy(AGGRO, 300, 300)
				DummyCast.target(enemy, "A2S6", 1, "creepthunderbolt", friend)
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(friend, FourCC("BPSE")) > 0 end, 2), "setup: ally not stunned")
				local before = landed(friend, enemy)
				castNow(hero, "A2H4", "roar")
				AT_Check(AT_WaitUntil(function() return SkillMarks.get(friend, "rallied") ~= nil end, 2), "Rallying Verse did not reach the ally")
				AT_Equal(GetUnitAbilityLevel(friend, FourCC("BPSE")), 0, "the stun was removed")
				local bonus, duration = Herald.rally(level)
				local after = landed(friend, enemy)
				AT_Log("INFO A2H4 level " .. level .. ": ally hit " .. string.format("%.1f -> %.1f", before, after))
				AT_Check(near(after, before * (1 + bonus), 0.05), "rallied ally deals x " .. (1 + bonus))
				AT_Equal(SkillMarks.get(far, "rallied"), nil, "ally at 600 rallied")
				AT_Wait(duration + 0.2)
				AT_Check(near(landed(friend, enemy), before, 0.05), "bonus over")
			end)
		end
	end)

	AT_Test("tier2_herald_object_data", function()
		withHero("H00Q", function(hero)
			local want = HeroStatsTemplate.stats("H00Q", 2, GetHeroLevel(hero))
			AT_Check(GetHeroAgi(hero, false) > GetHeroInt(hero, false), "Herald AGI " .. GetHeroAgi(hero, false) .. " not above INT " .. GetHeroInt(hero, false))
			AT_Equal(GetHeroAgi(hero, false), want.AGI, "Herald AGI at " .. GetHeroLevel(hero))
			for level = 1, 5 do
				AT_Check(near(abilityReal(hero, "A2H1", "Owk3", level), 0, 0.001), "Ambush stock backstab 0 at " .. level)
				AT_Check(near(abilityReal(hero, "A2H1", "Owk2", level), 0.20 + 0.10 * level, 0.001), "Ambush speed at " .. level)
				AT_Check(near(abilityReal(hero, "A2H2", "Oae1", level), 0.06 + 0.02 * level, 0.001), "War Song move speed at " .. level)
				AT_Check(near(abilityReal(hero, "A2H3", "Eev1", level), 0, 0.001), "Lethal Precision evasion 0 at " .. level)
			end
		end)
	end)

	-- Sniper
	AT_Test("balance_skill_A2N1_piercing_shot", function()
		local row = SkillScaling.row("A2N1")
		for level = 1, 2 do
			withHero("H00W", function(hero)
				learn(hero, "A2N1", level)
				local line = {dummy(AGGRO, 300), dummy(AGGRO, 500, 40), dummy(AGGRO, 700, -40)}
				local off = dummy(AGGRO, 500, 300)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castPoint(hero, "A2N1", "carrionswarm", GetUnitX(line[1]), GetUnitY(line[1]))
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, line[3]) >= 1 end, 3), "the third enemy on the line was not hit")
				AT_Wait(1.0)
				for i = 1, 3 do
					local got = hits(since, hero, line[i])
					local want = expected * Sniper.falloff(i)
					AT_Log("INFO A2N1 level " .. level .. " enemy " .. i .. ": " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", formula " .. string.format("%.1f", want))
					AT_Equal(#got, 1, "one hit on enemy " .. i .. " (stock swarm damage is 0)")
					AT_Check(near(sum(got), want), "enemy " .. i .. ": " .. sum(got) .. ", expected " .. want)
					AT_Equal(got[1].kind, Damage.PHYSICAL, "physical")
				end
				AT_Equal(#hits(since, hero, off), 0, "enemy 300 off the line hit")
			end)
		end
	end)

	AT_Test("balance_skill_A2N2_fall_back", function()
		local row = SkillScaling.row("A2N2")
		for level = 1, 2 do
			withHero("H00W", function(hero)
				learn(hero, "A2N2", level)
				fixedAttack(hero, 50)
				local near1 = dummy(AGGRO, 150)
				local far = dummy(AGGRO, 450, 200)
				local x0, y0 = GetUnitX(hero), GetUnitY(hero)
				local since = #events
				castPoint(hero, "A2N2", "rainoffire", x0 - 350, y0)
				AT_Check(AT_WaitUntil(function() return Sniper.empowered(hero) end, 2), "Fall Back did not fire")
				AT_Wait(0.5)
				local dx, dy = GetUnitX(hero) - (x0 - 350), GetUnitY(hero) - y0
				AT_Log("INFO A2N2 level " .. level .. ": landed " .. string.format("%.0f", math.sqrt(dx * dx + dy * dy)) .. " from the point")
				AT_Check(math.sqrt(dx * dx + dy * dy) < 60, "the Sniper did not reach the point")
				AT_Check(GetUnitAbilityLevel(near1, FourCC("Bslo")) > 0, "enemy at the start not slowed")
				AT_Equal(GetUnitAbilityLevel(far, FourCC("Bslo")), 0, "enemy 500 away slowed")
				attacksOn(hero, near1, 1, 6)
				AT_Wait(0.2)
				local bonus = hits(since, hero, near1, false)
				local expected = SkillScaling.amount(hero, row, level)
				AT_Log("INFO A2N2 level " .. level .. ": bonus " .. string.format("%.1f", sum(bonus)) .. ", formula " .. string.format("%.1f", expected))
				AT_Equal(#bonus, 1, "one empowered bonus")
				AT_Check(near(sum(bonus), expected), "Fall Back bonus " .. sum(bonus) .. ", formula " .. expected)
				AT_Check(not Sniper.empowered(hero), "empowerment spent")
				PauseUnit(near1, false)
				AT_Wait(2.2)
				AT_Equal(GetUnitAbilityLevel(near1, FourCC("Bslo")), 0, "slow over after 2 s")
			end)
		end
	end)

	AT_Test("balance_skill_A2N3_hawk_companion", function()
		local row = SkillScaling.row("A2N3")
		withHero("H00W", function(hero)
			learn(hero, "A2N3", 1)
			local enemy = dummy(AGGRO, 450)
			local armor = BlzGetUnitArmor(enemy)
			castNow(hero, "A2N3", "spiritwolf")
			AT_Check(AT_WaitUntil(function() return Sniper.hawkOf(hero) ~= nil end, 2), "no hawk")
			local hawk = Sniper.hawkOf(hero)
			AT_Equal(GetUnitTypeId(hawk), FourCC("n2N1"), "hawk type")
			AT_Check(GetUnitAbilityLevel(hawk, FourCC("Avul")) > 0, "hawk invulnerable")
			local since = #events
			IssueTargetOrder(hero, "attack", enemy)
			AT_WaitUntil(function() return #hits(since, hero, enemy, true) >= 1 end, 4, 0.05)
			IssueImmediateOrder(hero, "stop")
			PauseUnit(hero, true)
			local per = SkillScaling.amount(hero, row, 1)
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy, false) >= 4 end, 15), "the hawk did not hit 4 times: " .. #hits(since, hero, enemy, false))
			local scripted = hits(since, hero, enemy, false)
			AT_Log("INFO A2N3: " .. #scripted .. " hawk hits of " .. string.format("%.1f", scripted[1].amount) .. ", formula " .. string.format("%.1f", per) .. ", armor " .. BlzGetUnitArmor(enemy))
			AT_Check(near(scripted[1].amount, per, 0.5), "first hawk hit " .. scripted[1].amount .. ", formula " .. per)
			local shredded = per * (2 - 0.94 ^ Sniper.shredMax(1))
			for _, e in ipairs(scripted) do
				AT_Check(e.amount > per - 0.5 and e.amount < shredded + 0.5 and e.kind == Damage.PHYSICAL, "hawk hit " .. e.amount .. ", formula " .. per .. " up to " .. shredded .. " on shredded armor")
			end
			AT_Equal(#hits(since, hawk, enemy, true), 0, "the hawk's own hit landed with damage")
			AT_Check(near(BlzGetUnitArmor(enemy), armor - Sniper.shredMax(1), 0.01), "armor shred capped at 3: " .. BlzGetUnitArmor(enemy))
			PauseUnit(hero, false)
			KillUnit(hawk)
			AT_Wait(Sniper.SHRED_TIME + 0.3)
			AT_Check(near(BlzGetUnitArmor(enemy), armor, 0.01), "armor back 6 s after the last hit: " .. BlzGetUnitArmor(enemy))
		end)
	end)

	AT_Test("sniper_hawk_forgets_target_after_death", function()
		withHero("H00W", function(hero)
			learn(hero, "A2N3", 1)
			local x, y = T.remoteSpot()
			local enemy = dummy(AGGRO, 450)
			castNow(hero, "A2N3", "spiritwolf")
			AT_Check(AT_WaitUntil(function() return Sniper.hawkOf(hero) ~= nil end, 2), "no hawk")
			local since = #events
			IssueTargetOrder(hero, "attack", enemy)
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy, false) >= 1 end, 10), "the hawk never hit the Sniper's target")
			local petShow = udg_PetShow[1]
			SetUnitInvulnerable(hero, false)
			KillUnit(hero)
			AT_Check(not UnitAlive(hero), "the Sniper did not die")
			AT_Check(AT_WaitUntil(function() return Sniper.hawkOf(hero) == nil end, 2), "the hawk outlived the Sniper")
			SetUnitX(enemy, x - 2000)
			SetUnitY(enemy, y)
			AT_Wait(1.0)
			AT_Check(ReviveHero(hero, x, y, false), "ReviveHero refused")
			Respawn.revived(hero)
			udg_PetShow[1] = petShow
			SetUnitInvulnerable(hero, true)
			IssueImmediateOrder(hero, "stop")
			since = #events
			castNow(hero, "A2N3", "spiritwolf")
			AT_Check(AT_WaitUntil(function() return Sniper.hawkOf(hero) ~= nil end, 2), "no hawk after the revive")
			local hawk = Sniper.hawkOf(hero)
			local attacked = false
			for _ = 1, 40 do
				attacked = attacked or GetUnitCurrentOrder(hawk) == OrderId("attack")
				AT_Wait(0.1)
			end
			local dx, dy = GetUnitX(hawk) - GetUnitX(hero), GetUnitY(hawk) - GetUnitY(hero)
			AT_Log("INFO hawk after the revive: " .. string.format("%.0f", math.sqrt(dx * dx + dy * dy)) .. " from the Sniper")
			AT_Check(not attacked, "the new hawk was sent at the enemy remembered from before the death")
			AT_Equal(#hits(since, hero, enemy, false), 0, "the new hawk hit the old target")
			AT_Check(UnitAlive(enemy), "the enemy died")
			AT_Check(dx * dx + dy * dy < Sniper.HAWK_LEASH * Sniper.HAWK_LEASH, "the hawk left the Sniper")
		end)
	end)

	AT_Test("tier2_sniper_object_data", function()
		withHero("H00W", function(hero)
			AT_Check(GetHeroAgi(hero, false) > GetHeroInt(hero, false), "Sniper AGI above INT at 45: " .. GetHeroAgi(hero, false) .. " / " .. GetHeroInt(hero, false))
			for level = 1, 5 do
				AT_Check(near(abilityReal(hero, "A2N1", "Ucs1", level), 0, 0.001), "Piercing Shot stock damage 0 at " .. level)
				AT_Check(near(abilityReal(hero, "A2N1", "Ucs3", level), 1000, 0.01), "Piercing Shot distance at " .. level)
			end
			AT_Check(near(abilityReal(hero, "A2N4", "Slo1", 1), 0.4, 0.001), "Fall Back slow 40 %")
		end)
	end)

	-- Damned
	AT_Test("balance_skill_A2M1_doom_brand", function()
		local row = SkillScaling.row("A2M1")
		for level = 1, 2 do
			withHero("H02L", function(hero)
				learn(hero, "A2M1", level)
				withFriendHero(hero, 200, 0, function(friend)
					local enemy = dummy(AGGRO, 450)
					local expected = SkillScaling.amount(hero, row, level)
					castTarget(hero, "A2M1", "doom", enemy)
					AT_Check(AT_WaitUntil(function() return SkillMarks.get(enemy, "doom_brand", hero) ~= nil end, 3), "no Doom Brand on the enemy")
					local since = #events
					Damage.deal(friend, enemy, 10, Damage.ELEMENTAL)
					Damage.deal(friend, enemy, 10, Damage.ELEMENTAL)
					Damage.deal(hero, enemy, 10, Damage.ELEMENTAL)
					local bonus = {}
					for _, e in ipairs(hits(since, hero, enemy)) do
						if near(e.amount, expected) then
							bonus[#bonus + 1] = e
						end
					end
					AT_Log("INFO A2M1 level " .. level .. ": " .. #bonus .. " bonuses of " .. string.format("%.1f", expected) .. " from 3 hits by 2 heroes")
					AT_Equal(#bonus, 2, "one bonus per distinct hero")
					AT_Equal(bonus[1].kind, Damage.ELEMENTAL, "elemental")
				end)
			end)
		end
	end)

	AT_Test("balance_skill_A2M2_drain_spirit", function()
		local row = SkillScaling.row("A2M2")
		for level = 1, 2 do
			withHero("H02L", function(hero)
				learn(hero, "A2M2", level)
				withFriendHero(hero, 200, 0, function(friend)
					SetWidgetLife(friend, 1000)
					local enemy = dummy(AGGRO, 450)
					local total = SkillScaling.amount(hero, row, level)
					local since, healsSince = #events, #T.heals
					castTarget(hero, "A2M2", "soulburn", enemy)
					AT_Check(AT_WaitUntil(function() return Damned.drainOf(hero) ~= nil end, 2), "Drain Spirit did not start")
					AT_Check(AT_WaitUntil(function() return Damned.drainOf(hero) == nil end, 6.5), "Drain Spirit still on after 6 s")
					local got = hits(since, hero, enemy)
					local healed, count = T.healsOn(healsSince, hero, friend)
					AT_Log("INFO A2M2 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", formula " .. string.format("%.1f", total) .. ", healed " .. string.format("%.1f", healed) .. " in " .. count)
					AT_Equal(#got, 5, "five ticks")
					AT_Check(near(sum(got), total, 1.0), "Drain Spirit total " .. sum(got) .. ", formula " .. total)
					AT_Equal(count, 5, "five heals on the injured hero")
					AT_Check(near(healed, sum(got), 1.0), "heals the damage dealt")
					since = #events
					castTarget(hero, "A2M2", "soulburn", enemy)
					AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "second drain did not tick")
					SetUnitPosition(hero, GetUnitX(enemy) - 900, GetUnitY(enemy))
					AT_Wait(0.3)
					AT_Equal(Damned.drainOf(hero), nil, "drain broken beyond 750")
					local ticks = #hits(since, hero, enemy)
					AT_Wait(1.5)
					AT_Equal(#hits(since, hero, enemy), ticks, "no tick after the break")
				end)
			end)
		end
	end)

	AT_Test("balance_skill_A2M3_wail", function()
		for level = 1, 2 do
			withHero("H02L", function(hero)
				learn(hero, "A2M3", level)
				local bait = dummy(P, 250, 0, {awake = true})
				local creep = dummy(AGGRO, 300, 0, {awake = true})
				fixedAttack(creep, 20)
				IssueTargetOrder(creep, "attack", bait)
				local fearTime, bonus = Damned.wail(level)
				local plain = landed(bait, creep)
				AT_Wait(1.0)
				local x0, y0 = GetUnitX(creep), GetUnitY(creep)
				local hx, hy = GetUnitX(hero), GetUnitY(hero)
				castNow(hero, "A2M3", "starfall")
				AT_Check(AT_WaitUntil(function() return Damned.feared(creep) end, 2), "the creep was not feared")
				local since = #events
				AT_Wait(fearTime - 0.3)
				local d0 = (x0 - hx) ^ 2 + (y0 - hy) ^ 2
				local d1 = (GetUnitX(creep) - hx) ^ 2 + (GetUnitY(creep) - hy) ^ 2
				AT_Log("INFO A2M3 level " .. level .. ": creep moved from " .. string.format("%.0f to %.0f", math.sqrt(d0), math.sqrt(d1)) .. " from the Damned")
				AT_Check(d1 > d0 + 100 * 100, "the creep did not run away")
				AT_Equal(#hits(since, creep, bait, true), 0, "a feared creep landed an attack")
				local wailed = landed(bait, creep)
				AT_Check(near(wailed, plain * (1 + bonus), 0.05), "wailed creep takes x " .. (1 + bonus) .. ": " .. wailed .. " vs " .. plain)
				AT_Wait(0.6)
				AT_Check(not Damned.feared(creep), "fear over")
				AT_Wait(Damned.WAIL_TIME - fearTime)
				AT_Check(near(landed(bait, creep), plain, 0.05), "damage bonus over after 5 s")
			end)
		end
	end)

	AT_Test("tier2_damned_object_data", function()
		T.withHero("H02L", 45, function(hero)
			AT_Check(BlzGetUnitMaxMana(hero) < 5000, "Damned base mana fixed: " .. BlzGetUnitMaxMana(hero))
			for level = 1, 5 do
				AT_Check(near(abilityReal(hero, "A2M3", "aare", level), 400, 0.01), "Wail radius at " .. level)
			end
		end)
	end)
end

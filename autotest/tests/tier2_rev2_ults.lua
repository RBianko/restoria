do
	local T = Tier2Test
	local P, AGGRO, events, heals = T.P, T.AGGRO, T.events, T.heals
	local dummy, learn, ready, hits, sum, near = T.dummy, T.learn, T.ready, T.hits, T.sum, T.near

	local finishAt = {}
	Cast.on(function(event, state)
		if event == "finish" then
			finishAt[state.id] = Clock.now()
		end
	end)

	local function withUlt(code, ult, level, fn)
		T.withHero(code, Ultimates.LEVELS[level], function(hero)
			BlzSetUnitMaxMana(hero, 1000)
			SetUnitState(hero, UNIT_STATE_MANA, 1000)
			Ultimates.set(hero, level)
			AT_Equal(GetUnitAbilityLevel(hero, FourCC(ult)), level, ult .. " level")
			fn(hero)
		end)
	end

	local function numbers(hero, code, level, cooldown, mana)
		local id = FourCC(code)
		AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), cooldown, 0.01), code .. " cooldown at " .. level .. ": " .. BlzGetUnitAbilityCooldown(hero, id, level - 1))
		AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), mana, code .. " mana at " .. level)
	end

	local function castNow(hero, code, order)
		IssueImmediateOrder(hero, "stop")
		ready(hero, code)
		AT_Check(IssueImmediateOrder(hero, order), code .. ": '" .. order .. "' rejected")
	end

	local function castPoint(hero, code, order, x, y)
		ready(hero, code)
		AT_Check(IssuePointOrder(hero, order, x, y), code .. ": '" .. order .. "' rejected")
	end

	local function castTarget(hero, code, order, target)
		ready(hero, code)
		AT_Check(IssueTargetOrder(hero, order, target), code .. ": '" .. order .. "' rejected")
	end

	local function eventOn(since, source, target)
		for i = since + 1, #events do
			if events[i].source == source and events[i].target == target and not events[i].isAttack then
				return events[i]
			end
		end
		return nil
	end

	local function landed(source, target)
		local since = #events
		Damage.deal(source, target, 100, Damage.ELEMENTAL)
		local e = eventOn(since, source, target)
		return e and e.amount or -1
	end

	local function abilityReal(unit, code, field, level)
		local id = FourCC(code)
		local added = GetUnitAbilityLevel(unit, id) == 0 and UnitAddAbility(unit, id)
		local value = BlzGetAbilityRealLevelField(BlzGetUnitAbility(unit, id), ConvertAbilityRealLevelField(FourCC(field)), level - 1)
		if added then
			UnitRemoveAbility(unit, id)
		end
		return value
	end

	local function each(list, fn)
		for i = 1, #list do
			fn(list[i])
		end
	end

	-- Overlord
	AT_Test("balance_skill_A2O4_plague_nova", function()
		local row = SkillScaling.row("A2O4")
		for level = 1, 3 do
			withUlt("H003", "A2O4", level, function(hero)
				numbers(hero, "A2O4", level, ({90, 80, 70})[level], 200)
				local inside = dummy(AGGRO, 450)
				local outside = dummy(AGGRO, 650)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castNow(hero, "A2O4", "roar")
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, inside) >= 1 end, row.castTime + 2.5), "no plague tick")
				AT_Check(SkillMarks.get(inside, "plague", hero) ~= nil and SkillMarks.get(outside, "plague") == nil, "plague on the enemy within 500 only")
				local first = hits(since, hero, inside)[1]
				AT_Check(near(first.amount, expected / 10, 0.2), "tick " .. first.amount .. ", formula / 10 " .. expected / 10)
				AT_Equal(first.kind, Damage.ELEMENTAL, "elemental")
				if level == 1 then
					AT_Wait(Overlord.PLAGUE_TIME)
					local got = hits(since, hero, inside)
					AT_Log("INFO A2O4 level 1: " .. #got .. " ticks, " .. string.format("%.1f", sum(got)) .. ", formula " .. string.format("%.1f", expected))
					AT_Equal(#got, 10, "ten ticks")
					AT_Check(near(sum(got), expected, 1.0), "Plague Nova total " .. sum(got) .. ", formula " .. expected)
				end
				AT_Equal(#hits(since, hero, outside), 0, "enemy at 650 hit")
			end)
		end
	end)

	AT_Test("tier2_overlord_plague_death_heals", function()
		withUlt("H003", "A2O4", 1, function(hero)
			SetWidgetLife(hero, GetUnitState(hero, UNIT_STATE_MAX_LIFE) * 0.5)
			BlzSetUnitWeaponBooleanField(hero, UNIT_WEAPON_BF_ATTACKS_ENABLED, 0, false)
			local victim = dummy(AGGRO, 300, 0, {maxLife = 50})
			local survivor = dummy(AGGRO, -300)
			local since = #heals
			castNow(hero, "A2O4", "roar")
			AT_Check(AT_WaitUntil(function() return not UnitAlive(victim) end, SkillScaling.row("A2O4").castTime + 3), "the plague did not kill the weak enemy")
			AT_Wait(0.1)
			local list = {}
			for i = since + 1, #heals do
				if heals[i].source == hero and heals[i].target == hero then
					list[#list + 1] = heals[i]
				end
			end
			local share = BlzGetUnitMaxHP(hero) * Overlord.PLAGUE_HEAL
			AT_Log("INFO A2O4 death heal: " .. #list .. " heals, first " .. tostring(list[1] and list[1].amount) .. ", 5 % of max HP " .. share)
			AT_Equal(#list, 1, "one heal for one plagued death")
			AT_Check(list[1] ~= nil and near(list[1].amount, share, 0.5), "heal = 5 % of max HP")
			AT_Check(UnitAlive(survivor), "survivor alive")
			KillUnit(survivor)
			AT_Wait(0.1)
			local after = 0
			for i = since + 1, #heals do
				if heals[i].target == hero then
					after = after + 1
				end
			end
			AT_Equal(after, 2, "a second plagued death heals again")
		end)
	end)

	-- Warcrafter
	AT_Test("balance_skill_A2W6_war_drums", function()
		local buff = FourCC("B8W1")
		for level = 1, 3 do
			withUlt("H2W0", "A2W6", level, function(hero)
				numbers(hero, "A2W6", level, 90, 150)
				local ally = dummy(P, 600, 0, {awake = true})
				local far = dummy(P, 1100, 0, {awake = true})
				local enemy = dummy(AGGRO, -400)
				local speed = GetUnitMoveSpeed(ally)
				local plain = landed(ally, enemy)
				local attack, move, damage = ({0.25, 0.30, 0.35})[level], ({0.15, 0.18, 0.21})[level], Warcrafter.drumsDamage(level)
				AT_Check(near(abilityReal(ally, "A2W7", "Blo1", level), attack, 0.001), "attack speed field at " .. level)
				AT_Check(near(abilityReal(ally, "A2W7", "Blo2", level), move, 0.001), "move speed field at " .. level)
				SetUnitInvulnerable(hero, false)
				local cast = Clock.now()
				castNow(hero, "A2W6", "roar")
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(ally, buff) > 0 end, 2), "no War Drums buff on the ally at 600")
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, buff) > 0 end, 1), "no War Drums buff on the Warcrafter")
				AT_Equal(GetUnitAbilityLevel(far, buff), 0, "ally at 1100 buffed")
				AT_Equal(GetUnitAbilityLevel(enemy, buff), 0, "enemy buffed")
				local fast = GetUnitMoveSpeed(ally)
				local drummed = landed(ally, enemy)
				AT_Log("INFO A2W6 level " .. level .. ": move " .. speed .. " -> " .. fast .. ", hit " .. plain .. " -> " .. drummed)
				AT_Check(near(fast, speed * (1 + move), 1.0), "move speed x " .. (1 + move))
				AT_Check(near(drummed, plain * (1 + damage), 0.05), "damage x " .. (1 + damage))
				if level == 1 then
					AT_Wait(Warcrafter.DRUMS_TIME - (Clock.now() - cast) + 0.5)
					AT_Equal(GetUnitAbilityLevel(ally, buff), 0, "buff over after 12 s")
					AT_Check(near(landed(ally, enemy), plain, 0.05), "damage bonus over after 12 s")
				end
			end)
		end
	end)

	-- The Seer
	AT_Test("balance_skill_A2E5_maelstrom", function()
		local row = SkillScaling.row("A2E5")
		local buff = FourCC("B8E1")
		for level = 1, 3 do
			withUlt("H00S", "A2E5", level, function(hero)
				numbers(hero, "A2E5", level, 90, 175)
				AT_Check(near(abilityReal(hero, "A2E5", "aare", level), 400, 0.01), "radius at " .. level)
				local a = dummy(AGGRO, 500, 100)
				local b = dummy(AGGRO, 500, -100)
				local out = dummy(AGGRO, 950, 0)
				local px, py = GetUnitX(a), GetUnitY(a) - 100
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castPoint(hero, "A2E5", "blizzard", px, py)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, a) + #hits(since, hero, b) >= 1 end, row.castTime + 2), "no zap")
				local zap = hits(since, hero, a)[1] or hits(since, hero, b)[1]
				AT_Check(near(zap.amount, expected, 0.5), "zap " .. zap.amount .. ", formula " .. expected)
				AT_Equal(zap.kind, Damage.ELEMENTAL, "elemental")
				if level == 1 then
					AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(a, buff) > 0 end, 2), "no Maelstrom slow buff")
					local slowed, default = GetUnitMoveSpeed(a), GetUnitDefaultMoveSpeed(a)
					AT_Log("INFO A2E5 slow: " .. default .. " -> " .. slowed)
					AT_Check(near(slowed, default * 0.70, 1.0), "slowed 30 %")
					AT_Equal(GetUnitAbilityLevel(out, buff), 0, "enemy at 450 from the point slowed")
					AT_Wait(Seer.MAELSTROM_TIME)
					local zaps = #hits(since, hero, a) + #hits(since, hero, b)
					local static = Seer.static(a, hero) + Seer.static(b, hero)
					AT_Log("INFO A2E5 level 1: " .. zaps .. " zaps (" .. #hits(since, hero, a) .. " / " .. #hits(since, hero, b) .. "), Static " .. static)
					AT_Equal(zaps, 12, "two zaps per second for 6 s")
					AT_Check(static >= 2, "every zap adds Static")
					AT_Equal(#hits(since, hero, out), 0, "enemy outside zapped")
					AT_Check(Seer.maelstromOf(hero) == nil, "Maelstrom over")
					AT_Equal(GetUnitAbilityLevel(a, buff), 0, "slow removed at the end")
				else
					Zones.stop(Seer.maelstromOf(hero))
				end
			end)
		end
	end)

	-- Rider
	AT_Test("balance_skill_A2R4_whirlwind", function()
		local row = SkillScaling.row("A2R4")
		for level = 1, 3 do
			withUlt("H00N", "A2R4", level, function(hero)
				numbers(hero, "A2R4", level, ({90, 80, 70})[level], 120)
				local duration = abilityReal(hero, "A2R4", "ahdu", level)
				AT_Check(near(duration, 4 + level, 0.01), "spin " .. duration .. " s at " .. level)
				local inside = dummy(AGGRO, 200)
				local outside = dummy(AGGRO, 450)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castNow(hero, "A2R4", "roar")
				AT_Check(AT_WaitUntil(function() return Rider.whirling(hero) end, 2), "Whirlwind did not start")
				local started = Clock.now()
				if level == 1 then
					AT_Wait(1.0)
					local x0, y0 = GetUnitX(hero), GetUnitY(hero)
					AT_Check(IssuePointOrder(hero, "move", x0, y0 + 100), "move order refused while spinning")
					AT_Wait(1.0)
					local moved = math.abs(GetUnitY(hero) - y0)
					AT_Log("INFO A2R4 moved " .. string.format("%.0f", moved) .. " while spinning")
					AT_Check(moved > 50, "the Rider did not move while spinning")
					local attackSince = #events
					IssueTargetOrder(hero, "attack", inside)
					AT_Check(AT_WaitUntil(function() return #hits(attackSince, hero, inside, true) >= 1 end, 3, 0.05), "the Rider did not attack while spinning")
					IssueImmediateOrder(hero, "stop")
					SetUnitInvulnerable(hero, false)
					local elemental = landed(outside, hero)
					AT_Log("INFO A2R4 spinning: magic immune " .. tostring(IsUnitType(hero, UNIT_TYPE_MAGIC_IMMUNE)) .. ", an elemental 100 lands " .. elemental)
					AT_Check(not IsUnitType(hero, UNIT_TYPE_MAGIC_IMMUNE) and elemental > 0, "an elemental hit on the spinning Rider must land")
					SetUnitInvulnerable(hero, true)
				end
				AT_Wait(duration - (Clock.now() - started) + 0.7)
				AT_Check(not Rider.whirling(hero), "Whirlwind still pulsing")
				local got = hits(since, hero, inside)
				AT_Log("INFO A2R4 level " .. level .. ": " .. #got .. " pulses, first " .. tostring(got[1] and got[1].amount) .. ", formula " .. string.format("%.1f", expected))
				AT_Equal(#got, Rider.whirlPulses(duration), "pulse count (a stock hit would add more)")
				each(got, function(e)
					AT_Check(near(e.amount, expected, 0.5) and e.kind == Damage.PHYSICAL, "pulse " .. e.amount .. " " .. e.kind)
				end)
				AT_Equal(#hits(since, hero, outside), 0, "enemy at 450 hit")
			end)
		end
	end)

	-- Sorcerer
	AT_Test("balance_skill_A2S5_meteor", function()
		local row = SkillScaling.row("A2S5")
		local id = FourCC("A2S5")
		for level = 1, 3 do
			withUlt("H00U", "A2S5", level, function(hero)
				numbers(hero, "A2S5", level, ({90, 80, 70})[level], 200)
				AT_Check(near(abilityReal(hero, "A2S5", "aare", level), 350, 0.01), "radius at " .. level)
				BlzSetUnitWeaponBooleanField(hero, UNIT_WEAPON_BF_ATTACKS_ENABLED, 0, false)
				local a = dummy(AGGRO, 500, 0, {awake = true})
				local leaver = dummy(AGGRO, 500, 150)
				local out = dummy(AGGRO, 900, 0)
				local px, py = GetUnitX(a), GetUnitY(a)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				finishAt[id] = nil
				castPoint(hero, "A2S5", "blizzard", px, py)
				AT_Check(AT_WaitUntil(function() return finishAt[id] ~= nil end, row.castTime + 2, 0.02), "no Meteor cast")
				AT_Equal(Sorcerer.attunement(hero), Sorcerer.FIRE, "attuned to Fire")
				AT_Wait(0.75)
				AT_Equal(#hits(since, hero, a), 0, "hit before the meteor landed")
				SetUnitPosition(leaver, px, py + 700)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, a) >= 1 end, 2, 0.02), "Meteor did not land")
				local delay = Clock.now() - finishAt[id]
				local got = hits(since, hero, a)
				AT_Log("INFO A2S5 level " .. level .. ": landed after " .. string.format("%.2f", delay) .. " s, " .. string.format("%.1f", got[1].amount) .. ", formula " .. string.format("%.1f", expected))
				AT_Check(delay > 1.35 and delay < 1.75, "lands 1.5 s after the cast finishes")
				AT_Check(near(got[1].amount, expected, 0.5), "Meteor " .. got[1].amount .. ", formula " .. expected)
				AT_Equal(#hits(since, hero, leaver), 0, "an enemy that walked out was hit")
				AT_Equal(#hits(since, hero, out), 0, "enemy at 400 hit")
				AT_Check(AT_WaitUntil(function() return IsUnitType(a, UNIT_TYPE_STUNNED) or GetUnitAbilityLevel(a, FourCC("BPSE")) > 0 end, 1.0, 0.05), "no stun")
				AT_Check(near(abilityReal(hero, "A2S7", "ahdu", 1), 1.5, 0.01), "stun 1.5 s")
				if level == 1 then
					PauseUnit(a, true)
					AT_Check(Zones.covering(a, "meteor_fire") ~= nil, "no burning ground under the enemy")
					AT_Wait(Sorcerer.METEOR_BURN_TIME + 0.3)
					local burns = hits(since, hero, a)
					local burnTotal = sum(burns) - got[1].amount
					AT_Log("INFO A2S5 burn: " .. (#burns - 1) .. " ticks, " .. string.format("%.1f", burnTotal))
					AT_Equal(#burns - 1, Sorcerer.METEOR_BURN_TICKS, "burn ticks")
					AT_Check(near(burnTotal, expected * Sorcerer.METEOR_BURN, 1.0), "burning ground = 25 %")
					AT_Equal(#hits(since, hero, leaver), 0, "the leaver burned")
				end
			end)
		end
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

	AT_Test("balance_skill_A2H6_final_crescendo", function()
		for level = 1, 3 do
			withUlt("H00Q", "A2H6", level, function(hero) noRandomCrits(function()
				numbers(hero, "A2H6", level, ({90, 80, 70})[level], 120)
				learn(hero, "A2H2", 2)
				learn(hero, "A2H3", 1)
				learn(hero, "A2H4", 1)
				BlzSetUnitBaseDamage(hero, 60, 0)
				BlzSetUnitDiceNumber(hero, 1, 0)
				BlzSetUnitDiceSides(hero, 1, 0)
				local footman = dummy(P, 100, 150, {awake = true})
				local enemy = dummy(AGGRO, 120)
				SetUnitInvulnerable(enemy, true)
				local function attacks(count)
					local before = #events
					SetUnitInvulnerable(enemy, false)
					IssueTargetOrder(hero, "attack", enemy)
					AT_WaitUntil(function() return #hits(before, hero, enemy, true) >= count end, 10, 0.05)
					IssueImmediateOrder(hero, "stop")
					SetUnitInvulnerable(enemy, true)
					return hits(before, hero, enemy, true)
				end
				local plain = attacks(1)[1].amount
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(footman, FourCC("B2H1")) > 0 end, 3), "no War Song on the ally")
				local default, song = GetUnitDefaultMoveSpeed(footman), GetUnitMoveSpeed(footman)
				castNow(hero, "A2H6", "berserk")
				AT_Check(AT_WaitUntil(function() return Herald.finaleLeft(hero) > 0 end, 2), "Final Crescendo did not start")
				local started = Clock.now()
				AT_Check(GetUnitAbilityLevel(hero, FourCC("B8H1")) > 0, "no Final Crescendo buff")
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2H5")), 2, "Crescendo copy at the War Song level")
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2H7")), 2, "finale copy at the War Song level")
				AT_Check(SkillMarks.get(footman, "rallied", hero) ~= nil and SkillMarks.get(hero, "rallied", hero) ~= nil, "Rallying Verse did not fire")
				SkillMarks.remove(hero, "rallied", hero)
				AT_Check(AT_WaitUntil(function()
					return GetUnitAbilityLevel(footman, FourCC("B2H2")) > 0 and GetUnitAbilityLevel(footman, FourCC("B8H2")) > 0
				end, 3), "the ally lacks the two extra War Song buffs")
				local tripled = GetUnitMoveSpeed(footman)
				AT_Log("INFO A2H6 level " .. level .. ": ally move " .. default .. " -> War Song " .. song .. " -> finale " .. tripled)
				AT_Check(near(tripled - default, 3 * (song - default), 2.0), "War Song tripled")
				local multiplier = CombatStats.CRIT_BASE + Stats.get(hero, "critDamage")
				AT_Check(math.abs(multiplier - (1.60 + 0.003 * GetHeroAgi(hero, true))) < 0.001, "finale crit x (1.6 + 0.003 x AGI) as before: " .. multiplier)
				each(attacks(3), function(e)
					AT_Check(near(e.amount, plain * multiplier, 0.5), "attack " .. e.amount .. " is not a crit of " .. plain)
				end)
				local left = Herald.finaleLeft(hero)
				AT_Check(near(left + (Clock.now() - started), ({10, 12, 14})[level], 0.6), "lasts " .. ({10, 12, 14})[level] .. " s")
				if level == 1 then
					AT_Wait(left + 0.3)
					AT_Equal(Herald.finaleLeft(hero), 0, "finale over")
					AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2H7")), 0, "finale copy removed")
					AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2H5")), 0, "Crescendo copy removed")
					AT_Check(near(attacks(1)[1].amount, plain, 0.5), "plain attacks after the finale")
				end
			end) end)
		end
	end)

	-- Sniper
	AT_Test("balance_skill_A2N5_deadeye", function()
		local row = SkillScaling.row("A2N5")
		for level = 1, 3 do
			withUlt("H00W", "A2N5", level, function(hero)
				numbers(hero, "A2N5", level, ({60, 50, 40})[level], 100)
				AT_Check(near(abilityReal(hero, "A2N5", "aran", level), 1800, 0.01), "range at " .. level)
				local target = dummy(AGGRO, 600)
				BlzSetUnitArmor(target, 50)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castTarget(hero, "A2N5", "thunderbolt", target)
				AT_Check(AT_WaitUntil(function() return Sniper.aimOf(hero) ~= nil end, 2), "no aim")
				local aimed = Clock.now()
				AT_Wait(1.0)
				AT_Equal(#hits(since, hero, target), 0, "shot before the aim ended")
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, target) >= 1 end, 2), "no shot")
				local got = hits(since, hero, target)
				AT_Log("INFO A2N5 level " .. level .. ": shot after " .. string.format("%.2f", Clock.now() - aimed) .. " s, " .. string.format("%.1f", got[1].amount) .. " on armor 50, formula " .. string.format("%.1f", expected))
				AT_Equal(#got, 1, "one shot")
				AT_Check(near(got[1].amount, expected, 0.5), "Deadeye ignores armor: " .. got[1].amount .. ", formula " .. expected)
				AT_Check(Sniper.aimOf(hero) == nil, "aim line left")
				if level == 1 then
					since = #events
					castTarget(hero, "A2N5", "thunderbolt", target)
					AT_Check(AT_WaitUntil(function() return Sniper.aimOf(hero) ~= nil end, 2), "no second aim")
					AT_Wait(0.4)
					IssuePointOrder(hero, "move", GetUnitX(hero) - 200, GetUnitY(hero))
					AT_Wait(2.0)
					AT_Equal(#hits(since, hero, target), 0, "a broken aim fired")
					AT_Check(Sniper.aimOf(hero) == nil, "aim line left after the break")
				end
			end)
		end
	end)

	-- Damned
	AT_Test("balance_skill_A2M4_requiem", function()
		local buff = FourCC("B8M1")
		for level = 1, 3 do
			withUlt("H02L", "A2M4", level, function(hero)
				numbers(hero, "A2M4", level, ({90, 80, 70})[level], 175)
				local bait = dummy(P, 250, 0, {awake = true})
				local creep = dummy(AGGRO, 300, 0, {awake = true})
				BlzSetUnitBaseDamage(creep, 20, 0)
				IssueTargetOrder(creep, "attack", bait)
				local boss = dummy(AGGRO, -400, 0, {awake = true})
				local far = dummy(AGGRO, -750, 0)
				local isBoss = Boss.isBoss
				Boss.isBoss = function(u) return u == boss or isBoss(u) end
				local ok, err = pcall(function()
					local bonus = Damned.requiem(level)
					local plain, plainBoss = landed(bait, creep), landed(bait, boss)
					castNow(hero, "A2M4", "roar")
					AT_Check(AT_WaitUntil(function() return Damned.feared(creep) end, 2, 0.05), "the creep was not feared")
					local cast = Clock.now()
					AT_Check(not Damned.feared(boss), "the boss was feared")
					AT_Check(SkillMarks.get(far, "requiem") == nil, "enemy at 750 marked")
					local doomed, doomedBoss = landed(bait, creep), landed(bait, boss)
					AT_Log("INFO A2M4 level " .. level .. ": creep " .. plain .. " -> " .. doomed .. ", boss " .. plainBoss .. " -> " .. doomedBoss)
					AT_Check(near(doomed, plain * (1 + bonus), 0.05) and near(doomedBoss, plainBoss * (1 + bonus), 0.05), "damage taken x " .. (1 + bonus))
					AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(boss, buff) > 0 end, 1.5), "no Requiem slow on the boss")
					AT_Check(near(GetUnitMoveSpeed(boss), GetUnitDefaultMoveSpeed(boss) * 0.70, 1.0), "slowed 30 %: " .. GetUnitMoveSpeed(boss))
					AT_Wait(Damned.REQUIEM_FEAR - (Clock.now() - cast) + 0.5)
					AT_Check(not Damned.feared(creep), "fear lasts 2 s")
					if level == 1 then
						AT_Wait(Damned.REQUIEM_TIME - (Clock.now() - cast) + 0.5)
						AT_Check(near(landed(bait, boss), plainBoss, 0.05), "bonus over after 8 s")
						AT_Equal(GetUnitAbilityLevel(boss, buff), 0, "slow over after 8 s")
					end
				end)
				Boss.isBoss = isBoss
				if not ok then
					error(err, 0)
				end
			end)
		end
	end)
end

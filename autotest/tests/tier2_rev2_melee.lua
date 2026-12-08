do
	local T, A = Tier2Test, Tier2TestA
	local P, AGGRO, events, heals = T.P, T.AGGRO, T.events, T.heals
	local withHero, dummy, learn, ready, hits, sum, near = T.withHero, T.dummy, T.learn, T.ready, T.hits, T.sum, T.near
	local castTarget, castPoint, castNow, sturdy, fixedAttack, attackTimes, eventOn, healsTo, field =
		A.castTarget, A.castPoint, A.castNow, A.sturdy, A.fixedAttack, A.attackTimes, A.eventOn, A.healsTo, A.field
	local TODAY_WARDEN_ATTACK = 37
	local WARDEN_HP, WARDEN_MANA = 1, 60

	local function fact(key, value)
		AT_Log("FACT " .. key .. " = " .. tostring(value))
	end

	local avoidedLog = {}
	Damage.onAvoided(function(e)
		avoidedLog[#avoidedLog + 1] = {source = e.source, target = e.target, kind = e.avoided}
	end)

	local lifeAround = {}
	Damage.onBefore(function(e)
		if e.isAttack and e.source ~= nil then
			lifeAround[#lifeAround + 1] = {source = e.source, before = GetWidgetLife(e.source)}
		end
	end)
	Damage.onAfter(function(e)
		local last = lifeAround[#lifeAround]
		if e.isAttack and last ~= nil and last.source == e.source and last.after == nil then
			last.after, last.amount = GetWidgetLife(e.source), e.amount
		end
	end)

	local function cooldown(hero)
		return BlzGetUnitAttackCooldown(hero, 0)
	end

	AT_Test("fact_hero_base_damage_setter", function()
		withHero("H001", 1, function(hero)
			local g0 = BlzGetUnitBaseDamage(hero, 0)
			BlzSetUnitBaseDamage(hero, g0, 0)
			local g1 = BlzGetUnitBaseDamage(hero, 0)
			fact("hero H001 STR " .. GetHeroStr(hero, true) .. ": BlzGetUnitBaseDamage, then after BlzSetUnitBaseDamage(get)", g0 .. " -> " .. g1)
			SetHeroStr(hero, 13, true)
			local odd = BlzGetUnitBaseDamage(hero, 0)
			SetHeroStr(hero, 14, true)
			local even = BlzGetUnitBaseDamage(hero, 0)
			fact("same hero at STR 13 / 14", odd .. " / " .. even)
			AT_Equal(g1, g0, "the setter takes the getter's value back unchanged")
			AT_Equal(even - odd, 1, "the primary bonus is floor(0.5 x STR)")
		end)
	end)

	-- Fallen
	local function wrath(hero, on)
		IssueImmediateOrder(hero, on and "immolation" or "unimmolation")
		AT_Check(AT_WaitUntil(function() return Fallen.inWrath(hero) == on end, 2), "Wrath stance " .. tostring(on))
		AT_Wait(0.3)
	end

	AT_Test("tier2_fallen_wrath_speed_and_self_hit", function()
		for level = 1, 2 do
			withHero("H000", 45, function(hero)
				sturdy(hero)
				SetUnitInvulnerable(hero, false)
				BlzSetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
				fixedAttack(hero, 99)
				learn(hero, "A2F2", level)
				local cd0, ms0 = cooldown(hero), GetUnitMoveSpeed(hero)
				wrath(hero, true)
				AT_Log("INFO A2F2 level " .. level .. " Wrath: cooldown " .. cd0 .. " -> " .. cooldown(hero) .. ", move " .. ms0 .. " -> " .. GetUnitMoveSpeed(hero))
				AT_Check(near(cooldown(hero), cd0 / (1 + Fallen.wrathSpeed(level)), 0.01), "Wrath attack speed")
				AT_Check(near(GetUnitMoveSpeed(hero), ms0 * (1 + Fallen.wrathMove(level)), 0.5), "Wrath move speed")
				local target = dummy(AGGRO, 120)
				SetWidgetLife(hero, 50000)
				local got = attackTimes(hero, target, 1)[1].amount
				local around = lifeAround[#lifeAround]
				AT_Check(around.source == hero and around.amount == got, "life around the attack not recorded")
				local lost = around.before - around.after
				AT_Log("INFO A2F2 level " .. level .. " self-hit: attack " .. string.format("%.1f", got) .. ", life lost " .. string.format("%.1f", lost))
				AT_Check(near(lost, got * Fallen.selfHit(level), 0.5), "Wrath self-hit share")
				SetWidgetLife(hero, 2)
				attackTimes(hero, target, 2)
				AT_Check(UnitAlive(hero) and GetWidgetLife(hero) >= 1, "the self-hit took him below 1 HP: " .. GetWidgetLife(hero))
				wrath(hero, false)
				AT_Check(near(cooldown(hero), cd0, 0.01) and near(GetUnitMoveSpeed(hero), ms0, 0.5), "speeds back in Ward")
				SetWidgetLife(hero, 50000)
				local enemy = dummy(AGGRO, 600)
				local since, healSince = #events, #heals
				Damage.deal(enemy, hero, 100, Damage.PHYSICAL)
				local landed = eventOn(since, enemy, hero).amount
				local healed = healsTo(healSince, hero, hero)
				AT_Log("INFO A2F2 level " .. level .. " Ward: landed " .. string.format("%.2f", landed) .. ", heal " .. string.format("%.2f", healed[1] and healed[1].amount or -1))
				AT_Equal(#healed, 1, "one Ward heal")
				AT_Check(near(healed[1].amount, landed * Fallen.wardLeech(level), 0.01), "Ward heals its share of the landed hit")
			end)
		end
	end)

	AT_Test("tier2_fallen_soul_buffs", function()
		withHero("H000", 45, function(hero)
			sturdy(hero)
			fixedAttack(hero, 99)
			learn(hero, "A2F4", 1)
			local target = dummy(AGGRO, 120)
			local plain = attackTimes(hero, target, 1)[1].amount
			local cd0, ms0 = cooldown(hero), GetUnitMoveSpeed(hero)
			PauseUnit(hero, true)
			for i = 1, 2 do
				Damage.deal(hero, dummy(AGGRO, 250, 100 * i, {maxLife = 50}), 200, Damage.PHYSICAL)
			end
			AT_Wait(0.3)
			AT_Equal(Fallen.souls(hero), 2, "two souls")
			local mark = SkillMarks.get(hero, "fallen_soul")
			AT_Check(near(mark.expires - Clock.now(), 60, 0.5), "souls last 60 s: " .. (mark.expires - Clock.now()))
			AT_Check(near(cooldown(hero), cd0 / 1.02, 0.01) and near(GetUnitMoveSpeed(hero), ms0 * 1.02, 0.5), "two souls: +2 % attack and move speed")
			PauseUnit(hero, false)
			local souled = attackTimes(hero, target, 1)[1].amount
			AT_Log("INFO A2F4 attack " .. string.format("%.2f -> %.2f", plain, souled) .. ", cooldown " .. cd0 .. " -> " .. cooldown(hero))
			AT_Check(near(souled, plain * 1.02, 0.05), "two souls: +2 % attack damage")
			PauseUnit(hero, true)
			local life = Fallen.SOUL_LIFE
			Fallen.SOUL_LIFE = 1.0
			Damage.deal(hero, dummy(AGGRO, 250, -100, {maxLife = 50}), 200, Damage.PHYSICAL)
			Fallen.SOUL_LIFE = life
			AT_Wait(0.2)
			AT_Equal(Fallen.souls(hero), 3, "a third soul")
			AT_Wait(1.3)
			AT_Equal(Fallen.souls(hero), 0, "all souls faded with the newest")
			AT_Check(near(cooldown(hero), cd0, 0.01) and near(GetUnitMoveSpeed(hero), ms0, 0.5), "speeds back after the souls")
			PauseUnit(hero, false)
		end)
	end)

	AT_Test("balance_skill_A2F5_deathless_rage", function()
		AT_Check(Fallen.RAGE_DURATION[1] == 8 and Fallen.RAGE_DURATION[2] == 9 and Fallen.RAGE_DURATION[3] == 10, "rage lasts 8 / 9 / 10 s")
		for level = 1, 3 do
			withHero("H000", 60, function(hero)
				sturdy(hero)
				SetUnitInvulnerable(hero, false)
				BlzSetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
				Ultimates.set(hero, level)
				AT_Check(near(field(hero, "A2F5", "acdn", level), ({120, 105, 90})[level], 0.01), "cooldown at " .. level)
				local enemy = dummy(AGGRO, 600)
				local since = #events
				Damage.deal(enemy, hero, 100, Damage.ELEMENTAL)
				local factor = eventOn(since, enemy, hero).amount / 100
				local saved = Fallen.RAGE_DURATION[level]
				Fallen.RAGE_DURATION[level] = 2.0
				castNow(hero, "A2F5", "roar")
				local started = AT_WaitUntil(function() return Fallen.raging(hero) end, 2, 0.05)
				Fallen.RAGE_DURATION[level] = saved
				AT_Check(started, "Deathless Rage did not start")
				SetWidgetLife(hero, 1000)
				local healSince = #heals
				Damage.deal(enemy, hero, 5000, Damage.ELEMENTAL)
				AT_Check(UnitAlive(hero) and near(GetWidgetLife(hero), 1, 0.01), "life held at 1: " .. GetWidgetLife(hero))
				Damage.deal(enemy, hero, 300, Damage.ELEMENTAL)
				AT_Check(UnitAlive(hero) and near(GetWidgetLife(hero), 1, 0.01), "still at 1")
				AT_Check(AT_WaitUntil(function() return not Fallen.raging(hero) end, 3, 0.1), "rage did not end")
				AT_Wait(0.1)
				local healed = healsTo(healSince, hero, hero)
				local expected = 5300 * factor * Fallen.RAGE_HEAL[level]
				AT_Log("INFO A2F5 level " .. level .. ": heal-back " .. string.format("%.1f", healed[1] and healed[1].amount or -1) .. ", expected " .. string.format("%.1f", expected))
				AT_Equal(#healed, 1, "one heal-back")
				AT_Check(near(healed[1].amount, expected, 1), "heal-back share of the damage taken")
			end)
		end
	end)

	-- Soul Warden
	local function warden(level, fn)
		withHero("H00X", level, function(hero)
			BlzSetUnitMaxMana(hero, 1000)
			Professions.grantSkills(hero)
			HeroPassives.refresh(hero)
			fn(hero)
		end)
	end

	local function setAgi(hero, value)
		SetHeroAgi(hero, value, true)
		HeroPassives.refresh(hero)
	end

	local function expectedBase(hero)
		return math.floor(SoulWarden.PRIMAL_SHARE * (GetHeroStr(hero, true) + GetHeroAgi(hero, true) + GetHeroInt(hero, true)))
	end

	AT_Test("tier2_soul_warden_primal_balance_attack", function()
		local x, y = T.remoteSpot()
		local fresh = CreateUnit(P, FourCC("H00X"), x, y, 0)
		SetHeroLevel(fresh, 40, false)
		AT_Log("INFO H00X level 40 without items: HP " .. BlzGetUnitMaxHP(fresh) .. ", mana " .. BlzGetUnitMaxMana(fresh) .. ", INT " .. GetHeroInt(fresh, true))
		local life, mana = BlzGetUnitMaxHP(fresh), BlzGetUnitMaxMana(fresh)
		RemoveUnit(fresh)
		local s = HeroStatsTemplate.stats("H00X", 2, 40)
		AT_Equal(life, WARDEN_HP + 15 * s.STR, "level-40 HP from the tier-2 STR template (" .. s.STR .. " STR x 15 + " .. WARDEN_HP .. ")")
		AT_Equal(mana, WARDEN_MANA + 5 * s.INT, "level-40 mana from the template (" .. s.INT .. " INT x 5 + " .. WARDEN_MANA .. ")")
		warden(40, function(hero)
			AT_Equal(BlzGetUnitIntegerField(hero, UNIT_IF_PRIMARY_ATTRIBUTE), 2, "Wrath's primary attribute is INT")
			AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2U4")), 1, "Primal Balance granted")
			local attack = Stats.attackDamage(hero)
			local expected = math.floor(SoulWarden.PRIMAL_SHARE * (s.STR + s.AGI + s.INT)) + 1
			AT_Log("INFO H00X level 40: STR/AGI/INT " .. GetHeroStr(hero, true) .. "/" .. GetHeroAgi(hero, true) .. "/" .. GetHeroInt(hero, true)
				.. ", base " .. BlzGetUnitBaseDamage(hero, 0) .. ", attack " .. attack .. " (template " .. expected .. ", before the stat template " .. TODAY_WARDEN_ATTACK .. "), HP " .. BlzGetUnitMaxHP(hero) .. ", mana " .. BlzGetUnitMaxMana(hero))
			AT_Equal(BlzGetUnitBaseDamage(hero, 0), expectedBase(hero), SoulWarden.PRIMAL_SHARE .. " attack per STR, AGI and INT point")
			AT_Check(math.abs(attack - expected) <= 0.1 * expected, "level-40 attack within 10 % of " .. expected .. ": " .. attack)
			local it = CreateItem(FourCC("I03E"), GetUnitX(hero), GetUnitY(hero))
			Items.bind(it, P)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "the Warden refused I03E")
			AT_Wait(0.1)
			AT_Equal(BlzGetUnitBaseDamage(hero, 0), expectedBase(hero), "recomputed when an item adds STR, AGI and INT")
			RemoveItem(it)
			AT_Wait(1.2)
			AT_Equal(BlzGetUnitBaseDamage(hero, 0), expectedBase(hero), "recomputed after the item leaves")
			SetHeroInt(hero, GetHeroInt(hero, false) + 7, true)
			AT_Wait(1.2)
			AT_Equal(BlzGetUnitBaseDamage(hero, 0), expectedBase(hero), "the 1 s tick follows an INT change")
		end)
	end)

	AT_Test("tier2_soul_warden_mode_switch", function()
		warden(45, function(hero)
			local str = GetHeroStr(hero, true)
			AT_Equal(SoulWarden.mode(hero), "bear", "STR above AGI")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("B6U1")) > 0 end, 3), "no Bear mode buff")
			local cd0 = cooldown(hero)
			SetHeroAgi(hero, str + 10, true)
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("A2U7")) > 0 end, 2), "the 1 s tick did not switch to Wolf")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("B6U2")) > 0 and GetUnitAbilityLevel(hero, FourCC("B6U1")) == 0 end, 4), "Wolf mode buff not shown alone")
			AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2U6")), 0, "Bear aura removed")
			AT_Check(near(cooldown(hero), cd0 / (1 + SoulWarden.wolfSpeed(1)), 0.01), "Wolf: +10 % attack speed: " .. cooldown(hero))
			setAgi(hero, str)
			AT_Equal(SoulWarden.mode(hero), "bear", "STR equal to AGI is Bear")
			AT_Check(GetUnitAbilityLevel(hero, FourCC("A2U6")) > 0 and near(cooldown(hero), cd0, 0.01), "back to Bear, speed back")
		end)
	end)

	AT_Test("balance_passive_A2U4_primal_balance", function()
		warden(45, function(hero)
			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 100000)
			SetWidgetLife(hero, 100000)
			local source = dummy(AGGRO, 100, 0, {awake = true})
			BlzSetUnitBaseDamage(source, 100, 0)
			BlzSetUnitDiceNumber(source, 1, 0)
			BlzSetUnitDiceSides(source, 1, 0)
			IssueTargetOrder(source, "attack", hero)
			local random = CombatStats.random
			-- The amount the next attack landed, 0 and "dodge" when it was avoided.
			local function hitOnce(value)
				CombatStats.random = function() return value end
				local since, sinceAvoided = #events, #avoidedLog
				local found, kind = nil, nil
				AT_WaitUntil(function()
					for i = sinceAvoided + 1, #avoidedLog do
						if avoidedLog[i].target == hero and avoidedLog[i].source == source then
							found, kind = 0, avoidedLog[i].kind
							return true
						end
					end
					for i = since + 1, #events do
						if events[i].target == hero and events[i].source == source and events[i].isAttack then
							found = events[i].amount
							return true
						end
					end
					return false
				end, 6, 0.1)
				return found, kind
			end
			local ok, err = pcall(function()
				local block = SoulWarden.block(GetHeroStr(hero, true))
				AT_Check(near(Stats.get(hero, "blockChance"), 0.25, 0.0001), "Bear block chance at level 1: " .. Stats.get(hero, "blockChance"))
				AT_Check(near(Stats.get(hero, "blockAmount"), block, 0.0001), "Bear block amount " .. Stats.get(hero, "blockAmount"))
				AT_Equal(Stats.get(hero, "dodge"), 0, "no dodge in Bear mode")
				local plain, blocked = hitOnce(0.99), hitOnce(0.00)
				AT_Log("INFO A2U4 Bear: plain " .. tostring(plain) .. ", blocked " .. tostring(blocked) .. ", block " .. block)
				AT_Check(plain ~= nil and blocked ~= nil, "no attack events")
				AT_Check(near(plain - blocked, block, 0.05), "Bear blocks 20 + 0.25 x STR")
				AT_Check(near(hitOnce(0.2499), blocked, 0.05) and near(hitOnce(0.2501), plain, 0.05), "Bear blocks on a roll under 25 % only")
				setAgi(hero, GetHeroStr(hero, true) + 20)
				AT_Equal(Stats.get(hero, "blockChance"), 0, "no block in Wolf mode")
				AT_Check(near(Stats.get(hero, "dodge"), 0.08, 0.0001), "Wolf dodge at level 1: " .. Stats.get(hero, "dodge"))
				local dodged, kind = hitOnce(0.0799)
				local landed, landedKind = hitOnce(0.0801)
				AT_Log("INFO A2U4 Wolf: dodged " .. tostring(dodged) .. " (" .. tostring(kind) .. "), landed " .. tostring(landed))
				AT_Check(dodged == 0 and kind == "dodge", "Wolf dodges an attack on a roll under 8 %")
				AT_Check(landed ~= nil and landed > 0 and landedKind == nil, "Wolf does not dodge on a roll over 8 %")
			end)
			CombatStats.random = random
			SetUnitInvulnerable(hero, true)
			if not ok then
				error(err, 0)
			end
		end)
	end)

	AT_Test("tier2_soul_warden_leap_wolf_rend", function()
		warden(45, function(hero)
			setAgi(hero, GetHeroStr(hero, true) + 20)
			AT_Equal(SoulWarden.mode(hero), "wolf", "Wolf mode")
			local row = SkillScaling.row("A2U1")
			AT_Check(near(SkillScaling.amount(hero, row, 1), (130 + 1.1 * GetHeroAgi(hero, true)) * (1 + Stats.get(hero, "spellPower")), 0.01), "S is AGI in Wolf mode")
			local enemy = dummy(AGGRO, 450)
			local other = dummy(AGGRO, 600, 300)
			local since = #events
			castPoint(hero, "A2U1", "earthquake", GetUnitX(enemy), GetUnitY(enemy))
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "Spirit Leap did not land")
			AT_Wait(0.2)
			AT_Check(SkillMarks.get(enemy, "spirit_rend", hero) ~= nil and SkillMarks.get(enemy, "spirit_bound") == nil, "Wolf leap rends, no bind")
			local mark = SkillMarks.get(enemy, "spirit_rend", hero)
			AT_Check(near(mark.expires - Clock.now(), 6, 0.5), "Rend lasts 6 s")
			since = #events
			Damage.deal(hero, enemy, 100, Damage.ELEMENTAL)
			Damage.deal(other, enemy, 100, Damage.ELEMENTAL)
			local fromWarden, fromOther = eventOn(since, hero, enemy).amount, eventOn(since, other, enemy).amount
			AT_Log("INFO A2U1 Rend: from the Warden " .. fromWarden .. ", from another " .. fromOther)
			AT_Check(near(fromWarden, 100 * (1 + SoulWarden.rendBonus(1)), 0.05) and near(fromOther, 100, 0.05), "Rend: +15 % from the Warden only")
		end)
	end)

	local function speedLine(hero, label)
		AT_Log(string.format("INFO A2U1 speed %s: live %.1f, default %.1f, A2U4 %.1f, all deltas %.1f, form %s, mode %s, Bslo %d",
			label, GetUnitMoveSpeed(hero), GetUnitDefaultMoveSpeed(hero), UnitDeltas.get(hero, "A2U4", "moveSpeed"),
			UnitDeltas.total(hero, "moveSpeed"), tostring(SoulWarden.inForm(hero)), SoulWarden.mode(hero),
			GetUnitAbilityLevel(hero, FourCC("Bslo"))))
	end

	-- A passive refresh inside the leap stands in for the 1 s tick landing there.
	local function leaps(hero, label, count)
		local x, y = T.remoteSpot()
		for i = 1, count do
			castPoint(hero, "A2U1", "earthquake", x + (i % 2 == 1 and 150 or -150), y)
			for step = 1, 6 do
				AT_Wait(0.1)
				if step == 2 then
					HeroPassives.refresh(hero)
				end
				speedLine(hero, label .. " leap " .. i .. " +" .. string.format("%.1f", step * 0.1))
			end
		end
		AT_Wait(2.0)
		speedLine(hero, label .. " 2 s after the leaps")
	end

	AT_Test("tier2_soul_warden_leap_keeps_move_speed", function()
		warden(45, function(hero)
			local str, agi = GetHeroStr(hero, false), GetHeroAgi(hero, false)
			local function mode(wolf, form)
				SetHeroAgi(hero, wolf and str + 20 or agi, true)
				HeroPassives.refresh(hero)
				if form then
					castNow(hero, "A2U3", "berserk")
					AT_Check(AT_WaitUntil(function() return SoulWarden.inForm(hero) end, 2), "Spirit Form did not start")
				end
				AT_Wait(1.2)
			end
			local cases = {{"bear", false, false}, {"wolf", true, false}, {"wolf form", true, true}, {"bear form", false, true}}
			for _, case in ipairs(cases) do
				mode(case[2], case[3])
				local before = GetUnitMoveSpeed(hero)
				speedLine(hero, case[1] .. " before")
				leaps(hero, case[1], 3)
				AT_Check(near(GetUnitMoveSpeed(hero), before, 1.0), case[1] .. ": move speed " .. GetUnitMoveSpeed(hero) .. " after the leaps, " .. before .. " before")
			end
			mode(true, true)
			local free = GetUnitMoveSpeed(hero)
			SetUnitInvulnerable(hero, false)
			local slower = dummy(AGGRO, 0, 400)
			AT_Check(DummyCast.target(slower, "Aslo", 1, "slow", hero), "slow order rejected")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("Bslo")) > 0 end, 2, 0.1), "no Bslo on the Warden")
			AT_Wait(0.2)
			local slowed = GetUnitMoveSpeed(hero)
			speedLine(hero, "wolf form slowed before")
			AT_Check(slowed < free, "the slow did not lower the speed: " .. slowed .. " of " .. free)
			leaps(hero, "wolf form slowed", 3)
			if GetUnitAbilityLevel(hero, FourCC("Bslo")) > 0 then
				AT_Check(near(GetUnitMoveSpeed(hero), slowed, 1.0), "slowed: move speed " .. GetUnitMoveSpeed(hero) .. " after the leaps, " .. slowed .. " before")
			else
				AT_Log("INFO A2U1 the slow ran out before the slowed check")
			end
			UnitRemoveAbility(hero, FourCC("Bslo"))
			AT_Wait(0.3)
			speedLine(hero, "wolf form slow removed")
			AT_Check(near(GetUnitMoveSpeed(hero), free, 1.0), "after the slow: move speed " .. GetUnitMoveSpeed(hero) .. ", " .. free .. " before it")
			SetUnitInvulnerable(hero, true)
		end)
	end)

	local function along(cx, cy, angle, d)
		return cx + d * Cos(angle), cy + d * Sin(angle)
	end

	local function terrainWalkable(x, y)
		return not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
	end

	local function lineOpen(cx, cy, angle, from, to, walkable)
		walkable = walkable or Dash.walkable
		for d = from, to, 8 do
			if not walkable(along(cx, cy, angle, d)) then
				return false
			end
		end
		return true
	end

	-- Lines through (cx, cy) open at both ends and blocked in the middle, as the check (Dash.walkable by default) sees them.
	local function crossings(cx, cy, reach, core, walkable)
		local out = {}
		for i = 0, 7 do
			local a = i * bj_PI / 8
			local ends = lineOpen(cx, cy, a, -reach, -core - 8, walkable) and lineOpen(cx, cy, a, core + 8, reach, walkable)
			if ends and not lineOpen(cx, cy, a, -core, core, walkable) then
				out[#out + 1] = a
			end
		end
		return out
	end

	local function itemProbe(x, y)
		local it = CreateItem(FourCC("I03E"), x, y)
		SetItemPosition(it, x, y)
		local dx, dy = GetItemX(it) - x, GetItemY(it) - y
		RemoveItem(it)
		return math.sqrt(dx * dx + dy * dy)
	end

	-- Returns how far past (cx, cy) along the angle the hero landed: below 0 is the near side.
	local function leapAcross(hero, cx, cy, angle, reach, label)
		local sx, sy = along(cx, cy, angle, -reach)
		SetUnitX(hero, sx)
		SetUnitY(hero, sy)
		IssueImmediateOrder(hero, "stop")
		AT_Wait(0.1)
		castPoint(hero, "A2U1", "earthquake", along(cx, cy, angle, reach))
		local flew = AT_WaitUntil(function() return GetUnitFlyHeight(hero) > 1 end, 2, 0.03)
		AT_WaitUntil(function() return GetUnitFlyHeight(hero) < 1 end, 2, 0.03)
		AT_Wait(0.1)
		local past = (GetUnitX(hero) - cx) * Cos(angle) + (GetUnitY(hero) - cy) * Sin(angle)
		AT_Log(string.format("INFO A2U1 %s: angle %.0f, from %.0f, %.0f, landed %.0f, %.0f, %.0f past the middle, flew %s",
			label, angle * bj_RADTODEG, sx, sy, GetUnitX(hero), GetUnitY(hero), past, tostring(flew)))
		return past
	end

	AT_Test("tier2_soul_warden_leap_stops_at_blockers", function()
		warden(45, function(hero)
			for _, def in ipairs(Chain.GATES) do
				local gate = Chain.gate(def.zone)
				AT_Check(gate ~= nil, def.type .. " gate not found")
				local wasOpen = Chain.isOpen(def.zone)
				ModifyGateBJ(bj_GATEOPERATION_CLOSE, gate)
				AT_Wait(0.1)
				local lines = crossings(def.x, def.y, 300, 200)
				local terrainLines = crossings(def.x, def.y, 300, 200, terrainWalkable)
				local probe = itemProbe(def.x, def.y)
				ModifyGateBJ(bj_GATEOPERATION_OPEN, gate)
				AT_Wait(0.1)
				local openLines = {}
				for i = 0, 7 do
					if lineOpen(def.x, def.y, i * bj_PI / 8, -300, 300) then
						openLines[#openLines + 1] = i * bj_PI / 8
					end
				end
				fact("closed gate " .. def.type .. ": lines blocked in the middle by IsTerrainPathable / by Dash.walkable / lines open with the gate open / item pushed from the centre",
					#terrainLines .. " / " .. #lines .. " / " .. #openLines .. " / " .. string.format("%.0f", itemProbe(def.x, def.y)) .. " open, " .. string.format("%.0f", probe) .. " closed")
				ModifyGateBJ(bj_GATEOPERATION_CLOSE, gate)
				AT_Wait(0.1)
				local angle = lines[1] or openLines[1]
				local ok, err = pcall(function()
					AT_Check(angle ~= nil, def.type .. ": no line through the gate")
					local past = leapAcross(hero, def.x, def.y, angle, 300, "closed " .. def.type)
					AT_Check(#lines > 0, def.type .. ": Dash.walkable does not see the closed gate")
					AT_Check(past < 0, def.type .. ": leapt over the closed gate, landed " .. string.format("%.0f", past) .. " past its middle")
				end)
				if wasOpen then
					ModifyGateBJ(bj_GATEOPERATION_OPEN, gate)
				end
				if not ok then
					error(err, 0)
				end
			end
			local blockers = {}
			EnumDestructablesInRect(GetWorldBounds(), nil, function()
				local d = GetEnumDestructable()
				local t = GetDestructableTypeId(d)
				if t == FourCC("YTpb") or t == FourCC("YTpc") then
					blockers[#blockers + 1] = {x = GetDestructableX(d), y = GetDestructableY(d), name = GetObjectName(t)}
				end
			end)
			local seen, blind, terrainSeen = 0, nil, 0
			for i = 1, math.min(#blockers, 400) do
				local b = blockers[i]
				local lines = crossings(b.x, b.y, 200, 100)
				if #crossings(b.x, b.y, 200, 100, terrainWalkable) > 0 then
					terrainSeen = terrainSeen + 1
				end
				if #lines > 0 then
					seen = seen + 1
					local past = leapAcross(hero, b.x, b.y, lines[1], 200, "blocker " .. b.name .. " " .. seen)
					AT_Check(past < 0, "leapt over a pathing blocker at " .. string.format("%.0f, %.0f", b.x, b.y) .. ", landed " .. string.format("%.0f", past) .. " past it")
					if seen >= 3 then
						break
					end
				elseif blind == nil and lineOpen(b.x, b.y, 0, -200, 200) then
					blind = b
				end
			end
			fact("placed YTpb/YTpc, and of those tried the ones with a line blocked in the middle by Dash.walkable / by IsTerrainPathable", #blockers .. ", " .. seen .. " / " .. terrainSeen)
			if seen == 0 and blind ~= nil then
				local past = leapAcross(hero, blind.x, blind.y, 0, 200, "blocker Dash.walkable reads open")
				fact("leap over a blocker IsTerrainPathable reads open: landed past it by", string.format("%.0f", past))
			end
			AT_Check(seen > 0, "Dash.walkable sees no placed pathing blocker")
		end)
	end)

	AT_Test("tier2_soul_warden_maul_modes", function()
		warden(45, function(hero)
			local row = SkillScaling.row("A2U2")
			local bearTarget = dummy(AGGRO, 120, 0, {awake = true})
			castTarget(hero, "A2U2", "parasite", bearTarget)
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(bearTarget, FourCC("BPSE")) > 0 end, 2, 0.05), "Bear Maul did not stun")
			AT_Wait(0.7)
			AT_Equal(GetUnitAbilityLevel(bearTarget, FourCC("BPSE")), 0, "stun gone after 0.5 s")
			setAgi(hero, GetHeroStr(hero, true) + 20)
			local plainTarget = dummy(AGGRO, 120, 60)
			local rentTarget = dummy(AGGRO, 120, -60)
			local maul = SkillScaling.amount(hero, row, 1)
			local since = #events
			castTarget(hero, "A2U2", "parasite", plainTarget)
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, plainTarget) >= 5 end, 6), "bleed ticks: " .. #hits(since, hero, plainTarget))
			local got = hits(since, hero, plainTarget)
			AT_Check(near(got[1].amount, maul, 0.5) and near(sum(got) - got[1].amount, maul * SoulWarden.BLEED_SHARE, 0.5), "Wolf Maul: hit, then 40 % over 4 ticks")
			AT_Equal(GetUnitAbilityLevel(plainTarget, FourCC("BPSE")), 0, "Wolf Maul does not stun")
			SkillMarks.add(rentTarget, "spirit_rend", {owner = hero, max = 1, duration = 6, data = {bonus = SoulWarden.rendBonus(1)}})
			since = #events
			castTarget(hero, "A2U2", "parasite", rentTarget)
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, rentTarget) >= 5 end, 6), "bleed ticks on the rent target")
			got = hits(since, hero, rentTarget)
			local rend = 1 + SoulWarden.rendBonus(1)
			AT_Log("INFO A2U2 Wolf: maul " .. string.format("%.1f", maul) .. ", on rent " .. string.format("%.1f", got[1].amount) .. " + bleed " .. string.format("%.1f", sum(got) - got[1].amount))
			AT_Check(near(got[1].amount, maul * rend, 0.5) and near(sum(got) - got[1].amount, maul * SoulWarden.BLEED_SHARE * SoulWarden.BLEED_RENT * rend, 0.5), "bleed x 1.5 on a rent target")
		end)
	end)

	AT_Test("tier2_soul_warden_spirit_form_wolf", function()
		warden(45, function(hero)
			setAgi(hero, GetHeroStr(hero, true) + 20)
			local cd0 = UnitDeltas.base(hero, "attackCooldown")
			local ms0 = GetUnitMoveSpeed(hero)
			local scale = BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE)
			local time = SoulWarden.FORM_TIME
			SoulWarden.FORM_TIME = 4.0
			local ok, err = pcall(function()
				castNow(hero, "A2U3", "berserk")
				AT_Check(AT_WaitUntil(function() return SoulWarden.inForm(hero) end, 2, 0.05), "Spirit Form did not start")
				AT_Check(near(cooldown(hero), cd0 / (1 + SoulWarden.wolfSpeed(1) + SoulWarden.FORM_WOLF_SPEED), 0.01), "Wolf form attack speed: " .. cooldown(hero))
				AT_Check(near(GetUnitMoveSpeed(hero), ms0 * (1 + SoulWarden.FORM_WOLF_MOVE), 0.5), "Wolf form move speed: " .. GetUnitMoveSpeed(hero))
				AT_Check(near(BlzGetUnitRealField(hero, UNIT_RF_SCALING_VALUE), scale, 0.01), "Wolf form keeps the model size")
				local target = dummy(AGGRO, 120)
				local healSince = #heals
				local got = attackTimes(hero, target, 1)[1].amount
				AT_Wait(0.05)
				local healed = healsTo(healSince, hero, hero)
				AT_Check(#healed >= 1 and near(healed[1].amount, got * SoulWarden.formLifesteal(1), 0.05), "Wolf form lifesteal 15 %")
				AT_Check(AT_WaitUntil(function() return not SoulWarden.inForm(hero) end, 5), "form did not end")
				AT_Wait(0.2)
				AT_Check(near(cooldown(hero), cd0 / (1 + SoulWarden.wolfSpeed(1)), 0.01) and near(GetUnitMoveSpeed(hero), ms0, 0.5), "speeds back after the form")
			end)
			SoulWarden.FORM_TIME = time
			if not ok then
				error(err, 0)
			end
		end)
	end)

	AT_Test("balance_skill_A2U5_spirit_beast", function()
		AT_Check(SoulWarden.BEAST_DURATION[1] == 20 and SoulWarden.BEAST_DURATION[3] == 30, "beasts last 20 / 25 / 30 s")
		warden(60, function(hero)
			Ultimates.set(hero, 1)
			AT_Check(near(field(hero, "A2U5", "acdn", 1), 120, 0.01), "cooldown 120")
			castNow(hero, "A2U5", "spiritwolf")
			AT_Check(AT_WaitUntil(function() return #SoulWarden.beastsOf(hero) > 0 end, 2, 0.05), "no beast in Bear mode")
			local bears = SoulWarden.beastsOf(hero)
			AT_Equal(#bears, 1, "one bear")
			local bear = bears[1]
			AT_Equal(GetUnitTypeId(bear), FourCC(SoulWarden.BEAR), "bear type")
			AT_Equal(BlzGetUnitMaxHP(bear), 1500 + 15 * GetHeroStr(hero, true), "bear HP 1500 + 15 x STR")
			local creep = dummy(AGGRO, 0, 600, {awake = true})
			SetUnitPosition(creep, GetUnitX(bear) + 250, GetUnitY(bear))
			IssueImmediateOrder(creep, "holdposition")
			AT_Wait(0.2)
			AT_Check(GetUnitCurrentOrder(creep) ~= 851983, "the creep attacks before the taunt")
			AT_Check(AT_WaitUntil(function() return GetUnitCurrentOrder(creep) == 851983 end, 4, 0.1), "the bear did not taunt the creep")
			Ultimates.set(hero, 2)
			setAgi(hero, GetHeroStr(hero, true) + 20)
			castNow(hero, "A2U5", "spiritwolf")
			AT_Check(AT_WaitUntil(function() return #SoulWarden.beastsOf(hero) == 2 end, 2, 0.05), "no wolves in Wolf mode")
			AT_Wait(0.3)
			AT_Check(not UnitAlive(bear), "the bear is gone after a new cast")
			local expected = 40 + 0.4 * GetHeroAgi(hero, true)
			for _, wolf in ipairs(SoulWarden.beastsOf(hero)) do
				AT_Equal(GetUnitTypeId(wolf), FourCC(SoulWarden.WOLF), "wolf type")
				AT_Log("INFO A2U5 wolf attack " .. Stats.attackDamage(wolf) .. ", formula " .. expected)
				AT_Check(near(Stats.attackDamage(wolf), expected, 0.5), "wolf attack 40 + 0.4 x AGI")
			end
		end)
	end)
end

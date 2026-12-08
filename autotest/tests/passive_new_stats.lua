do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local R = StatPanelRules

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
		events[#events + 1] = {target = e.target, isAttack = e.isAttack}
	end)
	local avoided = {}
	Damage.onAvoided(function(e)
		avoided[#avoided + 1] = {target = e.target, kind = e.avoided}
	end)

	local spawned = {}
	local originalRandom = CombatStats.random

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.0001)
	end

	local function forceRolls(value)
		CombatStats.random = function()
			return value
		end
	end

	local function professionOf(id)
		for _, row in ipairs(Professions.list) do
			if row.id == id then
				return row
			end
		end
		AT_Check(false, "no profession " .. id)
	end

	-- The hero is player 1's own hero (Stats and the stat panel read only that one); whatever hero holds the slot at the end is removed.
	local function withHero(code, level, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		BlzSetUnitMaxMana(hero, 1000)
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		if StatPanel.isOpen(P) then
			StatPanel.hide(P)
		end
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		CombatStats.random = originalRandom
		for u in pairs(bonus) do
			bonus[u] = nil
		end
		for _, u in ipairs({current, hero}) do
			if u ~= nil and u ~= previous and GetUnitTypeId(u) ~= 0 then
				RemoveUnit(u)
			end
		end
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
		if not ok then
			error(err, 0)
		end
	end

	local function learn(hero, code, level)
		local id = FourCC(code)
		if GetUnitAbilityLevel(hero, id) == 0 then
			UnitAddAbility(hero, id)
		end
		SetUnitAbilityLevel(hero, id, level)
		AT_Equal(GetUnitAbilityLevel(hero, id), level, code .. " level")
	end

	local function panelRow(key)
		StatPanel.show(P)
		StatPanel.refresh(P)
		local model = StatPanel.model(P)
		AT_Check(model ~= nil, "no stat panel model")
		return R.find(model, key)
	end

	local function checkPanel(key, value, label)
		local row = panelRow(key)
		AT_Equal(row.text, R.percent(value), label .. ": " .. row.label .. " row")
		AT_Equal(row.green, value > 0, label .. ": " .. row.label .. " green")
	end

	local function otherUnit(owner, code, dx)
		local x, y = spot()
		local u = CreateUnit(owner, FourCC(code), x + dx, y, 0)
		spawned[#spawned + 1] = u
		return u
	end

	local function attacker(hero)
		local x, y = spot()
		local u = CreateUnit(AGGRO, FourCC("hfoo"), x + 90, y, 180)
		spawned[#spawned + 1] = u
		BlzSetUnitMaxHP(u, 1000000)
		SetWidgetLife(u, 1000000)
		BlzSetUnitBaseDamage(u, 20, 0)
		BlzSetUnitDiceNumber(u, 1, 0)
		BlzSetUnitDiceSides(u, 1, 0)
		BlzSetUnitAttackCooldown(u, 0.5, 0)
		BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_DAMAGE_POINT, 0, 0.1)
		BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_BACKSWING_POINT, 0, 0.1)
		IssueTargetOrder(u, "attack", hero)
		return u
	end

	local function avoidedSince(since, hero, kind)
		local n = 0
		for i = since + 1, #avoided do
			if avoided[i].target == hero and avoided[i].kind == kind then
				n = n + 1
			end
		end
		return n
	end

	local function landedSince(since, hero)
		local n = 0
		for i = since + 1, #events do
			if events[i].target == hero and events[i].isAttack then
				n = n + 1
			end
		end
		return n
	end

	-- Steel Armor A008: +1 % Parry per rank on the Knight, read by the common avoid rule, gone when the skill is.
	AT_Test("pns_steel_armor_parry", function()
		withHero("H00A", 20, function(hero)
			AT_Equal(Stats.get(hero, "parry"), 0, "no Parry before Steel Armor")
			checkPanel("parry", 0, "Knight without Steel Armor")
			for level = 1, 5 do
				learn(hero, "A008", level)
				AT_Check(near(Stats.get(hero, "parry"), 0.01 * level), "Steel Armor " .. level .. ": Parry " .. Stats.get(hero, "parry"))
				checkPanel("parry", 0.01 * level, "Steel Armor " .. level)
			end

			local mount = otherUnit(P, "hfoo", 200)
			learn(mount, "A008", 5)
			AT_Equal(Stats.get(mount, "parry"), 0, "a non-hero unit with Steel Armor")
			local other = otherUnit(P, "H00A", -200)
			learn(other, "A008", 5)
			AT_Equal(Stats.get(other, "parry"), 0, "a hero that is not the player's hero")

			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 1000000)
			SetWidgetLife(hero, 1000000)
			IssueImmediateOrder(hero, "holdposition")
			local melee = attacker(hero)
			forceRolls(0.0499)
			local since = #avoided
			AT_Check(AT_WaitUntil(function() return avoidedSince(since, hero, "parry") >= 2 end, 6, 0.05), "a roll under 5 % was not parried")
			AT_Equal(avoidedSince(since, hero, "dodge"), 0, "Steel Armor gives no dodge")
			forceRolls(0.0501)
			local sinceEvents = #events
			since = #avoided
			AT_Check(AT_WaitUntil(function() return landedSince(sinceEvents, hero) >= 2 end, 6, 0.05), "a roll over 5 % was parried")
			AT_Equal(avoidedSince(since, hero, "parry"), 0, "parried over 5 %")

			bonus[hero] = {parry = 0.60}
			local parry = Stats.get(hero, "parry")
			local _, capped = CombatStats.avoidChances(Stats.get(hero, "dodge"), parry)
			AT_Check(near(parry, 0.65) and near(capped, CombatStats.AVOID_CAP), "Steel Armor and item Parry add up under the cap: " .. parry .. " -> " .. capped)
			checkPanel("parry", CombatStats.AVOID_CAP, "Steel Armor 5 and +60 % Parry")
			forceRolls(0.5001)
			sinceEvents, since = #events, #avoided
			AT_Check(AT_WaitUntil(function() return landedSince(sinceEvents, hero) >= 2 end, 6, 0.05), "a roll over the 50 % cap was parried")
			AT_Equal(avoidedSince(since, hero, "parry"), 0, "parried over the cap")
			IssueImmediateOrder(melee, "stop")
			PauseUnit(melee, true)
			bonus[hero] = nil
			forceRolls(0.99)

			UnitRemoveAbility(hero, FourCC("A008"))
			AT_Equal(Stats.get(hero, "parry"), 0, "Steel Armor unlearned: no Parry")
			checkPanel("parry", 0, "Steel Armor unlearned")
		end)
	end)

	-- Knight -> Defender: Steel Armor's Parry, then Bulwark's alone (5 % from Steel Armor 2, 5.8 % from Steel Armor 5).
	AT_Test("pns_bulwark_parry_promotion", function()
		local defender = professionOf("defender")
		for _, case in ipairs({{steel = 2, bulwark = 1, parry = 0.05}, {steel = 5, bulwark = 2, parry = 0.058}}) do
			withHero("H00A", defender.minLevel, function(knight)
				learn(knight, "A008", case.steel)
				AT_Check(near(Stats.get(knight, "parry"), 0.01 * case.steel), "Knight with Steel Armor " .. case.steel)
				AT_Tier2QuestDone(knight, defender)
				local hero = Professions.swap(knight, defender)
				AT_Check(hero ~= nil and hero ~= knight and udg_HeroPlayer[1] == hero, "no Defender")
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A008")), 0, "the Defender holds no Steel Armor")
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A2D1")), case.bulwark, "Bulwark rank after Steel Armor " .. case.steel)
				local parry = Stats.get(hero, "parry")
				AT_Log("INFO pns_bulwark_parry_promotion: Steel Armor " .. case.steel .. " -> Bulwark " .. case.bulwark .. ", Parry " .. parry)
				AT_Check(near(parry, case.parry), "Defender Parry " .. parry .. ", expected " .. case.parry .. " (never the sum)")
				checkPanel("parry", case.parry, "Defender, Bulwark " .. case.bulwark)
				if case.steel == 5 then
					local steps = {0.050, 0.058, 0.065, 0.073, 0.080}
					for level = 1, 5 do
						learn(hero, "A2D1", level)
						AT_Check(near(Stats.get(hero, "parry"), steps[level]), "Bulwark " .. level .. ": Parry " .. Stats.get(hero, "parry"))
						checkPanel("parry", steps[level], "Bulwark " .. level)
					end
					UnitRemoveAbility(hero, FourCC("A2D1"))
					AT_Equal(Stats.get(hero, "parry"), 0, "Bulwark unlearned: no Parry")
					checkPanel("parry", 0, "Bulwark unlearned")
				end
			end)
		end
	end)
end

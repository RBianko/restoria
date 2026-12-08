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
		events[#events + 1] = {source = e.source, target = e.target, isAttack = e.isAttack, crit = e.crit}
	end)
	local avoided = {}
	Damage.onAvoided(function(e)
		avoided[#avoided + 1] = {target = e.target, kind = e.avoided}
	end)

	local castLog = {}
	Cast.on(function(event, state)
		castLog[#castLog + 1] = {event = event, caster = state.caster, id = state.id, time = state.time, at = Clock.now()}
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

	local function castOf(since, hero, event)
		for i = since + 1, #castLog do
			if castLog[i].caster == hero and castLog[i].event == event then
				return castLog[i]
			end
		end
		return nil
	end

	-- Ice Magic A01G: a 1.5 s Cast skill.
	local function iceMagic(hero, target)
		local id = FourCC("A01G")
		SetUnitState(hero, UNIT_STATE_MANA, 1000)
		BlzEndUnitAbilityCooldown(hero, id)
		local since = #castLog
		AT_Check(IssueTargetOrder(hero, "magicleash", target), "A01G order rejected")
		AT_Check(AT_WaitUntil(function() return castOf(since, hero, "finish") ~= nil end, 4, 0.02), "A01G cast did not finish")
		local start, finish = castOf(since, hero, "start"), castOf(since, hero, "finish")
		return start.time, finish.at - start.at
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

	-- Regeneration of Magic A018: +3 % Casting Speed per rank; a cast at rank 5 is measured against one without the skill.
	AT_Test("pns_magic_regen_casting_speed", function()
		withHero("H00H", 20, function(hero)
			AT_Equal(Stats.get(hero, "castingSpeed"), 0, "no Casting Speed before Regeneration of Magic")
			checkPanel("castingSpeed", 0, "Mage without Regeneration of Magic")
			for level = 1, 5 do
				learn(hero, "A018", level)
				AT_Check(near(Stats.get(hero, "castingSpeed"), 0.03 * level), "Regeneration of Magic " .. level .. ": " .. Stats.get(hero, "castingSpeed"))
				checkPanel("castingSpeed", 0.03 * level, "Regeneration of Magic " .. level)
			end
			local regen = BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, FourCC("A018")), ConvertAbilityRealLevelField(FourCC("Hab1")), 4)
			AT_Check(near(regen, 0.25, 0.001), "the mana regeneration stays: Hab1 level 5 " .. regen)
			local other = otherUnit(P, "hfoo", 200)
			learn(other, "A018", 5)
			AT_Equal(Stats.get(other, "castingSpeed"), 0, "a non-hero unit with Regeneration of Magic")

			learn(hero, "A01G", 1)
			local target = otherUnit(AGGRO, "hfoo", 300)
			BlzSetUnitMaxHP(target, 1000000)
			SetWidgetLife(target, 1000000)
			PauseUnit(target, true)
			local time, took = iceMagic(hero, target)
			AT_Log("INFO pns_magic_regen_casting_speed rank 5: cast time " .. string.format("%.3f", time) .. ", took " .. string.format("%.3f", took))
			AT_Check(near(time, 1.5 / 1.15, 0.001), "Ice Magic cast time at rank 5: " .. time)
			AT_Check(math.abs(took - 1.5 / 1.15) <= 0.1, "the rank 5 cast took " .. took)

			UnitRemoveAbility(hero, FourCC("A018"))
			AT_Equal(Stats.get(hero, "castingSpeed"), 0, "Regeneration of Magic unlearned: no Casting Speed")
			checkPanel("castingSpeed", 0, "Regeneration of Magic unlearned")
			AT_Wait(0.5)
			local plainTime, plain = iceMagic(hero, target)
			AT_Log("INFO pns_magic_regen_casting_speed without: cast time " .. string.format("%.3f", plainTime) .. ", took " .. string.format("%.3f", plain))
			AT_Check(near(plainTime, 1.5, 0.001), "Ice Magic cast time without the skill: " .. plainTime)
			AT_Check(plain > took + 0.12, "the cast without the skill was not longer: " .. plain .. " vs " .. took)
		end)
	end)

	-- Arcane Aura A2S4: the same per-ally numbers now feed Spell Critical Chance; the mana regeneration stays.
	AT_Test("pns_arcane_aura_spell_crit", function()
		withHero("H00U", 45, function(hero)
			local x, y = spot()
			local previous = {udg_HeroPlayer[2], udg_HeroPlayer[3]}
			local ok, err = pcall(function()
				learn(hero, "A2S4", 2)
				local function aura(expected, label)
					Stats.refresh(hero)
					AT_Check(near(Stats.get(hero, "spellCritChance"), expected), label .. ": Spell Critical Chance " .. Stats.get(hero, "spellCritChance") .. ", expected " .. expected)
					AT_Equal(Stats.get(hero, "spellPower"), 0, label .. ": spell power")
					checkPanel("spellCritChance", expected, label)
				end
				aura(0, "rank 2, no allied hero")
				local first = otherUnit(P, "H001", 300)
				udg_HeroPlayer[2] = first
				aura(0.04, "rank 2, one allied hero")
				local second = otherUnit(P, "H001", -300)
				udg_HeroPlayer[3] = second
				aura(0.08, "rank 2, two allied heroes")
				learn(hero, "A2S4", 5)
				aura(0.14, "rank 5, two allied heroes")
				local regen = BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, FourCC("A2S4")), ConvertAbilityRealLevelField(FourCC("Hab1")), 4)
				AT_Check(near(regen, 1.75, 0.001), "the mana regeneration stays: Hab1 level 5 " .. regen)

				local target = otherUnit(AGGRO, "hfoo", 200)
				BlzSetUnitMaxHP(target, 1000000)
				SetWidgetLife(target, 1000000)
				PauseUnit(target, true)
				local function spell(roll)
					forceRolls(roll)
					local since = #events
					Damage.deal(hero, target, 100, Damage.ELEMENTAL)
					for i = since + 1, #events do
						if events[i].source == hero and events[i].target == target then
							return events[i].crit == true
						end
					end
					AT_Check(false, "the spell hit did not land")
				end
				AT_Check(spell(0.1399), "a roll under 14 % did not crit the spell")
				AT_Check(not spell(0.1401), "a roll over 14 % critted the spell")
				CombatStats.random = originalRandom

				local summon = otherUnit(P, "hfoo", 100)
				learn(summon, "A2S4", 5)
				AT_Equal(Stats.get(summon, "spellCritChance"), 0, "a non-hero unit with Arcane Aura")

				SetUnitPosition(second, x + 1500, y)
				AT_Wait(1.2)
				AT_Check(near(Stats.get(hero, "spellCritChance"), 0.07), "one ally left the aura: " .. Stats.get(hero, "spellCritChance"))
				UnitRemoveAbility(hero, FourCC("A2S4"))
				AT_Wait(1.2)
				AT_Equal(Stats.get(hero, "spellCritChance"), 0, "Arcane Aura unlearned: no bonus after the next tick")
				checkPanel("spellCritChance", 0, "Arcane Aura unlearned")
			end)
			udg_HeroPlayer[2], udg_HeroPlayer[3] = previous[1], previous[2]
			if not ok then
				error(err, 0)
			end
		end)
	end)
end

do
	local P = Player(0)

	local PIECES = {
		I588 = {armor = 4, life = 150, parry = 0.05},
		I58D = {armor = 4, life = 200, abilities = {"A581"}},
		I590 = {str = 8, life = 150, armor = 2, parry = 0.04},
		I58A = {int = 10, spellPower = 0.03, healPower = 0.03, spellCritChance = 0.04},
		I58B = {int = 8, mana = 100, life = 100, abilities = {"A069"}},
		I591 = {int = 5, spellPower = 0.05, spellCritChance = 0.04, spellCritDamage = 0.20},
		I589 = {attack = 20, critChance = 0.04, critDamage = 0.20},
		I58C = {agi = 8, life = 100, critChance = 0.03, abilities = {"A02I"}},
		I592 = {moveSpeed = 5, agi = 12, dodge = 0.05, abilities = {"A078"}},
	}

	local SETS = {
		{name = "Roadwarden", tooltip = "A599", buffs = {"B590", "B591", "B592"}, items = {"I588", "I58D", "I590"},
			tiers = {[2] = {armor = 2, life = 100, abilities = {"A590", "A591"}}, [3] = {str = 8, abilities = {"A592", "A593"}}}},
		{name = "Exile's", tooltip = "A59A", buffs = {"B593", "B594", "B595"}, items = {"I58A", "I58B", "I591"},
			tiers = {[2] = {healPower = 0.04, mana = 60, abilities = {"A594"}}, [3] = {spellPower = 0.03, healPower = 0.03}}},
		{name = "Highwayman's", tooltip = "A59B", buffs = {"B596", "B597", "B598"}, items = {"I589", "I58C", "I592"},
			tiers = {[2] = {attack = 10, agi = 8, abilities = {"A595", "A596"}}, [3] = {moveSpeed = 3, abilities = {"A597", "A598"}}}},
	}

	-- The village fountain heals around the spawn, so the set tests run out in the open.
	local QUIET_X, QUIET_Y = 3500, -10000

	local function moveToQuietSpot(hero)
		SetUnitX(hero, QUIET_X)
		SetUnitY(hero, QUIET_Y)
		local g, others = CreateGroup(), 0
		GroupEnumUnitsInRange(g, QUIET_X, QUIET_Y, 1500, nil)
		ForGroup(g, function()
			if GetEnumUnit() ~= hero then
				others = others + 1
			end
		end)
		DestroyGroup(g)
		AT_Equal(others, 0, "units near the quiet spot")
	end

	local function give(hero, code, charges)
		local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
		AT_Check(it ~= nil, code .. " does not exist")
		if charges ~= nil then
			SetItemCharges(it, charges)
		end
		UnitAddItem(hero, it)
		return it
	end

	local function held(unit, code)
		for slot = 0, 5 do
			local it = UnitItemInSlot(unit, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				return it
			end
		end
		return nil
	end

	local function plus(a, b)
		local sum = {abilities = {}}
		for _, t in ipairs({a, b}) do
			for k, v in pairs(t) do
				if k == "abilities" then
					for _, code in ipairs(v) do
						sum.abilities[#sum.abilities + 1] = code
					end
				else
					sum[k] = (sum[k] or 0) + v
				end
			end
		end
		return sum
	end

	local function same(a, b, label)
		for _, key in ipairs({"str", "agi", "int", "armor", "life", "mana", "attack", "moveSpeed", "spellPower", "healPower",
			"critChance", "critDamage", "spellCritChance", "spellCritDamage", "castingSpeed", "dodge", "parry"}) do
			AT_Check(math.abs(a[key] - b[key]) < 0.01, label .. " " .. key .. ": expected " .. tostring(b[key]) .. ", got " .. tostring(a[key]))
		end
	end

	local function lifeRegained(hero, seconds)
		SetWidgetLife(hero, GetUnitState(hero, UNIT_STATE_MAX_LIFE) * 0.5)
		local start = GetWidgetLife(hero)
		AT_Wait(seconds)
		return GetWidgetLife(hero) - start
	end

	local function abilityField(hero, ability, field, real)
		local a = BlzGetUnitAbility(hero, FourCC(ability))
		AT_Check(a ~= nil, "hero lacks " .. ability)
		if real then
			return BlzGetAbilityRealLevelField(a, ConvertAbilityRealLevelField(FourCC(field)), 0)
		end
		return BlzGetAbilityIntegerLevelField(a, ConvertAbilityIntegerLevelField(FourCC(field)), 0)
	end

	AT_Test("bs_pieces_level_and_stats", function()
		for _, code in ipairs({"I590", "I591", "I592"}) do
			local spec = PIECES[code]
			FV_WithHero(29, function(hero)
				moveToQuietSpot(hero)
				local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
				AT_Check(it ~= nil, code .. " does not exist")
				AT_Equal(R2I(GetWidgetLife(it)), 30, code .. " required level")
				UnitAddItem(hero, it)
				AT_Check(not UnitHasItem(hero, it), code .. " kept below level 30")
				SetHeroLevel(hero, 30, false)
				local rates = FV_AttributeRates(hero)
				local before = FV_Snapshot(hero)
				UnitAddItem(hero, it)
				AT_Check(UnitHasItem(hero, it), code .. " refused at level 30")
				FV_CheckGains(hero, before, spec, rates, code)
				RemoveItem(it)
			end)
		end
	end)

	local function checkTooltip(hero, case, pieces)
		AT_Equal(GetUnitAbilityLevel(hero, FourCC(case.tooltip)), pieces, case.name .. " tooltip level")
		local buff = FourCC(case.buffs[pieces])
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, buff) > 0 end, 3), case.name .. " tooltip buff " .. case.buffs[pieces] .. " not shown")
	end

	local function runSet(case, extra)
		FV_WithHero(30, function(hero)
			moveToQuietSpot(hero)
			-- A self-only aura gives no buff to an invulnerable unit, so the tooltip buff needs a vulnerable hero.
			SetUnitInvulnerable(hero, false)
			local rates = FV_AttributeRates(hero)
			local snaps, items = {}, {}
			for pieces = 1, 3 do
				local before = FV_Snapshot(hero)
				items[pieces] = give(hero, case.items[pieces])
				AT_Check(UnitHasItem(hero, items[pieces]), case.items[pieces] .. " refused")
				FV_CheckGains(hero, before, plus(PIECES[case.items[pieces]], case.tiers[pieces] or {}), rates, case.name .. " " .. pieces .. " pieces")
				checkTooltip(hero, case, pieces)
				snaps[pieces] = FV_Snapshot(hero)
			end
			AT_Equal(ItemSets.pieces(hero)[case.name], 3, case.name .. " pieces")
			UnitRemoveItem(hero, items[3])
			AT_Wait(0.1)
			same(FV_Snapshot(hero), snaps[2], case.name .. " back to 2 pieces")
			for _, code in ipairs(case.tiers[3].abilities or {}) do
				AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, case.name .. " 3-piece " .. code .. " left with the third piece")
			end
			for _, code in ipairs(case.tiers[2].abilities or {}) do
				AT_Check(GetUnitAbilityLevel(hero, FourCC(code)) > 0, case.name .. " 2-piece " .. code .. " kept at 2 pieces")
			end
			checkTooltip(hero, case, 2)
			UnitRemoveItem(hero, items[2])
			AT_Wait(0.1)
			same(FV_Snapshot(hero), snaps[1], case.name .. " back to 1 piece")
			for _, code in ipairs(case.tiers[2].abilities or {}) do
				AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, case.name .. " 2-piece " .. code .. " left at 1 piece")
			end
			UnitAddItem(hero, items[2])
			UnitAddItem(hero, items[3])
			AT_Wait(0.1)
			same(FV_Snapshot(hero), snaps[3], case.name .. " all 3 pieces again")
			if extra ~= nil then
				extra(hero)
			end
			for _, it in ipairs(items) do
				RemoveItem(it)
			end
		end)
	end

	AT_Test("bs_set_roadwarden", function()
		runSet(SETS[1], function(hero)
			AT_Equal(abilityField(hero, "A593", "Ihpr"), 6, "Roadwarden regeneration field")
			local withAbility = lifeRegained(hero, 2)
			UnitRemoveAbility(hero, FourCC("A593"))
			local without = lifeRegained(hero, 2)
			AT_Log("INFO Roadwarden life over 2 s: with A593 " .. withAbility .. ", without " .. without, true)
			AT_Check(math.abs(withAbility - without - 12) < 1, "Roadwarden 3 pieces regenerate " .. (withAbility - without) .. " over 2 s, expected 12")
		end)
	end)

	AT_Test("bs_set_exile", function()
		runSet(SETS[2], function(hero)
			local spell, heal = Stats.get(hero, "spellPower"), Stats.get(hero, "healPower")
			AT_Check(math.abs(spell - 0.11) < 0.001, "Exile's full set spell power (Orb 3 + Beads 5 + set 3 %): " .. spell)
			AT_Check(math.abs(heal - 0.10) < 0.001, "Exile's full set heal power (Orb 3 + set 4 + 3 %): " .. heal)
		end)
	end)

	AT_Test("bs_set_highwayman", function()
		runSet(SETS[3], function(hero)
			local speed = abilityField(hero, "A597", "Isx1", true)
			AT_Check(math.abs(speed - 0.04) < 0.001, "Highwayman attack speed field " .. speed)
			AT_Log("INFO Highwayman A598 Imvb " .. abilityField(hero, "A598", "Imvb") .. ", A078 Imvb " .. abilityField(hero, "A078", "Imvb"), true)
			local before = GetUnitMoveSpeed(hero)
			UnitRemoveAbility(hero, FourCC("A598"))
			local without = GetUnitMoveSpeed(hero)
			AT_Check(math.abs(before - without - 3) < 0.01, "the 3-piece move speed adds " .. (before - without) .. " over the Softsteps, expected 3")
		end)
	end)

	AT_Test("bs_recipes_craft", function()
		local cases = {
			{result = "I590", needs = {{"I593"}, {"I596", 1}, {"I01K", 3}, {"I01K", 1}}},
			{result = "I591", needs = {{"I594"}, {"I596", 1}, {"I01I", 2}, {"I01I", 1}}},
			{result = "I592", needs = {{"I595"}, {"I596", 1}, {"I01J", 3}, {"I01J", 1}}},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(30, function(hero)
				for i, need in ipairs(case.needs) do
					give(hero, need[1], need[2])
					if i < #case.needs then
						AT_Check(held(hero, case.result) == nil, case.result .. " crafted before the last ingredient")
					end
				end
				local found = held(hero, case.result)
				AT_Check(found ~= nil, case.result .. " not crafted")
				AT_Equal(Items.ownerOf(found), P, case.result .. " not bound to the crafter")
				for _, need in ipairs(case.needs) do
					AT_Check(held(hero, need[1]) == nil, case.result .. " left " .. need[1] .. " behind")
				end
				RemoveItem(found)
			end)
		end
	end)

	AT_Test("bs_cospar_drop_row", function()
		local def = Boss.get("cospar")
		AT_Check(def ~= nil, "no Boss.define cospar in this map")
		local rows = 0
		for _, row in ipairs(Drops.bosses) do
			if row.boss == "cospar" then
				rows = rows + 1
				AT_Check(row.live and row.def == def, "Cospar loot row is not bound to the boss")
				local groups = {}
				for _, g in ipairs(row.groups) do
					groups[g.name] = g
				end
				local always = groups.always
				AT_Check(always and always.kind == "always" and always.scaled, "Cospar has a scaled always group")
				AT_Check(always.entries[2].code == "I596" and always.entries[2].count == 1 and always.entries[2].when == nil, "Cospar's Seal drops every kill, 1 for 3 participants")
				local recipes = groups.recipes
				AT_Check(recipes and recipes.kind == "slot" and #recipes.entries == 3, "the set recipes are a slot of three")
				for i, code in ipairs({"I593", "I594", "I595"}) do
					AT_Check(recipes.entries[i].code == code and recipes.entries[i].weight == 1, "recipe slot entry " .. i .. " is " .. code)
				end
				local unique = groups.unique
				AT_Check(unique and unique.kind == "chance" and unique.chance == 12 and not unique.scaled and #unique.entries == 1
					and unique.entries[1].code == "I597", "Cospar's Gilded Sabre is an unscaled 12 % unique group")
				local trophies = groups.trophies
				AT_Check(trophies and trophies.kind == "always" and not trophies.scaled and trophies.entries[#trophies.entries].code == "I581",
					"the chain trophy sits in the unscaled trophies group")
			end
		end
		AT_Equal(rows, 1, "Cospar loot rows")
	end)

	local function clearSlots(unit)
		for slot = 0, 5 do
			local it = UnitItemInSlot(unit, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
	end

	local function boundOn(rect)
		local out = {}
		EnumItemsInRect(rect, nil, function()
			local it = GetEnumItem()
			if Items.ownerOf(it) == P then
				out[#out + 1] = it
			end
		end)
		return out
	end

	local function load(code)
		local before = udg_HeroPlayer[1]
		local since = #AT_Messages
		AT_Chat(P, "-load " .. code)
		AT_Wait(0.3)
		AT_Equal(AT_MessagesSince(since, "Load failed"), nil, "load failed")
		AT_Check(udg_HeroPlayer[1] ~= before, "no new hero after -load")
		SetUnitInvulnerable(udg_HeroPlayer[1], true)
		return udg_HeroPlayer[1]
	end

	local function save()
		AT_LastSaveCode = nil
		AT_Chat(P, "-save")
		AT_Check(AT_LastSaveCode ~= nil, "-save produced no code")
		return AT_LastSaveCode
	end

	AT_Test("bs_save_load_round_trip", function()
		local hero = load(save())
		local pet = udg_Pet[1]
		AT_Check(pet ~= nil and UnitAlive(pet), "no pet to carry the seal")
		if GetHeroLevel(hero) < 30 then
			SetHeroLevel(hero, 30, false)
		end
		clearSlots(hero)
		clearSlots(pet)
		for _, code in ipairs({"I590", "I591", "I592", "I593", "I594", "I595"}) do
			local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
			Items.bind(it, P)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "hero refused " .. code)
		end
		local seal = CreateItem(FourCC("I596"), GetUnitX(pet), GetUnitY(pet))
		SetItemCharges(seal, 3)
		Items.bind(seal, P)
		UnitAddItem(pet, seal)
		AT_Check(UnitHasItem(pet, seal), "pet refused Cospar's Seal")
		load(save())
		local names = {}
		for _, code in ipairs({"I590", "I591", "I592", "I593", "I594", "I595", "I596"}) do
			names[FourCC(code)] = code
		end
		local found = {}
		for _, it in ipairs(boundOn(gg_rct_LoadingAreaRed)) do
			found[#found + 1] = names[GetItemTypeId(it)] or ("other " .. GetItemTypeId(it))
			RemoveItem(it)
		end
		table.sort(found)
		AT_Equal(table.concat(found, ","), "I590,I591,I592,I593,I594,I595", "hero items back after the load")
		local pets = boundOn(gg_rct_LoadingAreaRedPet)
		AT_Equal(#pets, 1, "pet items back after the load")
		AT_Equal(GetItemTypeId(pets[1]), FourCC("I596"), "Cospar's Seal back on the pet spot")
		AT_Equal(GetItemCharges(pets[1]), 3, "Cospar's Seal charges")
		RemoveItem(pets[1])
	end)

	local SABRE = "I597"

	local function itemField(it, ability, field)
		local a = BlzGetItemAbility(it, FourCC(ability))
		AT_Check(a ~= nil, SABRE .. " lacks " .. ability)
		return BlzGetAbilityRealLevelField(a, field, 0)
	end

	AT_Test("bs_cospar_sabre_stats", function()
		FV_WithHero(34, function(hero)
			moveToQuietSpot(hero)
			local it = CreateItem(FourCC(SABRE), GetUnitX(hero), GetUnitY(hero))
			AT_Check(it ~= nil, SABRE .. " does not exist")
			AT_Equal(R2I(GetWidgetLife(it)), 35, SABRE .. " required level")
			UnitAddItem(hero, it)
			AT_Check(not UnitHasItem(hero, it), SABRE .. " kept below level 35")
			SetHeroLevel(hero, 35, false)
			local rates = FV_AttributeRates(hero)
			local before = FV_Snapshot(hero)
			local cooldown = BlzGetUnitAttackCooldown(hero, 0)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), SABRE .. " refused at level 35")
			FV_CheckGains(hero, before, {attack = 30, str = 12, parry = 0.10, abilities = {"A060"}}, rates, SABRE)
			local speed = itemField(it, "A060", ABILITY_RLF_ATTACK_SPEED_INCREASE_ISX1)
			AT_Check(math.abs(speed - 0.03) < 0.001, SABRE .. " attack speed field " .. speed)
			AT_Check(BlzGetItemAbility(it, FourCC("A59L")) == nil, SABRE .. " still carries the engine evasion A59L")
			AT_Check(math.abs(Stats.get(hero, "parry") - 0.10) < 0.0001, SABRE .. " parry " .. Stats.get(hero, "parry"))
			AT_Equal(Stats.get(hero, "dodge"), 0, SABRE .. " gives no dodge")
			AT_Log("INFO " .. SABRE .. " attack cooldown " .. cooldown .. " -> " .. BlzGetUnitAttackCooldown(hero, 0), true)
			RemoveItem(it)
			AT_Wait(0.1)
			AT_Check(math.abs(FV_Snapshot(hero).str - before.str) < 0.01, SABRE .. " strength back after the drop")
			AT_Equal(Stats.get(hero, "parry"), 0, SABRE .. " parry gone after the drop")
		end)
	end)

	local evasionLog = nil
	local parryLog = nil
	local evasionHooked = false

	local function countSwings(hero, attackers, seconds)
		local open, tally = {}, {swings = 0, hits = 0, zero = 0, parried = 0, dodged = 0}
		local closing = false
		local isAttacker = {}
		for _, u in ipairs(attackers) do
			isAttacker[u] = true
		end
		local t = CreateTrigger()
		TriggerRegisterPlayerUnitEvent(t, P, EVENT_PLAYER_UNIT_ATTACKED, nil)
		TriggerAddAction(t, function()
			local a = GetAttacker()
			if not isAttacker[a] or GetTriggerUnit() ~= hero then
				return
			end
			if closing then
				open[a] = false
			else
				open[a] = true
				tally.swings = tally.swings + 1
			end
		end)
		-- A melee hit lands before the same attacker's next swing starts, so a hit belongs to its latest swing.
		evasionLog = function(e)
			if e.target == hero and e.isAttack and open[e.source] then
				if e.amount > 0.001 then
					tally.hits = tally.hits + 1
				else
					tally.zero = tally.zero + 1
				end
			end
		end
		parryLog = function(e)
			if e.target == hero and open[e.source] then
				if e.avoided == "parry" then
					tally.parried = tally.parried + 1
				else
					tally.dodged = tally.dodged + 1
				end
			end
		end
		AT_Wait(seconds)
		closing = true
		AT_Wait(1.5)
		evasionLog = nil
		parryLog = nil
		DestroyTrigger(t)
		return tally
	end

	AT_Test("bs_cospar_sabre_evasion", function()
		if not evasionHooked then
			evasionHooked = true
			Damage.onAfter(function(e)
				if evasionLog ~= nil then
					evasionLog(e)
				end
			end)
			Damage.onAvoided(function(e)
				if parryLog ~= nil then
					parryLog(e)
				end
			end)
		end
		FV_WithHero(35, function(hero)
			moveToQuietSpot(hero)
			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 1000000)
			SetWidgetLife(hero, 1000000)
			IssueImmediateOrder(hero, "holdposition")
			local attackers = {}
			local ok, err = pcall(function()
				for i = 1, 6 do
					local angle = i * 60 * bj_DEGTORAD
					local u = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("hfoo"), QUIET_X + 90 * math.cos(angle), QUIET_Y + 90 * math.sin(angle), i * 60 + 180)
					attackers[#attackers + 1] = u
					BlzSetUnitMaxHP(u, 1000000)
					SetWidgetLife(u, 1000000)
					BlzSetUnitAttackCooldown(u, 0.3, 0)
					BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_DAMAGE_POINT, 0, 0.1)
					BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_BACKSWING_POINT, 0, 0.1)
					IssueTargetOrder(u, "attack", hero)
				end
				AT_Wait(1.0)
				local plain = countSwings(hero, attackers, 8)
				local plainMiss = plain.swings - plain.hits
				AT_Log("INFO Parry without the Sabre: " .. plain.swings .. " swings, " .. plain.hits .. " hits, " .. plain.parried .. " parried, " .. plain.zero .. " zero-damage events", true)
				AT_Check(plain.swings >= 40, "attackers too slow without the Sabre: " .. plain.swings)
				AT_Check(plainMiss <= plain.swings * 0.03, "misses without the Sabre: " .. plainMiss .. " of " .. plain.swings)
				AT_Equal(plain.parried + plain.dodged, 0, "avoided without the Sabre")
				local it = give(hero, SABRE)
				AT_Check(UnitHasItem(hero, it), SABRE .. " refused at level 35")
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A59L")), 0, "no engine evasion A59L on the hero")
				AT_Check(math.abs(Stats.get(hero, "parry") - 0.10) < 0.0001, "parry 0.10 with the Sabre")
				local held = countSwings(hero, attackers, 30)
				local share = held.parried / math.max(1, held.swings)
				local missed = held.swings - held.hits - held.parried
				AT_Log("INFO Parry with the Sabre: " .. held.swings .. " swings, " .. held.hits .. " hits, " .. held.parried .. " parried, " .. held.zero .. " zero-damage events, parry share " .. string.format("%.3f", share), true)
				AT_Check(held.swings >= 250, "attackers too slow with the Sabre: " .. held.swings)
				AT_Check(share >= 0.04 and share <= 0.18, SABRE .. " parry share " .. string.format("%.3f", share) .. " outside 4-18 %")
				AT_Equal(held.dodged, 0, "the Sabre never dodges")
				AT_Check(missed <= held.swings * 0.03, "swings neither hit nor parried: " .. missed)
				RemoveItem(it)
			end)
			for _, u in ipairs(attackers) do
				RemoveUnit(u)
			end
			AT_Check(ok, err)
		end)
	end)

	AT_Test("bs_cospar_sabre_screenshot", function()
		FV_WithHero(35, function(hero)
			clearSlots(hero)
			UnitAddItemToSlotById(hero, FourCC(SABRE), 0)
			AT_Check(GetItemTypeId(UnitItemInSlot(hero, 0)) == FourCC(SABRE), SABRE .. " not in slot 0")
			ClearSelection()
			SelectUnit(hero, true)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			ClearTextMessages()
			AT_Wait(0.5)
			AT_Log("INFO SCREENSHOT cospar_sabre_inventory")
			AT_Wait(0.6)
			AT_Log("INFO HOVER cospar_sabre")
			AT_Wait(15)
			ClearSelection()
			RemoveItem(UnitItemInSlot(hero, 0))
		end)
	end)

	AT_Test("bs_cospar_sabre_unique", function()
		FV_WithHero(50, function(hero)
			local seal = give(hero, "I03W")
			AT_Check(UnitHasItem(hero, seal), "Seal of the Demoness refused")
			local since = #AT_Messages
			local sabre = give(hero, SABRE)
			AT_Check(not UnitHasItem(hero, sabre), SABRE .. " kept next to another unique item")
			AT_Check(AT_MessagesSince(since, "only one") ~= nil, "no unique message for " .. SABRE)
			RemoveItem(seal)
			UnitAddItem(hero, sabre)
			AT_Check(UnitHasItem(hero, sabre), SABRE .. " refused after the Seal left")
			since = #AT_Messages
			local axe = give(hero, "I03Y")
			AT_Check(not UnitHasItem(hero, axe), "Frostrage kept next to " .. SABRE)
			AT_Check(AT_MessagesSince(since, "only one") ~= nil, "no unique message for Frostrage")
			RemoveItem(axe)
			RemoveItem(sabre)
		end)
	end)

	AT_Test("bs_cospar_sabre_drop", function()
		local id = "cospar"
		if Boss.get(id).state == Boss.DEAD then
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned")
			AT_Wait(0.5)
		end
		BT_WithLoot(3, 0, function()
			BT_Leave()
			local loot, handles = BT_KillForLoot(id)
			AT_Log("INFO " .. id .. " drops at random 0, 3 participants: [" .. loot .. "]")
			AT_Equal(handles[SABRE], 1, SABRE .. " drops once when the unique group hits")
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned after the kill")
			AT_Wait(0.5)
		end)
	end)

	AT_Test("bs_cospar_sabre_save_load", function()
		local hero = load(save())
		if GetHeroLevel(hero) < 35 then
			SetHeroLevel(hero, 35, false)
		end
		clearSlots(hero)
		if udg_Pet[1] ~= nil then
			clearSlots(udg_Pet[1])
		end
		local it = CreateItem(FourCC(SABRE), GetUnitX(hero), GetUnitY(hero))
		Items.bind(it, P)
		UnitAddItem(hero, it)
		AT_Check(UnitHasItem(hero, it), "hero refused " .. SABRE)
		load(save())
		local found = {}
		for _, item in ipairs(boundOn(gg_rct_LoadingAreaRed)) do
			found[#found + 1] = GetItemTypeId(item) == FourCC(SABRE) and SABRE or ("other " .. GetItemTypeId(item))
			RemoveItem(item)
		end
		AT_Equal(table.concat(found, ","), SABRE, SABRE .. " back after the load")
	end)
end

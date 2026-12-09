do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local DW_ITEMS = {
		{code = "I500", level = 45, armor = 6, str = 12, life = 150, abilities = {"A05W", "A00J"}, absent = {"A5I1", "A05P"}},
		{code = "I501", level = 45, attack = 60, str = 25, abilities = {"A5I4", "A02I"}, absent = {"A06G", "A5I3"}},
		{code = "I502", level = 45, attack = 35, str = 10, critChance = 0.05, abilities = {"A5I1", "A02W"}, absent = {"A06B", "A05V", "A05S"}},
		{code = "I503", level = 45, attack = 30, critDamage = 0.50, absent = {"A06F", "A02I"}},
		{code = "I504", level = 45, int = 10, spellPower = 0.09, spellCritChance = 0.06, castingSpeed = 0.12},
		{code = "I505", level = 45, int = 8, healPower = 0.09, spellCritChance = 0.06, spellCritDamage = 0.20},
		{code = "I506", level = 45, moveSpeed = 10, abilities = {"A069"}, absent = {"A3R2", "A05I"}},
		{code = "I510", level = 50, armor = 7, life = 150, str = 7, parry = 0.06},
		{code = "I511", level = 50, armor = 6, life = 300, parry = 0.07, absent = {"A05Q"}},
		{code = "I512", level = 50, str = 15, life = 200, abilities = {"A3VG"}, absent = {"A064", "A00Z"}},
		{code = "I513", level = 50, int = 12, spellPower = 0.05, abilities = {"A3R2"}, absent = {"A063"}},
		{code = "I514", level = 50, int = 15, healPower = 0.13, absent = {"A063"}},
		{code = "I515", level = 50, spellPower = 0.07, healPower = 0.05, spellCritChance = 0.06, spellCritDamage = 0.30, absent = {"A069"}},
		{code = "I516", level = 50, agi = 20, life = 300, dodge = 0.07, abilities = {"A3R1"}, absent = {"A5IB"}},
		{code = "I517", level = 50, agi = 12, critChance = 0.12, abilities = {"A02I"}, absent = {"A05K", "A5IC"}},
		{code = "I518", level = 50, moveSpeed = 10, agi = 15, dodge = 0.07},
		{code = "I520", level = 55, int = 15, life = 100, healPower = 0.10, spellCritChance = 0.07},
		{code = "I521", level = 55, str = 10, agi = 10, int = 10, life = 300, dodge = 0.08, absent = {"A5I8"}},
		{code = "I522", level = 55, attack = 80, str = 20, critChance = 0.09, critDamage = 0.30, absent = {"A061"}},
		{code = "I530", level = 45, str = 10, armor = 3, abilities = {"A3VF"}, absent = {"A02X", "A066"}},
		{code = "I531", level = 45, str = 8, agi = 8, int = 8, life = 150, critChance = 0.04, spellCritChance = 0.04},
		{code = "I532", level = 50, str = 15, critChance = 0.06, abilities = {"A061"}, absent = {"A5ID"}},
	}

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
	end

	-- The village fountain's aura heals a patient to full within seconds.
	local function farSpot()
		return GetRectCenterX(gg_rct________________110), GetRectCenterY(gg_rct________________110)
	end

	local function give(hero, code, charges)
		local x, y = spot()
		local it = CreateItem(FourCC(code), x, y)
		if charges ~= nil then
			SetItemCharges(it, charges)
		end
		UnitAddItem(hero, it)
		return it
	end

	local function held(hero, code)
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				return it
			end
		end
		return nil
	end

	local function tryUnit(owner, code, x, y)
		local u = CreateUnit(owner, FourCC(code), x, y, 0)
		AT_Check(u ~= nil, "unit type " .. code .. " does not exist in this map")
		return u
	end

	local function hostile(code, x, y)
		local u = CreateUnit(AGGRO, FourCC(code), x, y, 0)
		BlzSetUnitMaxHP(u, 100000)
		SetUnitState(u, UNIT_STATE_LIFE, 100000)
		PauseUnit(u, true)
		return u
	end

	local function near(actual, expected, tolerance, label)
		AT_Check(math.abs(actual - expected) <= tolerance, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
	end

	AT_Test("dw_items_level_and_stats", function()
		for _, spec in ipairs(DW_ITEMS) do
			FV_WithHero(spec.level - 1, function(hero)
				local x, y = spot()
				local it = CreateItem(FourCC(spec.code), x, y)
				AT_Check(it ~= nil, spec.code .. " does not exist")
				AT_Equal(R2I(GetWidgetLife(it)), spec.level, spec.code .. " required level")
				UnitAddItem(hero, it)
				AT_Check(not UnitHasItem(hero, it), spec.code .. " kept below its level")
				SetHeroLevel(hero, spec.level, false)
				local rates = FV_AttributeRates(hero)
				local before = FV_Snapshot(hero)
				UnitAddItem(hero, it)
				AT_Check(UnitHasItem(hero, it), spec.code .. " refused at its level")
				FV_CheckGains(hero, before, spec, rates, spec.code)
				RemoveItem(it)
			end)
		end
		AT_Log("INFO checked " .. #DW_ITEMS .. " Deadly Way items", true)
	end)

	local function specOf(code)
		for _, spec in ipairs(DW_ITEMS) do
			if spec.code == code then
				return spec
			end
		end
	end

	local function plus(a, b)
		local sum = {abilities = {}}
		for _, t in ipairs({a, b}) do
			for k, v in pairs(t) do
				if k == "abilities" or (k == "absent" and t == b) then
					sum[k] = sum[k] or {}
					for _, code in ipairs(v) do
						sum[k][#sum[k] + 1] = code
					end
				elseif type(v) == "number" and k ~= "level" then
					sum[k] = (sum[k] or 0) + v
				end
			end
		end
		return sum
	end

	local SET_CASES = {
		{name = "Gravewatch Bulwark", tooltip = "A5IR", items = {"I510", "I511", "I512"},
			tiers = {[2] = {armor = 3, life = 200, abilities = {"A5IG", "A5IH"}}, [3] = {str = 12, life = 200, abilities = {"A5II", "A5IK"}, absent = {"A5IJ"}}}},
		{name = "Mourning Weave", tooltip = "A5IS", items = {"I513", "I514", "I515"},
			tiers = {[2] = {spellPower = 0.05, healPower = 0.05}, [3] = {int = 10, abilities = {"A5IL", "A5IM"}}}},
		{name = "Ghoulhide", tooltip = "A5IT", items = {"I516", "I517", "I518"},
			tiers = {[2] = {attack = 20, critDamage = 0.25, abilities = {"A5IN"}, absent = {"A5IO"}}, [3] = {agi = 10, abilities = {"A5IP", "A5IQ"}}}},
	}

	AT_Test("dw_sets_tiers", function()
		for _, case in ipairs(SET_CASES) do
			FV_WithHero(50, function(hero)
				local rates = FV_AttributeRates(hero)
				for pieces = 1, 3 do
					local before = FV_Snapshot(hero)
					local it = give(hero, case.items[pieces])
					AT_Check(UnitHasItem(hero, it), case.items[pieces] .. " refused")
					FV_CheckGains(hero, before, plus(specOf(case.items[pieces]), case.tiers[pieces] or {}), rates, case.name .. " " .. pieces .. " pieces")
					AT_Equal(GetUnitAbilityLevel(hero, FourCC(case.tooltip)), pieces, case.name .. " tooltip level")
				end
				AT_Equal(ItemSets.pieces(hero)[case.name], 3, case.name .. " pieces")
				RemoveItem(held(hero, case.items[3]))
				AT_Wait(0.1)
				for _, code in ipairs(case.tiers[3].abilities or {}) do
					AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, case.name .. " 3-piece " .. code .. " left with the third piece")
				end
			end)
		end
	end)

	AT_Test("dw_unique_one_per_hero", function()
		FV_WithHero(55, function(hero)
			local heart = give(hero, "I520")
			AT_Check(UnitHasItem(hero, heart), "Heartwood refused")
			local since = #AT_Messages
			local ring = give(hero, "I521")
			AT_Check(not UnitHasItem(hero, ring), "a second unique item kept")
			AT_Check(AT_MessagesSince(since, "only one") ~= nil, "no unique message")
			local seal = give(hero, "I03W")
			AT_Check(not UnitHasItem(hero, seal), "a Frozen Valley unique kept beside a Deadly Way one")
			RemoveItem(heart)
			UnitAddItem(hero, ring)
			AT_Check(UnitHasItem(hero, ring), "Ring refused after the Heartwood left")
			RemoveItem(seal)
		end)
	end)

	AT_Test("dw_unique_living_sap", function()
		FV_WithHero(55, function(hero)
			give(hero, UniqueItems.HEARTWOOD)
			local x, y = farSpot()
			local patient = CreateUnit(P, FourCC("hfoo"), x, y, 0)
			BlzSetUnitMaxHP(patient, 20000)
			SetUnitState(patient, UNIT_STATE_LIFE, 1000)
			local healed = Heal.apply(hero, patient, 1000)
			near(healed, 1100, 1, "Heartwood heal power on the direct heal")
			local after = GetWidgetLife(patient)
			AT_Wait(UniqueItems.SAP.seconds + 0.5)
			local hot = GetWidgetLife(patient) - after
			RemoveUnit(patient)
			near(hot, healed * UniqueItems.SAP.share, 20, "Living Sap restored a quarter of the heal")
		end)
	end)

	AT_Test("dw_unique_living_sap_does_not_chain", function()
		FV_WithHero(55, function(hero)
			give(hero, UniqueItems.HEARTWOOD)
			local x, y = farSpot()
			local patient = CreateUnit(P, FourCC("hfoo"), x, y, 0)
			BlzSetUnitMaxHP(patient, 20000)
			SetUnitState(patient, UNIT_STATE_LIFE, 1000)
			Heal.apply(nil, patient, 1000)
			local after = GetWidgetLife(patient)
			AT_Wait(UniqueItems.SAP.seconds + 0.5)
			local gained = GetWidgetLife(patient) - after
			RemoveUnit(patient)
			AT_Check(gained < 20, "a heal without the wearer as source started Living Sap: +" .. gained)
		end)
	end)

	AT_Test("dw_unique_barkskin", function()
		FV_WithHero(55, function(hero)
			SetUnitInvulnerable(hero, false)
			give(hero, UniqueItems.GROVE_RING)
			local x, y = spot()
			local foe = hostile("ngh2", x + 200, y)
			local maxLife = BlzGetUnitMaxHP(hero)
			local below = maxLife * UniqueItems.BARKSKIN.below
			-- Small hits until one crosses 35 %: armor and the player-count damage factor change each hit's size.
			local function hitBelow()
				SetUnitState(hero, UNIT_STATE_LIFE, maxLife * 0.40)
				for _ = 1, 40 do
					if GetWidgetLife(hero) < below then
						return
					end
					Damage.deal(foe, hero, maxLife * 0.03, Damage.ELEMENTAL)
				end
				AT_Check(false, "40 small hits did not bring the hero below 35 %")
			end
			local armor = BlzGetUnitArmor(hero)
			hitBelow()
			near(BlzGetUnitArmor(hero) - armor, UniqueItems.BARKSKIN.armor, 0.01, "Barkskin armor")
			local low = GetWidgetLife(hero)
			AT_Wait(UniqueItems.BARKSKIN.seconds + 0.5)
			near(BlzGetUnitArmor(hero), armor, 0.01, "Barkskin armor gone after 6 s")
			AT_Check(GetWidgetLife(hero) - low >= maxLife * UniqueItems.BARKSKIN.healShare - 1, "Barkskin restored 15 % of max HP")
			hitBelow()
			near(BlzGetUnitArmor(hero), armor, 0.01, "no second Barkskin inside the 60 s cooldown")
			RemoveUnit(foe)
			SetUnitInvulnerable(hero, true)
		end)
	end)

	AT_Test("dw_unique_splinter", function()
		FV_WithHero(55, function(hero)
			give(hero, UniqueItems.ROOTRENDER)
			local x, y = spot()
			local target = hostile("ngh2", x + 120, y)
			local neighbor = hostile("ngh2", x + 120, y + 150)
			-- The player's picked hero waits at the village spawn and would auto-attack the neighbour.
			local paused = {}
			local g = CreateGroup()
			GroupEnumUnitsInRange(g, x, y, 1500, nil)
			ForGroup(g, function()
				local u = GetEnumUnit()
				if u ~= hero and GetOwningPlayer(u) == P and not IsUnitPaused(u) then
					PauseUnit(u, true)
					paused[#paused + 1] = u
				end
			end)
			DestroyGroup(g)
			local before = GetWidgetLife(neighbor)
			IssueTargetOrder(hero, "attack", target)
			local hit = AT_WaitUntil(function() return GetWidgetLife(neighbor) < before end, 12.0, 0.05)
			local rooted = UniqueItems.rooted(neighbor)
			local expected = UniqueItems.splinterDamage(GetHeroStr(hero, true))
			local dealt = before - GetWidgetLife(neighbor)
			IssueImmediateOrder(hero, "stop")
			for _, u in ipairs(paused) do
				PauseUnit(u, false)
			end
			AT_Check(hit, "the 5th attack did not splinter onto the neighbour")
			AT_Check(rooted, "the neighbour was not rooted")
			AT_Check(dealt > 0 and dealt <= expected, "Splinter damage " .. dealt .. " above 60 + STR = " .. expected)
			AT_Check(AT_WaitUntil(function() return not UniqueItems.rooted(neighbor) end, 2.0), "root lasted over 1 s")
			RemoveUnit(target)
			RemoveUnit(neighbor)
		end)
	end)

	AT_Test("dw_set_recipes", function()
		local cases = {
			{result = "I511", needs = {{"I550", 0}, {"I543", 0}, {"I540", 14}, {"I01Y", 4}}},
			{result = "I515", needs = {{"I551", 0}, {"I542", 4}, {"I540", 12}, {"I01I", 5}, {"I01W", 2}}},
			{result = "I517", needs = {{"I552", 0}, {"I541", 4}, {"I540", 12}, {"I01X", 4}}},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(50, function(hero)
				for i, need in ipairs(case.needs) do
					give(hero, need[1], need[2])
					if i < #case.needs then
						AT_Check(held(hero, case.result) == nil, case.result .. " crafted before the last ingredient")
					end
				end
				local found = held(hero, case.result)
				AT_Check(found ~= nil, case.result .. " not crafted")
				AT_Check(Items.ownerOf(found) == P, case.result .. " not bound")
				AT_Check(held(hero, "I540") == nil, case.result .. " left Grave Dust behind")
			end)
		end
	end)

	AT_Test("nonset_recipes", function()
		local cases = {
			{result = "I03B", needs = {{"I044", 0}, {"I031"}, {"I03I", 8}, {"I01W", 2}, {"I5E2", 1}}},
			{result = "I03D", needs = {{"I045", 0}, {"I034"}, {"I03I", 8}, {"I01X", 2}, {"I5E2", 1}}},
			{result = "I501", needs = {{"I553", 0}, {"I043"}, {"I540", 14}, {"I01Y", 4}, {"I5E2", 1}}},
			{result = "I504", needs = {{"I554", 0}, {"I031"}, {"I540", 12}, {"I01W", 3}, {"I5E2", 1}}},
			{result = "I506", needs = {{"I555", 0}, {"I034"}, {"I540", 12}, {"I01X", 3}, {"I5E2", 1}}},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(50, function(hero)
				for i, need in ipairs(case.needs) do
					give(hero, need[1], need[2])
					if i < #case.needs then
						AT_Check(held(hero, case.result) == nil, case.result .. " crafted before the last ingredient")
					end
				end
				local found = held(hero, case.result)
				AT_Check(found ~= nil, case.result .. " not crafted")
				AT_Check(Items.ownerOf(found) == P, case.result .. " not bound")
				AT_Check(held(hero, case.needs[2][1]) == nil, case.result .. " left its shop item behind")
			end)
		end
	end)

	AT_Test("refined_resources", function()
		local cases = {
			{result = "I01Y", needs = {{"I046", 0}, {"I023", 1}, {"I01K", 3}}},
			{result = "I01X", needs = {{"I047", 0}, {"I016", 2}, {"I01J", 3}}},
			{result = "I01W", needs = {{"I048", 0}, {"I023", 1}, {"I01V", 3}}},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(10, function(hero)
				local basic = case.needs[3][1]
				give(hero, basic, 2)
				for i = 1, 2 do
					give(hero, case.needs[i][1], case.needs[i][2])
				end
				AT_Check(held(hero, case.result) == nil, case.result .. " refined from 2 basic resources")
				give(hero, basic, 1)
				AT_Check(held(hero, case.result) ~= nil, case.result .. " not refined")
				AT_Check(held(hero, basic) == nil, case.result .. " left basic resources behind")
			end)
		end
	end)

	AT_Test("dw_two_hand_slot", function()
		FV_WithHero(55, function(hero)
			local sword = give(hero, "I502")
			local axe = give(hero, "I522")
			AT_Check(not UnitHasItem(hero, axe), "Rootrender kept beside a one-hand weapon")
			RemoveItem(sword)
			UnitAddItem(hero, axe)
			AT_Check(UnitHasItem(hero, axe), "Rootrender refused with free hands")
			local shield = give(hero, "I510")
			AT_Check(not UnitHasItem(hero, shield), "shield kept beside a two-hand weapon")
			RemoveItem(shield)
		end)
	end)

	AT_Test("dw_creep_drops", function()
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 900, GetRectCenterY(gg_rct_HeroSpawn1stVillage)
		local rows = 0
		for _, row in ipairs(Drops.creeps) do
			if row.zone == "The Deadly Way" then
				local probe = tryUnit(AGGRO, row.unit, x, y)
				if probe ~= nil then
					RemoveUnit(probe)
					AT_Check(row.live, row.unit .. " exists but its drop row is off")
					rows = rows + 1
					DT_CheckCreepRow(row, function(code)
						local u = CreateUnit(AGGRO, FourCC(code), x, y, 0)
						PauseUnit(u, true)
						return DT_NewItems(GetUnitX(u), GetUnitY(u), 200, function()
							KillUnit(u)
						end)
					end)
				end
			end
		end
		AT_Equal(rows, 5,"Deadly Way creep rows checked")
	end)

	AT_Test("dw_grif_loot_row", function()
		local def = Boss.get("grif")
		AT_Check(def ~= nil, "no Boss.define grif in this map")
		local rows = 0
		for _, row in ipairs(Drops.bosses) do
			if row.boss == "grif" then
				rows = rows + 1
				AT_Check(row.live and row.def == def, "Grif loot row is not bound to the boss")
				local groups = {}
				for _, g in ipairs(row.groups) do
					groups[g.name] = g
				end
				local books = groups.books
				local tome = books and books.entries[#books.entries]
				AT_Check(books.kind == "slot" and tome.code == Ultimates.TOME and tome.weight == 20, "Grif's book slot holds an Ultimate Tome at weight 20")
				local unique = groups.unique
				AT_Check(unique and unique.kind == "chance" and unique.chance == 22.4 and #unique.entries == 3, "Grif's uniques are a 22.4 % group")
				for i, code in ipairs({"I520", "I521", "I522"}) do
					AT_Equal(unique.entries[i].code, code, "Grif unique " .. i)
				end
			end
		end
		AT_Equal(rows, 1, "Grif loot rows")
	end)

	local function withQuestHero(fn)
		local h = udg_HeroPlayer[1]
		local level, x, y = GetHeroLevel(h), GetUnitX(h), GetUnitY(h)
		local gold = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
		local random = QuestKit.random
		if level < 50 then
			SetHeroLevel(h, 50, false)
		end
		local ok, err = pcall(fn, h)
		QuestKit.random = random
		if GetHeroLevel(h) > level then
			UnitStripHeroLevel(h, GetHeroLevel(h) - level)
		end
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, gold)
		SetUnitPosition(h, x, y)
		if not ok then
			error(err, 0)
		end
	end

	-- Sets quest states (passes) and opens zones for one test, then puts both back.
	local function withChain(states, zones, fn)
		local saved, closed = {}, {}
		for id, state in pairs(states) do
			saved[id] = QuestKit.get(id).state
			QuestKit.get(id).state = state
		end
		for _, zone in ipairs(zones) do
			if Chain.open(zone) then
				closed[#closed + 1] = zone
			end
		end
		local ok, err = pcall(fn)
		for id, state in pairs(saved) do
			QuestKit.get(id).state = state
		end
		for _, zone in ipairs(closed) do
			Chain.close(zone)
		end
		if not ok then
			error(err, 0)
		end
	end

	local function reset(...)
		for _, id in ipairs({...}) do
			local q = QuestKit.get(id)
			q.state, q.kills = QuestKit.IDLE, 0
		end
	end

	local function startAt(giverId, h, id)
		local q = QuestKit.get(id)
		for _ = 1, 6 do
			if q.state == QuestKit.ACTIVE then
				break
			end
			QuestKit.approach(giverId, h)
		end
		AT_Equal(q.state, QuestKit.ACTIVE, id .. " not taken")
		return q
	end

	local function turnIn(giverId, h, q, gold, after)
		local before = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
		QuestKit.approach(giverId, h)
		AT_Equal(q.state, after, q.id .. " not turned in")
		AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD) - before, gold, q.id .. " gold reward")
	end

	AT_Test("dw_quest_road_visit", function()
		AT_Check(QuestKit.giverUnit("dw_halvar") ~= nil, "Warden Halvar is not on the map")
		AT_Check(QuestKit.giverUnit("dw_maelin") ~= nil, "Maelin is not on the map")
		local wasOpen = Chain.isOpen("the_deadly_way")
		withChain({askara = QuestKit.COMPLETED, cronk = QuestKit.COMPLETED, balar = QuestKit.COMPLETED}, {}, function()
			withQuestHero(function(h)
				local q = startAt("frozen_valley", h, "dw_road")
				AT_Check(Chain.isOpen("the_deadly_way"), "taking The Deadly Way did not open its gate")
				AT_Equal(QuestKit.giverMark("dw_halvar"), "war3mapImported\\QuestYellow1.mdx", "Halvar shows the visit as ready")
				turnIn("dw_halvar", h, q, 600, QuestKit.COMPLETED)
			end)
		end)
		if not wasOpen then
			Chain.close("the_deadly_way")
		end
		reset("dw_road")
	end)

	AT_Test("dw_quest_bones_reward_item", function()
		withChain({}, {}, function() withQuestHero(function(h)
			local x, y = GetUnitX(h), GetUnitY(h)
			local probe = tryUnit(AGGRO, "n5C2", x + 400, y)
			if probe == nil then
				return
			end
			RemoveUnit(probe)
			reset("dw_road", "dw_bones", "dw_choir", "dw_grif", "dw_skeletons")
			QuestKit.get("dw_road").state = QuestKit.COMPLETED
			local q = startAt("dw_halvar", h, "dw_bones")
			AT_Equal(q.total, 6 + udg_PlayersCount, "bone pile count")
			for _ = 1, q.total do
				local u = CreateUnit(AGGRO, FourCC("n5C2"), x + 400, y, 0)
				PauseUnit(u, true)
				UnitDamageTarget(h, u, 100000, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
				AT_Check(AT_WaitUntil(function() return not UnitAlive(u) end, 2), "bone pile did not die")
			end
			AT_Equal(q.state, QuestKit.DONE, "bones objective")
			QuestKit.random = function() return 0 end
			local items = DT_NewItems(x, y, 300, function()
				turnIn("dw_halvar", h, q, 1200, QuestKit.COMPLETED)
			end)
			AT_Equal(items, "I502", "a roll of 0 gives the Bonecarver")
		end) end)
		reset("dw_road", "dw_bones")
	end)

	AT_Test("dw_quest_sap_collect", function()
		withChain({dw_choir = QuestKit.COMPLETED}, {}, function() withQuestHero(function(h)
			reset("dw_sap", "dw_carrion", "dw_dust")
			local q = startAt("dw_maelin", h, "dw_sap")
			AT_Equal(q.total, 8, "vials needed")
			local x, y = GetUnitX(h), GetUnitY(h)
			local ghoul = tryUnit(AGGRO, "n5C4", x + 400, y)
			if ghoul ~= nil then
				PauseUnit(ghoul, true)
				QuestKit.random = function() return 0 end
				local got = DT_NewItems(GetUnitX(ghoul), GetUnitY(ghoul), 200, function()
					KillUnit(ghoul)
				end)
				AT_Check(got:find("I544", 1, true) ~= nil, "a Plague Ghoul did not drop a Black Sap Vial: " .. got)
			end
			local vials = give(h, "I544", 7)
			QuestKit.approach("dw_maelin", h)
			AT_Equal(q.state, QuestKit.ACTIVE, "7 vials are not enough")
			SetItemCharges(vials, 8)
			QuestKit.random = function() return 101 end
			turnIn("dw_maelin", h, q, 1500, QuestKit.COMPLETED)
			AT_Check(held(h, "I544") == nil, "vials not taken")
		end) end)
		reset("dw_sap")
	end)

	AT_Test("dw_quest_dust_repeatable", function()
		withChain({}, {"the_deadly_way"}, function() withQuestHero(function(h)
			reset("dw_sap", "dw_carrion", "dw_dust")
			QuestKit.get("dw_sap").state = QuestKit.COMPLETED
			local q = startAt("dw_maelin", h, "dw_dust")
			AT_Equal(q.total, 20, "dust needed")
			local dust = give(h, "I540", 25)
			turnIn("dw_maelin", h, q, 1000, QuestKit.IDLE)
			AT_Equal(GetItemCharges(dust), 5, "20 pinches taken, 5 left")
			RemoveItem(dust)
		end) end)
		reset("dw_sap", "dw_carrion", "dw_dust")
	end)

	AT_Test("dw_quest_grif_ends_alpha", function()
		withChain({dw_sap = QuestKit.COMPLETED}, {}, function() withQuestHero(function(h)
			reset("dw_bones", "dw_choir", "dw_grif", "dw_skeletons")
			local q = startAt("dw_halvar", h, "dw_grif")
			q.kills, q.state = q.total, QuestKit.DONE
			QuestKit.random = function() return 101 end
			local mark = #AT_Messages
			turnIn("dw_halvar", h, q, 3000, QuestKit.COMPLETED)
			AT_Check(AT_MessagesSince(mark, "Alpha test completed") ~= nil, "alpha message after the Grif turn-in")
			local tome = held(h, Ultimates.TOME)
			AT_Check(tome ~= nil, "no Ultimate Tome for the completing hero")
			AT_Equal(Items.ownerOf(tome), P, "the tome is bound to its player")
			RemoveItem(tome)
		end) end)
		reset("dw_bones", "dw_choir", "dw_grif", "dw_skeletons")
	end)
end

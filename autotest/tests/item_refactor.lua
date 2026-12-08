do
	local P = Player(0)
	local R = StatPanelRules
	local QUIET_X, QUIET_Y = 3500, -10000

	-- Kept equal to the map by tests/item_refactor_test.py.
	IR_ITEMS = {
		{code = "I02Z", level = 25, abilities = {"A06I", "A05P"}, stats = {parry = 0.04}, gains = {armor = 4, life = 100}},
		{code = "I030", level = 25, abilities = {"A05K", "A060"}, stats = {critChance = 0.03}, gains = {attack = 20, attackSpeed = 0.03}},
		{code = "I031", level = 25, abilities = {"A3VB"}, stats = {spellPower = 0.05, castingSpeed = 0.22}, gains = {manaRegen = 0.50}},
		{code = "I032", level = 25, abilities = {"A00G", "A3VC"}, stats = {healPower = 0.04, spellCritChance = 0.03}, gains = {int = 5, manaRegen = 0.75}},
		{code = "I034", level = 25, abilities = {"A078", "A06D"}, stats = {dodge = 0.04}, gains = {agi = 8, moveSpeed = 5}},
		{code = "I042", level = 25, abilities = {"A06K"}, stats = {critDamage = 0.40}, gains = {attack = 40}},
		{code = "I588", level = 30, abilities = {"A06I", "A00J"}, stats = {parry = 0.05}, gains = {armor = 4, life = 150}},
		{code = "I590", level = 30, abilities = {"A05S", "A00K", "A3VE"}, stats = {}, gains = {str = 8, life = 50, lifeRegen = 15}},
		{code = "I589", level = 30, abilities = {"A05K"}, stats = {critChance = 0.04, critDamage = 0.20}, gains = {attack = 20}},
		{code = "I58C", level = 30, abilities = {"A05P", "A06B"}, stats = {critChance = 0.08}, gains = {life = 100, attackSpeed = 0.04}},
		{code = "I592", level = 30, abilities = {"A078", "A06F"}, stats = {dodge = 0.05}, gains = {agi = 12, moveSpeed = 5}},
		{code = "I58A", level = 30, abilities = {"A05I"}, stats = {spellPower = 0.03, healPower = 0.03, spellCritChance = 0.04}, gains = {int = 10}},
		{code = "I58B", level = 30, abilities = {"A05I", "A05P", "A05N"}, stats = {}, gains = {int = 10, life = 100, manaRegen = 1.50}},
		{code = "I591", level = 30, abilities = {"A00G"}, stats = {spellPower = 0.05, spellCritChance = 0.04, spellCritDamage = 0.20}, gains = {int = 5}},
		{code = "I039", level = 35, abilities = {"A05S", "A011", "A00J"}, stats = {}, gains = {str = 8, armor = 5, life = 150}},
		{code = "I03A", level = 35, abilities = {"A05V"}, stats = {critChance = 0.08}, gains = {attack = 30}},
		{code = "I03B", level = 35, abilities = {"A00G"}, stats = {spellPower = 0.07, spellCritChance = 0.05, spellCritDamage = 0.20}, gains = {int = 5}},
		{code = "I03C", level = 35, abilities = {"A00G", "A077"}, stats = {healPower = 0.08, spellCritChance = 0.04}, gains = {int = 5, manaRegen = 1}},
		{code = "I03D", level = 35, abilities = {"A05R", "A05P"}, stats = {dodge = 0.04}, gains = {life = 100, moveSpeed = 10}},
		{code = "I03F", level = 35, abilities = {"A067", "A00K", "A069"}, stats = {}, gains = {int = 12, life = 50, manaRegen = 2}},
		{code = "I03G", level = 35, abilities = {"A5I1", "A064"}, stats = {dodge = 0.05}, gains = {str = 10, life = 250}},
		{code = "I043", level = 35, abilities = {"A079", "A05X"}, stats = {critChance = 0.05}, gains = {attack = 55, str = 15}},
		{code = "I03W", level = 37, abilities = {"A067"}, stats = {spellPower = 0.08, spellCritChance = 0.05, castingSpeed = 0.10}, gains = {int = 12}},
		{code = "I03H", level = 40, abilities = {"A5I1", "A06G"}, stats = {critChance = 0.06}, gains = {str = 10, attackSpeed = 0.08}},
		{code = "I03N", level = 40, abilities = {"A062", "A00E", "A05P"}, stats = {parry = 0.06}, gains = {str = 5, armor = 6, life = 100}},
		{code = "I03P", level = 40, abilities = {"A5I1", "A02X", "A5I8"}, stats = {}, gains = {str = 10, life = 300, lifeRegen = 8}},
		{code = "I03Q", level = 40, abilities = {"A5I6", "A064", "A077"}, stats = {}, gains = {int = 15, life = 250, manaRegen = 1}},
		{code = "I03R", level = 40, abilities = {"A00G"}, stats = {spellPower = 0.08, castingSpeed = 0.35}, gains = {int = 5}},
		{code = "I03S", level = 40, abilities = {"A05I"}, stats = {spellPower = 0.06, spellCritChance = 0.05, spellCritDamage = 0.20}, gains = {int = 10}},
		{code = "I03T", level = 40, abilities = {"A05V", "A06D"}, stats = {critChance = 0.06}, gains = {attack = 30, agi = 8}},
		{code = "I03U", level = 40, abilities = {"A06C", "A06E"}, stats = {critDamage = 0.15}, gains = {attack = 25, attackSpeed = 0.06}},
		{code = "I500", level = 45, abilities = {"A05W", "A062", "A00J"}, stats = {}, gains = {str = 12, armor = 6, life = 150}},
		{code = "I501", level = 45, abilities = {"A5I4", "A5I9", "A02I"}, stats = {}, gains = {attack = 60, str = 25, attackSpeed = 0.05}},
		{code = "I502", level = 45, abilities = {"A5I1", "A02W"}, stats = {critChance = 0.05}, gains = {attack = 35, str = 10}},
		{code = "I503", level = 45, abilities = {"A05V"}, stats = {critDamage = 0.50}, gains = {attack = 30}},
		{code = "I504", level = 45, abilities = {"A05I"}, stats = {spellPower = 0.09, spellCritChance = 0.06, castingSpeed = 0.12}, gains = {int = 10}},
		{code = "I505", level = 45, abilities = {"A05O"}, stats = {healPower = 0.09, spellCritChance = 0.06, spellCritDamage = 0.20}, gains = {int = 8}},
		{code = "I506", level = 45, abilities = {"A069", "A05R"}, stats = {}, gains = {moveSpeed = 10, manaRegen = 2}},
		{code = "I530", level = 45, abilities = {"A5I1", "A00Z", "A3VF"}, stats = {}, gains = {str = 10, armor = 3, lifeRegen = 18}},
		{code = "I531", level = 45, abilities = {"A05Y", "A00J"}, stats = {critChance = 0.04, spellCritChance = 0.04}, gains = {str = 8, agi = 8, int = 8, life = 150}},
		{code = "I510", level = 50, abilities = {"A010", "A5I0", "A00J"}, stats = {parry = 0.06}, gains = {str = 7, armor = 7, life = 150}},
		{code = "I512", level = 50, abilities = {"A05X", "A063", "A3VG"}, stats = {}, gains = {str = 15, life = 200, lifeRegen = 20}},
		{code = "I513", level = 50, abilities = {"A067", "A3R2"}, stats = {spellPower = 0.05}, gains = {int = 12, manaRegen = 3}},
		{code = "I515", level = 50, abilities = {}, stats = {spellPower = 0.07, healPower = 0.05, spellCritChance = 0.06, spellCritDamage = 0.30}, gains = {}},
		{code = "I516", level = 50, abilities = {"A3R1", "A02X"}, stats = {dodge = 0.07}, gains = {agi = 20, life = 300}},
		{code = "I517", level = 50, abilities = {"A06F", "A02I"}, stats = {critChance = 0.12}, gains = {agi = 12, attackSpeed = 0.05}},
		{code = "I518", level = 50, abilities = {"A05R", "A02Y"}, stats = {dodge = 0.07}, gains = {agi = 15, moveSpeed = 10}},
		{code = "I532", level = 50, abilities = {"A05X", "A061"}, stats = {critChance = 0.06}, gains = {str = 15, attackSpeed = 0.10}},
		{code = "I520", level = 55, abilities = {"A5I6", "A05P"}, stats = {healPower = 0.10, spellCritChance = 0.07}, gains = {int = 15, life = 100}},
		{code = "I522", level = 55, abilities = {"A5IA", "A5I3"}, stats = {critChance = 0.09, critDamage = 0.30}, gains = {attack = 80, str = 20}},
		{code = "I009", level = 5, abilities = {"A3V6", "A00K"}, stats = {}, gains = {armor = 1, life = 50}},
		{code = "I00C", level = 5, abilities = {"A00B", "A00K", "A02L"}, stats = {}, gains = {agi = 3, life = 50, lifeRegen = 1}},
		{code = "I00G", level = 5, abilities = {"A01V", "A3R0"}, stats = {}, gains = {attack = 5, str = 2, agi = 2}},
		{code = "I02B", level = 20, abilities = {"A00Z", "A05P", "A05L"}, stats = {}, gains = {armor = 3, life = 100, lifeRegen = 3}},
		{code = "I006", level = 5, abilities = {"A3V3", "A3V0"}, stats = {}, gains = {attack = 8, str = 2}},
		{code = "I008", level = 5, abilities = {"A3V4", "A05L"}, stats = {}, gains = {str = 4, lifeRegen = 3}},
		{code = "I00A", level = 5, abilities = {"A3V6", "A00K"}, stats = {}, gains = {armor = 1, life = 50}},
		{code = "I00D", level = 5, abilities = {"A3V5", "A3V7"}, stats = {}, gains = {int = 4, mana = 40}},
		{code = "I00F", level = 1, abilities = {"A004", "A00B", "A3V8"}, stats = {}, gains = {str = 1, agi = 4, int = 1, attackSpeed = 0.01}},
		{code = "I00H", level = 5, abilities = {"A004"}, stats = {spellPower = 0.01, healPower = 0.01}, gains = {str = 1, agi = 1, int = 1}},
		{code = "I00K", level = 5, abilities = {"A3V4", "A3V6"}, stats = {}, gains = {str = 4, armor = 1}},
		{code = "I015", level = 5, abilities = {"A3V5", "A3V7"}, stats = {}, gains = {int = 4, mana = 40}},
		{code = "I02A", level = 5, abilities = {"A3V4", "A00K"}, stats = {}, gains = {str = 4, life = 50}},
		{code = "I02U", level = 5, abilities = {"A00F", "A3VA"}, stats = {}, gains = {int = 3, manaRegen = 0.40}},
		{code = "I000", level = 10, abilities = {"A00G"}, stats = {spellPower = 0.03}, gains = {int = 5}},
		{code = "I00B", level = 10, abilities = {"A00F"}, stats = {healPower = 0.04}, gains = {int = 3}},
		{code = "I00J", level = 10, abilities = {"A00C", "A066"}, stats = {}, gains = {agi = 5, armor = 2}},
		{code = "I00L", level = 10, abilities = {"A00D", "A06B"}, stats = {}, gains = {str = 3, attackSpeed = 0.04}},
		{code = "I012", level = 10, abilities = {"A05S", "A00K"}, stats = {}, gains = {str = 8, life = 50}},
		{code = "I01L", level = 10, abilities = {"A00C", "A3V9"}, stats = {}, gains = {agi = 5, moveSpeed = 3}},
		{code = "I01O", level = 10, abilities = {"A03H", "A004", "A00G", "A00M"}, stats = {}, gains = {str = 1, agi = 1, int = 6, mana = 50}},
		{code = "I01P", level = 10, abilities = {"A00C", "A3V1"}, stats = {}, gains = {attack = 10, agi = 5}},
		{code = "I02C", level = 10, abilities = {"A00D", "A3V2"}, stats = {}, gains = {attack = 13, str = 3}},
		{code = "I014", level = 15, abilities = {"A05W", "A00K"}, stats = {}, gains = {str = 12, life = 50}},
		{code = "I02G", level = 10, abilities = {"A05O"}, stats = {spellPower = 0.02, healPower = 0.02}, gains = {int = 8}},
		{code = "I02H", level = 15, abilities = {"A00D", "A066", "A3V9"}, stats = {}, gains = {str = 3, armor = 2, moveSpeed = 3}},
		{code = "I02I", level = 15, abilities = {"A00E", "A02V"}, stats = {}, gains = {attack = 15, str = 5}},
		{code = "I02N", level = 15, abilities = {"A05O", "A077"}, stats = {}, gains = {int = 8, manaRegen = 1}},
		{code = "I007", level = 20, abilities = {"A5IE", "A05P"}, stats = {}, gains = {str = 6, agi = 6, int = 6, life = 100}},
		{code = "I013", level = 15, abilities = {"A05O"}, stats = {healPower = 0.06}, gains = {int = 8}},
		{code = "I01R", level = 20, abilities = {"A00C", "A3V1", "A06B"}, stats = {}, gains = {attack = 10, agi = 5, attackSpeed = 0.04}},
		{code = "I027", level = 20, abilities = {"A05X", "A05P"}, stats = {}, gains = {str = 15, life = 100}},
		{code = "I02O", level = 20, abilities = {"A05O", "A00L", "A3VA"}, stats = {}, gains = {int = 8, mana = 100, manaRegen = 0.40}},
		{code = "I033", level = 25, abilities = {"A00I", "A3VD"}, stats = {}, gains = {str = 5, agi = 5, int = 5, lifeRegen = 12}},
		{code = "I58D", level = 30, abilities = {"A00Z", "A063"}, stats = {parry = 0.05}, gains = {armor = 3, life = 200}},
		{code = "I03O", level = 40, abilities = {"A011", "A063"}, stats = {parry = 0.06}, gains = {armor = 5, life = 200}},
		{code = "I03V", level = 40, abilities = {"A06F", "A5ID"}, stats = {}, gains = {agi = 12, attackSpeed = 0.12}},
		{code = "I511", level = 50, abilities = {"A062", "A02X"}, stats = {parry = 0.07}, gains = {armor = 6, life = 300}},
		{code = "I514", level = 50, abilities = {"A5I6"}, stats = {healPower = 0.13}, gains = {int = 15}},
	}

	local KEYS = {
		["Spell Power"] = "spellPower", ["Heal Power"] = "healPower", ["Critical Chance"] = "critChance",
		["Critical Damage"] = "critDamage", ["Spell Critical Chance"] = "spellCritChance",
		["Spell Critical Damage"] = "spellCritDamage", ["Casting Speed"] = "castingSpeed", ["Dodge"] = "dodge", ["Parry"] = "parry",
	}

	local function stats(hero)
		local out = {}
		for i = 1, #R.STATS do
			out[R.STATS[i]] = Stats.get(hero, R.STATS[i])
		end
		return out
	end

	local function near(actual, expected, label)
		AT_Check(math.abs(actual - expected) < 0.0001, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
	end

	local function give(hero, code)
		local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
		AT_Check(it ~= nil, code .. " does not exist")
		UnitAddItem(hero, it)
		AT_Check(UnitHasItem(hero, it), code .. " refused")
		return it
	end

	local function moveToQuietSpot(hero)
		SetUnitX(hero, QUIET_X)
		SetUnitY(hero, QUIET_Y)
	end

	AT_Test("ir_items_abilities_stats_tooltips", function()
		for _, row in ipairs(IR_ITEMS) do
			FV_WithHero(row.level, function(hero)
				local before = stats(hero)
				local it = give(hero, row.code)
				local count = 0
				while count < 10 and BlzGetItemAbilityByIndex(it, count) ~= nil do
					count = count + 1
				end
				AT_Equal(count, #row.abilities, row.code .. " item abilities")
				for _, code in ipairs(row.abilities) do
					AT_Check(BlzGetItemAbility(it, FourCC(code)) ~= nil, row.code .. " lacks item ability " .. code)
					AT_Check(GetUnitAbilityLevel(hero, FourCC(code)) > 0, row.code .. ": hero lacks " .. code)
				end
				local after = stats(hero)
				for _, stat in ipairs(R.STATS) do
					near(after[stat] - before[stat], row.stats[stat] or 0, row.code .. " " .. stat)
				end
				local tip, shown = BlzGetItemExtendedTooltip(it), 0
				for number, name in tip:gmatch("%+(%d+)%%|r ([%a ]+)") do
					local key = KEYS[name]
					if key ~= nil then
						shown = shown + 1
						near((after[key] - before[key]) * 100, tonumber(number), row.code .. " tooltip " .. name)
					end
				end
				local scripted = 0
				for _ in pairs(row.stats) do
					scripted = scripted + 1
				end
				AT_Equal(shown, scripted, row.code .. " scripted tooltip lines")
				RemoveItem(it)
				AT_Wait(0.1)
				local gone = stats(hero)
				for _, stat in ipairs(R.STATS) do
					near(gone[stat], before[stat], row.code .. " " .. stat .. " after the drop")
				end
			end)
		end
		AT_Log("INFO checked " .. #IR_ITEMS .. " refactored items", true)
	end)

	AT_Test("ir_new_bonus_abilities", function()
		FV_WithHero(5, function(hero)
			local rates = FV_AttributeRates(hero)
			local before = FV_Snapshot(hero)
			give(hero, "I00G")
			FV_CheckGains(hero, before, {attack = 5, str = 2, agi = 2, abilities = {"A01V", "A3R0"}}, rates, "I00G")
		end)
		FV_WithHero(50, function(hero)
			local rates = FV_AttributeRates(hero)
			local before = FV_Snapshot(hero)
			give(hero, "I516")
			FV_CheckGains(hero, before, {agi = 20, life = 300, dodge = 0.07, abilities = {"A3R1"}}, rates, "I516")
		end)
		FV_WithHero(35, function(hero)
			moveToQuietSpot(hero)
			local bare = select(2, StatPanel.itemBonuses(hero))
			local it = give(hero, "I03F")
			local field = BlzGetAbilityRealLevelField(BlzGetItemAbility(it, FourCC("A3R2")), ABILITY_RLF_MANA_REGENERATION_BONUS_AS_FRACTION_OF_NORMAL, 0)
			near(field, 3.0, "A3R2 mana regeneration field")
			near(select(2, StatPanel.itemBonuses(hero)) - bare, 3.0, "the stat panel counts A3R2")
			local want = R.find(R.model(StatPanel.input(hero)), "manaRegen").value
			SetUnitState(hero, UNIT_STATE_MANA, 0)
			AT_Wait(3.0)
			local measured = GetUnitState(hero, UNIT_STATE_MANA) / 3.0
			AT_Log(string.format("FACT item refactor I03F (A3R2): MP/s on the panel %.2f, measured %.2f", want, measured))
			AT_Check(math.abs(measured - want) <= math.max(0.15, want * 0.08), "I03F: MP/s on the panel differs from the measured rate")
		end)
	end)

	AT_Test("ir_stat_panel_rows", function()
		local kit = {"I03A", "I504", "I500", "I518", "I515", "I531"}
		local add = {critChance = 0.08, critDamage = 0.15, spellCritChance = 0.16, spellCritDamage = 0.30, castingSpeed = 0.12,
			dodge = 0.07, parry = 0.06, spellPower = 0.16, healPower = 0.05}
		FV_WithHero(50, function(hero)
			local before = stats(hero)
			local bare = R.model(StatPanel.input(hero))
			for _, code in ipairs(kit) do
				give(hero, code)
			end
			local after = stats(hero)
			for stat, value in pairs(add) do
				near(after[stat] - before[stat], value, "kit " .. stat)
			end
			local model = R.model(StatPanel.input(hero))
			local dodge, parry = CombatStats.avoidChances(after.dodge, after.parry)
			local want = {
				critChance = R.percent(after.critChance), critDamage = R.multiplier(1.5 + after.critDamage),
				spellCritChance = R.percent(after.spellCritChance), spellCritDamage = R.multiplier(1.5 + after.spellCritDamage),
				castingSpeed = R.percent(after.castingSpeed), dodge = R.percent(dodge), parry = R.percent(parry),
				spellPower = R.percent(after.spellPower), healPower = R.percent(after.healPower),
			}
			for key, text in pairs(want) do
				local row = R.find(model, key)
				AT_Equal(row.text, text, "panel row " .. row.label)
				AT_Check(row.text ~= R.find(bare, key).text, "panel row " .. row.label .. " did not change: " .. row.text)
				AT_Check(row.green, "panel row " .. row.label .. " not green with the kit")
			end
		end)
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

	AT_Test("ir_save_load_round_trip", function()
		local kit = {I03A = true, I504 = true, I518 = true}
		local hero = load(save())
		if GetHeroLevel(hero) < 50 then
			SetHeroLevel(hero, 50, false)
		end
		clearSlots(hero)
		if udg_Pet[1] ~= nil then
			clearSlots(udg_Pet[1])
		end
		for _, it in ipairs(boundOn(gg_rct_LoadingAreaRed)) do
			RemoveItem(it)
		end
		AT_Wait(0.1)
		local base = stats(hero)
		for code in pairs(kit) do
			local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
			Items.bind(it, P)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "hero refused " .. code)
		end
		local worn = stats(hero)
		local loaded = load(save())
		local found = {}
		for _, it in ipairs(boundOn(gg_rct_LoadingAreaRed)) do
			local code = nil
			for c in pairs(kit) do
				if GetItemTypeId(it) == FourCC(c) then
					code = c
				end
			end
			found[#found + 1] = code or ("other " .. GetItemTypeId(it))
			if code ~= nil then
				UnitAddItem(loaded, it)
				AT_Check(UnitHasItem(loaded, it), "loaded hero refused " .. code)
			else
				RemoveItem(it)
			end
		end
		table.sort(found)
		AT_Equal(table.concat(found, ","), "I03A,I504,I518", "items back after the load")
		local now = stats(loaded)
		for _, stat in ipairs(R.STATS) do
			near(now[stat], worn[stat], "loaded hero " .. stat)
		end
		local add = {critChance = 0.04, critDamage = 0.15, spellPower = 0.09, spellCritChance = 0.06, castingSpeed = 0.12, dodge = 0.07}
		for _, stat in ipairs(R.STATS) do
			near(worn[stat] - base[stat], add[stat] or 0, "worn kit " .. stat)
		end
		clearSlots(loaded)
	end)

	local function hoverShot(level, code, name)
		FV_WithHero(level, function(hero)
			clearSlots(hero)
			UnitAddItemToSlotById(hero, FourCC(code), 0)
			AT_Check(GetItemTypeId(UnitItemInSlot(hero, 0)) == FourCC(code), code .. " not in slot 0")
			ClearSelection()
			SelectUnit(hero, true)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			ClearTextMessages()
			AT_Wait(0.5)
			AT_Log("INFO SCREENSHOT " .. name .. "_inventory")
			AT_Wait(0.6)
			AT_Log("INFO HOVER " .. name)
			AT_Wait(15)
			ClearSelection()
			RemoveItem(UnitItemInSlot(hero, 0))
		end)
	end

	AT_Test("item_refactor_tooltip", function()
		hoverShot(35, "I03B", "item_refactor_tooltip")
	end)

	AT_Test("item_refactor_tooltip_tank", function()
		hoverShot(45, "I501", "item_refactor_tooltip_tank")
	end)
end

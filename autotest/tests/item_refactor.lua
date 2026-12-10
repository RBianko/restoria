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
		{code = "I00F", level = 5, abilities = {"A004", "A00B", "A3V8"}, stats = {}, gains = {str = 1, agi = 4, int = 1, attackSpeed = 0.01}},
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
		{code = "I02G", level = 15, abilities = {"A05O"}, stats = {spellPower = 0.02, healPower = 0.02}, gains = {int = 8}},
		{code = "I02H", level = 15, abilities = {"A00D", "A066", "A3V9"}, stats = {}, gains = {str = 3, armor = 2, moveSpeed = 3}},
		{code = "I02I", level = 15, abilities = {"A00E", "A02V"}, stats = {}, gains = {attack = 15, str = 5}},
		{code = "I02N", level = 15, abilities = {"A05O", "A077"}, stats = {}, gains = {int = 8, manaRegen = 1}},
		{code = "I007", level = 20, abilities = {"A5IE", "A05P"}, stats = {}, gains = {str = 6, agi = 6, int = 6, life = 100}},
		{code = "I013", level = 20, abilities = {"A05O"}, stats = {healPower = 0.06}, gains = {int = 8}},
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
	local GAIN_LINES = {
		["Damage"] = {"attack"}, ["Strength"] = {"str"}, ["Agility"] = {"agi"}, ["Intelligence"] = {"int"},
		["All Stats"] = {"str", "agi", "int"}, ["Armor"] = {"armor"}, ["Health"] = {"life"}, ["Mana"] = {"mana"},
		["Movement Speed"] = {"moveSpeed"}, ["Health Regeneration"] = {"lifeRegen"},
	}
	local FRACTION_LINES = {["Mana Regeneration"] = "manaRegen", ["Attack Speed"] = "attackSpeed"}
	local BONUS_KEYS = {"lifeRegen", "manaRegen", "attackSpeed"}
	local HERO_OF = {I013 = "H00G"}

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

	local function close(actual, expected, label)
		AT_Check(math.abs(actual - expected) < 0.01, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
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
		IssueImmediateOrder(hero, "stop")
	end

	local function bonuses(hero)
		local life, mana, speed = StatPanel.itemBonuses(hero)
		return {lifeRegen = life, manaRegen = mana, attackSpeed = speed}
	end

	-- FV_WithHero for a hero type an item is reserved for.
	local function withHero(level, unitType, fn)
		if unitType == nil then
			FV_WithHero(level, fn)
			return
		end
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
		local hero = CreateUnit(P, FourCC(unitType), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function expectedOf(row)
		local spec = {abilities = row.abilities}
		for k, v in pairs(row.gains) do
			spec[k] = v
		end
		for k, v in pairs(row.stats) do
			spec[k] = v
		end
		return spec
	end

	local function tooltipLines(it)
		local out = {}
		for number, percent, name in BlzGetItemExtendedTooltip(it):gmatch("%+(%d+)(%%?)|r ([%a ]+)") do
			out[#out + 1] = {value = tonumber(number), percent = percent == "%", name = name}
		end
		return out
	end

	local function checkTooltip(it, row, before, after, beforeBonus, afterBonus)
		local shown, scripted = {}, 0
		for _, line in ipairs(tooltipLines(it)) do
			local key, fraction, gains = KEYS[line.name], FRACTION_LINES[line.name], GAIN_LINES[line.name]
			if key ~= nil then
				AT_Check(line.percent, row.code .. " " .. line.name .. " shown without a percent sign")
				near((after[key] - before[key]) * 100, line.value, row.code .. " tooltip " .. line.name)
				scripted = scripted + 1
			elseif fraction ~= nil then
				AT_Check(line.percent, row.code .. " " .. line.name .. " shown without a percent sign")
				near((afterBonus[fraction] - beforeBonus[fraction]) * 100, line.value, row.code .. " tooltip " .. line.name)
				shown[fraction] = line.value / 100
			elseif gains ~= nil then
				AT_Check(not line.percent, row.code .. " " .. line.name .. " shown with a percent sign")
				for _, k in ipairs(gains) do
					shown[k] = (shown[k] or 0) + line.value
				end
			else
				AT_Check(false, row.code .. ": tooltip line " .. line.name .. " is no known stat")
			end
		end
		local count = 0
		for _ in pairs(row.stats) do
			count = count + 1
		end
		AT_Equal(scripted, count, row.code .. " scripted tooltip lines")
		for k, v in pairs(row.gains) do
			near(shown[k] or 0, v, row.code .. " tooltip " .. k)
		end
		for k, v in pairs(shown) do
			near(row.gains[k] or 0, v, row.code .. " tooltip shows " .. k)
		end
	end

	AT_Test("ir_items_abilities_stats_tooltips", function()
		for _, row in ipairs(IR_ITEMS) do
			withHero(row.level, HERO_OF[row.code], function(hero)
				local rates = FV_AttributeRates(hero)
				local snapshot, before, beforeBonus = FV_Snapshot(hero), stats(hero), bonuses(hero)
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
				FV_CheckGains(hero, snapshot, expectedOf(row), rates, row.code)
				local after, afterBonus = stats(hero), bonuses(hero)
				for _, key in ipairs(BONUS_KEYS) do
					near(afterBonus[key] - beforeBonus[key], row.gains[key] or 0, row.code .. " " .. key)
				end
				checkTooltip(it, row, before, after, beforeBonus, afterBonus)
				RemoveItem(it)
				AT_Wait(0.1)
				local gone, goneStats, goneBonus = FV_Snapshot(hero), stats(hero), bonuses(hero)
				for key, value in pairs(snapshot) do
					close(gone[key], value, row.code .. " " .. key .. " after the drop")
				end
				for _, stat in ipairs(R.STATS) do
					near(goneStats[stat], before[stat], row.code .. " " .. stat .. " after the drop")
				end
				for _, key in ipairs(BONUS_KEYS) do
					near(goneBonus[key], beforeBonus[key], row.code .. " " .. key .. " after the drop")
				end
				for _, code in ipairs(row.abilities) do
					AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, row.code .. ": " .. code .. " left after the drop")
				end
			end)
		end
		AT_Log("INFO checked " .. #IR_ITEMS .. " refactored items", true)
	end)

	local function measuredManaRate(hero, seconds)
		SetUnitState(hero, UNIT_STATE_MANA, 0)
		AT_Wait(seconds)
		return GetUnitState(hero, UNIT_STATE_MANA) / seconds
	end

	local function measuredLifeRate(hero, seconds)
		SetWidgetLife(hero, BlzGetUnitMaxHP(hero) * 0.5)
		local start = GetWidgetLife(hero)
		AT_Wait(seconds)
		return (GetWidgetLife(hero) - start) / seconds
	end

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
		FV_WithHero(50, function(hero)
			moveToQuietSpot(hero)
			local bare = select(2, StatPanel.itemBonuses(hero))
			local it = give(hero, "I513")
			local field = BlzGetAbilityRealLevelField(BlzGetItemAbility(it, FourCC("A3R2")), ABILITY_RLF_MANA_REGENERATION_BONUS_AS_FRACTION_OF_NORMAL, 0)
			near(field, 3.0, "A3R2 mana regeneration field")
			near(select(2, StatPanel.itemBonuses(hero)) - bare, 3.0, "the stat panel counts A3R2")
			local want = R.find(R.model(StatPanel.input(hero)), "manaRegen").value
			local measured = measuredManaRate(hero, 3.0)
			AT_Log(string.format("FACT item refactor I513 (A3R2): MP/s on the panel %.2f, measured %.2f", want, measured))
			AT_Check(math.abs(measured - want) <= math.max(0.15, want * 0.08), "I513: MP/s on the panel differs from the measured rate")
		end)
	end)

	AT_Test("ir_stat_panel_rows", function()
		local kit = {"I589", "I504", "I511", "I518", "I515", "I531"}
		local add = {critChance = 0.08, critDamage = 0.20, spellCritChance = 0.16, spellCritDamage = 0.30, castingSpeed = 0.12,
			dodge = 0.07, parry = 0.07, spellPower = 0.16, healPower = 0.05}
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

	AT_Test("ir2_new_abilities_on_natives", function()
		local cases = {
			{code = "I008", level = 5, ability = "A3V4", want = {str = 4}, read = "str", value = 4},
			{code = "I00D", level = 5, ability = "A3V5", want = {int = 4, mana = 40}, read = "int", value = 4},
			{code = "I009", level = 5, ability = "A3V6", want = {armor = 1, life = 50}, read = "armor", value = 1},
			{code = "I00D", level = 5, ability = "A3V7", want = {int = 4, mana = 40}, read = "mana", value = 40},
			{code = "I01L", level = 10, ability = "A3V9", want = {agi = 5, moveSpeed = 3}, read = "moveSpeed", value = 3},
			{code = "I006", level = 5, ability = "A3V3", want = {attack = 8, str = 2}, read = "str", value = 2},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(case.level, function(hero)
				local rates = FV_AttributeRates(hero)
				local before = FV_Snapshot(hero)
				local it = give(hero, case.code)
				local spec = {abilities = {case.ability}}
				for k, v in pairs(case.want) do
					spec[k] = v
				end
				FV_CheckGains(hero, before, spec, rates, case.code .. " " .. case.ability)
				local gained = FV_Snapshot(hero)[case.read] - before[case.read]
				AT_Log(string.format("FACT item refactor 2 %s (%s): %s +%.2f on the hero", case.code, case.ability, case.read, gained))
				UnitRemoveAbility(hero, FourCC(case.ability))
				close(FV_Snapshot(hero)[case.read] - before[case.read], gained - case.value, case.code .. ": " .. case.read .. " without " .. case.ability)
				RemoveItem(it)
			end)
		end
	end)

	local damageLog = nil
	local hooked = false

	local function hook()
		if not hooked then
			hooked = true
			Damage.onAfter(function(e)
				if damageLog ~= nil then
					damageLog(e)
				end
			end)
		end
	end

	local function nextAttack(hero, target)
		local got = nil
		damageLog = function(e)
			if got == nil and e.source == hero and e.target == target and e.isAttack then
				got = e.amount
			end
		end
		IssueTargetOrder(hero, "attack", target)
		AT_WaitUntil(function() return got ~= nil end, 6.0, 0.03)
		damageLog = nil
		IssueImmediateOrder(hero, "stop")
		return got
	end

	local function rawDamage(hero)
		return BlzGetUnitBaseDamage(hero, 0) + BlzGetUnitDiceNumber(hero, 0) * BlzGetUnitDiceSides(hero, 0) + Stats.attackBonus(hero)
	end

	AT_Test("ir2_use_ability_first_in_list", function()
		FV_WithHero(10, function(hero)
			moveToQuietSpot(hero)
			local int = GetHeroInt(hero, true)
			local it = give(hero, "I01O")
			AT_Equal(BlzGetItemAbilityByIndex(it, 0), BlzGetItemAbility(it, FourCC("A03H")), "I01O first item ability")
			close(GetHeroInt(hero, true) - int, 6, "I01O intelligence")
			SetUnitState(hero, UNIT_STATE_MANA, 0)
			SetUnitInvulnerable(hero, false)
			AT_Check(UnitUseItem(hero, it), "I01O could not be used")
			AT_Wait(0.2)
			SetUnitInvulnerable(hero, true)
			local mana = GetUnitState(hero, UNIT_STATE_MANA)
			AT_Log(string.format("FACT item refactor 2 I01O use (A03H first in iabi): mana 0 -> %.1f, cooldown %.1f s, item kept %s", mana,
				BlzGetUnitAbilityCooldownRemaining(hero, FourCC("A03H")), tostring(UnitHasItem(hero, it))))
			AT_Check(mana >= 25 and mana < 27, "I01O use restored " .. mana .. " mana, expected 25")
			AT_Check(UnitHasItem(hero, it), "the use consumed I01O")
			close(GetHeroInt(hero, true) - int, 6, "I01O intelligence after the use")
			RemoveItem(it)
		end)
	end)

	AT_Test("ir2_damage_bonus_measured", function()
		hook()
		FV_WithHero(5, function(hero)
			moveToQuietSpot(hero)
			BlzSetUnitDiceNumber(hero, 1, 0)
			BlzSetUnitDiceSides(hero, 1, 0)
			local target = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("hfoo"), QUIET_X + 100, QUIET_Y, 180)
			BlzSetUnitMaxHP(target, 100000)
			SetWidgetLife(target, 100000)
			BlzSetUnitArmor(target, 0)
			PauseUnit(target, true)
			local ok, err = pcall(function()
				local raw = rawDamage(hero)
				local bare = nextAttack(hero, target)
				AT_Check(bare ~= nil and bare > 0, "no attack on the footman without the axe")
				AT_Wait(0.5)
				give(hero, "I006")
				AT_Equal(Stats.attackBonus(hero), 8, "A3V0 attack bonus")
				local armed = nextAttack(hero, target)
				AT_Check(armed ~= nil, "no attack on the footman with the axe")
				local want = bare * rawDamage(hero) / raw
				AT_Log(string.format("FACT item refactor 2 I006 (A3V0 +8): hit %.2f -> %.2f, expected %.2f (raw %d -> %d)", bare, armed, want, raw, rawDamage(hero)))
				AT_Check(math.abs(armed - want) <= 0.02 * want, "I006: the hit did not grow by the +8 damage")
			end)
			damageLog = nil
			RemoveUnit(target)
			AT_Check(ok, err)
		end)
	end)

	local swings = {}
	local listening = false

	AT_Test("ir2_attack_speed_measured", function()
		if not listening then
			listening = true
			Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function()
				local list = swings[GetAttacker()]
				if list ~= nil then
					list[#list + 1] = Clock.now()
				end
			end)
		end
		FV_WithHero(50, function(hero)
			moveToQuietSpot(hero)
			local bare = bonuses(hero).attackSpeed
			give(hero, "I501")
			give(hero, "I517")
			give(hero, "I00L")
			near(bonuses(hero).attackSpeed - bare, 0.05 + 0.05 + 0.04, "kit attack speed (A02I twice, A06B) in the stat panel")
			local want = R.find(R.model(StatPanel.input(hero)), "interval").value
			local target = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("hfoo"), QUIET_X + 90, QUIET_Y, 180)
			BlzSetUnitMaxHP(target, 1000000)
			SetWidgetLife(target, 1000000)
			PauseUnit(target, true)
			swings[hero] = {}
			AT_Check(IssueTargetOrder(hero, "attack", target), "attack order rejected")
			AT_WaitUntil(function() return #swings[hero] >= 7 end, want * 9 + 3, 0.05)
			local list = swings[hero]
			swings[hero] = nil
			IssueImmediateOrder(hero, "stop")
			RemoveUnit(target)
			AT_Check(#list >= 7, "only " .. #list .. " swings")
			local measured = (list[#list] - list[2]) / (#list - 2)
			AT_Log(string.format("FACT item refactor 2 attack speed kit I501, I517, I00L: interval %.3f s on the panel, measured %.3f s", want, measured))
			AT_Check(math.abs(measured - want) <= want * 0.03, "the attack interval on the panel differs from the measured one")
		end)
	end)

	local MANA_CASES = {
		{code = "I02O", level = 20, ability = "A3VA", fraction = 0.40},
		{code = "I031", level = 25, ability = "A3VB", fraction = 0.50},
		{code = "I032", level = 25, ability = "A3VC", fraction = 0.75},
		{code = "I513", level = 50, ability = "A3R2", fraction = 3.00},
	}

	AT_Test("ir2_mana_regeneration_measured", function()
		for _, case in ipairs(MANA_CASES) do
			FV_WithHero(case.level, function(hero)
				moveToQuietSpot(hero)
				local it = give(hero, case.code)
				local field = BlzGetAbilityRealLevelField(BlzGetItemAbility(it, FourCC(case.ability)), ABILITY_RLF_MANA_REGENERATION_BONUS_AS_FRACTION_OF_NORMAL, 0)
				near(field, case.fraction, case.ability .. " field")
				local with = measuredManaRate(hero, 3.0)
				UnitRemoveAbility(hero, FourCC(case.ability))
				local without = measuredManaRate(hero, 3.0)
				AT_Log(string.format("FACT item refactor 2 %s (%s +%d%%): MP/s %.2f with, %.2f without, x%.3f", case.code, case.ability,
					math.floor(case.fraction * 100 + 0.5), with, without, with / math.max(without, 0.001)))
				AT_Check(without > 0 and math.abs(with / without - (1 + case.fraction)) <= 0.08 * (1 + case.fraction),
					case.code .. ": " .. case.ability .. " multiplies the mana rate by " .. (with / math.max(without, 0.001)) .. ", expected " .. (1 + case.fraction))
				RemoveItem(it)
			end)
		end
	end)

	local LIFE_CASES = {
		{code = "I033", level = 25, ability = "A3VD", perSecond = 12},
		{code = "I590", level = 30, ability = "A3VE", perSecond = 15},
		{code = "I530", level = 45, ability = "A3VF", perSecond = 18},
		{code = "I512", level = 50, ability = "A3VG", perSecond = 20},
	}

	AT_Test("ir2_health_regeneration_measured", function()
		for _, case in ipairs(LIFE_CASES) do
			FV_WithHero(case.level, function(hero)
				moveToQuietSpot(hero)
				local it = give(hero, case.code)
				local field = BlzGetAbilityIntegerLevelField(BlzGetItemAbility(it, FourCC(case.ability)), ABILITY_ILF_HIT_POINTS_REGENERATED_PER_SECOND, 0)
				AT_Equal(field, case.perSecond, case.ability .. " field")
				local with = measuredLifeRate(hero, 2.0)
				UnitRemoveAbility(hero, FourCC(case.ability))
				local without = measuredLifeRate(hero, 2.0)
				AT_Log(string.format("FACT item refactor 2 %s (%s): HP/s %.2f with, %.2f without", case.code, case.ability, with, without))
				AT_Check(math.abs(with - without - case.perSecond) <= 0.5, case.code .. ": " .. case.ability .. " regenerates " .. (with - without) .. " HP/s, expected " .. case.perSecond)
				RemoveItem(it)
			end)
		end
	end)

	local function panelRates(hero)
		local model = R.model(StatPanel.input(hero))
		return R.find(model, "lifeRegen"), R.find(model, "manaRegen")
	end

	AT_Test("ir2_stat_panel_regeneration_rows", function()
		FV_WithHero(50, function(hero)
			moveToQuietSpot(hero)
			local bareLife, bareMana = panelRates(hero)
			give(hero, "I513")
			give(hero, "I512")
			local life, mana = panelRates(hero)
			near(life.value - bareLife.value, 20 + 0.02 * 15, "HP/s row gains the Girdle's 20 and its Strength")
			AT_Check(life.green and mana.green, "regeneration rows not green with the items")
			local lifeRate, manaRate = measuredLifeRate(hero, 3.0), measuredManaRate(hero, 3.0)
			AT_Log(string.format("FACT item refactor 2 panel with I513 and I512: HP/s %.2f measured %.2f, MP/s %.2f measured %.2f (bare %.2f / %.2f)",
				life.value, lifeRate, mana.value, manaRate, bareLife.value, bareMana.value))
			AT_Check(math.abs(lifeRate - life.value) <= math.max(0.15, life.value * 0.05), "HP/s on the panel differs from the measured rate")
			AT_Check(math.abs(manaRate - mana.value) <= math.max(0.15, mana.value * 0.05), "MP/s on the panel differs from the measured rate")
		end)
	end)

	local SETS = {
		{name = "Gravewatch Bulwark", items = {"I510", "I511", "I512"}, on = {"A5II", "A5IK"}, off = {"A5IJ"},
			gains = {str = 12, life = 200}, parry = 0.06 + 0.07, lifeRegen = 20},
		{name = "Mourning Weave", items = {"I513", "I514", "I515"}, on = {"A5IL", "A5IM"}, off = {},
			gains = {int = 10}, manaRegen = 3.0 + 1.5},
	}

	AT_Test("ir2_set_tiers", function()
		for _, set in ipairs(SETS) do
			FV_WithHero(50, function(hero)
				moveToQuietSpot(hero)
				local rates = FV_AttributeRates(hero)
				local items = {give(hero, set.items[1]), give(hero, set.items[2])}
				local before, beforeBonus = FV_Snapshot(hero), bonuses(hero)
				local third = give(hero, set.items[3])
				AT_Equal(ItemSets.pieces(hero)[set.name], 3, set.name .. " pieces")
				local after, afterBonus = FV_Snapshot(hero), bonuses(hero)
				for _, code in ipairs(set.on) do
					AT_Check(GetUnitAbilityLevel(hero, FourCC(code)) > 0, set.name .. " 3 pieces lack " .. code)
				end
				for _, code in ipairs(set.off) do
					AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, set.name .. " 3 pieces still give " .. code)
				end
				local str, int = set.gains.str or 0, set.gains.int or 0
				local thirdSpec = {}
				for _, row in ipairs(IR_ITEMS) do
					if row.code == set.items[3] then
						thirdSpec = row.gains
					end
				end
				close(after.str - before.str, str + (thirdSpec.str or 0), set.name .. " strength")
				close(after.int - before.int, int + (thirdSpec.int or 0), set.name .. " intelligence")
				close(after.life - before.life, (set.gains.life or 0) + (thirdSpec.life or 0) + (str + (thirdSpec.str or 0)) * rates.life, set.name .. " max life")
				if set.parry then
					near(Stats.get(hero, "parry"), set.parry, set.name .. " parry is the shield's and the plate's only")
				end
				if set.lifeRegen then
					near(afterBonus.lifeRegen, set.lifeRegen, set.name .. " flat HP/s")
				end
				if set.manaRegen then
					near(afterBonus.manaRegen, set.manaRegen, set.name .. " mana regeneration fractions")
					local want = select(2, panelRates(hero)).value
					local measured = measuredManaRate(hero, 3.0)
					AT_Log(string.format("FACT item refactor 2 %s 3 pieces: MP/s on the panel %.2f, measured %.2f", set.name, want, measured))
					AT_Check(math.abs(measured - want) <= math.max(0.15, want * 0.05), set.name .. ": MP/s on the panel differs from the measured rate")
				end
				RemoveItem(third)
				AT_Wait(0.1)
				for _, code in ipairs(set.on) do
					AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, set.name .. " " .. code .. " left with the third piece")
				end
				local back, backBonus = FV_Snapshot(hero), bonuses(hero)
				for key, value in pairs(before) do
					close(back[key], value, set.name .. " " .. key .. " back at 2 pieces")
				end
				for _, key in ipairs(BONUS_KEYS) do
					near(backBonus[key], beforeBonus[key], set.name .. " " .. key .. " back at 2 pieces")
				end
				for _, it in ipairs(items) do
					RemoveItem(it)
				end
			end)
		end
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

	-- Saves the player's hero wearing the kit, loads it back and puts the kit on the loaded hero; returns both heroes.
	local function roundTrip(kit, level)
		local hero = load(save())
		if GetHeroLevel(hero) < level then
			SetHeroLevel(hero, level, false)
		end
		clearSlots(hero)
		if udg_Pet[1] ~= nil then
			clearSlots(udg_Pet[1])
		end
		for _, it in ipairs(boundOn(gg_rct_LoadingAreaRed)) do
			RemoveItem(it)
		end
		AT_Wait(0.1)
		local base = {stats = stats(hero), natives = FV_Snapshot(hero), bonuses = bonuses(hero)}
		local codes = {}
		for code in pairs(kit) do
			codes[#codes + 1] = code
			local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
			Items.bind(it, P)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "hero refused " .. code)
		end
		table.sort(codes)
		local worn = {stats = stats(hero), natives = FV_Snapshot(hero), bonuses = bonuses(hero)}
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
		AT_Equal(table.concat(found, ","), table.concat(codes, ","), "items back after the load")
		local now = {stats = stats(loaded), natives = FV_Snapshot(loaded), bonuses = bonuses(loaded)}
		for _, stat in ipairs(R.STATS) do
			near(now.stats[stat], worn.stats[stat], "loaded hero " .. stat)
		end
		return base, worn, now, loaded
	end

	AT_Test("ir_save_load_round_trip", function()
		local base, worn, _, loaded = roundTrip({I03A = true, I504 = true, I518 = true}, 50)
		local add = {critChance = 0.08, spellPower = 0.09, spellCritChance = 0.06, castingSpeed = 0.12, dodge = 0.07}
		for _, stat in ipairs(R.STATS) do
			near(worn.stats[stat] - base.stats[stat], add[stat] or 0, "worn kit " .. stat)
		end
		clearSlots(loaded)
	end)

	AT_Test("ir2_save_load_round_trip", function()
		local base, worn, now, loaded = roundTrip({I513 = true, I512 = true, I517 = true}, 50)
		near(worn.bonuses.lifeRegen - base.bonuses.lifeRegen, 20, "worn kit HP/s")
		near(worn.bonuses.manaRegen - base.bonuses.manaRegen, 3.0, "worn kit mana regeneration")
		near(worn.bonuses.attackSpeed - base.bonuses.attackSpeed, 0.05, "worn kit attack speed")
		near(worn.stats.critChance - base.stats.critChance, 0.12, "worn kit critical chance")
		for _, key in ipairs(BONUS_KEYS) do
			near(now.bonuses[key], worn.bonuses[key], "loaded hero " .. key)
		end
		for _, key in ipairs({"str", "agi", "int", "life", "mana", "armor"}) do
			close(now.natives[key], worn.natives[key], "loaded hero " .. key)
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

	AT_Test("item_refactor_2_tooltip", function()
		hoverShot(50, "I513", "item_refactor_2_tooltip")
	end)

	AT_Test("items2_tooltip_girdle", function()
		hoverShot(50, "I512", "items2_girdle")
	end)

	AT_Test("items2_tooltip_hushwand", function()
		hoverShot(40, "I03R", "items2_hushwand")
	end)

	AT_Test("items2_tooltip_gloves", function()
		hoverShot(30, "I58C", "items2_gloves")
	end)

	AT_Test("items2_tooltip_ring", function()
		hoverShot(10, "I00L", "items2_ring")
	end)

	local function setBuffShot(items, buff, name)
		FV_WithHero(50, function(hero)
			moveToQuietSpot(hero)
			clearSlots(hero)
			SetUnitInvulnerable(hero, false)
			BT_Guarded[hero] = true
			local ok, err = pcall(function()
				for _, code in ipairs(items) do
					give(hero, code)
				end
				local index = nil
				AT_WaitUntil(function()
					local list = BuffBar.rows(P).buffs
					for i = 1, #list do
						if list[i].key == buff then
							index = i
						end
					end
					return index ~= nil
				end, 3.0, 0.05)
				AT_Check(index ~= nil, buff .. " not on the buff bar")
				ClearSelection()
				SelectUnit(hero, true)
				SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
				ClearTextMessages()
				AT_Wait(0.5)
				BuffBarPanel.showTooltip(1, index, true)
				AT_Log("INFO SCREENSHOT " .. name)
				AT_Wait(0.6)
				BuffBarPanel.showTooltip(1, index, false)
			end)
			ClearSelection()
			BT_Guarded[hero] = nil
			SetUnitInvulnerable(hero, true)
			clearSlots(hero)
			AT_Check(ok, err)
		end)
	end

	AT_Test("items2_set_buff_gravewatch", function()
		setBuffShot({"I510", "I511", "I512"}, "B5I2", "items2_set_gravewatch3")
	end)

	AT_Test("items2_set_buff_mourning", function()
		setBuffShot({"I513", "I514", "I515"}, "B5I5", "items2_set_mourning3")
	end)
end

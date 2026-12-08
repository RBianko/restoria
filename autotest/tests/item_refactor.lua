do
	local P = Player(0)
	local R = StatPanelRules
	local QUIET_X, QUIET_Y = 3500, -10000

	-- Kept equal to the map by tests/item_refactor_test.py.
	IR_ITEMS = {
		{code = "I02Z", level = 25, abilities = {"A06I", "A05P"}, stats = {parry = 0.04}},
		{code = "I030", level = 25, abilities = {"A05K", "A060"}, stats = {critChance = 0.03}},
		{code = "I031", level = 25, abilities = {"A077"}, stats = {spellPower = 0.06, spellCritChance = 0.03, castingSpeed = 0.10}},
		{code = "I032", level = 25, abilities = {"A069", "A00G"}, stats = {healPower = 0.04, spellCritChance = 0.03}},
		{code = "I034", level = 25, abilities = {"A078", "A06D"}, stats = {dodge = 0.04}},
		{code = "I042", level = 25, abilities = {"A06K", "A00E"}, stats = {critChance = 0.03, critDamage = 0.20}},
		{code = "I588", level = 30, abilities = {"A06I", "A00J"}, stats = {parry = 0.05}},
		{code = "I590", level = 30, abilities = {"A05S", "A00J", "A066"}, stats = {parry = 0.04}},
		{code = "I589", level = 30, abilities = {"A05K"}, stats = {critChance = 0.04, critDamage = 0.20}},
		{code = "I58C", level = 30, abilities = {"A06D", "A02I", "A05P"}, stats = {critChance = 0.03}},
		{code = "I592", level = 30, abilities = {"A078", "A06F"}, stats = {dodge = 0.05}},
		{code = "I58A", level = 30, abilities = {"A05I"}, stats = {spellPower = 0.03, healPower = 0.03, spellCritChance = 0.04}},
		{code = "I58B", level = 30, abilities = {"A05O", "A00L", "A069", "A05P"}, stats = {}},
		{code = "I591", level = 30, abilities = {"A00G"}, stats = {spellPower = 0.05, spellCritChance = 0.04, spellCritDamage = 0.20}},
		{code = "I039", level = 35, abilities = {"A06I", "A05S", "A05P"}, stats = {parry = 0.05}},
		{code = "I03A", level = 35, abilities = {"A05V"}, stats = {critChance = 0.04, critDamage = 0.15}},
		{code = "I03B", level = 35, abilities = {"A00G"}, stats = {spellPower = 0.07, spellCritChance = 0.05, spellCritDamage = 0.20}},
		{code = "I03C", level = 35, abilities = {"A069", "A00G"}, stats = {healPower = 0.08, spellCritChance = 0.04}},
		{code = "I03D", level = 35, abilities = {"A05R", "A05P"}, stats = {dodge = 0.04}},
		{code = "I03F", level = 35, abilities = {"A067", "A3R2", "A063"}, stats = {}},
		{code = "I03G", level = 35, abilities = {"A5I1", "A064"}, stats = {dodge = 0.05}},
		{code = "I043", level = 35, abilities = {"A079", "A05X"}, stats = {critChance = 0.05}},
		{code = "I03W", level = 37, abilities = {"A067"}, stats = {spellPower = 0.08, spellCritChance = 0.05, castingSpeed = 0.10}},
		{code = "I03H", level = 40, abilities = {"A5I1", "A06G"}, stats = {critChance = 0.06}},
		{code = "I03N", level = 40, abilities = {"A062", "A00E", "A05P"}, stats = {parry = 0.06}},
		{code = "I03P", level = 40, abilities = {"A5I1", "A064", "A066"}, stats = {parry = 0.04}},
		{code = "I03Q", level = 40, abilities = {"A5I6", "A064", "A069"}, stats = {}},
		{code = "I03R", level = 40, abilities = {"A069", "A05O"}, stats = {spellPower = 0.09, castingSpeed = 0.10}},
		{code = "I03S", level = 40, abilities = {"A05I"}, stats = {spellPower = 0.06, spellCritChance = 0.05, spellCritDamage = 0.20}},
		{code = "I03T", level = 40, abilities = {"A05V", "A06D"}, stats = {critChance = 0.06}},
		{code = "I03U", level = 40, abilities = {"A06C", "A06E"}, stats = {critDamage = 0.15}},
		{code = "I500", level = 45, abilities = {"A062", "A5I1", "A05P"}, stats = {parry = 0.06}},
		{code = "I501", level = 45, abilities = {"A5I9", "A5I3"}, stats = {critChance = 0.05, parry = 0.06}},
		{code = "I502", level = 45, abilities = {"A05V", "A05S"}, stats = {critChance = 0.04, parry = 0.06}},
		{code = "I503", level = 45, abilities = {"A05V"}, stats = {critChance = 0.06, critDamage = 0.25}},
		{code = "I504", level = 45, abilities = {"A05I"}, stats = {spellPower = 0.09, spellCritChance = 0.06, castingSpeed = 0.12}},
		{code = "I505", level = 45, abilities = {"A05O"}, stats = {healPower = 0.09, spellCritChance = 0.06, spellCritDamage = 0.20}},
		{code = "I506", level = 45, abilities = {"A05R", "A05I", "A3R2"}, stats = {}},
		{code = "I530", level = 45, abilities = {"A5I1", "A02X", "A066"}, stats = {dodge = 0.06}},
		{code = "I531", level = 45, abilities = {"A05Y", "A00J"}, stats = {critChance = 0.04, spellCritChance = 0.04}},
		{code = "I510", level = 50, abilities = {"A010", "A5I0", "A00J"}, stats = {parry = 0.06}},
		{code = "I512", level = 50, abilities = {"A05X", "A064", "A00Z"}, stats = {parry = 0.04}},
		{code = "I513", level = 50, abilities = {"A067", "A3R2", "A063"}, stats = {spellPower = 0.05}},
		{code = "I515", level = 50, abilities = {}, stats = {spellPower = 0.07, healPower = 0.05, spellCritChance = 0.06, spellCritDamage = 0.30}},
		{code = "I516", level = 50, abilities = {"A3R1", "A02X"}, stats = {dodge = 0.07}},
		{code = "I517", level = 50, abilities = {"A06F", "A5IC"}, stats = {critChance = 0.07}},
		{code = "I518", level = 50, abilities = {"A05R", "A02Y"}, stats = {dodge = 0.07}},
		{code = "I532", level = 50, abilities = {"A05X", "A061"}, stats = {critChance = 0.06}},
		{code = "I520", level = 55, abilities = {"A5I6", "A05P"}, stats = {healPower = 0.10, spellCritChance = 0.07}},
		{code = "I522", level = 55, abilities = {"A5IA", "A5I3"}, stats = {critChance = 0.09, critDamage = 0.30}},
		{code = "I009", level = 5, abilities = {"A00Z", "A05P", "A581"}, stats = {}},
		{code = "I00C", level = 5, abilities = {"A00B", "A00K", "A02L"}, stats = {}},
		{code = "I00G", level = 5, abilities = {"A01V", "A3R0"}, stats = {}},
		{code = "I02B", level = 20, abilities = {"A00Z", "A05P", "A05L"}, stats = {}},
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

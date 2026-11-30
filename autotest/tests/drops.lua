do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function itemCode(id)
		return string.char((id >> 24) & 255, (id >> 16) & 255, (id >> 8) & 255, id & 255)
	end

	local function itemsNear(x, y, radius)
		local found = {}
		local r = Rect(x - radius, y - radius, x + radius, y + radius)
		EnumItemsInRect(r, nil, function()
			found[#found + 1] = GetEnumItem()
		end)
		RemoveRect(r)
		return found
	end

	function DT_WithRolls(values, fn)
		local native = Drops.random
		local i = 0
		Drops.random = function()
			i = i + 1
			if values == "hit" then
				return 0
			end
			return values[i] or 101
		end
		local ok, err = pcall(fn)
		Drops.random = native
		if not ok then
			error(err, 0)
		end
	end

	function DT_NewItems(x, y, radius, fn)
		local before = {}
		for _, it in ipairs(itemsNear(x, y, radius)) do
			before[it] = true
		end
		fn()
		local codes = {}
		for _, it in ipairs(itemsNear(x, y, radius)) do
			if not before[it] then
				codes[#codes + 1] = itemCode(GetItemTypeId(it))
				RemoveItem(it)
			end
		end
		table.sort(codes)
		return table.concat(codes, ",")
	end

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 900, GetRectCenterY(gg_rct_HeroSpawn1stVillage)
	end

	local function killCreep(code)
		local sx, sy = spot()
		local u = CreateUnit(AGGRO, FourCC(code), sx, sy, 0)
		PauseUnit(u, true)
		local x, y = GetUnitX(u), GetUnitY(u)
		return DT_NewItems(x, y, 200, function()
			KillUnit(u)
		end)
	end

	local function checkRow(row)
		for k, entry in ipairs(row.entries) do
			local rolls = {}
			for i = 1, k - 1 do
				rolls[i] = 101
			end
			rolls[k] = 0
			local got
			DT_WithRolls(rolls, function()
				got = killCreep(row.unit)
			end)
			AT_Equal(got, entry.code, row.zone .. " " .. row.unit .. " item " .. k)
		end
		local none
		DT_WithRolls({}, function()
			none = killCreep(row.unit)
		end)
		AT_Equal(none, "", row.unit .. " with every roll missing")
		AT_Log("INFO " .. row.unit .. " drops " .. #row.entries .. " items", true)
	end

	AT_Test("drops_creep_rows", function()
		for _, row in ipairs(Drops.creeps) do
			if row.live then
				checkRow(row)
			else
				AT_Log("INFO " .. row.unit .. " skipped: its row is off (missing object)", true)
			end
		end
	end)

	AT_Test("drops_former_dead_rows", function()
		for _, case in ipairs({{"n006", 3, "I027"}, {"n003", 3, "I021"}, {"n001", 3, "I00I"}, {"n00D", 3, "I02E"}, {"n00D", 4, "I00L"}}) do
			local rolls = {}
			for i = 1, case[2] - 1 do
				rolls[i] = 101
			end
			rolls[case[2]] = 5
			local got
			DT_WithRolls(rolls, function()
				got = killCreep(case[1])
			end)
			AT_Equal(got, case[3], case[1] .. " item " .. case[2] .. " at a roll of 5")
		end
	end)

	AT_Test("drops_make_entry", function()
		local x, y = spot()
		local calls = 0
		Drops.maker("autotest_probe", function(mx, my)
			calls = calls + 1
			return CreateItem(FourCC("I029"), mx, my)
		end)
		local entries = Drops.compileItems({{make = "autotest_probe", chance = 50}}, "autotest")
		local got = DT_NewItems(x, y, 200, function()
			Drops.spawn(Drops.roll(entries, "each", function() return 10 end), x, y, nil)
		end)
		AT_Equal(got, "I029", "maker item")
		AT_Equal(calls, 1, "maker calls")
	end)
end

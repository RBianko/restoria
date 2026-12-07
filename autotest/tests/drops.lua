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

	-- Rolls that miss every group but `hit` and pick entry `pick` of that group (the midpoint of its weight band).
	function DT_GroupRolls(groups, hit, pick)
		local rolls = {}
		for g = 1, hit - 1 do
			rolls[#rolls + 1] = 101
		end
		local entries, total, before = groups[hit].entries, 0, 0
		for i = 1, #entries do
			total = total + entries[i].weight
		end
		for i = 1, pick - 1 do
			before = before + entries[i].weight
		end
		rolls[#rolls + 1] = 0
		rolls[#rolls + 1] = 100 * (before + entries[pick].weight / 2) / total
		return rolls
	end

	function DT_CheckCreepRow(row, kill)
		for g, group in ipairs(row.groups) do
			for k, entry in ipairs(group.entries) do
				local got
				DT_WithRolls(DT_GroupRolls(row.groups, g, k), function()
					got = kill(row.unit)
				end)
				AT_Equal(got, entry.code, row.zone .. " " .. row.unit .. " " .. group.name .. " item " .. k)
			end
		end
		local none
		DT_WithRolls({}, function()
			none = kill(row.unit)
		end)
		AT_Equal(none, "", row.unit .. " with every roll missing")
	end

	AT_Test("drops_creep_rows", function()
		for _, row in ipairs(Drops.creeps) do
			if row.live then
				DT_CheckCreepRow(row, killCreep)
				AT_Log("INFO " .. row.unit .. " drops from " .. #row.groups .. " groups", true)
			else
				AT_Check(false, row.unit .. " drop row is off (missing object)")
			end
		end
	end)

	AT_Test("drops_groups_one_item_each", function()
		for _, unit in ipairs({"n006", "n003"}) do
			local row
			for _, r in ipairs(Drops.creeps) do
				if r.unit == unit then
					row = r
				end
			end
			AT_Check(row ~= nil and row.live, unit .. " drop row is off")
			local got
			DT_WithRolls("hit", function()
				got = killCreep(unit)
			end)
			local want = {}
			for _, group in ipairs(row.groups) do
				want[#want + 1] = group.entries[1].code
			end
			table.sort(want)
			AT_Equal(got, table.concat(want, ","), unit .. " drops exactly one item per hit group")
		end
	end)

	AT_Test("drops_make_entry", function()
		local x, y = spot()
		local calls = 0
		Drops.maker("autotest_probe", function(mx, my)
			calls = calls + 1
			return CreateItem(FourCC("I029"), mx, my)
		end)
		local groups = Drops.compileGroups({{name = "probe", chance = 50, items = {{make = "autotest_probe", weight = 1}}}}, "autotest")
		local got = DT_NewItems(x, y, 200, function()
			Drops.spawn(Drops.rollGroups(groups, function() return 10 end), x, y, nil)
		end)
		AT_Equal(got, "I029", "maker item")
		AT_Equal(calls, 1, "maker calls")
	end)
end

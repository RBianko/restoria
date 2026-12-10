do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local P = Player(0)

	local STONES = {
		{code = "I020", name = "Enhancement Stone"},
		{code = "I5E2", name = "Greater Enhancement Stone"},
		{code = "I5E3", name = "Superior Enhancement Stone"},
	}

	local function creepRow(unit)
		for _, row in ipairs(Drops.creeps) do
			if row.unit == unit then
				return row
			end
		end
	end

	local function groupIndex(row, name)
		for i, g in ipairs(row.groups) do
			if g.name == name then
				return i, g
			end
		end
	end

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
	end

	local function killFor(unit)
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 900, GetRectCenterY(gg_rct_HeroSpawn1stVillage)
		local u = CreateUnit(AGGRO, FourCC(unit), x, y, 0)
		PauseUnit(u, true)
		return DT_NewItems(GetUnitX(u), GetUnitY(u), 200, function()
			KillUnit(u)
		end)
	end

	local function give(hero, code, charges)
		local x, y = spot()
		local it = CreateItem(FourCC(code), x, y)
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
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

	local function chargesOf(hero, code)
		local list = {}
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				list[#list + 1] = GetItemCharges(it)
			end
		end
		return table.concat(list, ",")
	end

	local function clearSlots(hero)
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
	end

	local function plain(text)
		return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
	end

	AT_Test("creep_elixirs_drop", function()
		local cases = {{"n001", "I017", "I018"}, {"n00J", "I566", "I567"}, {"ngh2", "I568", "I569"}, {"n5C1", "I56A", "I56B"}}
		for _, case in ipairs(cases) do
			local row = creepRow(case[1])
			AT_Check(row ~= nil and row.live, case[1] .. " drop row is off")
			local g, group = groupIndex(row, "elixirs")
			AT_Check(group ~= nil and group.chance == 2.5, case[1] .. " has no 2.5 % elixirs group")
			for pick = 1, 2 do
				local got
				DT_WithRolls(DT_GroupRolls(row.groups, g, pick), function()
					got = killFor(case[1])
				end)
				AT_Equal(got, case[pick + 1], case[1] .. " elixirs item " .. pick)
			end
		end
	end)

	AT_Test("stones_items", function()
		for _, stone in ipairs(STONES) do
			local x, y = spot()
			local it = CreateItem(FourCC(stone.code), x, y)
			AT_Check(it ~= nil, stone.code .. " is not an item type")
			AT_Equal(plain(GetItemName(it)), stone.name, stone.code .. " name")
			AT_Check(GetItemCharges(it) > 0, stone.code .. " is created without charges")
			AT_Equal(s__ItemStack__staticgetindex(FourCC(stone.code)), 5, stone.code .. " stack limit")
			RemoveItem(it)
		end
		FV_WithHero(50, function(hero)
			for _, stone in ipairs(STONES) do
				give(hero, stone.code, 3)
				give(hero, stone.code, 3)
				AT_Equal(chargesOf(hero, stone.code), "5,1", stone.code .. " stacks up to 5")
				clearSlots(hero)
			end
		end)
	end)

	-- Each recipe gets every ingredient but the stone, then the wrong stones one at a time, then its own.
	AT_Test("stones_craft_by_tier", function()
		local cases = {
			{result = "I024", stone = "I020", wrong = {"I5E2", "I5E3"}, needs = {{"I025", 0}, {"I01J", 4}, {"I016", 3}}},
			{result = "I03B", stone = "I5E2", wrong = {"I020", "I5E3"}, needs = {{"I044", 0}, {"I031"}, {"I03I", 8}, {"I01W", 2}}},
			{result = "I510", stone = "I5E3", wrong = {"I020", "I5E2"}, needs = {{"I563", 0}, {"I540", 14}, {"I01Y", 4}, {"I01W", 1}}},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(50, function(hero)
				for _, need in ipairs(case.needs) do
					give(hero, need[1], need[2])
				end
				AT_Check(held(hero, case.result) == nil, case.result .. " crafted without a stone")
				for _, wrong in ipairs(case.wrong) do
					local it = give(hero, wrong, 1)
					AT_Check(held(hero, case.result) == nil, case.result .. " crafted with " .. wrong)
					AT_Check(UnitHasItem(hero, it), wrong .. " was consumed by a recipe that does not take it")
					RemoveItem(it)
				end
				give(hero, case.stone, 1)
				local found = held(hero, case.result)
				AT_Check(found ~= nil, case.result .. " not crafted with " .. case.stone)
				AT_Check(Items.ownerOf(found) == P, case.result .. " not bound")
				AT_Check(held(hero, case.stone) == nil, case.result .. " left its stone behind")
			end)
		end
	end)

	AT_Test("stones_screenshot", function()
		local OPEN_X, OPEN_Y = 2800, -10000
		FV_WithHero(50, function(hero)
			clearSlots(hero)
			SetUnitX(hero, OPEN_X)
			SetUnitY(hero, OPEN_Y - 300)
			IssueImmediateOrder(hero, "stop")
			local ground = {}
			local distance = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
			local ok, err = pcall(function()
				for i, stone in ipairs(STONES) do
					local it = CreateItem(FourCC(stone.code), OPEN_X, OPEN_Y)
					SetItemCharges(it, 7 - 2 * i)
					UnitAddItem(hero, it)
					AT_Equal(GetItemTypeId(UnitItemInSlot(hero, i - 1)), FourCC(stone.code), stone.code .. " slot")
					local x = OPEN_X + (i - 2) * 130
					AT_Check(not IsTerrainPathable(x, OPEN_Y + 150, PATHING_TYPE_WALKABILITY), "item spot " .. i .. " not walkable")
					ground[i] = CreateItem(FourCC(stone.code), x, OPEN_Y + 150)
				end
				ClearSelection()
				SelectUnit(hero, true)
				BossMeter.hide(P)
				SetCameraPosition(OPEN_X, OPEN_Y)
				SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 900, 0)
				AT_Wait(7.0)
				ClearTextMessages()
				for _, it in ipairs(ground) do
					DisplayTimedTextToPlayer(P, 0, 0, 10, GetItemName(it) .. " x" .. GetItemCharges(it))
				end
				AT_Wait(0.5)
				AT_Log("INFO SCREENSHOT stones_ground_inventory")
				AT_Wait(2.0)
			end)
			SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, distance, 0)
			ClearSelection()
			for _, it in pairs(ground) do
				RemoveItem(it)
			end
			clearSlots(hero)
			if not ok then
				error(err, 0)
			end
		end)
	end)

	local function alive(id)
		if Boss.get(id).state == Boss.DEAD then
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned")
			AT_Wait(0.5)
		end
	end

	-- The live tables with the game's own random: 400 rolls miss one of the four counts with odds of about 1e-49.
	AT_Test("stones_boss_count_range", function()
		for _, case in ipairs({{id = "cospar", stone = "I5E2"}, {id = "askara", stone = "I5E2"}, {id = "cronk", stone = "I5E2"},
			{id = "balar", stone = "I5E3"}, {id = "grif", stone = "I5E3"}}) do
			local row = nil
			for _, r in ipairs(Drops.bosses) do
				if r.boss == case.id then
					row = r
				end
			end
			AT_Check(row ~= nil and row.live, case.id .. " loot row is off")
			local seen = {}
			for _ = 1, 400 do
				local n = 0
				for _, hit in ipairs(Drops.rollBoss(row.groups, 3, Drops.random, Drops.randomInt)) do
					if hit.entry.code == case.stone then
						n = n + hit.count
					end
				end
				AT_Check(math.type(n) == "integer" and n >= 0 and n <= 3, case.id .. " rolled " .. tostring(n) .. " stones")
				seen[n] = (seen[n] or 0) + 1
			end
			AT_Log("INFO " .. case.id .. " " .. case.stone .. " counts in 400 rolls: 0=" .. (seen[0] or 0) .. " 1=" .. (seen[1] or 0)
				.. " 2=" .. (seen[2] or 0) .. " 3=" .. (seen[3] or 0))
			for n = 0, 3 do
				AT_Check((seen[n] or 0) > 0, case.id .. " never rolled " .. n .. " stones in 400 kills")
			end
		end
	end)

	-- Random 100 at 3 participants: no chance group hits and the stone count rolls its top, so 3 stones from the always group.
	AT_Test("stones_boss_drops", function()
		for _, case in ipairs({{id = "noaru", stone = "I020"}, {id = "cospar", stone = "I5E2"}, {id = "balar", stone = "I5E3"}}) do
			local def = Boss.get(case.id)
			AT_Check(def ~= nil and def.state ~= Boss.ABSENT, case.id .. " is not on the map")
			alive(case.id)
			BT_WithLoot(3, 100, function()
				BT_Leave()
				local loot, handles = BT_KillForLoot(case.id)
				AT_Log("INFO " .. case.id .. " drops at random 100, 3 participants: [" .. loot .. "]")
				AT_Check(("," .. loot .. ","):find("," .. case.stone .. "x3,", 1, true) ~= nil, case.id .. " drops 3 of " .. case.stone .. ": " .. loot)
				AT_Equal(handles[case.stone], 1, case.id .. ": the 3 stones are one stack")
				for _, other in ipairs(STONES) do
					if other.code ~= case.stone then
						AT_Equal(handles[other.code], nil, case.id .. " drops no " .. other.code)
					end
				end
				AT_Check(Boss.respawn(case.id) ~= nil, case.id .. " not respawned after the kill")
				AT_Wait(0.5)
			end)
		end
	end)
end

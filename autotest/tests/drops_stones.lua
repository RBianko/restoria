do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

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

	local function killFor(unit)
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 900, GetRectCenterY(gg_rct_HeroSpawn1stVillage)
		local u = CreateUnit(AGGRO, FourCC(unit), x, y, 0)
		PauseUnit(u, true)
		return DT_NewItems(GetUnitX(u), GetUnitY(u), 200, function()
			KillUnit(u)
		end)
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
end

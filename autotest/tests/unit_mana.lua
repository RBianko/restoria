do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local LOST = {"n001", "n002", "n005", "n009", "n00C", "n014", "n015", "n00X", "n5C6", "efon", "h021", "h02J", "h5M0"}

	local function living(code)
		local result = {}
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, AGGRO, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(code) and UnitAlive(u) then
				result[#result + 1] = u
			end
		end)
		DestroyGroup(g)
		return result
	end

	AT_Test("unit_mana_removed", function()
		local passive = Player(PLAYER_NEUTRAL_PASSIVE)
		local x, y = GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
		for _, code in ipairs(LOST) do
			local u = CreateUnit(passive, FourCC(code), x, y, 0.00)
			AT_Equal(GetUnitState(u, UNIT_STATE_MAX_MANA), 0.00, code .. " max mana")
			AT_Equal(GetUnitState(u, UNIT_STATE_MANA), 0.00, code .. " mana")
			AT_Equal(BlzGetUnitRealField(u, UNIT_RF_MANA_REGENERATION), 0.00, code .. " mana regeneration")
			RemoveUnit(u)
		end
		local wolves = living("n001")
		AT_Check(#wolves > 0, "no placed n001")
		for _, u in ipairs(wolves) do
			AT_Equal(GetUnitState(u, UNIT_STATE_MAX_MANA), 0.00, "placed n001 max mana")
		end
	end)
end

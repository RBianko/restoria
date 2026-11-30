AT_Test("boot", function()
	AT_Equal(GetPlayerSlotState(Player(0)), PLAYER_SLOT_STATE_PLAYING, "player 1 slot")
	AT_Check(GetPlayerController(Player(0)) == MAP_CONTROL_USER, "player 1 is a user")
	AT_Log("INFO time=" .. string.format("%.1f", AT_Now()) .. " version=" .. _VERSION)
end, {always = true})

AT_Test("great_eastern_gate_placed_once", function()
	local r = Rect(2088.0, -6616.0, 3288.0, -5416.0)
	local gates = 0
	EnumDestructablesInRect(r, nil, function()
		if GetDestructableTypeId(GetEnumDestructable()) == FourCC("B004") then
			gates = gates + 1
		end
	end)
	RemoveRect(r)
	AT_Equal(gates, 1, "B004 gates near (2688, -6016)")
	AT_Check(gg_dest_B004_12312 ~= nil and GetDestructableTypeId(gg_dest_B004_12312) == FourCC("B004"), "gg_dest_B004_12312 is not the placed gate")
	AT_Check(GetDestructableLife(gg_dest_B004_12312) > 0, "gate is not standing (closed)")
end)

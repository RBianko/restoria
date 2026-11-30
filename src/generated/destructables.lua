function CreateAllDestructables()
	local r = Rect(2624.0, -6080.0, 2752.0, -5952.0)
	EnumDestructablesInRect(r, nil, function()
		if GetDestructableTypeId(GetEnumDestructable()) == FourCC("B004") then
			gg_dest_B004_12312 = GetEnumDestructable()
		end
	end)
	RemoveRect(r)
	if gg_dest_B004_12312 == nil then
		print("|cffff0000Lua error: the Great Eastern Gate B004 is not placed at (2688, -6016)|r")
	end
end

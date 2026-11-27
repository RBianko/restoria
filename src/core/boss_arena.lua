function CountHeroesInArena(area, ignored)
	local count = 0
	local heroes = CreateGroup()
	GroupEnumUnitsInRect(heroes, area, nil)
	ForGroup(heroes, function()
		local u = GetEnumUnit()
		if u ~= ignored
			and IsUnitType(u, UNIT_TYPE_HERO)
			and not IsUnitType(u, UNIT_TYPE_DEAD)
			and GetUnitTypeId(u) ~= FourCC("U002")
			and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER then
			count = count + 1
		end
	end)
	DestroyGroup(heroes)
	return count
end

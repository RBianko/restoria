if not UnitAlive then
	function UnitAlive(u)
		return u ~= nil and GetUnitTypeId(u) ~= 0 and not IsUnitType(u, UNIT_TYPE_DEAD)
	end
end

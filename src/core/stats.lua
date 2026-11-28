Stats = {}

do
	local ydhtKeys = {
		spellPower = 0x7A49924C,
		healPower = 0x8AD50ED0,
	}

	function Stats.get(unit, stat)
		local key = ydhtKeys[stat]
		if key == nil then
			error("Stats.get: unknown stat " .. tostring(stat), 2)
		end
		return LoadReal(YDHT, GetHandleId(unit), key)
	end

	function Stats.attackDamage(unit)
		return UnitAverageAttackDamage(unit)
	end
end

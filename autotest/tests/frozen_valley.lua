do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local CREEPS = {
		{code = "ngh2", level = 35, hp = 525, damage = 93, armor = 4, count = 17},
		{code = "ndmu", level = 37, hp = 800, damage = 68, armor = 7, count = 16},
		{code = "n019", level = 40, hp = 670, damage = 120, armor = 6, count = 13},
		{code = "n01A", level = 42, hp = 1025, damage = 88, armor = 9, count = 8},
	}

	local function unitsOf(code)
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

	local function checkRespawn(code)
		local u = unitsOf(code)[1]
		local slot = CreepRespawnSlot[u]
		AT_Check(slot ~= nil, code .. " has no creep respawn slot")
		local x, y = GetUnitX(u), GetUnitY(u)
		local fog = PK_TestCommandsFog and PK_TestCommandsFog[0]
		if fog then
			FogModifierStop(fog)
		end
		KillUnit(u)
		AT_Check(udg_Respmob_baza_timer_life[slot] > 0, code .. " death not registered by creep respawn")
		-- Skip the level-based delay; the system still has to pass its visibility check and tick.
		udg_Respmob_baza_timer_life[slot] = math.max(udg_Respmob_gametime, 0.01)
		local respawned = AT_WaitUntil(function()
			local n = udg_Respmob_baza_unit[slot]
			return n ~= u and UnitAlive(n) and GetUnitTypeId(n) == FourCC(code)
		end, 15)
		if fog then
			FogModifierStart(fog)
		end
		AT_Check(respawned, code .. " not respawned")
		local n = udg_Respmob_baza_unit[slot]
		AT_Check(math.abs(GetUnitX(n) - x) < 1 and math.abs(GetUnitY(n) - y) < 1, code .. " respawned away from its spot")
		AT_Equal(GetOwningPlayer(n), AGGRO, code .. " respawn owner")
	end

	AT_Test("frozen_valley_creeps", function()
		for _, c in ipairs(CREEPS) do
			local units = unitsOf(c.code)
			AT_Equal(#units, c.count, c.code .. " count")
			local u = units[1]
			AT_Equal(GetUnitLevel(u), c.level, c.code .. " level")
			AT_Equal(BlzGetUnitMaxHP(u), c.hp, c.code .. " max HP")
			AT_Equal(BlzGetUnitBaseDamage(u, 0), c.damage, c.code .. " base damage")
			local armor = BlzGetUnitArmor(u)
			AT_Log("INFO " .. c.code .. " armor " .. string.format("%.2f", armor))
			AT_Check(math.abs(armor - c.armor) < 0.5, c.code .. " armor " .. armor)
		end
		checkRespawn("n019")
	end)
end

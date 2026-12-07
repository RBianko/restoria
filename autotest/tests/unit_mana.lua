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

	AT_Test("unit_mana_kill_xp", function()
		local u = living("n001")[1]
		AT_Check(u ~= nil, "no placed n001")
		local level = GetUnitLevel(u)
		local term = (R2I(GetUnitState(u, UNIT_STATE_MAX_LIFE)) + 15) // 15
		udg_ExpPoint = -1
		KillUnit(u)
		AT_Check(AT_WaitUntil(function() return udg_ExpPoint ~= -1 end, 2), "no kill XP computed")
		AT_Check(udg_ExpPoint >= level // 2 + term + 2 * level and udg_ExpPoint <= level + term + 2 * level,
			"n001 kill XP " .. udg_ExpPoint .. ", old range " .. (level // 2 + term + 2 * level) .. ".." .. (level + term + 2 * level))
	end)

	-- n007 keeps 155 mana for Berserk, which costs none and it has no regeneration: whatever it starts with stays.
	local KEPT, KEPT_MANA = "n007", 155.00

	AT_Test("unit_mana_start_full", function()
		local creeps = living(KEPT)
		AT_Check(#creeps > 0, "no placed " .. KEPT)
		for _, u in ipairs(creeps) do
			AT_Equal(GetUnitState(u, UNIT_STATE_MAX_MANA), KEPT_MANA, KEPT .. " max mana")
			AT_Equal(GetUnitState(u, UNIT_STATE_MANA), KEPT_MANA, KEPT .. " mana")
		end
		local passive = Player(PLAYER_NEUTRAL_PASSIVE)
		local x, y = GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
		for code, mana in pairs({hmpr = 200.00, uban = 200.00, ndrs = 500.00}) do
			local u = CreateUnit(passive, FourCC(code), x, y, 0.00)
			AT_Equal(GetUnitState(u, UNIT_STATE_MAX_MANA), mana, code .. " max mana")
			AT_Equal(GetUnitState(u, UNIT_STATE_MANA), mana, code .. " mana")
			RemoveUnit(u)
		end
	end)

	AT_Test("unit_mana_respawn_full", function()
		local h = udg_HeroPlayer[1]
		local u, far = nil, -1
		for _, c in ipairs(living(KEPT)) do
			local d = (GetUnitX(c) - GetUnitX(h)) ^ 2 + (GetUnitY(c) - GetUnitY(h)) ^ 2
			if CreepRespawn.slotOf(c) ~= nil and d > far then
				u, far = c, d
			end
		end
		AT_Check(u ~= nil, KEPT .. " with a respawn slot")
		local slot = CreepRespawn.slotOf(u)
		local fog = PK_TestCommandsFog and PK_TestCommandsFog[0]
		if fog then
			FogModifierStop(fog)
		end
		local ok, err = pcall(function()
			KillUnit(u)
			AT_Check(udg_Respmob_baza_timer_life[slot] > 0, "creep death not registered")
			udg_Respmob_baza_timer_life[slot] = math.max(udg_Respmob_gametime, 0.01)
			local back = AT_WaitUntil(function()
				local n = udg_Respmob_baza_unit[slot]
				return n ~= u and UnitAlive(n) and GetUnitTypeId(n) == FourCC(KEPT)
			end, 15)
			AT_Check(back, KEPT .. " not respawned")
			local n = udg_Respmob_baza_unit[slot]
			AT_Equal(GetUnitState(n, UNIT_STATE_MAX_MANA), KEPT_MANA, "respawned " .. KEPT .. " max mana")
			AT_Equal(GetUnitState(n, UNIT_STATE_MANA), KEPT_MANA, "respawned " .. KEPT .. " mana")
		end)
		if fog then
			FogModifierStart(fog)
		end
		if not ok then
			error(err, 0)
		end
	end)
end

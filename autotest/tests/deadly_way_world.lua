do
	local P = Player(0)
	local PLACED = {
		{code = "n5C1", count = 4, owner = PLAYER_NEUTRAL_AGGRESSIVE, slot = true},
		{code = "n5C4", count = 10, owner = PLAYER_NEUTRAL_AGGRESSIVE, slot = true},
		{code = "n5C5", count = 8, owner = PLAYER_NEUTRAL_AGGRESSIVE, slot = true},
		{code = "n5C6", count = 6, owner = PLAYER_NEUTRAL_AGGRESSIVE, slot = true},
		{code = "n5C7", count = 4, owner = PLAYER_NEUTRAL_AGGRESSIVE, slot = true},
		{code = "h5H0", count = 1, owner = 8, invulnerable = true},
		{code = "h5M0", count = 1, owner = 8, invulnerable = true},
		{code = "h021", count = 1, owner = 8, invulnerable = true},
		{code = "n5Q0", count = 1, owner = PLAYER_NEUTRAL_PASSIVE, invulnerable = true},
		{code = "n5B0", count = 1, owner = PLAYER_NEUTRAL_PASSIVE, invulnerable = true},
	}

	local function center(r)
		return GetRectCenterX(r), GetRectCenterY(r)
	end

	local function inRect(r, code)
		local list = {}
		local g = CreateGroup()
		GroupEnumUnitsInRect(g, r, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(code) and UnitAlive(u) then
				list[#list + 1] = u
			end
		end)
		DestroyGroup(g)
		return list
	end

	local function inZone(code)
		local list = inRect(gg_rct_DeadlyWay, code)
		local south = inRect(gg_rct_DeadlyWaySouth, code)
		for i = 1, #south do
			list[#list + 1] = south[i]
		end
		return list
	end

	local function near(u, x, y, radius)
		local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
		return dx * dx + dy * dy <= radius * radius
	end

	-- Dialog clicks cannot be faked by natives, so the move actions run with patched event getters.
	local function click(button, actions)
		local savedPlayer, savedButton = GetTriggerPlayer, GetClickedButton
		GetTriggerPlayer = function() return P end
		GetClickedButton = function() return button end
		local ok, err = pcall(actions)
		GetTriggerPlayer, GetClickedButton = savedPlayer, savedButton
		if not ok then
			error(err, 0)
		end
	end

	local function home(h)
		SetUnitPosition(h, center(gg_rct_HeroSpawn1stVillage))
	end

	AT_Test("dw_placed_counts", function()
		AT_Check(gg_rct_DeadlyWay ~= nil and gg_rct_GrifHome ~= nil and gg_rct_TP_deadlyWay ~= nil
			and gg_rct_DeadlyWayTeleport ~= nil and gg_rct_GravewatchRespawn ~= nil and gg_rct_DeadlyWaySouth ~= nil, "a Deadly Way rect is missing")
		for i = 1, #PLACED do
			local row = PLACED[i]
			local list = inZone(row.code)
			AT_Equal(#list, row.count, row.code .. " placed in the zone")
			for j = 1, #list do
				local u = list[j]
				AT_Equal(GetPlayerId(GetOwningPlayer(u)), row.owner, row.code .. " owner")
				if row.slot ~= nil then
					AT_Equal(CreepRespawn.slotOf(u) ~= nil, row.slot, row.code .. " respawn slot")
				end
				if row.invulnerable then
					AT_Check(BlzIsUnitInvulnerable(u), row.code .. " is not invulnerable")
				end
			end
		end
		local grifs = inRect(GetWorldBounds(), "n5G0")
		AT_Equal(#grifs, 1, "Grif units on the map")
		local grif = grifs[1]
		AT_Check(RectContainsUnit(gg_rct_GrifHome, grif), "Grif is not on GrifHome")
		AT_Equal(GetPlayerId(GetOwningPlayer(grif)), PLAYER_NEUTRAL_AGGRESSIVE, "Grif owner")
		AT_Check(CreepRespawn.slotOf(grif) == nil, "Grif has a creep respawn slot")
		AT_Equal(GetUnitLevel(grif), 55, "Grif level")
		AT_Equal(GetUnitLevel(inZone("n5C7")[1]), 52, "Plague Abomination level")
	end)

	AT_Test("dw_teleport_round_trip", function()
		local h = udg_HeroPlayer[1]
		AT_Check(udg_TeleportDbT2[4] ~= nil and udg_TeleportDbT4[2] ~= nil, "no Deadly Way button in the Middlestone or Frozen Valley dialog")
		local shown = nil
		local savedDisplay = DialogDisplay
		DialogDisplay = function(p, d, flag)
			if d == udg_TeleportDT[5] and flag then
				shown = p
			end
			return savedDisplay(p, d, flag)
		end
		local ok, err = pcall(function()
			local x, y = center(gg_rct_TP_deadlyWay)
			click(udg_TeleportDbT4[2], Trig_Teleport_IceHills_moveActions)
			AT_Check(near(h, x, y, 64), "Frozen Valley button did not land in Gravewatch")
			home(h)
			click(udg_TeleportDbT2[4], Trig_Teleport_Middlestone_moveActions)
			AT_Check(near(h, x, y, 64), "Middlestone button did not land in Gravewatch")
			SetUnitPosition(h, center(gg_rct_DeadlyWayTeleport))
			AT_Check(AT_WaitUntil(function() return shown == P end, 1, 0.05), "entering DeadlyWayTeleport did not show dialog 5")
			savedDisplay(P, udg_TeleportDT[5], false)
			click(udg_TeleportDbT5[2], Trig_Teleport_DeadlyWay_moveActions)
			AT_Check(near(h, GetRectCenterX(gg_rct_TP_iceHills), GetRectCenterY(gg_rct_TP_iceHills), 64), "back to Frozen Valley")
			SetUnitPosition(h, center(gg_rct_TP_deadlyWay))
			click(udg_TeleportDbT5[1], Trig_Teleport_DeadlyWay_moveActions)
			AT_Check(near(h, GetRectCenterX(gg_rct_TeleportT1T2), GetRectCenterY(gg_rct_TeleportT1T2), 64), "back to Middlestone")
		end)
		DialogDisplay = savedDisplay
		home(h)
		if not ok then
			error(err, 0)
		end
	end)

	AT_Test("dw_respawn_gravewatch", function()
		local h = udg_HeroPlayer[1]
		AT_Equal(Respawn.spawnRect(-15000, 3700), gg_rct_GravewatchRespawn, "spawn for a death in the zone")
		AT_Equal(Respawn.spawnRect(-9000, -2500), gg_rct_GravewatchRespawn, "spawn for a death in the south part")
		AT_Equal(Respawn.spawnRect(-15104, -2048), gg_rct_HeroSpawn1stVillage, "spawn for a death in the bandit camp")
		AT_Equal(Respawn.spawnRect(GetRectCenterX(gg_rct_Rect_083), GetRectCenterY(gg_rct_Rect_083)), gg_rct_HeroSpawn1stVillage, "spawn outside the zone")
		local ok, err = pcall(function()
			SetUnitPosition(h, center(gg_rct_TP_deadlyWay))
			KillUnit(h)
			AT_Check(AT_WaitUntil(function() return UnitAlive(h) end, 13, 0.25), "hero not revived")
			local x, y = center(gg_rct_GravewatchRespawn)
			AT_Check(near(h, x, y, 150), "revived away from GravewatchRespawn")
		end)
		if not UnitAlive(h) then
			ReviveHero(h, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage), false)
		end
		home(h)
		if not ok then
			error(err, 0)
		end
	end)
end

do
	local P = Player(0)

	local function center(r)
		return GetRectCenterX(r), GetRectCenterY(r)
	end

	local function home(h)
		SetUnitPosition(h, center(gg_rct_HeroSpawn1stVillage))
	end

	-- Dialog clicks cannot be faked by natives, so the move action runs with patched event getters.
	local function click(button)
		local savedPlayer, savedButton = GetTriggerPlayer, GetClickedButton
		GetTriggerPlayer = function() return P end
		GetClickedButton = function() return button end
		local ok, err = pcall(Trig_Teleport_IceHills_moveActions)
		GetTriggerPlayer, GetClickedButton = savedPlayer, savedButton
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("ff_teleport_button", function()
		local h = udg_HeroPlayer[1]
		AT_Check(gg_rct_TP_frozen_fields ~= nil, "gg_rct_TP_frozen_fields is missing")
		local x, y = center(gg_rct_TP_frozen_fields)
		AT_Check(not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY), "TP_frozen_fields centre is not walkable")
		AT_Equal(WorldZones.at(x, y).id, "frozen_fields", "zone at TP_frozen_fields")
		AT_Equal(Respawn.spawnRect(x, y), gg_rct_HeroSpawn1stVillage, "respawn for a death at TP_frozen_fields")
		local wasOpen = Chain.isOpen("frozen_valley")
		local ok, err = pcall(function()
			Chain.close("frozen_valley")
			AT_Check(udg_TeleportDbT4[3] == nil, "Frozen Fields button shown while the gate is closed")
			AT_Check(udg_TeleportDbT4[1] ~= nil and udg_TeleportDbT4[9] ~= nil, "Icy Hills dialog lost its town or Cancel button")
			Chain.open("frozen_valley")
			AT_Check(udg_TeleportDbT4[3] ~= nil, "no Frozen Fields button with the gate open")
			ZoneTitles.forget(1)
			click(udg_TeleportDbT4[3])
			AT_Check(RectContainsCoords(gg_rct_TP_frozen_fields, GetUnitX(h), GetUnitY(h)), "hero did not land inside TP_frozen_fields")
			AT_Check(AT_WaitUntil(function()
				local last = ZoneTitles.last[0]
				return last ~= nil and last.id == "frozen_fields"
			end, 3, 0.1), "no Frozen Fields title on arrival")
		end)
		home(h)
		if wasOpen then
			Chain.open("frozen_valley")
		else
			Chain.close("frozen_valley")
		end
		if not ok then
			error(err, 0)
		end
	end)
end

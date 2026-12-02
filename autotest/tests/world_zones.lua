do
	local P = Player(0)

	local function home(h)
		SetUnitPosition(h, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
	end

	local function lastId()
		local last = ZoneTitles.last[0]
		return last and last.id, last
	end

	AT_Test("zone_rects_resolve", function()
		for _, zone in ipairs(WorldZones.LIST) do
			for _, area in ipairs(zone.areas) do
				if type(area) == "string" then
					AT_Check(_G[area] ~= nil, zone.id .. " rect " .. area .. " is missing")
				end
			end
		end
		AT_Equal(WorldZones.at(GetRectCenterX(gg_rct_Rect_083), GetRectCenterY(gg_rct_Rect_083)).id, "icy_hills", "Rect_083")
		AT_Equal(WorldZones.at(GetRectCenterX(gg_rct_GravewatchRespawn), GetRectCenterY(gg_rct_GravewatchRespawn)).id, "deadway_camp", "GravewatchRespawn")
		AT_Equal(WorldZones.at(GetRectCenterX(gg_rct_TeleportT1t1), GetRectCenterY(gg_rct_TeleportT1t1)).id, "wolf_forest", "TeleportT1t1")
		AT_Equal(WorldZones.at(GetRectCenterX(gg_rct_TP_bandits), GetRectCenterY(gg_rct_TP_bandits)).id, "bandit_camps", "TP_bandits")
	end)

	AT_Test("zone_title_on_entry", function()
		local h = udg_HeroPlayer[1]
		ZoneTitles.forget(1)
		local ok, err = pcall(function()
			SetUnitPosition(h, GetRectCenterX(gg_rct_TeleportT1t2), GetRectCenterY(gg_rct_TeleportT1t2))
			AT_Check(AT_WaitUntil(function() return lastId() == "deep_forest" end, 3, 0.1), "no Deep Forest title")
			local _, last = lastId()
			AT_Equal(last.text, "Deep Forest", "zone title text")
			SetUnitPosition(h, GetRectCenterX(gg_rct_TeleportT1T2), GetRectCenterY(gg_rct_TeleportT1T2))
			AT_Check(AT_WaitUntil(function() return lastId() == "middlestone" end, 3, 0.1), "no Middlestone title")
			_, last = lastId()
			AT_Equal(last.text, "|cff66ccffMiddlestone|r", "town title is light blue")
			local before = last
			for i = 1, 8 do
				local r = i % 2 == 0 and gg_rct_TeleportT1T2 or gg_rct_TeleportT1t3
				SetUnitPosition(h, GetRectCenterX(r), GetRectCenterY(r))
				AT_Wait(0.35)
			end
			AT_Wait(1.5)
			AT_Check(ZoneTitles.last[0] == before, "flicker between zones showed a title")
		end)
		home(h)
		if not ok then
			error(err, 0)
		end
	end)
end

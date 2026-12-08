do
	local P = Player(0)
	local NAME = "|cFF6B8E23Grif|r"
	local UNIT_NAME = "|cFF6B8E23Grif|r|n|cff999999The Fallen Tree|r"

	local function grifAlive()
		local def = Boss.get("grif")
		AT_Check(def ~= nil and def.state ~= Boss.ABSENT, "Grif (n5G0) or gg_rct_GrifHome is not on the map")
		if def.state == Boss.DEAD then
			AT_Check(Boss.respawn("grif") ~= nil, "Grif not respawned")
			AT_Wait(0.5)
		end
		AT_Check(UnitAlive(def.unit), "Grif is not alive")
		return def
	end

	local function nameParts(unitName)
		local name, title = unitName:match("^(.-)|n(.*)$")
		return name and BossMeter.plain(name), title and BossMeter.plain(title)
	end

	AT_Test("grif_name_natives", function()
		local def = grifAlive()
		AT_Equal(GetUnitName(def.unit), UNIT_NAME, "Grif unit name")
		AT_Equal(def.name, NAME, "Grif Boss.define name")
		AT_Equal(BossMeter.plain(def.name), "Grif", "boss meter title name")
		for _, id in ipairs({"grif", "amatista", "balar"}) do
			local other = Boss.get(id)
			local unitName = GetObjectName(FourCC(other.type))
			local name, title = nameParts(unitName)
			AT_Log("INFO " .. id .. " unit name " .. unitName .. ", Boss.define name " .. other.name)
			AT_Equal(name, BossMeter.plain(other.name), id .. " unit name before |n")
			AT_Check(title ~= nil and title:match("%S") ~= nil, id .. " has no title after |n: " .. unitName)
			AT_Check(not other.name:find("|n", 1, true) and not other.name:find(",", 1, true), id .. " Boss.define name carries a title: " .. other.name)
		end
	end)

	AT_Test("grif_kill_announce", function()
		grifAlive()
		BT_WithLoot(1, 100, function()
			BT_Leave()
			local mark = #AT_Messages
			BT_KillForLoot("grif")
			AT_Equal(AT_MessagesSince(mark, "Congratulations! You killed:"), "|cffffcc00Congratulations! You killed: " .. NAME .. " |cffffcc00!|r", "kill announce")
			mark = #AT_Messages
			AT_Check(Boss.respawn("grif") ~= nil, "Grif not respawned after the kill")
			AT_Equal(AT_MessagesSince(mark, "BOSS Respawned:"), "|cffffcc00BOSS Respawned: " .. NAME .. " |cffffcc00!|r", "respawn line")
			AT_Wait(0.5)
		end)
	end)

	AT_Test("grif_name", function()
		local def = grifAlive()
		local u = def.unit
		local x, y = GetUnitX(u), GetUnitY(u)
		local fog = CreateFogModifierRadius(P, FOG_OF_WAR_VISIBLE, x, y, 1500, true, false)
		FogModifierStart(fog)
		local ok, err = pcall(function()
			ClearSelection()
			SetCameraPosition(x, y)
			-- The zone title of the new spot fades out after 6.9 s.
			AT_Wait(7.0)
			SelectUnitForPlayerSingle(u, P)
			AT_Wait(0.3)
			AT_Check(IsUnitSelected(u, P), "Grif not selected")
			ClearTextMessages()
			AT_Log("INFO SCREENSHOT grif_name")
			AT_Wait(0.6)
		end)
		ClearSelection()
		FogModifierStop(fog)
		DestroyFogModifier(fog)
		if not ok then
			error(err, 0)
		end
	end)
end

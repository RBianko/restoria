WorldZones = {}

do
	WorldZones.TOWN_COLOR = "|cff66ccff"
	WorldZones.SETTLE = 1.0
	WorldZones.REENTRY = 20.0

	function WorldZones.townText(text)
		return WorldZones.TOWN_COLOR .. text .. "|r"
	end

	function WorldZones.townButton(name)
		return WorldZones.townText("Town: " .. name)
	end

	-- First match wins, so towns come before the zones around them.
	-- An area is a map rect by global name or {minX, minY, maxX, maxY}.
	WorldZones.LIST = {
		{id = "great_forest_town", name = "The Great Forest", town = true, areas = {{-2304, -9984, 1792, -6144}}},
		{id = "middlestone", name = "Middlestone", town = true, areas = {{-2560, -768, 2816, 5632}}},
		{id = "icy_hills", name = "Icy Hills", town = true, areas = {{-20608, -10496, -17664, -8448}}},
		{id = "deadway_camp", name = "Deadway Camp", town = true, areas = {{-9472, -128, -7168, 1664}}},
		{id = "wolf_forest", name = "Wolf Forest", areas = {{-5376, -12800, -1024, -5888}}},
		{id = "deep_forest", name = "Deep Forest", areas = {{-9728, -12544, -5376, -6400}, {-5632, -17152, -3072, -12800}}},
		{id = "magic_grove", name = "Magic Grove", areas = {{-10240, -17920, -5632, -12544}, "gg_rct_SovuhArea"}},
		{id = "poisonous_lands", name = "Poisonous Lands", areas = {{-3072, -17920, 4096, -12800}, "gg_rct_AmatistaArea"}},
		{id = "the_deadly_way", name = "The Deadly Way", areas = {"gg_rct_DeadlyWay", "gg_rct_DeadlyWaySouth"}},
		{id = "bandit_camps", name = "Bandit Camps", areas = {{-19968, -7680, -10240, -1024}, {-9472, -6144, -5120, -3840}}},
		{id = "frozen_fields", name = "Frozen Fields", areas = {{-17664, -20320, -10336, -14500}}},
		{id = "frozen_valley", name = "Frozen Valley", areas = {"gg_rct_Rect_076"}},
	}

	local byId = {}
	for i = 1, #WorldZones.LIST do
		byId[WorldZones.LIST[i].id] = WorldZones.LIST[i]
	end

	function WorldZones.get(id)
		return byId[id]
	end

	local function box(area)
		if type(area) == "table" then
			return area
		end
		local r = _G[area]
		if r == nil then
			return nil
		end
		return {GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r), GetRectMaxY(r)}
	end

	function WorldZones.boxes(zone)
		if zone.boxes == nil then
			local list = {}
			for i = 1, #zone.areas do
				list[#list + 1] = box(zone.areas[i])
			end
			zone.boxes = list
		end
		return zone.boxes
	end

	function WorldZones.contains(zone, x, y)
		local list = WorldZones.boxes(zone)
		for i = 1, #list do
			local b = list[i]
			if x >= b[1] and y >= b[2] and x <= b[3] and y <= b[4] then
				return true
			end
		end
		return false
	end

	function WorldZones.at(x, y)
		for i = 1, #WorldZones.LIST do
			local zone = WorldZones.LIST[i]
			if WorldZones.contains(zone, x, y) then
				return zone
			end
		end
		return nil
	end

	function WorldZones.label(zone)
		if zone.town then
			return WorldZones.townText(zone.name)
		end
		return zone.name
	end

	function WorldZones.tracker()
		return {current = nil, pending = nil, since = 0, left = {}}
	end

	-- Returns the zone id to announce, or nil. Outside every zone the hero keeps its last zone;
	-- a zone counts after SETTLE seconds and is not announced again within REENTRY seconds of leaving it.
	function WorldZones.step(t, id, now)
		if id == nil or id == t.current then
			t.pending = nil
			return nil
		end
		if id ~= t.pending then
			t.pending = id
			t.since = now
			return nil
		end
		if now - t.since < WorldZones.SETTLE then
			return nil
		end
		if t.current ~= nil then
			t.left[t.current] = now
		end
		t.current = id
		t.pending = nil
		local left = t.left[id]
		if left ~= nil and now - left < WorldZones.REENTRY then
			return nil
		end
		return id
	end
end

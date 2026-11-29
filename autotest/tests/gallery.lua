do
	local GALLERY = {minX = 22500, maxX = 29500, minY = -27300, maxY = -26300}
	local NAMES = {
		{"H00O", "Guardian"}, {"Harf", "Crusader"}, {"H00N", "Rider"}, {"H011", "Destroyer"}, {"H015", "Stormcaster"},
		{"H00X", "Soul Warden"}, {"H00T", "Keeper"}, {"H00Y", "Fury"}, {"H01A", "Summoner"}, {"H018", "Elder Druid"},
		{"H017", "Archwizard"}, {"H016", "Elementalist"}, {"H023", "Damned"}, {"H012", "High Priest"},
		{"Ewrd", "Vengeance"}, {"H00Z", "Hunter"}, {"H000", "Fallen"}, {"Umal", "Dreadhunt"},
	}

	local function galleryUnits(code)
		local result = {}
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, Player(8), nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			local x, y = GetUnitX(u), GetUnitY(u)
			if GetUnitTypeId(u) == FourCC(code) and x >= GALLERY.minX and x <= GALLERY.maxX and y >= GALLERY.minY and y <= GALLERY.maxY then
				result[#result + 1] = u
			end
		end)
		DestroyGroup(g)
		return result
	end

	AT_Test("gallery_names", function()
		for _, entry in ipairs(NAMES) do
			local code, name = entry[1], entry[2]
			local units = galleryUnits(code)
			AT_Equal(#units, 1, code .. " gallery units")
			AT_Equal(GetObjectName(FourCC(code)), name, code .. " unit name")
			if units[1] ~= nil then
				AT_Equal(GetHeroProperName(units[1]), "|cffffcc00" .. name .. "|r", code .. " proper name")
			end
		end
		for _, entry in ipairs({{"nchw", "Warcrafter"}, {"odkt", "Archon"}}) do
			AT_Equal(#galleryUnits(entry[1]), 1, entry[1] .. " gallery units")
			AT_Equal(GetObjectName(FourCC(entry[1])), entry[2], entry[1] .. " unit name")
		end
		local fallen = galleryUnits("H000")[1]
		if fallen ~= nil then
			AT_Check(math.abs(GetUnitX(fallen) - 22770) < 1 and math.abs(GetUnitY(fallen) + 26890) < 1, "Fallen at its gallery slot")
		end
	end)
end

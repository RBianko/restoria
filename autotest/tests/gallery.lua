do
	local GALLERY = {minX = 22500, maxX = 29500, minY = -27300, maxY = -26300}
	local NAMES = {
		{"H00O", "Guardian"}, {"H01D", "Crusader"}, {"H00N", "Rider"}, {"H011", "Destroyer"}, {"H015", "Stormcaster"},
		{"H00X", "Wrath"}, {"H00T", "Keeper"}, {"H00Y", "Fury"}, {"H01A", "Summoner"}, {"H018", "Elder Druid"},
		{"H017", "Archwizard"}, {"H016", "Elementalist"}, {"H02L", "Damned"}, {"H023", "Doomed"}, {"H012", "High Priest"},
		{"E001", "Vengeance"}, {"H00Z", "Hunter"}, {"H000", "Fallen"}, {"U005", "Dreadhunt"}, {"H2W0", "Warcrafter"},
		{"H02K", "Archorn"},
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
		local fallen = galleryUnits("H000")[1]
		if fallen ~= nil then
			AT_Check(math.abs(GetUnitX(fallen) - 23271.2) < 1 and math.abs(GetUnitY(fallen) + 26557.8) < 1, "Fallen at its gallery slot")
		end
	end)
end

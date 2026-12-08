PlayerBoard = {
	TITLE = "|cFF63A98DRestoria|r ORPG",
	COLUMNS = 4,
	NO_HERO = "-",
	LEFT = "left",
	GREY = "|cff999999",
	GOLD = "|cffffcc00",
	ICON_DIR = "ReplaceableTextures\\CommandButtons\\",
	LEVEL_ICON = "ReplaceableTextures\\CommandButtons\\BTNStatUp.blp",
	GS_ICON = "ReplaceableTextures\\CommandButtons\\BTNHumanArmorUpTwo.blp",
	UNKNOWN_HERO_ICON = "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOn.blp",
	HERO_ICONS = {
		H001 = "BTNPeasant", H004 = "BTNPeon", H00K = "BTNFemaleElfVillager", H002 = "BTNBloodElfPeasant",
		H00B = "BTNGrunt", H00F = "BTNShaman", H00J = "BTNAcolyte", H00E = "BTNSorceress", H00A = "BTNMilitia",
		H00D = "BTNDruidOfTheTalon", H00G = "BTNDruidOfTheTalon", H00H = "BTNPriest", H00I = "BTNHighElvenArcher",
		H00L = "BTNDemoness", H00C = "BTNNightElfRunner",
		H00N = "BTNRaider", H00U = "BTNMedivh", H00V = "BTNJaina", H00M = "BTNTheCaptain", H000 = "BTNGhoul",
		H00P = "BTNArthas", H003 = "BTNNecromancer", H2W0 = "BTNChaosWarlock", H00S = "BTNHeroFarseer",
		H00X = "BTNDruidOfTheClaw", H00T = "BTNFurion", H00Q = "BTNAssassin", H00W = "BTNArcher", H02L = "BTNBlueDemoness",
	},
	WIDTH = {
		CHAR = 0.0062,
		ICON = 0.012,
		PAD = 0.010,
		MIN_CHARS = {15, 11, 7, 7},
		ICONS = {false, true, true, true},
	},
}

do
	local byId = nil
	local values = nil

	function PlayerBoard.plain(text)
		return (tostring(text or ""):gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", ""))
	end

	function PlayerBoard.length(text)
		local _, n = PlayerBoard.plain(text):gsub("[^\128-\191]", "")
		return n
	end

	function PlayerBoard.playerName(raw)
		local name = tostring(raw or "")
		local hash = name:find("#", 1, true)
		if hash ~= nil and hash > 1 then
			name = name:sub(1, hash - 1)
		end
		return name
	end

	function PlayerBoard.itemValue(typeId)
		if values == nil then
			values = {}
			for code, vp in pairs(ItemValues) do
				values[FourCC(code)] = vp
			end
		end
		return values[typeId] or 0
	end

	-- Equipment counts its Value Points; anything else in a slot counts 0. An empty slot is nil.
	function PlayerBoard.gearScore(types)
		local sum = 0
		for i = 1, 6 do
			local typeId = types and types[i]
			if typeId ~= nil then
				sum = sum + PlayerBoard.itemValue(typeId)
			end
		end
		return sum
	end

	local function usable(icon)
		return type(icon) == "string" and icon ~= "" and not icon:lower():find("btntemp", 1, true)
	end

	function PlayerBoard.heroIcon(typeId, nativeIcon)
		if usable(nativeIcon) then
			return nativeIcon
		end
		if byId == nil then
			byId = {}
			for code, name in pairs(PlayerBoard.HERO_ICONS) do
				byId[FourCC(code)] = PlayerBoard.ICON_DIR .. name .. ".blp"
			end
		end
		return byId[typeId] or PlayerBoard.UNKNOWN_HERO_ICON
	end

	function PlayerBoard.isSlot(player)
		return player.user and (player.state == "playing" or player.state == "left")
	end

	function PlayerBoard.slots(players)
		local out = {}
		for i = 1, #players do
			if PlayerBoard.isSlot(players[i]) then
				out[#out + 1] = players[i].id
			end
		end
		return out
	end

	local function cell(text, icon)
		return {text = text, icon = icon}
	end

	function PlayerBoard.row(slot)
		local name = PlayerBoard.playerName(slot.name)
		if slot.left then
			return {
				cells = {cell(PlayerBoard.GREY .. name .. "|r"), cell(PlayerBoard.GREY .. PlayerBoard.LEFT .. "|r"), cell(""), cell("")},
			}
		end
		local first = cell((slot.color or "") .. name .. "|r")
		local hero = slot.hero
		if hero == nil then
			local none = PlayerBoard.NO_HERO
			return {cells = {first, cell(none), cell(none), cell(none)}}
		end
		local gs = PlayerBoard.gearScore(hero.items)
		return {
			gs = gs,
			cells = {
				first,
				cell(PlayerBoard.plain(hero.name), PlayerBoard.heroIcon(hero.typeId, hero.icon)),
				cell("Lvl " .. PlayerBoard.GOLD .. tostring(hero.level) .. "|r", PlayerBoard.LEVEL_ICON),
				cell("GS " .. PlayerBoard.GOLD .. tostring(gs) .. "|r", PlayerBoard.GS_ICON),
			},
		}
	end

	function PlayerBoard.widths(rows)
		local W = PlayerBoard.WIDTH
		local out = {}
		for col = 1, PlayerBoard.COLUMNS do
			local chars = W.MIN_CHARS[col]
			for i = 1, #rows do
				chars = math.max(chars, PlayerBoard.length(rows[i].cells[col].text))
			end
			out[col] = chars * W.CHAR + (W.ICONS[col] and W.ICON or 0) + W.PAD
		end
		return out
	end

	function PlayerBoard.build(slots)
		local rows = {}
		for i = 1, #slots do
			rows[i] = PlayerBoard.row(slots[i])
			rows[i].id = slots[i].id
		end
		return {title = PlayerBoard.TITLE, rows = rows, widths = PlayerBoard.widths(rows)}
	end
end

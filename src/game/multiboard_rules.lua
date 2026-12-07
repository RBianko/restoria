PlayerBoard = {
	TITLE = "|cFF63A98DRestoria|r ORPG",
	COLUMNS = 4,
	NO_HERO = "-",
	LEFT = "left",
	GREY = "|cff999999",
	GOLD = "|cffffcc00",
}

do
	function PlayerBoard.plain(text)
		return (tostring(text or ""):gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", ""))
	end

	function PlayerBoard.playerName(raw)
		local name = tostring(raw or "")
		local hash = name:find("#", 1, true)
		if hash ~= nil and hash > 1 then
			name = name:sub(1, hash - 1)
		end
		return name
	end

	-- Mirrors R2I(GetItemLifeBJ(item)) summed over the hero slots; an empty slot is nil.
	function PlayerBoard.gearScore(lives)
		local sum = 0
		for i = 1, 6 do
			local life = lives and lives[i]
			if life ~= nil then
				sum = sum + (life >= 0 and math.floor(life) or math.ceil(life))
			end
		end
		return math.tointeger(sum) or sum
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

	local function cell(text)
		return {text = text}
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
		local gs = PlayerBoard.gearScore(hero.lives)
		return {
			gs = gs,
			cells = {
				first,
				cell(PlayerBoard.plain(hero.name)),
				cell("Lvl " .. PlayerBoard.GOLD .. tostring(hero.level) .. "|r"),
				cell("GS " .. PlayerBoard.GOLD .. tostring(gs) .. "|r"),
			},
		}
	end

	function PlayerBoard.build(slots)
		local rows = {}
		for i = 1, #slots do
			rows[i] = PlayerBoard.row(slots[i])
			rows[i].id = slots[i].id
		end
		return {title = PlayerBoard.TITLE, rows = rows}
	end
end

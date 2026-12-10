FileIO = {
	SENTINEL = "RSL?",
}

do
	local carrier = 0
	local original = ""
	local names = {}
	local originalNames = {}

	-- Local only: call inside a GetLocalPlayer() block.
	function FileIO.write(path, strings)
		PreloadGenClear()
		PreloadGenStart()
		for i = 1, #strings do
			Preload(strings[i])
		end
		PreloadGenEnd(path)
	end

	function FileIO.restore()
		BlzSetAbilityTooltip(carrier, original, 0)
		for k = 1, #names do
			SetPlayerName(names[k], originalNames[k])
		end
	end

	-- Local only. nil for a missing file or an empty payload; the engine serves a path's first read for the whole game.
	function FileIO.read(path)
		BlzSetAbilityTooltip(carrier, FileIO.SENTINEL, 0)
		for k = 1, #names do
			SetPlayerName(names[k], FileIO.SENTINEL)
		end
		Preloader(path)
		local got = {}
		for k = 1, #names do
			got[k] = GetPlayerName(names[k])
		end
		local tooltip = BlzGetAbilityTooltip(carrier, 0)
		FileIO.restore()
		return SlotFormat.payloadFromCarriers(tooltip, got, FileIO.SENTINEL)
	end

	function InitFileIO()
		carrier = math.tointeger(tonumber(SlotFormat.CARRIER))
		original = BlzGetAbilityTooltip(carrier, 0)
		for k = 1, SlotFormat.NAME_CARRIERS do
			names[k] = Player(SlotFormat.NAME_CARRIER + k - 1)
			originalNames[k] = GetPlayerName(names[k])
		end
	end
end

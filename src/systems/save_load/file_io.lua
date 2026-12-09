FileIO = {
	SENTINEL = "RSL?",
}

do
	local carrier = 0
	local original = ""

	-- Local only: call inside a GetLocalPlayer() block.
	function FileIO.write(path, strings)
		PreloadGenClear()
		PreloadGenStart()
		for i = 1, #strings do
			Preload(strings[i])
		end
		PreloadGenEnd(path)
	end

	-- Local only. nil for a missing file or an empty payload; the engine serves a path's first read for the whole game.
	function FileIO.read(path)
		BlzSetAbilityTooltip(carrier, FileIO.SENTINEL, 0)
		Preloader(path)
		local got = BlzGetAbilityTooltip(carrier, 0)
		BlzSetAbilityTooltip(carrier, original, 0)
		if got == FileIO.SENTINEL then
			return nil
		end
		return got
	end

	function FileIO.restore()
		BlzSetAbilityTooltip(carrier, original, 0)
	end

	function InitFileIO()
		carrier = math.tointeger(tonumber(SlotFormat.CARRIER))
		original = BlzGetAbilityTooltip(carrier, 0)
	end
end

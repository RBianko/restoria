WorldZones = {}

do
	WorldZones.TOWN_COLOR = "|cff66ccff"

	function WorldZones.townText(text)
		return WorldZones.TOWN_COLOR .. text .. "|r"
	end

	function WorldZones.townButton(name)
		return WorldZones.townText("Town: " .. name)
	end
end

SlotFormat = {
	MAX_SLOTS = 10,
	NAME_MAX = 12,
	PAYLOAD_MAX = 600,
	LINE_MAX = 200,
	PACKET_DATA = 240,
	MAX_PACKETS = 30,
	HEADER = "RSL1",
	CARRIER = "1097690227",
	NAME_CARRIER = 12,
	NAME_CARRIERS = 4,
	CARRIER_CHUNK = 150,
	AUTOSAVE_NAME = "autosave",
	AUTOSAVE_FILE = "autosave.txt",
	GUARD_FILE = "reading.txt",
	-- Fixed ASCII names: the slot choice is synced, and object names can be localized per client.
	DEFAULT_NAMES = {
		H001 = "man", H004 = "orc", H002 = "elf", H00K = "elfie", H00D = "soul_warden", H00C = "bard", H00B = "berserk",
		H00A = "knight", H00I = "archer", H00L = "cursed", H00G = "druid", H00E = "enchantress", H00H = "mage",
		H00F = "shaman", H00J = "warlock", H00N = "rider", H00U = "sorcerer", H00V = "prophet", H00M = "defender",
		H000 = "fallen", H00P = "paladin", H003 = "overlord", H2W0 = "warcrafter", H00S = "the_seer", H00X = "wrath",
		H00T = "keeper", H00Q = "herald", H00W = "sniper", H023 = "doomed", H02L = "damned",
	},
}

do
	local MAX_SLOTS = SlotFormat.MAX_SLOTS

	-- string.lower follows the C locale of each client; this never does.
	function SlotFormat.lowerAscii(text)
		return (text:gsub("[A-Z]", function(c)
			return string.char(c:byte() + 32)
		end))
	end

	function SlotFormat.normalizeName(text)
		if type(text) ~= "string" then
			return nil
		end
		local name = SlotFormat.lowerAscii(text)
		if #name < 1 or #name > SlotFormat.NAME_MAX or name:find("[^a-z0-9_]") then
			return nil
		end
		return name
	end

	-- Names are at most 12 chars without "-"; every save code is longer or has dashes.
	function SlotFormat.isCodeArgument(arg)
		return #arg > SlotFormat.NAME_MAX or arg:find("-", 1, true) ~= nil
	end

	function SlotFormat.rawcode(id)
		return string.char((id >> 24) & 255, (id >> 16) & 255, (id >> 8) & 255, id & 255)
	end

	function SlotFormat.defaultNameOf(heroType)
		return SlotFormat.DEFAULT_NAMES[SlotFormat.rawcode(heroType)] or "hero"
	end

	function SlotFormat.isPayloadText(text)
		return type(text) == "string" and #text <= SlotFormat.PAYLOAD_MAX and not text:find("[^A-Za-z0-9_|=%-]")
	end

	function SlotFormat.encodePayload(slot)
		local text = SlotFormat.HEADER .. "|name=" .. slot.name .. "|seq=" .. string.format("%d", slot.seq)
			.. "|played=" .. string.format("%d", slot.played) .. "|code=" .. slot.code
		if SlotFormat.normalizeName(slot.name) ~= slot.name or slot.code == "" or not SlotFormat.isPayloadText(text) then
			return nil
		end
		return text
	end

	local function count(value)
		if value == nil or value == "" or #value > 9 or value:find("%D") then
			return 0
		end
		return math.tointeger(tonumber(value)) or 0
	end

	-- Returns {name, seq, played, code} or nil and why; unknown keys are ignored.
	function SlotFormat.decodePayload(text)
		if not SlotFormat.isPayloadText(text) then
			return nil, "bad characters or too long"
		end
		local fields = {}
		for part in (text .. "|"):gmatch("([^|]*)|") do
			fields[#fields + 1] = part
		end
		if fields[1] ~= SlotFormat.HEADER then
			return nil, "unknown slot format"
		end
		local values = {}
		for i = 2, #fields do
			local key, value = fields[i]:match("^([a-z]+)=(.*)$")
			if key ~= nil and values[key] == nil then
				values[key] = value
			end
		end
		local name = SlotFormat.normalizeName(values.name)
		if name == nil or name ~= values.name then
			return nil, "bad slot name"
		end
		if values.code == nil or values.code == "" then
			return nil, "no code"
		end
		return {name = name, seq = count(values.seq), played = count(values.played), code = values.code}
	end

	local function safeText(text)
		return (tostring(text):gsub('[%c"\\%[%]]', ""):sub(1, SlotFormat.LINE_MAX))
	end

	local function pieces(out, first, rest, text)
		local room = SlotFormat.LINE_MAX - #first
		out[#out + 1] = first .. text:sub(1, room)
		for k = room + 1, #text, SlotFormat.LINE_MAX - #rest do
			out[#out + 1] = rest .. text:sub(k, k + SlotFormat.LINE_MAX - #rest - 1)
		end
	end

	-- The Preload strings of one slot file (each at most LINE_MAX chars); the game wraps each in call Preload( "..." ).
	-- Plain JASS only: Lua user code that raises in a preload file crashes the game inside Preloader.
	function SlotFormat.fileStrings(payload, summary)
		local out = {}
		local carrier = SlotFormat.NAME_CARRIER
		for k = 1, #payload, SlotFormat.CARRIER_CHUNK do
			out[#out + 1] = '")\ncall SetPlayerName(Player(' .. carrier .. '), "' .. payload:sub(k, k + SlotFormat.CARRIER_CHUNK - 1) .. '")\n//'
			carrier = carrier + 1
		end
		out[#out + 1] = '")\nendfunction\nfunction a takes nothing returns nothing\n//'
		if summary ~= nil then
			out[#out + 1] = safeText(summary)
		end
		local decoded = payload ~= "" and SlotFormat.decodePayload(payload) or nil
		if decoded ~= nil then
			pieces(out, "Manual load: -load ", "  ", decoded.code)
		end
		return out
	end

	-- What a read left in the carriers: player names (this form) first, then the CARRIER tooltip of the old Lua form.
	function SlotFormat.payloadFromCarriers(tooltip, names, sentinel)
		if names[1] ~= nil and names[1] ~= sentinel then
			local parts = {}
			for k = 1, #names do
				if names[k] == sentinel then
					break
				end
				parts[k] = names[k]
			end
			return table.concat(parts)
		end
		if tooltip ~= nil and tooltip ~= sentinel then
			return tooltip
		end
		return nil
	end

	-- A damaged slot's text for its backup file, never read by the map.
	function SlotFormat.rawStrings(text)
		local out = {}
		pieces(out, "", "", text)
		return out
	end

	-- The ten slots, then the autosave on an eleventh line.
	function SlotFormat.serializeTable(payloads, autosave)
		local out = {}
		for i = 1, MAX_SLOTS do
			out[i] = payloads[i] or ""
		end
		out[MAX_SLOTS + 1] = autosave or ""
		return table.concat(out, "\n")
	end

	-- Raw payload per slot ("" = empty) and the autosave's, or nil when the text holds more lines.
	function SlotFormat.parseTable(text)
		local out = {}
		for line in (text .. "\n"):gmatch("([^\n]*)\n") do
			out[#out + 1] = line
		end
		if #out > MAX_SLOTS + 1 then
			return nil
		end
		local autosave = out[MAX_SLOTS + 1] or ""
		out[MAX_SLOTS + 1] = nil
		for i = #out + 1, MAX_SLOTS do
			out[i] = ""
		end
		return out, autosave
	end

	-- A slot table entry: false (empty) or {name, seq, played, code, raw, damaged}.
	function SlotFormat.slotFromRaw(raw)
		if raw == nil or raw == "" then
			return false
		end
		local slot = SlotFormat.decodePayload(raw)
		if slot == nil then
			slot = {damaged = true}
		end
		slot.raw = raw
		return slot
	end

	function SlotFormat.slotsFromTable(raws)
		local slots = {}
		for i = 1, MAX_SLOTS do
			slots[i] = SlotFormat.slotFromRaw(raws[i])
		end
		return slots
	end

	function SlotFormat.chunk(text)
		local size = SlotFormat.PACKET_DATA
		local total = math.max(1, (#text + size - 1) // size)
		if total > SlotFormat.MAX_PACKETS then
			return nil
		end
		local packets = {}
		for i = 1, total do
			packets[i] = string.format("%02d%02d", i, total) .. text:sub((i - 1) * size + 1, i * size)
		end
		return packets
	end

	local Reassembler = {}
	Reassembler.__index = Reassembler

	function SlotFormat.reassembler()
		return setmetatable({parts = {}, total = 0}, Reassembler)
	end

	-- Returns the whole text once the last packet of a stream arrives; packets out of order start over.
	function Reassembler:add(packet)
		if type(packet) ~= "string" or #packet < 4 or #packet > 4 + SlotFormat.PACKET_DATA or packet:sub(1, 4):find("%D") then
			return nil
		end
		local index, total = tonumber(packet:sub(1, 2)), tonumber(packet:sub(3, 4))
		if total < 1 or total > SlotFormat.MAX_PACKETS or index < 1 or index > total then
			return nil
		end
		if index == 1 then
			self.parts, self.total = {}, total
		elseif total ~= self.total or index ~= #self.parts + 1 then
			self.parts, self.total = {}, 0
			return nil
		end
		self.parts[index] = packet:sub(5)
		if index == total then
			local text = table.concat(self.parts)
			self.parts, self.total = {}, 0
			return text
		end
		return nil
	end

	function SlotFormat.find(slots, name)
		for i = 1, MAX_SLOTS do
			if slots[i] and slots[i].name == name then
				return i
			end
		end
		return nil
	end

	local function firstEmpty(slots)
		for i = 1, MAX_SLOTS do
			if not slots[i] then
				return i
			end
		end
		return nil
	end

	-- Returns {slot, name, overwrite} or nil and "full" / "taken".
	function SlotFormat.chooseSaveSlot(slots, name, bound, defaultName)
		if name ~= nil then
			local existing = SlotFormat.find(slots, name)
			if existing ~= nil then
				return {slot = existing, name = name, overwrite = true}
			end
			local free = firstEmpty(slots)
			if free == nil then
				return nil, "full"
			end
			return {slot = free, name = name, overwrite = false}
		end
		if bound ~= nil and slots[bound] and slots[bound].name ~= nil then
			return {slot = bound, name = slots[bound].name, overwrite = true}
		end
		if SlotFormat.find(slots, defaultName) ~= nil then
			return nil, "taken"
		end
		local free = firstEmpty(slots)
		if free == nil then
			return nil, "full"
		end
		return {slot = free, name = defaultName, overwrite = false}
	end

	function SlotFormat.nextSeq(slots)
		local top = 0
		for i = 1, MAX_SLOTS do
			if slots[i] and slots[i].seq ~= nil and slots[i].seq > top then
				top = slots[i].seq
			end
		end
		return top + 1
	end

	-- Indices of used slots, newest first (higher seq), then by slot number.
	function SlotFormat.sorted(slots)
		local out = {}
		for i = 1, MAX_SLOTS do
			if slots[i] then
				out[#out + 1] = i
			end
		end
		table.sort(out, function(a, b)
			local sa, sb = slots[a].seq or -1, slots[b].seq or -1
			if sa ~= sb then
				return sa > sb
			end
			return a < b
		end)
		return out
	end

	function SlotFormat.names(slots)
		local out = {}
		local order = SlotFormat.sorted(slots)
		for i = 1, #order do
			local slot = slots[order[i]]
			if slot.name ~= nil then
				out[#out + 1] = slot.name
			end
		end
		return out
	end

	function SlotFormat.formatPlayed(seconds)
		local total = math.max(0, math.floor(seconds or 0))
		local hours, minutes = total // 3600, total % 3600 // 60
		if hours > 0 and minutes > 0 then
			return string.format("%d h %d min", hours, minutes)
		elseif hours > 0 then
			return string.format("%d h", hours)
		end
		return string.format("%d min", minutes)
	end

	function SlotFormat.folderName(playerName)
		local text = tostring(playerName or ""):gsub('[%c<>:"/\\|%?%*]', "_"):gsub("[%. ]+$", "_")
		if text == "" then
			return "_"
		end
		return text
	end

	function SlotFormat.slotFile(n)
		return string.format("slot%02d.txt", n)
	end

	-- Guard file text: slot numbers and "a" (the autosave) joined by "-"; keys are numbers or the autosave key.
	function SlotFormat.guardText(keys, reading, autoKey)
		local list = {}
		local function add(key)
			list[#list + 1] = key == autoKey and "a" or string.format("%d", key)
		end
		for n = 1, MAX_SLOTS do
			if keys[n] or reading == n then
				add(n)
			end
		end
		if keys[autoKey] or reading == autoKey then
			add(autoKey)
		end
		return table.concat(list, "-")
	end

	function SlotFormat.guardKeys(text, autoKey)
		local keys = {}
		if type(text) ~= "string" then
			return keys
		end
		for token in text:gmatch("[^-]+") do
			if token == "a" then
				keys[autoKey] = true
			else
				local n = math.tointeger(tonumber(token))
				if n ~= nil and n >= 1 and n <= MAX_SLOTS then
					keys[n] = true
				end
			end
		end
		return keys
	end
end

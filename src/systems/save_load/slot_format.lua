SlotFormat = {
	MAX_SLOTS = 10,
	NAME_MAX = 12,
	PAYLOAD_MAX = 600,
	FILE_CHUNK = 200,
	PACKET_DATA = 240,
	MAX_PACKETS = 30,
	HEADER = "RSL1",
	CARRIER = "1097690227",
}

do
	local MAX_SLOTS = SlotFormat.MAX_SLOTS

	function SlotFormat.normalizeName(text)
		if type(text) ~= "string" then
			return nil
		end
		local name = text:lower()
		if #name < 1 or #name > SlotFormat.NAME_MAX or name:find("[^a-z0-9_]") then
			return nil
		end
		return name
	end

	-- Names are at most 12 chars without "-"; every save code is longer or has dashes.
	function SlotFormat.isCodeArgument(arg)
		return #arg > SlotFormat.NAME_MAX or arg:find("-", 1, true) ~= nil
	end

	function SlotFormat.defaultName(className)
		local text = tostring(className or ""):gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rRnN]", " "):lower()
		text = text:gsub("[%s]+", "_"):gsub("[^a-z0-9_]", ""):gsub("^_+", ""):gsub("_+$", "")
		text = text:sub(1, SlotFormat.NAME_MAX):gsub("_+$", "")
		if text == "" then
			return "hero"
		end
		return text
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

	local function safeComment(text)
		return (tostring(text):gsub('[%c"\\%[%]]', ""))
	end

	-- The Preload strings of one slot file; the game wraps each in call Preload( "..." ).
	function SlotFormat.fileStrings(payload, summary)
		local out = {'")\nendfunction\n//!beginusercode\nlocal p={} local i=function(s) p[#p+1]=s end--[['}
		for k = 1, #payload, SlotFormat.FILE_CHUNK do
			out[#out + 1] = "]]i([[" .. payload:sub(k, k + SlotFormat.FILE_CHUNK - 1) .. "]])--[["
		end
		local tail = "]]BlzSetAbilityTooltip(" .. SlotFormat.CARRIER .. ",table.concat(p),0)\n//!endusercode\nfunction a takes nothing returns nothing\n"
		if summary ~= nil then
			tail = tail .. "// " .. safeComment(summary) .. "\n"
		end
		local decoded = payload ~= "" and SlotFormat.decodePayload(payload) or nil
		if decoded ~= nil then
			tail = tail .. "// Manual load: -load " .. decoded.code .. "\n"
		end
		out[#out + 1] = tail .. "//"
		return out
	end

	function SlotFormat.serializeTable(payloads)
		local out = {}
		for i = 1, MAX_SLOTS do
			out[i] = payloads[i] or ""
		end
		return table.concat(out, "\n")
	end

	-- Raw payload per slot ("" = empty), or nil when the text holds more than MAX_SLOTS lines.
	function SlotFormat.parseTable(text)
		local out = {}
		for line in (text .. "\n"):gmatch("([^\n]*)\n") do
			out[#out + 1] = line
		end
		if #out > MAX_SLOTS then
			return nil
		end
		for i = #out + 1, MAX_SLOTS do
			out[i] = ""
		end
		return out
	end

	-- A slot table entry: false (empty) or {name, seq, played, code, raw, damaged}.
	function SlotFormat.slotsFromTable(raws)
		local slots = {}
		for i = 1, MAX_SLOTS do
			local raw = raws[i] or ""
			if raw == "" then
				slots[i] = false
			else
				local slot = SlotFormat.decodePayload(raw)
				if slot == nil then
					slot = {damaged = true}
				end
				slot.raw = raw
				slots[i] = slot
			end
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
end

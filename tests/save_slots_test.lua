local root = arg[1]
dofile(root .. "/src/systems/save_load/slot_format.lua")
local F = SlotFormat

local function eq(actual, expected, message)
	if actual ~= expected then
		error(message .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

eq(F.normalizeName("Dru"), "dru", "case folded")
eq(F.normalizeName("a"), "a", "one char")
eq(F.normalizeName("abcdefghij_9"), "abcdefghij_9", "12 chars")
eq(F.normalizeName("abcdefghij_90"), nil, "13 chars refused")
eq(F.normalizeName(""), nil, "empty refused")
eq(F.normalizeName("дру"), nil, "Cyrillic refused")
eq(F.normalizeName("my dru"), nil, "space refused")
eq(F.normalizeName("a-b"), nil, "dash refused")
eq(F.isCodeArgument("dru"), false, "a name is not a code")
eq(F.isCodeArgument("abcdefghij_9"), false, "12 chars is a name")
eq(F.isCodeArgument("abcdefghijk2m"), true, "13 chars is a code")
eq(F.isCodeArgument("ab-c"), true, "a dash makes a code")
eq(F.isCodeArgument("hwsa-aspg-i2xr-Vipf-EA6u-ZVHF-gMpx-n8AH-AJWG-dUyo-xTpD-ZUbw"), true, "real code")
local function fourCC(code) return string.unpack(">I4", code) end
local saveLoad = io.open(root .. "/src/systems/save_load/save_load.lua"):read("a")
local heroBlock = saveLoad:match("local HERO_TYPES = (%b{})")
local heroCount, used = 0, {}
for code in heroBlock:gmatch('"(%w%w%w%w)"') do
	heroCount = heroCount + 1
	local name = F.DEFAULT_NAMES[code]
	assert(name ~= nil, "default slot name for " .. code)
	eq(F.normalizeName(name), name, code .. " default name passes the name rule")
	assert(used[name] == nil, "default name " .. name .. " used twice")
	used[name] = code
	eq(F.rawcode(fourCC(code)), code, code .. " rawcode round trip")
	eq(F.defaultNameOf(fourCC(code)), name, code .. " default name by type id")
end
assert(heroCount >= 30, "HERO_TYPES read")
eq(F.defaultNameOf(fourCC("h01T")), "hero", "unknown type")
eq(F.DEFAULT_NAMES.H00P, "paladin", "Paladin")

local CODE = "dnEg-p6M2-UXTi-wTcD-ULfn-jwrE-dF99-QSaf-9xHE-Lvyb-DkEc-4"
local text = F.encodePayload({name = "dru", seq = 17, played = 45120, code = CODE})
eq(text, "RSL1|name=dru|seq=17|played=45120|code=" .. CODE, "payload text")
local back = F.decodePayload(text)
eq(back.name .. back.seq .. "/" .. back.played .. back.code, "dru17/45120" .. CODE, "payload round trip")
back = F.decodePayload("RSL1|color=red|name=alt|seq=3|code=abc|extra=1")
eq(back and back.name .. back.seq .. back.played .. back.code, "alt30abc", "unknown keys ignored, played defaults to 0")
eq(F.decodePayload("RSL2|name=dru|seq=1|played=0|code=abc"), nil, "RSL2 refused")
eq(F.decodePayload("RSL1|name=dru|seq=1|played=0|code=" .. string.rep("a", 600)), nil, "over 600 chars refused")
eq(F.decodePayload("RSL1|name=dru|seq=1|played=0|code=ab]]c"), nil, "] refused")
eq(F.decodePayload('RSL1|name=dru|seq=1|played=0|code=ab"c'), nil, '" refused')
eq(F.decodePayload("RSL1|name=dru|seq=1|played=0|code=ab\nc"), nil, "newline refused")
eq(F.decodePayload("RSL1|name=DRU|seq=1|played=0|code=abc"), nil, "upper-case name refused")
eq(F.decodePayload("RSL1|name=dru|seq=1|played=0|code="), nil, "empty code refused")
eq(F.encodePayload({name = "dru", seq = 1, played = 0, code = string.rep("a", 600)}), nil, "too long to write")
eq(F.encodePayload({name = "Dru", seq = 1, played = 0, code = "abc"}), nil, "bad name not written")

local function gameFile(strings)
	for _, s in ipairs(strings) do
		assert(#s <= 200, "Preload string within 200 chars: " .. #s)
	end
	local out = {"function PreloadFiles takes nothing returns nothing\n\n\tcall PreloadStart()\n"}
	for _, s in ipairs(strings) do
		out[#out + 1] = '\tcall Preload( "' .. s .. '" )\n'
	end
	out[#out + 1] = "\tcall PreloadEnd( 0.0 )\n\nendfunction\n"
	return table.concat(out)
end

local function runFile(file)
	local head, body, tail = file:match("^(.-)//!beginusercode\n(.-)//!endusercode\n(.*)$")
	assert(head ~= nil, "user code block present")
	eq(head, 'function PreloadFiles takes nothing returns nothing\n\n\tcall PreloadStart()\n\tcall Preload( "")\nendfunction\n', "JASS before the block")
	local lines = {}
	for line in tail:gmatch("([^\n]*)\n") do
		lines[#lines + 1] = line
	end
	eq(lines[1], "function a takes nothing returns nothing", "JASS function after the block")
	eq(lines[2], '//" )', "the tail string ends in a comment")
	for i = 3, #lines - 3 do
		assert(lines[i]:match('^\tcall Preload%( "[^"\\]*" %)$'), "plain Preload call after the block: " .. lines[i])
	end
	eq(table.concat(lines, "|", #lines - 2), "\tcall PreloadEnd( 0.0 )||endfunction", "JASS end")
	local got = {}
	local env = {table = table, BlzSetAbilityTooltip = function(id, value, level) got.id, got.value, got.level = id, value, level end}
	local chunk = assert(load(body, "slot", "t", env))
	chunk()
	return got
end

local function charsetText(n)
	local alphabet = "ABCabc019-_|="
	local out = {}
	for i = 1, n do
		local k = i % #alphabet + 1
		out[i] = alphabet:sub(k, k)
	end
	return table.concat(out)
end

for _, n in ipairs({1, 200, 201, 600}) do
	local payload = charsetText(n)
	local got = runFile(gameFile(F.fileStrings(payload, "Restoria save 'x': Druid level 45")))
	eq(got.id, 1097690227, n .. " chars: carrier 'Amls'")
	eq(got.value, payload, n .. " chars: payload through the file")
	eq(got.level, 0, n .. " chars: tooltip level")
end
local full = runFile(gameFile(F.fileStrings(text, 'Restoria save "dru": Dark [[Druid]] level 45\\')))
eq(full.value, text, "real payload through the file")
local function manual(strings)
	local out = {}
	for _, s in ipairs(strings) do
		local first = s:match("^Manual load: %-load (.*)$")
		if first then
			out[#out + 1] = first
		elseif #out > 0 and s:sub(1, 2) == "  " then
			out[#out + 1] = s:sub(3)
		end
	end
	return table.concat(out)
end
eq(manual(F.fileStrings(text, "summary")), CODE, "manual load line in the file")
local longCode = string.rep("abcD-", 80)
local longPayload = F.encodePayload({name = "long", seq = 1, played = 0, code = longCode})
local longStrings = F.fileStrings(longPayload, string.rep("Long summary ", 30))
eq(runFile(gameFile(longStrings)).value, longPayload, "400-char code through the file")
eq(manual(longStrings), longCode, "400-char code split over manual lines")
local raw = string.rep('ab"c]]\\', 60)
eq(table.concat(F.rawStrings(raw)), raw, "damaged text kept whole for the backup")
for _, s in ipairs(F.rawStrings(raw)) do assert(#s <= 200, "raw piece within 200 chars") end
eq(runFile(gameFile(F.fileStrings("", nil))).value, "", "empty slot file")

local payloads = {text, "", "RSL1|name=alt|seq=3|played=0|code=abc"}
local tableText = F.serializeTable(payloads)
eq(select(2, tableText:gsub("\n", "")), 9, "ten fields")
local raws = F.parseTable(tableText)
eq(#raws, 10, "parsed ten slots")
eq(raws[1] .. "#" .. raws[2] .. "#" .. raws[3] .. "#" .. raws[10], text .. "##" .. payloads[3] .. "#", "table round trip")
eq(#F.parseTable(""), 10, "empty text is ten empty slots")
eq(F.parseTable(string.rep("\n", 10)), nil, "eleven lines refused")
local slots = F.slotsFromTable(F.parseTable("RSL1|name=dru|seq=5|played=0|code=abc\n\ngarbage\nRSL1|name=b|seq=9|played=0|code=x"))
eq(slots[1].name, "dru", "slot 1")
eq(slots[2], false, "slot 2 empty")
eq(slots[3].damaged and slots[3].name == nil and slots[3].raw == "garbage", true, "slot 3 damaged")
eq(slots[4].name, "b", "slot 4")
eq(table.concat(F.sorted(slots), ","), "4,1,3", "newest first, damaged last")
eq(table.concat(F.names(slots), ","), "b,dru", "names newest first")
eq(F.nextSeq(slots), 10, "next seq")

for _, n in ipairs({0, 1, 240, 241, 2400}) do
	local body = charsetText(n)
	local packets = F.chunk(body)
	for _, packet in ipairs(packets) do
		assert(#packet <= 244, "packet within 255 bytes")
	end
	eq(#packets, math.max(1, math.ceil(n / 240)), n .. " chars: packet count")
	local r = F.reassembler()
	local result
	for i, packet in ipairs(packets) do
		result = r:add(packet)
		if i < #packets then
			eq(result, nil, n .. " chars: incomplete")
		end
	end
	eq(result, body, n .. " chars: reassembled")
end
eq(F.chunk("")[1], "0101", "empty table is one packet")
eq(F.chunk(string.rep("a", 240 * 31)), nil, "more than 30 packets refused")
local packets = F.chunk(charsetText(500))
local r = F.reassembler()
eq(r:add(packets[1]), nil, "first")
eq(r:add(packets[1] .. "x"), nil, "restart on a new first packet")
eq(r:add("zz" .. packets[2]), nil, "foreign packet ignored")
eq(r:add(packets[3]), nil, "skipped packet resets the stream")
eq(r:add(packets[2]), nil, "stream lost after the gap")
r = F.reassembler()
r:add(packets[1])
eq(r:add(packets[2]), nil, "second")
eq(r:add(packets[2]), nil, "duplicate packet resets the stream")
eq(r:add("0505" .. string.rep("a", 241)), nil, "oversized packet ignored")
eq(r:add("0000"), nil, "zero total ignored")
eq(r:add("0102abc"), nil, "first of two")
eq(r:add("0202def"), "abcdef", "a later stream still completes")

local function slotsOf(spec)
	local out = {}
	for i = 1, 10 do
		local name = spec[i]
		out[i] = name and {name = name, seq = i, played = 0, code = "c"} or false
	end
	return out
end
local some = slotsOf({"dru", nil, "druid"})
local pick, err = F.chooseSaveSlot(some, "new", nil, "druid")
eq(pick.slot .. pick.name .. tostring(pick.overwrite), "2newfalse", "named new: first empty")
pick = F.chooseSaveSlot(some, "dru", nil, "druid")
eq(pick.slot .. pick.name .. tostring(pick.overwrite), "1drutrue", "named existing: overwrite")
local fullSlots = slotsOf({"a", "b", "c", "d", "e", "f", "g", "h", "i", "j"})
pick, err = F.chooseSaveSlot(fullSlots, "k", nil, "druid")
eq(pick == nil and err, "full", "named new on full slots")
pick = F.chooseSaveSlot(fullSlots, "c", nil, "druid")
eq(pick.slot, 3, "named existing on full slots")
pick = F.chooseSaveSlot(slotsOf({"dru"}), nil, nil, "druid")
eq(pick.slot .. pick.name .. tostring(pick.overwrite), "2druidfalse", "default name free")
pick, err = F.chooseSaveSlot(some, nil, nil, "druid")
eq(pick == nil and err, "taken", "default name taken by another slot")
pick = F.chooseSaveSlot(some, nil, 3, "warlock")
eq(pick.slot .. pick.name .. tostring(pick.overwrite), "3druidtrue", "bound slot wins")
pick = F.chooseSaveSlot(some, nil, 2, "warlock")
eq(pick.slot .. pick.name, "2warlock", "bound slot emptied: default name")
pick, err = F.chooseSaveSlot(fullSlots, nil, nil, "druid")
eq(pick == nil and err, "full", "default on full slots")
some[1] = false
pick = F.chooseSaveSlot(some, "x", nil, "druid")
eq(pick.slot, 1, "a deleted slot is free again")

eq(F.formatPlayed(45000), "12 h 30 min", "hours and minutes")
eq(F.formatPlayed(144000), "40 h", "whole hours")
eq(F.formatPlayed(900), "15 min", "minutes")
eq(F.formatPlayed(0), "0 min", "nothing")
eq(F.folderName("Name#1234"), "Name#1234", "BattleTag kept")
eq(F.folderName("Игрок"), "Игрок", "Cyrillic kept")
eq(F.folderName('a<b>c:d"e/f\\g|h?i*j'), "a_b_c_d_e_f_g_h_i_j", "illegal chars replaced")
eq(F.folderName("dots..."), "dots_", "no trailing dot")
eq(F.folderName(""), "_", "empty name")
eq(F.slotFile(3) .. F.slotFile(10), "slot03.txtslot10.txt", "slot file names")
print("SAVE_SLOTS_OK")

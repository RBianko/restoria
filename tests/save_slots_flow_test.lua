local root = arg[1]

local function eq(actual, expected, message)
	if actual ~= expected then
		error(message .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

local players = {}
function Player(i)
	players[i] = players[i] or {index = i, name = i == 0 and "Tester" or "Other" .. i, user = i <= 2}
	return players[i]
end
function GetPlayerId(p) return p.index end
function GetPlayerName(p) return p.name end
function SetPlayerName(p, name) p.name = name end
MAP_CONTROL_USER, PLAYER_SLOT_STATE_PLAYING = "user", "playing"
function GetPlayerController(p) return p.user and MAP_CONTROL_USER or "computer" end
function GetPlayerSlotState(p) return p.user and PLAYER_SLOT_STATE_PLAYING or "empty" end
local localPlayer = Player(0)
function GetLocalPlayer() return localPlayer end
function SafeCall(f, ...) return f(...) end
local shown = {}
function DisplayTimedTextToPlayer(p, x, y, d, text) shown[#shown + 1] = {p = p, text = text} end
local function last() return shown[#shown] and shown[#shown].text or "" end
local function said(since, pattern)
	for i = since + 1, #shown do
		if shown[i].text:find(pattern, 1, true) then return shown[i].text end
	end
	return nil
end

local now = 0
Clock = {now = function() return now end}
local timers = {}
function CreateTimer() local t = {}; timers[#timers + 1] = t; return t end
function TimerStart(t, timeout, periodic, f) t.timeout, t.periodic, t.f, t.at = timeout, periodic, f, now + timeout end
local function advance(seconds)
	local stop = now + seconds
	while true do
		local next = nil
		for _, t in ipairs(timers) do
			if t.f and t.at <= stop and (next == nil or t.at < next.at) then next = t end
		end
		if next == nil then break end
		now = next.at
		local f = next.f
		if next.periodic then next.at = next.at + next.timeout else next.f = nil end
		f()
	end
	now = stop
end

local files, cache, tooltip = {}, {}, {}
local buffer = nil
local writes = {}
function PreloadGenClear() buffer = {} end
function PreloadGenStart() assert(buffer) end
function Preload(s) buffer[#buffer + 1] = s end
function PreloadGenEnd(path)
	assert(GetLocalPlayer() == localPlayer, "writes on the local client only")
	local out = {"function PreloadFiles takes nothing returns nothing\n\n\tcall PreloadStart()\n"}
	for _, s in ipairs(buffer) do out[#out + 1] = '\tcall Preload( "' .. s .. '" )\n' end
	out[#out + 1] = "\tcall PreloadEnd( 0.0 )\n\nendfunction\n"
	files[path] = table.concat(out)
	writes[#writes + 1] = path
	buffer = nil
end
function BlzSetAbilityTooltip(id, text, level) if text ~= "" then tooltip[id] = text end end
function BlzGetAbilityTooltip(id) return tooltip[id] or "Aerial Shackles" end
-- Plain JASS: a line outside the writer's forms fails the whole file; one that says RAISE raises into the map instead.
local function runJass(text)
	local body = text:match("^function PreloadFiles takes nothing returns nothing\n(.-)\nendfunction\n")
	local calls = {}
	for line in ((body or "?") .. "\n"):gmatch("([^\n]*)\n") do
		local n, value = line:match('^call SetPlayerName%(Player%((%d+)%), "([^"]*)"%)$')
		if n then
			calls[#calls + 1] = {tonumber(n), value}
		elseif not (line == "" or line:match("^//") or line:match("^\tcall Preload")) then
			if line:find("RAISE", 1, true) then
				error("broken preload file")
			end
			return
		end
	end
	for _, c in ipairs(calls) do
		SetPlayerName(Player(c[1]), c[2])
	end
end

local reads = 0
function Preloader(path)
	reads = reads + 1
	local text = cache[path] or files[path]
	if text == nil then return end
	cache[path] = text
	local body = text:match("//!beginusercode\n(.-)//!endusercode")
	if body == nil then
		runJass(text)
		return
	end
	assert(load(body, "file", "t", {table = table, BlzSetAbilityTooltip = BlzSetAbilityTooltip}))()
end

local syncTriggers = {}
local network = {}
function CreateTrigger() return {actions = {}} end
function TriggerAddAction(t, f) t.actions[#t.actions + 1] = f end
function BlzTriggerRegisterPlayerSyncEvent(t, p, prefix) syncTriggers[#syncTriggers + 1] = {t = t, p = p, prefix = prefix} end
local syncEvent = nil
function BlzSendSyncData(prefix, data)
	assert(#data <= 255, "sync data within 255 bytes")
	network[#network + 1] = {p = GetLocalPlayer(), prefix = prefix, data = data}
	return true
end
local leaving = nil
function GetTriggerPlayer() return leaving or syncEvent.p end
EVENT_PLAYER_LEAVE = "leave"
local leaveTriggers = {}
function TriggerRegisterPlayerEvent(t, p, ev) assert(ev == EVENT_PLAYER_LEAVE); leaveTriggers[#leaveTriggers + 1] = {t = t, p = p} end
local function leave(p)
	for _, reg in ipairs(leaveTriggers) do
		if reg.p == p then
			leaving = p
			for _, f in ipairs(reg.t.actions) do f() end
			leaving = nil
		end
	end
end
function BlzGetTriggerSyncData() return syncEvent.data end
local function deliver()
	local queue = network
	network = {}
	for _, msg in ipairs(queue) do
		for _, reg in ipairs(syncTriggers) do
			if reg.p == msg.p and reg.prefix == msg.prefix then
				syncEvent = msg
				for _, f in ipairs(reg.t.actions) do f() end
				syncEvent = nil
			end
		end
	end
end

local dialogs = {}
function DialogCreate() local d = {buttons = {}}; dialogs[#dialogs + 1] = d; return d end
function DialogClear(d) d.buttons = {} end
function DialogSetMessage(d, text) d.message = text end
function DialogAddButton(d, text) local b = {text = text}; d.buttons[#d.buttons + 1] = b; return b end
function DialogDisplay(p, d, flag) d.shownTo, d.visible = p, flag end
function TriggerRegisterDialogEvent() end
function GetClickedButton() end
local chat = {}
local levelHandlers = {}
Events = {
	onPlayerChat = function(text, exact, handler) chat[#chat + 1] = {text = text, handler = handler} end,
	onUnit = function(event, handler) assert(event == EVENT_PLAYER_HERO_LEVEL); levelHandlers[#levelHandlers + 1] = handler end,
}
EVENT_PLAYER_HERO_LEVEL = "hero level"
local function levelUp(hero)
	for _, h in ipairs(levelHandlers) do h(hero) end
end
function GetOwningPlayer(u) return u.owner or Player(0) end
local function say(p, message)
	for _, c in ipairs(chat) do
		if message:sub(1, #c.text) == c.text then c.handler(p, message) end
	end
end

udg_HeroPlayer = {}
local HERO = {H00J = "Warlock", H00B = "Berserk", H001 = "Soul Warden"}
function FourCC(code) return string.unpack(">I4", code) end
function GetObjectName(id) return HERO[SlotFormat.rawcode(id)] end
function GetUnitTypeId(u) return FourCC(u.type) end
local current = {}
local loaded = {}
SaveLoad = {}
local codeOpts = {}
function SaveLoad.codeFor(p, opts)
	codeOpts[#codeOpts + 1] = opts or "none"
	local hero = udg_HeroPlayer[p.index + 1]
	if hero == nil then return nil, "Nothing to save: pick a hero first." end
	return "code-" .. hero.type .. "-" .. hero.level .. "-" .. p.name, hero, hero.level
end
function SaveLoad.inspect(code, owner)
	local hero, level, name = code:match("^code%-(%w+)%-(%d+)%-(%w+)$")
	if hero == nil or name ~= owner then return nil, "invalid code or wrong player name" end
	return {hero = FourCC(hero), level = tonumber(level)}
end
function SaveLoad.loadCode(p, code)
	local data, err = SaveLoad.inspect(code, p.name)
	if data == nil then return false, err end
	local hero = {type = SlotFormat.rawcode(data.hero), level = data.level, owner = p}
	udg_HeroPlayer[p.index + 1] = hero
	levelUp(hero)
	loaded[#loaded + 1] = code
	return true
end

dofile(root .. "/src/systems/save_load/slot_format.lua")
dofile(root .. "/src/systems/save_load/file_io.lua")
dofile(root .. "/src/systems/save_load/slot_sync.lua")
dofile(root .. "/src/systems/save_load/save_slots.lua")
eq(SaveSlots.AUTOSAVE, true, "autosave on in the map")
eq(SaveSlots.AUTOSAVE_PERIOD, 600.0, "autosave every 10 min")
eq(SaveSlots.AUTOSAVE_BINDS, true, "autosave binds like -save by default")

local P, Q = Player(0), Player(1)
local CARRIER = 1097690227
local function seed(p, n, payload)
	local saved = localPlayer
	localPlayer = p
	FileIO.write("RestoriaORPG\\" .. p.name .. "\\" .. SlotFormat.slotFile(n), SlotFormat.fileStrings(payload, "seed"))
	localPlayer = saved
end
-- The old file form: the payload in a Lua user-code block that sets the 'Amls' tooltip.
local function legacyStrings(payload)
	return {'")\nendfunction\n//!beginusercode\nlocal p={} local i=function(s) p[#p+1]=s end--[[', "]]i([[" .. payload .. "]])--[[",
		"]]BlzSetAbilityTooltip(1097690227,table.concat(p),0)\n//!endusercode\nfunction a takes nothing returns nothing\n//"}
end
seed(P, 1, "RSL1|name=dru|seq=4|played=45000|code=code-H00J-45-Tester")
FileIO.write("RestoriaORPG\\Tester\\slot02.txt", legacyStrings("RSL1|name=old|seq=2|played=60|code=code-H00B-10-Tester"))
seed(P, 3, "RSL1|name=stolen|seq=9|played=0|code=code-H00B-60-Thief")
seed(P, 5, "RSL1|name=Bad|seq=1|code=x")
seed(P, 7, "hand edited text")
files["RestoriaORPG\\Tester\\slot08.txt"] = "function PreloadFiles takes nothing returns nothing\n//!beginusercode\nerror('broken user code')\n//!endusercode\nendfunction\n"
writes = {}

InitSaveSlots()
eq(SaveSlots.state(P), nil, "nothing before the boot timer")
eq(#syncTriggers, 3, "sync registered for the three user players only")
local R, S = Player(2), Player(3)
advance(0.5)
eq(SaveSlots.state(P), "loading", "P loading after boot")
eq(SaveSlots.state(Q), "loading", "Q loading on P's client too")
leave(R)
eq(SaveSlots.state(R), "failed", "a player who left is failed at once")
eq(reads, 12, "the local client read its guard, its own ten slots and the autosave only")
eq(BlzGetAbilityTooltip(CARRIER), "Aerial Shackles", "carrier restored")
eq(GetPlayerName(Player(12)) .. GetPlayerName(Player(15)), "Other12Other15", "name carriers restored")
advance(0.1)
deliver()
eq(SaveSlots.state(P), "ready", "P ready after the sync")
eq(SaveSlots.state(Q), "loading", "Q's client never answered")
local slots = SaveSlots.slots(P)
eq(slots[1].name .. slots[1].level .. SlotFormat.rawcode(slots[1].hero), "dru45H00J", "slot 1 decoded from the code")
eq(slots[2].name .. slots[2].level, "old10", "a file in the old Lua form still loads")
assert(not files["RestoriaORPG\\Tester\\slot01.txt"]:find("usercode", 1, true), "new files carry no Lua user code")
eq(slots[3].damaged and slots[3].name, "stolen", "a code of another player is a damaged slot")
eq(slots[5].damaged and slots[5].name == nil, true, "an unreadable payload is a damaged slot")
eq(slots[4], false, "slot 4 empty")
eq(slots[7].damaged and slots[7].raw, "x", "foreign characters are synced as x")
eq(slots[8].damaged and slots[8].raw, "x", "a file whose user code fails reads as damaged")
eq(SaveSlots.menu(P), nil, "no menu opens by itself")
assert(not dialogs[1].visible, "no dialog shown at start")
eq(shown[#shown].p, P, "the hint goes to P only")
eq(last(), "You have 2 saved heroes: type -load", "one hint line when the slots arrive")
local hints = 0
for _, line in ipairs(shown) do
	if line.text:find("saved hero", 1, true) then hints = hints + 1 end
end
eq(hints, 1, "a single hint line")
say(P, "-load")
local menu = SaveSlots.menu(P)
assert(menu and dialogs[1].visible and dialogs[1].shownTo == P, "-load shows P's menu")
eq(#dialogs[1].buttons, 3, "two loadable slots + Cancel")
eq(dialogs[1].buttons[1].text, "dru - Warlock 45 (12 h 30 min)", "newest first, label")
eq(dialogs[1].buttons[2].text, "old - Berserk 10 (1 min)", "second label")
eq(dialogs[1].buttons[3], menu.cancel, "Cancel last")
eq(SaveSlots.label({name = "soul_warden1", hero = FourCC("H001"), level = 125, played = 362000}), "soul_warden1 - Soul Warden 125",
	"a label too long for the dialog button drops the play time")
eq(SaveSlots.label({name = "warlock", hero = FourCC("H00J"), level = 45, played = 7260}), "warlock - Warlock 45 (2 h 1 min)",
	"the longest label measured to fit keeps it")
eq(SaveSlots.click(P, menu.cancel), nil, "Cancel loads nothing")
assert(not dialogs[1].visible and udg_HeroPlayer[1] == nil, "menu closed, no hero")

advance(20)
eq(SaveSlots.state(Q), "failed", "Q timed out")
local since = #shown
say(Q, "-load dru")
eq(last(), "Saves could not be read this game; -save still gives a code.", "failed player is told")
say(S, "-load dru")
eq(last(), "Save slots are only for players 1-7 in a user slot; -save still gives a code.", "a player without slots is told")
say(S, "-saves")
eq(last(), "Save slots are only for players 1-7 in a user slot; -save still gives a code.", "-saves too")

say(P, "-SAVES")
assert(said(since, "#7 - damaged save") and said(since, "#8 - damaged save"), "unnamed damaged slots listed by number")
assert(said(since, "stolen - damaged save") and said(since, "#5 - damaged save") and said(since, "dru - Warlock 45, 12 h 30 min"), "saves list")
since = #shown
say(P, "-load nope")
eq(last(), "No save called 'nope'. Your saves: stolen, dru, old.", "unknown name lists saves")
say(P, "-load stolen")
assert(last():find("Load failed:|r slot 'stolen': invalid code or wrong player name", 1, true), "damaged slot load fails: " .. last())
say(P, "-load Dru")
eq(udg_HeroPlayer[1].type .. udg_HeroPlayer[1].level, "H00J45", "-load <name> loads the slot, case-insensitive")
eq(SaveSlots.bound(P), 1, "bound to slot 1")
say(P, "-load дру")
assert(last():find("Save names use", 1, true), "Cyrillic name refused")

writes = {}
now = now + 100
udg_HeroPlayer[1].level = 46
say(P, "-save")
assert(said(since, "Your save code:|r code-H00J-46-Tester"), "code printed")
eq(last(), "|cffffcc00Saved over 'dru'.|r", "bare -save goes to the bound slot")
eq(#writes, 2, "backup and slot written")
eq(writes[1], "RestoriaORPG\\Tester\\backup\\slot01.txt", "backup first")
eq(writes[2], "RestoriaORPG\\Tester\\slot01.txt", "slot file")
eq(slots[1].seq .. "/" .. slots[1].played .. "/" .. slots[1].level, "10/45100/46", "seq, played and level updated")
cache = {}
eq(FileIO.read(writes[2]), "RSL1|name=dru|seq=10|played=45100|code=code-H00J-46-Tester", "file holds the new payload")
eq(FileIO.read(writes[1]), "RSL1|name=dru|seq=4|played=45000|code=code-H00J-45-Tester", "backup holds the old payload")

say(P, "-load code-H00B-30-Tester")
eq(udg_HeroPlayer[1].type, "H00B", "-load <code> still works")
eq(SaveSlots.bound(P), nil, "a code load binds no slot")
say(P, "-load code-H00B-30-Thief")
assert(last():find("Load failed:|r invalid code", 1, true), "foreign code refused")
say(P, "-save")
eq(last(), "|cffffcc00Saved as 'berserk'.|r Load it with -load berserk", "unbound bare -save: the class name")
eq(SaveSlots.slots(P)[4].name, "berserk", "first empty slot")
say(P, "-load code-H00B-31-Tester")
say(P, "-save")
eq(last(), "|cffff4040Slot 'berserk' holds another hero:|r -save berserk to overwrite it or -save <new name>.", "class name taken")
eq(SaveSlots.slots(P)[4].level, 30, "nothing overwritten")
say(P, "-save bers")
eq(last(), "|cffffcc00Saved as 'bers'.|r Load it with -load bers", "named new slot")
eq(SaveSlots.slots(P)[6].name, "bers", "first empty slot after the damaged one")
udg_HeroPlayer[1] = {type = "H001", level = 50}
say(P, "-save")
eq(last(), "|cffffcc00Saved over 'bers'.|r", "bound slot even after a profession change")
say(P, "-save bad-name")
assert(last():find("Save names use", 1, true), "bad name refused before saving")
say(P, "-save toolongname123")
assert(last():find("Save names use", 1, true), "13 chars refused")

for i = 6, 10 do say(P, "-save s" .. i) end
say(P, "-save s4")
say(P, "-save eleven")
eq(last(), "|cffff4040All 10 slots are used:|r -delete <name> or save over one.", "full")

writes = {}
say(P, "-delete old")
eq(last(), "Type -delete old again within 15 s to delete Berserk 10.", "first delete asks")
now = now + 16
say(P, "-delete old")
eq(last(), "Type -delete old again within 15 s to delete Berserk 10.", "late second call asks again")
say(P, "-delete old")
eq(last(), "|cffffcc00Deleted 'old'.|r", "deleted")
eq(SaveSlots.slots(P)[2], false, "slot 2 empty")
eq(table.concat(writes, ","), "RestoriaORPG\\Tester\\backup\\slot02.txt,RestoriaORPG\\Tester\\slot02.txt", "backup then empty slot")
cache = {}
eq(FileIO.read(writes[2]), nil, "the emptied file reads as empty")
say(P, "-delete old")
eq(last(), "No save called 'old'.", "gone")
writes = {}
say(P, "-delete #7")
eq(last(), "Type -delete #7 again within 15 s to delete a damaged save.", "a damaged slot by number")
say(P, "-delete #7")
eq(last(), "|cffffcc00Deleted '#7'.|r", "deleted by number")
eq(SaveSlots.slots(P)[7], false, "slot 7 free again")
eq(writes[1], "RestoriaORPG\\Tester\\backup\\slot07.txt", "backup of the damaged slot")
assert(files[writes[1]]:find('call Preload( "hand edited text" )', 1, true), "backup keeps the original text")
say(P, "-delete #12")
eq(last(), "No save called '#12'.", "no such slot number")
say(P, "-delete #2")
eq(last(), "No save called '#2'.", "an empty slot number")

udg_HeroPlayer[1] = nil
say(P, "-save x")
eq(last(), "Nothing to save: pick a hero first.", "no hero")
say(P, "-load")
local stale = SaveSlots.menu(P)
local gone = stale.slotOf[1]
say(P, "-delete " .. gone)
say(P, "-delete " .. gone)
eq(SaveSlots.menu(P), nil, "a delete closes the open menu")
say(P, "-load")
stale = SaveSlots.menu(P)
SaveSlots.slots(P)[SlotFormat.find(SaveSlots.slots(P), stale.slotOf[1])] = false
eq(SaveSlots.click(P, stale.buttons[1]), nil, "a click on a slot that is gone loads nothing")
eq(last(), "That save is gone.", "and says so")
say(P, "-load")
local open = SaveSlots.menu(P)
assert(open ~= nil, "-load opens the menu")
eq(SaveSlots.click(P, open.buttons[1]), SlotFormat.sorted(SaveSlots.slots(P))[1], "click loads the first listed slot")
assert(udg_HeroPlayer[1] ~= nil, "hero from the menu")
say(P, "-load")
assert(SaveSlots.menu(P), "menu open again")
say(P, "-save")
assert(last():find("Saved", 1, true), "saved: " .. last())
eq(SaveSlots.menu(P), nil, "a save closes the open menu")

localPlayer = Q
network = {}
SaveSlots.reload(P)
eq(#network, 0, "another client never reads or sends P's files")
localPlayer = P
SaveSlots.ROOT = "Elsewhere"
SaveSlots.reload(P)
advance(0.2)
since = #shown
deliver()
eq(SaveSlots.state(P), "ready", "reload on an empty root")
eq(#shown, since, "no hint without saves")
say(P, "-load")
eq(last(), "You have no saves yet: -save <name>.", "no saves")
eq(SaveSlots.path(P, 3), "Elsewhere\\Tester\\slot03.txt", "path follows ROOT")

SaveSlots.ROOT = "Broken"
local function brokenSeed(n, edit)
	local path = SaveSlots.path(P, n)
	FileIO.write(path, SlotFormat.fileStrings("RSL1|name=b" .. n .. "|seq=" .. n .. "|played=0|code=code-H00J-" .. n .. "-Tester", "seed"))
	local text, count = edit(files[path])
	eq(count, 1, "slot " .. n .. " file edited")
	files[path] = text
end
brokenSeed(1, function(text) return text, 1 end)
brokenSeed(2, function(text) return text:gsub('\n//" %)\n', '\n//" )\nRAISE this is not jass\n', 1) end)
brokenSeed(3, function(text) return text:gsub('"%)\n//" %)', ')\n//" )', 1) end)
brokenSeed(4, function(text) return text:gsub("RSL1|name=b4", "RSL1|name=b 4", 1) end)
SaveSlots.reload(P)
advance(0.2)
deliver()
eq(SaveSlots.state(P), "ready", "broken files never stop the boot")
eq(last(), "You have 1 saved hero: type -load", "hint for one hero")
slots = SaveSlots.slots(P)
eq(slots[1].name .. slots[1].level, "b11", "the good slot loads")
eq(slots[2].damaged and slots[2].raw, "x", "a file that raises while read is damaged")
eq(slots[3], false, "a file the engine skips reads as missing")
eq(slots[4].damaged and slots[4].raw, "x", "a hand-edited payload with foreign characters is damaged")
eq(GetPlayerName(Player(12)) .. GetPlayerName(Player(13)), "Other12Other13", "name carriers restored after a raise")
eq(BlzGetAbilityTooltip(CARRIER), "Aerial Shackles", "tooltip restored after a raise")

SaveSlots.ROOT = "Crash"
local guardPath = SaveSlots.guardPath(P)
eq(guardPath, "Crash\\Tester\\reading.txt", "guard file next to the slots")
local function rendered(text)
	FileIO.write("Scratch\\guard.txt", SlotFormat.fileStrings(text, nil))
	return files["Scratch\\guard.txt"]
end
for n = 1, 3 do
	FileIO.write(SaveSlots.path(P, n), SlotFormat.fileStrings("RSL1|name=c" .. n .. "|seq=" .. n .. "|played=0|code=code-H00J-" .. n .. "-Tester", "seed"))
end
local crashPath = SaveSlots.path(P, 2)
local guardAtCrash = nil
local preloader = Preloader
Preloader = function(path)
	if path == crashPath then
		guardAtCrash = files[guardPath]
	end
	return preloader(path)
end
SaveSlots.reload(P)
advance(0.2)
deliver()
Preloader = preloader
eq(guardAtCrash, rendered("2"), "the guard names the slot being read before the read")
eq(files[guardPath], rendered(""), "the guard is empty after a clean boot")
SaveSlots.ROOT = "Crash2"
guardPath = SaveSlots.guardPath(P)
for n = 1, 3 do
	FileIO.write(SaveSlots.path(P, n), SlotFormat.fileStrings("RSL1|name=c" .. n .. "|seq=" .. n .. "|played=0|code=code-H00J-" .. n .. "-Tester", "seed"))
end
FileIO.write(guardPath, SlotFormat.fileStrings("2", nil))
local readsBefore = reads
crashPath = SaveSlots.path(P, 2)
local readCrashed = false
Preloader = function(path)
	if path == crashPath then
		readCrashed = true
	end
	return preloader(path)
end
SaveSlots.reload(P)
advance(0.2)
deliver()
Preloader = preloader
eq(readCrashed, false, "a slot that crashed the last start is not read again")
eq(reads - readsBefore, 11, "the guard and the ten other files read")
slots = SaveSlots.slots(P)
eq(slots[2].damaged and slots[2].raw, "x", "the skipped slot is damaged")
eq(slots[1].name .. slots[3].name, "c1c3", "the other slots load")
eq(files[guardPath], rendered("2"), "the guard keeps the crashed slot after the boot")
say(P, "-saves")
eq(last(), "#2 - damaged save", "-saves lists it")
writes = {}
say(P, "-delete #2")
say(P, "-delete #2")
eq(table.concat(writes, ","), "Crash2\\Tester\\slot02.txt,Crash2\\Tester\\reading.txt", "no backup of an unread file; slot emptied, then the guard")
eq(files[guardPath], rendered(""), "the guard forgets a deleted slot")

SaveSlots.ROOT = "Auto"
localPlayer = P
FileIO.write(SaveSlots.path(P, 1), SlotFormat.fileStrings("RSL1|name=main|seq=1|played=0|code=code-H00J-30-Tester", "seed"))
FileIO.write("Auto\\Tester\\autosave.txt", SlotFormat.fileStrings("RSL1|name=autosave|seq=0|played=60|code=code-H00B-20-Tester", "seed"))
eq(SaveSlots.path(P), "Auto\\Tester\\autosave.txt", "the autosave file")
udg_HeroPlayer[1] = nil
SaveSlots.reload(P)
advance(0.2)
deliver()
local auto = SaveSlots.autosaved(P)
eq(auto.name .. auto.level, "autosave20", "the autosave arrives with the slot table")
eq(SaveSlots.slots(P)[1].name, "main", "next to the manual slot")
eq(last(), "You have 2 saved heroes: type -load", "the autosave counts in the hint")
since = #shown
say(P, "-saves")
assert(said(since, "autosave - Berserk 20, 1 min (automatic)"), "-saves marks the autosave")
say(P, "-load")
menu = SaveSlots.menu(P)
eq(#menu.buttons, 2, "manual slot and autosave")
eq(dialogs[1].buttons[2].text, "autosave - Berserk 20 (1 min)", "autosave listed after the manual slots")
eq(SaveSlots.click(P, menu.buttons[2]), "@auto", "clicked the autosave")
eq(udg_HeroPlayer[1].type .. udg_HeroPlayer[1].level, "H00B20", "the autosave loaded")
eq(SaveSlots.bound(P), nil, "a hero from the autosave is bound to no slot")
eq(last(), "|cffffcc00Loaded 'autosave'.|r", "loaded message")

writes = {}
since = #shown
say(P, "-save autosave")
eq(last(), "|cffff4040'autosave' is the automatic save:|r -save <another name>.", "-save autosave refused")
eq(#writes, 0, "nothing written")
eq(said(since, "Your save code"), nil, "no code printed for a refused name")
say(P, "-save")
eq(last(), "|cffffcc00Saved as 'berserk'.|r Load it with -load berserk", "-save after the autosave: a new hero")
eq(SaveSlots.bound(P), 2, "now bound to the new slot")

local function autosaveWrites()
	local n = 0
	for _, path in ipairs(writes) do
		assert(path == "Auto\\Tester\\autosave.txt", "autosave writes only its own file: " .. path)
		n = n + 1
	end
	return n
end
local seeded = SaveSlots.autosaved(P).raw
SaveSlots.AUTOSAVE_PERIOD = 5
SaveSlots.startAutosaveTimer()
writes = {}
udg_HeroPlayer[1].level = 21
advance(5)
eq(table.concat(writes, ","), "Auto\\Tester\\backup\\autosave.txt,Auto\\Tester\\autosave.txt", "the game's first autosave backs up the one read at start")
eq(FileIO.read("Auto\\Tester\\backup\\autosave.txt"), seeded, "backup holds the previous autosave")
eq(last(), "Autosaved. Items you carry are now bound to you. -autosave off stops it.", "the first autosave says it binds")
eq(codeOpts[#codeOpts].onlyBound, nil, "the autosave binds every item like -save")
writes = {}
udg_HeroPlayer[1].level = 21
advance(5)
eq(autosaveWrites(), 1, "a later autosave overwrites without a backup")
eq(codeOpts[#codeOpts].onlyBound, nil, "still binding")
eq(codeOpts[#codeOpts].keepBag, true, "the autosave never switches the pet's open bag")
eq(last(), "|cff999999Autosaved.|r", "later autosaves: one short line")
since = #shown
advance(5)
eq(said(since, "now bound"), nil, "the long line only once a game")
eq(SaveSlots.autosaved(P).level, 21, "table updated")
eq(SaveSlots.slots(P)[2].level, 20, "the manual slot untouched")
cache = {}
eq(FileIO.read("Auto\\Tester\\autosave.txt"):match("code=(.*)$"), "code-H00B-21-Tester", "autosave file holds the hero")
assert(not files["Auto\\Tester\\autosave.txt"]:find("usercode", 1, true), "autosave in the JASS form")

SaveSlots.AUTOSAVE_PERIOD = 600
SaveSlots.startAutosaveTimer()
writes = {}
local hero = udg_HeroPlayer[1]
hero.level = 22
levelUp(hero)
advance(0.5)
hero.level = 23
levelUp(hero)
levelUp({type = "U002", level = 28, owner = P})
advance(0.5)
eq(#writes, 0, "level-ups wait for the delay")
advance(0.6)
eq(autosaveWrites(), 1, "two level-ups, one autosave")
eq(SaveSlots.autosaved(P).level, 23, "autosave at the new level")

writes = {}
say(P, "-load main")
advance(2)
eq(udg_HeroPlayer[1].level, 30, "main loaded")
eq(#writes, 0, "the levels a load sets do not autosave")

eq(SaveSlots.autosaveOn(P), true, "autosave on by default")
say(P, "-autosave")
eq(last(), "Autosave is on: every 10 min and after a level-up. Saved items become bound to you.", "state line")
say(P, "-AUTOSAVE off")
eq(last(), "Autosave is off. Only -save writes your hero.", "switched off")
eq(SaveSlots.autosaveOn(P), false, "off for P")
eq(SaveSlots.autosaveOn(Q), true, "still on for Q")
say(P, "-autosave")
eq(last(), "Autosave is off. Only -save writes your hero.", "state line when off")
say(P, "-autosave maybe")
eq(last(), "|cffff4040Use -autosave on or -autosave off.|r", "unknown argument")
eq(SaveSlots.autosaveOn(P), false, "unchanged")
SaveSlots.AUTOSAVE_PERIOD = 5
SaveSlots.startAutosaveTimer()
local before = #codeOpts
since = #shown
advance(5)
eq(#writes, 0, "off: the timer tick skips P")
eq(#codeOpts, before, "no code built")
eq(said(since, "Autosaved"), nil, "no line")
levelUp(udg_HeroPlayer[1])
advance(2)
eq(#writes, 0, "off: no autosave on level-up")
eq(SaveSlots.autosave(P), false, "off: skipped")
say(P, "-autosave on")
assert(last():find("Autosave is on: every ", 1, true), "switched on: " .. last())
advance(5)
eq(autosaveWrites(), 1, "on: the timer writes again")
eq(last(), "|cff999999Autosaved.|r", "short line after the first of the game")
writes = {}
SaveSlots.AUTOSAVE_PERIOD = 600
SaveSlots.startAutosaveTimer()
levelUp(udg_HeroPlayer[1])
advance(2)
eq(autosaveWrites(), 1, "on: level-up autosaves again")
writes = {}
SaveSlots.AUTOSAVE_BINDS = false
say(P, "-autosave")
eq(last(), "Autosave is on: every 10 min and after a level-up.", "no binding promise without binding")
SaveSlots.AUTOSAVE_BINDS = true

SaveSlots.AUTOSAVE = false
levelUp(udg_HeroPlayer[1])
advance(2)
eq(#writes, 0, "switched off: no autosave on level-up")
eq(SaveSlots.autosave(P), false, "switched off: no autosave")
say(P, "-autosave on")
eq(last(), "Autosave is disabled in this game; -save writes your hero.", "the global switch wins")
SaveSlots.AUTOSAVE = true
udg_HeroPlayer[1] = nil
since = #shown
eq(SaveSlots.autosave(P), false, "no hero: skipped")
eq(#shown, since, "silently")
eq(SaveSlots.autosave(Q), false, "a player whose saves failed: skipped")
eq(#writes, 0, "nothing written")

say(P, "-load autosave")
eq(udg_HeroPlayer[1].type .. udg_HeroPlayer[1].level, "H00J30", "-load autosave")
eq(SaveSlots.bound(P), nil, "not bound")
writes = {}
say(P, "-delete autosave")
eq(last(), "Type -delete autosave again within 15 s to delete Warlock 30.", "asks first")
say(P, "-delete autosave")
eq(last(), "|cffffcc00Deleted 'autosave'.|r", "autosave deleted")
eq(SaveSlots.autosaved(P), false, "gone")
eq(table.concat(writes, ","), "Auto\\Tester\\backup\\autosave.txt,Auto\\Tester\\autosave.txt", "backup then empty file")
say(P, "-load autosave")
eq(last(), "No autosave yet: it is written every 10 min and on level-up.", "no autosave")

codeOpts = {}
say(P, "-save main")
eq(codeOpts[1], "none", "-save builds its code as before")
SaveSlots.AUTOSAVE_BINDS = false
eq(SaveSlots.autosave(P), true, "autosave again")
eq(codeOpts[2].onlyBound, true, "AUTOSAVE_BINDS off: only bound items, nothing bound")
eq(codeOpts[2].keepBag, true, "keepBag in both modes")
SaveSlots.AUTOSAVE_BINDS = true
cache = {}
SaveSlots.reload(P)
advance(0.2)
deliver()
eq(SaveSlots.autosaved(P).level, 30, "an autosave written this game comes back on the next boot")
print("SAVE_SLOTS_FLOW_OK")

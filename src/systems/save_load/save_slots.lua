SaveSlots = {
	ROOT = "RestoriaORPG",
	BOOT_DELAY = 0.5,
	TIMEOUT = 20.0,
	DELETE_WINDOW = 15.0,
	START_MENU = true,
}

do
	local MAX = SlotFormat.MAX_SLOTS
	local NAME_RULE = "|cffff4040Save names use letters a-z, digits and _ (up to 12).|r"
	local LOADING = "Your saves are still loading."
	local FAILED = "Saves could not be read this game; -save still gives a code."
	local NO_SAVES = "You have no saves yet: -save <name>."
	local UNAVAILABLE = "Save slots are only for players 1-7 in a user slot; -save still gives a code."

	local eligible = {}
	local state = {}
	local slots = {}
	local folder = {}
	local owner = {}
	local bound = {}
	local playedBase = {}
	local playedSince = {}
	local pendingDelete = {}
	local menus = {}
	local timeouts = {}

	local function show(p, duration, text)
		DisplayTimedTextToPlayer(p, 0, 0, duration, text)
	end

	local function pidOf(p)
		return GetPlayerId(p) + 1
	end

	local function slotPath(pid, n)
		return SaveSlots.ROOT .. "\\" .. folder[pid] .. "\\" .. SlotFormat.slotFile(n)
	end

	local function backupPath(pid, n)
		return SaveSlots.ROOT .. "\\" .. folder[pid] .. "\\backup\\" .. SlotFormat.slotFile(n)
	end

	local function playedSeconds(pid)
		return math.floor(playedBase[pid] + Clock.now() - playedSince[pid])
	end

	local function startPlayed(pid, base)
		playedBase[pid], playedSince[pid] = base, Clock.now()
	end

	local function className(heroType)
		return GetObjectName(heroType)
	end

	-- Hero and level come from the code itself, so a slot header cannot lie about them.
	local function inspect(pid, slot)
		if slot.damaged then
			return
		end
		local data, err = SaveLoad.inspect(slot.code, owner[pid])
		if data == nil then
			slot.damaged, slot.err = true, err
			return
		end
		slot.hero, slot.level = data.hero, data.level
	end

	local function describe(slot)
		if slot.damaged then
			return "a damaged save"
		end
		return className(slot.hero) .. " " .. slot.level
	end

	local function title(i, slot)
		return slot.name or ("#" .. i)
	end

	-- A longer label wraps out of the dialog button (32 chars measured to fit).
	function SaveSlots.label(slot)
		local base = slot.name .. " - " .. describe(slot)
		local full = base .. " (" .. SlotFormat.formatPlayed(slot.played) .. ")"
		return #full <= 32 and full or base
	end

	local function writeSlot(pid, n, payload, summary)
		FileIO.write(slotPath(pid, n), SlotFormat.fileStrings(payload, summary))
	end

	-- Local only: the slot's text as read from disk on the owner's client (a damaged one is synced as "x").
	local originals = {}

	local function backup(pid, n, old)
		local text = originals[n] or (old and old.raw)
		originals[n] = nil
		if not old or text == nil or text == "" then
			return
		end
		if SlotFormat.isPayloadText(text) then
			FileIO.write(backupPath(pid, n), SlotFormat.fileStrings(text, nil))
		else
			FileIO.write(backupPath(pid, n), SlotFormat.rawStrings(text))
		end
	end

	local function onTable(p, text)
		local pid = pidOf(p)
		if state[pid] ~= "loading" then
			return
		end
		local raws = SlotFormat.parseTable(text)
		if raws == nil then
			state[pid] = "failed"
			return
		end
		local list = SlotFormat.slotsFromTable(raws)
		for i = 1, MAX do
			if list[i] then
				inspect(pid, list[i])
			end
		end
		slots[pid] = list
		state[pid] = "ready"
		if SaveSlots.START_MENU and udg_HeroPlayer[pid] == nil then
			SaveSlots.openMenu(p, true)
		end
	end

	-- Synced: every client runs it; only the owner's client reads his files and sends them.
	local function startLoad(p)
		local pid = pidOf(p)
		state[pid] = "loading"
		slots[pid] = nil
		bound[pid] = nil
		SlotSync.reset(p)
		TimerStart(timeouts[pid], SaveSlots.TIMEOUT, false, function()
			if state[pid] == "loading" then
				state[pid] = "failed"
			end
		end)
		if GetLocalPlayer() == p then
			local raws = {}
			for n = 1, MAX do
				local ok, raw = pcall(FileIO.read, slotPath(pid, n))
				if not ok then
					FileIO.restore()
					raw = "x"
				end
				raw = raw or ""
				originals[n] = raw
				if raw ~= "" and not SlotFormat.isPayloadText(raw) then
					raw = "x"
				end
				raws[n] = raw
			end
			SlotSync.send(SlotFormat.chunk(SlotFormat.serializeTable(raws)))
		end
	end

	function SaveSlots.reload(p)
		startLoad(p)
	end

	function SaveSlots.state(p)
		return state[pidOf(p)]
	end

	function SaveSlots.slots(p)
		return slots[pidOf(p)]
	end

	function SaveSlots.bound(p)
		return bound[pidOf(p)]
	end

	function SaveSlots.path(p, n)
		return slotPath(pidOf(p), n)
	end

	function SaveSlots.backupPath(p, n)
		return backupPath(pidOf(p), n)
	end

	local function ready(p)
		local s = state[pidOf(p)]
		if s == "loading" then
			show(p, 10, LOADING)
		elseif s == "failed" then
			show(p, 10, FAILED)
		elseif s == nil then
			show(p, 10, UNAVAILABLE)
		end
		return s == "ready"
	end

	local function closeMenu(p)
		local menu = menus[pidOf(p)]
		if menu.open then
			menu.open = false
			DialogDisplay(p, menu.dialog, false)
		end
	end

	local function save(p, arg)
		local pid = pidOf(p)
		local name = nil
		if arg ~= "" then
			name = SlotFormat.normalizeName(arg)
			if name == nil then
				show(p, 10, NAME_RULE)
				return
			end
		end
		local code, hero, level = SaveLoad.codeFor(p)
		if code == nil then
			show(p, 10, hero)
			return
		end
		show(p, 60, "|cffffcc00Your save code:|r " .. code)
		if state[pid] == "loading" then
			show(p, 10, "Your saves are still loading; the code above is your save.")
			return
		elseif state[pid] ~= "ready" then
			show(p, 10, state[pid] == nil and UNAVAILABLE or FAILED)
			return
		end
		closeMenu(p)
		local list = slots[pid]
		local heroType = GetUnitTypeId(hero)
		local fallback = SlotFormat.defaultNameOf(heroType)
		local pick, err = SlotFormat.chooseSaveSlot(list, name, bound[pid], fallback)
		if pick == nil then
			if err == "full" then
				show(p, 15, "|cffff4040All " .. MAX .. " slots are used:|r -delete <name> or save over one.")
			else
				show(p, 15, "|cffff4040Slot '" .. fallback .. "' holds another hero:|r -save " .. fallback .. " to overwrite it or -save <new name>.")
			end
			return
		end
		local entry = {name = pick.name, seq = SlotFormat.nextSeq(list), played = playedSeconds(pid), code = code}
		local payload = SlotFormat.encodePayload(entry)
		if payload == nil then
			show(p, 10, "|cffff4040The code does not fit a slot;|r keep the code above.")
			return
		end
		entry.raw, entry.hero, entry.level = payload, heroType, level
		local old = list[pick.slot]
		list[pick.slot] = entry
		bound[pid] = pick.slot
		local summary = "Restoria save '" .. pick.name .. "': " .. className(heroType) .. " level " .. level
		if GetLocalPlayer() == p then
			backup(pid, pick.slot, old)
			writeSlot(pid, pick.slot, payload, summary)
		end
		if pick.overwrite then
			show(p, 20, "|cffffcc00Saved over '" .. pick.name .. "'.|r")
		else
			show(p, 20, "|cffffcc00Saved as '" .. pick.name .. "'.|r Load it with -load " .. pick.name)
		end
	end

	local function loadSlot(p, i)
		local pid = pidOf(p)
		local slot = slots[pid][i]
		if slot.code == nil then
			show(p, 10, "|cffff4040Load failed:|r slot '" .. title(i, slot) .. "': damaged save")
			return false
		end
		local ok, err = SaveLoad.loadCode(p, slot.code)
		if not ok then
			show(p, 10, "|cffff4040Load failed:|r slot '" .. slot.name .. "': " .. err)
			return false
		end
		bound[pid] = i
		startPlayed(pid, slot.played)
		show(p, 10, "|cffffcc00Loaded '" .. slot.name .. "'.|r")
		return true
	end

	local function loadable(list)
		local out = {}
		local order = SlotFormat.sorted(list)
		for k = 1, #order do
			if not list[order[k]].damaged then
				out[#out + 1] = order[k]
			end
		end
		return out
	end

	-- Synced: fills and shows the player's own dialog; returns false when there is nothing to list.
	function SaveSlots.openMenu(p, atStart)
		local pid = pidOf(p)
		local menu = menus[pid]
		local list = loadable(slots[pid] or {})
		if #list == 0 then
			return false
		end
		DialogClear(menu.dialog)
		DialogSetMessage(menu.dialog, "Your saved heroes")
		menu.buttons, menu.slotOf = {}, {}
		for k = 1, #list do
			menu.buttons[k] = DialogAddButton(menu.dialog, SaveSlots.label(slots[pid][list[k]]), 0)
			menu.slotOf[k] = slots[pid][list[k]].name
		end
		menu.newHero = atStart and DialogAddButton(menu.dialog, "New hero", 0) or nil
		menu.cancel = DialogAddButton(menu.dialog, "Cancel", 0)
		menu.open = true
		DialogDisplay(p, menu.dialog, true)
		return true
	end

	function SaveSlots.menu(p)
		local menu = menus[pidOf(p)]
		return menu.open and menu or nil
	end

	function SaveSlots.click(p, button)
		local pid = pidOf(p)
		local menu = menus[pid]
		if not menu.open then
			return nil
		end
		closeMenu(p)
		for k = 1, #menu.buttons do
			if menu.buttons[k] == button then
				local i = SlotFormat.find(slots[pid], menu.slotOf[k])
				if i == nil or slots[pid][i].damaged then
					show(p, 10, "That save is gone.")
					return nil
				end
				loadSlot(p, i)
				return i
			end
		end
		return nil
	end

	local function load(p, arg)
		local pid = pidOf(p)
		if arg == "" then
			if ready(p) and not SaveSlots.openMenu(p, false) then
				show(p, 10, NO_SAVES)
			end
			return
		end
		if SlotFormat.isCodeArgument(arg) then
			local ok, err = SaveLoad.loadCode(p, arg)
			if ok then
				bound[pid] = nil
				startPlayed(pid, 0)
			else
				show(p, 10, "|cffff4040Load failed:|r " .. err)
			end
			return
		end
		local name = SlotFormat.normalizeName(arg)
		if name == nil then
			show(p, 10, NAME_RULE)
			return
		end
		if not ready(p) then
			return
		end
		local i = SlotFormat.find(slots[pid], name)
		if i == nil then
			local names = SlotFormat.names(slots[pid])
			if #names == 0 then
				show(p, 10, "No save called '" .. name .. "'. " .. NO_SAVES)
			else
				show(p, 10, "No save called '" .. name .. "'. Your saves: " .. table.concat(names, ", ") .. ".")
			end
			return
		end
		loadSlot(p, i)
	end

	local function list(p)
		if not ready(p) then
			return
		end
		local pid = pidOf(p)
		local order = SlotFormat.sorted(slots[pid])
		if #order == 0 then
			show(p, 15, NO_SAVES)
			return
		end
		show(p, 30, "|cffffcc00Your saves:|r")
		for k = 1, #order do
			local i = order[k]
			local slot = slots[pid][i]
			if slot.damaged then
				show(p, 30, title(i, slot) .. " - damaged save")
			else
				show(p, 30, slot.name .. " - " .. describe(slot) .. ", " .. SlotFormat.formatPlayed(slot.played))
			end
		end
	end

	local function delete(p, arg)
		local pid = pidOf(p)
		local number = arg:match("^#(%d%d?)$")
		local name = number and arg or SlotFormat.normalizeName(arg)
		if name == nil then
			show(p, 10, NAME_RULE)
			return
		end
		if not ready(p) then
			return
		end
		local i
		if number then
			i = math.tointeger(tonumber(number))
			if i < 1 or i > MAX or not slots[pid][i] then
				i = nil
			end
		else
			i = SlotFormat.find(slots[pid], name)
		end
		if i == nil then
			show(p, 10, "No save called '" .. name .. "'.")
			return
		end
		local old = slots[pid][i]
		local pending = pendingDelete[pid]
		if pending == nil or pending.name ~= name or Clock.now() - pending.at > SaveSlots.DELETE_WINDOW then
			pendingDelete[pid] = {name = name, at = Clock.now()}
			show(p, 15, "Type -delete " .. name .. " again within " .. math.floor(SaveSlots.DELETE_WINDOW) .. " s to delete " .. describe(old) .. ".")
			return
		end
		pendingDelete[pid] = nil
		closeMenu(p)
		slots[pid][i] = false
		if bound[pid] == i then
			bound[pid] = nil
		end
		if GetLocalPlayer() == p then
			backup(pid, i, old)
			writeSlot(pid, i, "", nil)
		end
		show(p, 15, "|cffffcc00Deleted '" .. name .. "'.|r")
	end

	local function onChat(p, message)
		local pid = pidOf(p)
		if pid > 7 then
			return
		end
		local command, arg = message:match("^(%S+)%s*(.-)%s*$")
		command = command and SlotFormat.lowerAscii(command) or ""
		if command == "-save" then
			save(p, arg)
		elseif command == "-load" then
			load(p, arg)
		elseif command == "-saves" then
			list(p)
		elseif command == "-delete" then
			delete(p, arg)
		end
	end

	function InitSaveSlots()
		InitFileIO()
		Clock.now()
		for i = 0, 6 do
			local p = Player(i)
			local pid = i + 1
			folder[pid] = SlotFormat.folderName(GetPlayerName(p))
			owner[pid] = GetPlayerName(p)
			startPlayed(pid, 0)
			timeouts[pid] = CreateTimer()
			local menu = {dialog = DialogCreate(), buttons = {}, slotOf = {}, open = false}
			menus[pid] = menu
			local t = CreateTrigger()
			TriggerRegisterDialogEvent(t, menu.dialog)
			TriggerAddAction(t, function()
				SaveSlots.click(p, GetClickedButton())
			end)
			if GetPlayerController(p) == MAP_CONTROL_USER and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
				eligible[#eligible + 1] = p
			end
		end
		SlotSync.init(eligible)
		local leave = CreateTrigger()
		for i = 1, #eligible do
			TriggerRegisterPlayerEvent(leave, eligible[i], EVENT_PLAYER_LEAVE)
		end
		TriggerAddAction(leave, function()
			local pid = pidOf(GetTriggerPlayer())
			if state[pid] == "loading" then
				state[pid] = "failed"
			end
		end)
		SlotSync.onComplete(onTable)
		Events.onPlayerChat("-", false, onChat)
		TimerStart(CreateTimer(), SaveSlots.BOOT_DELAY, false, function()
			for i = 1, #eligible do
				startLoad(eligible[i])
			end
		end)
	end
end

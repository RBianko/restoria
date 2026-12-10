do
	local P = Player(0)
	-- Written by the old -save in game (2026-12-08); the literal codes of tests/save_load_test.lua are valid only in 64-bit Lua.
	local LEGACY_OWNER = "Игрок"
	local LEGACY_ELF = "deZ8-gMGF-AK9j-wTGT-ULfn-jwWU-dF99-QSaf-9xHE-Lvya-cZvN-Zkbz-48z"

	local function newHero(code, level)
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		Professions.grantSkills(hero)
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		return hero
	end

	local function freshRoot(tag)
		SaveSlots.ROOT = AT_SaveRoot .. "\\" .. tag
		SaveSlots.reload(P)
		AT_Check(AT_WaitUntil(function() return SaveSlots.state(P) ~= "loading" end, 5, 0.05), tag .. ": slots never arrived")
		AT_Equal(SaveSlots.state(P), "ready", tag .. ": slot state")
	end

	local function writeSlot(n, payload)
		FileIO.write(SaveSlots.path(P, n), SlotFormat.fileStrings(payload, "autotest"))
	end

	local function chat(text)
		local since = #AT_Messages
		AT_Chat(P, text)
		return since
	end

	local function lastMessage()
		return AT_Messages[#AT_Messages] or ""
	end

	local function count(list)
		local n = 0
		for i = 1, SlotFormat.MAX_SLOTS do
			if list[i] then
				n = n + 1
			end
		end
		return n
	end

	AT_Test("slots_file_round_trip", function()
		local path = AT_SaveRoot .. "\\io\\round.txt"
		local payload = SlotFormat.encodePayload({name = "io", seq = 1, played = 5, code = string.rep("abcD-", 80)})
		AT_Check(payload ~= nil and #payload > 400, "long payload built")
		FileIO.write(path, SlotFormat.fileStrings(payload, "Restoria save 'io': Druid level 45"))
		AT_Equal(FileIO.read(path), payload, "payload through the file")
		AT_Equal(FileIO.read(AT_SaveRoot .. "\\io\\missing.txt"), nil, "missing file")
		local four = SlotFormat.encodePayload({name = "io4", seq = 1, played = 5, code = string.rep("abcD-", 110)})
		AT_Check(four ~= nil and #four > 3 * SlotFormat.CARRIER_CHUNK, "a payload that needs the fourth name carrier")
		FileIO.write(AT_SaveRoot .. "\\io\\four.txt", SlotFormat.fileStrings(four, "four carriers"))
		AT_Equal(FileIO.read(AT_SaveRoot .. "\\io\\four.txt"), four, "payload through Player(12) .. Player(15)")
		AT_Check(GetPlayerName(Player(SlotFormat.NAME_CARRIER + 3)) ~= FileIO.SENTINEL, "fourth name carrier restored")
		FileIO.write(path, SlotFormat.fileStrings("RSL1|name=io|seq=2|played=0|code=x", nil))
		AT_Equal(FileIO.read(path), payload, "a path read once keeps its first content for the game")
		AT_Equal(BlzGetAbilityTooltip(FourCC("Amls"), 0) ~= FileIO.SENTINEL, true, "carrier restored")
		AT_Check(GetPlayerName(Player(SlotFormat.NAME_CARRIER)) ~= FileIO.SENTINEL, "name carrier restored")
	end)

	-- The old file form: the payload in a Lua user-code block that sets the 'Amls' tooltip.
	local function legacyStrings(payload)
		local out = {'")\nendfunction\n//!beginusercode\nlocal p={} local i=function(s) p[#p+1]=s end--[['}
		for k = 1, #payload, 180 do
			out[#out + 1] = "]]i([[" .. payload:sub(k, k + 179) .. "]])--[["
		end
		out[#out + 1] = "]]BlzSetAbilityTooltip(1097690227,table.concat(p),0)\n//!endusercode\nfunction a takes nothing returns nothing\n//"
		return out
	end

	AT_Test("slots_legacy_file_reads", function()
		local hero = newHero("H00J", 31)
		local payload = SlotFormat.encodePayload({name = "old", seq = 2, played = 70, code = SaveLoad.codeFor(P)})
		RemoveUnit(hero)
		SaveSlots.ROOT = AT_SaveRoot .. "\\legacy"
		FileIO.write(SaveSlots.path(P, 2), legacyStrings(payload))
		writeSlot(3, SlotFormat.encodePayload({name = "new", seq = 3, played = 0, code = string.rep("abcD-", 80)}))
		freshRoot("legacy")
		local slots = SaveSlots.slots(P)
		AT_Equal(slots[2].raw, payload, "an old Lua-form file still reads")
		AT_Equal(slots[2].level, 31, "and decodes")
		AT_Equal(slots[3].name, "new", "a 400-char code in the JASS form next to it")
		AT_Check(GetPlayerName(Player(SlotFormat.NAME_CARRIER + 3)) ~= FileIO.SENTINEL, "last name carrier restored")
	end)

	local function brokenVariants(payload)
		local good = SlotFormat.fileStrings(payload, "probe")
		local function with(index, extra)
			local out = {}
			for i = 1, #good do
				out[#out + 1] = good[i]
				if i == index then
					out[#out + 1] = extra
				end
			end
			return out
		end
		local carrier, closing = good[1], good[2]
		return {
			{"garbage_line", with(1, '")\nthis is not jass\n//')},
			{"unclosed_quote", {carrier:gsub('"%)\n//$', ")\n//"), closing}},
			{"no_endfunction", {carrier, '")\nfunction a takes nothing returns nothing\n//'}},
			{"unknown_native", with(1, '")\ncall NoSuchNative(1)\n//')},
		}, good
	end

	local function readsOf(path, body)
		local read = FileIO.read
		local n = 0
		FileIO.read = function(p, ...)
			if p == path then
				n = n + 1
			end
			return read(p, ...)
		end
		local ok, err = pcall(body)
		FileIO.read = read
		if not ok then
			error(err, 0)
		end
		return n
	end

	AT_Test("slots_crash_guard", function()
		newHero("H00J", 20)
		local code = SaveLoad.codeFor(P)
		SaveSlots.ROOT = AT_SaveRoot .. "\\crash_a"
		for n = 1, 3 do
			writeSlot(n, SlotFormat.encodePayload({name = "g" .. n, seq = n, played = 0, code = code}))
		end
		local read, seen = FileIO.read, nil
		FileIO.read = function(path, ...)
			if path == SaveSlots.path(P, 2) then
				seen = read(SaveSlots.guardPath(P))
			end
			return read(path, ...)
		end
		local ok, err = pcall(freshRoot, "crash_a")
		FileIO.read = read
		AT_Check(ok, err)
		AT_Equal(seen, "2", "the guard file names slot 2 on disk before slot 2 is read")
		AT_Equal(count(SaveSlots.slots(P)), 3, "a clean boot loads every slot")

		SaveSlots.ROOT = AT_SaveRoot .. "\\crash_b"
		for n = 1, 3 do
			writeSlot(n, SlotFormat.encodePayload({name = "g" .. n, seq = n, played = 0, code = code}))
		end
		FileIO.write(SaveSlots.guardPath(P), SlotFormat.fileStrings("2", nil))
		AT_Equal(readsOf(SaveSlots.path(P, 2), function() freshRoot("crash_b") end), 0, "a slot that crashed the last start is not read")
		local slots = SaveSlots.slots(P)
		AT_Check(slots[2] and slots[2].damaged, "the skipped slot is damaged")
		AT_Equal(slots[1].name .. slots[3].name, "g1g3", "the other slots load")
		local since = chat("-saves")
		AT_Check(AT_MessagesSince(since, "#2 - damaged save") ~= nil, "-saves lists the skipped slot")
		chat("-delete #2")
		since = chat("-delete #2")
		AT_Check(AT_MessagesSince(since, "Deleted '#2'") ~= nil, "-delete #2 removes it")
		AT_Equal(SaveSlots.slots(P)[2], false, "slot 2 is free")
	end)

	-- Only with --only, alone: phase 1 crashes the game on purpose; the next run (phase 2) checks the guard skipped the slot.
	local guardProbe = AT_Only and AT_Only.slots_crash_guard_probe and AT_Test or function() end
	guardProbe("slots_crash_guard_probe", function()
		local root = "RestoriaORPG_autotest\\crashguard"
		local phase = FileIO.read(root .. "\\phase.txt")
		SaveSlots.ROOT = root
		if phase == nil then
			newHero("H00J", 20)
			local payload = SlotFormat.encodePayload({name = "ok", seq = 1, played = 0, code = SaveLoad.codeFor(P)})
			writeSlot(1, payload)
			FileIO.write(SaveSlots.path(P, 2), brokenVariants(payload)[1][2])
			FileIO.write(root .. "\\phase.txt", SlotFormat.fileStrings("phase2", nil))
			AT_Log("INFO PROBE crash_guard phase 1: boot read with a garbage slot 2, the game should crash")
			SaveSlots.reload(P)
			AT_WaitUntil(function() return SaveSlots.state(P) ~= "loading" end, 5, 0.05)
			AT_Log("FACT crash_guard_phase1 = no crash")
			AT_Check(false, "the garbage slot did not crash the game")
			return
		end
		AT_Log("INFO PROBE crash_guard phase 2")
		local reads = readsOf(SaveSlots.path(P, 2), function()
			SaveSlots.reload(P)
			AT_Check(AT_WaitUntil(function() return SaveSlots.state(P) ~= "loading" end, 5, 0.05), "slots never arrived")
		end)
		local slots = SaveSlots.slots(P)
		AT_Log("FACT crash_guard_after_crash = slot 2 " .. (reads == 0 and "skipped" or "read") .. ", "
			.. (slots[2] and slots[2].damaged and "damaged" or "not damaged"))
		AT_Equal(reads, 0, "slot 2 not read after the crash")
		AT_Check(slots[1] and slots[1].name == "ok", "slot 1 loads")
		AT_Check(slots[2] and slots[2].damaged, "slot 2 damaged")
		chat("-delete #2")
		chat("-delete #2")
		AT_Equal(SaveSlots.slots(P)[2], false, "slot 2 deleted")
	end)

	-- Only with --only, alone: a broken file may crash the game; the INFO line before each read names the culprit.
	local probeTest = AT_Only and AT_Only.slots_broken_file_probe and AT_Test or function() end
	probeTest("slots_broken_file_probe", function()
		newHero("H00J", 20)
		local payload = SlotFormat.encodePayload({name = "ok", seq = 1, played = 0, code = SaveLoad.codeFor(P)})
		local variants, good = brokenVariants(payload)
		AT_Check(#payload <= SlotFormat.CARRIER_CHUNK, "one carrier line")
		AT_Check(good[2]:find("endfunction", 1, true) ~= nil, "second string closes PreloadFiles")
		local crashes = {garbage_line = true, no_endfunction = true, unknown_native = true}
		for _, v in ipairs(variants) do
			if crashes[v[1]] then
				AT_Log("FACT broken_file_" .. v[1] .. " = crashes the game inside Preloader (2026-12-10)")
			else
				local path = AT_SaveRoot .. "\\probe\\" .. v[1] .. ".txt"
				FileIO.write(path, v[2])
				AT_Log("INFO PROBE reading " .. v[1])
				local ok, got = pcall(FileIO.read, path)
				if not ok then
					FileIO.restore()
				end
				local outcome = not ok and ("raised: " .. tostring(got)) or got == nil and "missing" or got == payload and "payload intact"
					or ("text of " .. #got .. " chars (payload " .. #payload .. "), ends " .. got:sub(-24))
				AT_Log("FACT broken_file_" .. v[1] .. " = " .. outcome)
				AT_Check(GetPlayerName(Player(SlotFormat.NAME_CARRIER)) ~= FileIO.SENTINEL, v[1] .. ": name carrier restored")
			end
		end
	end)

	AT_Test("slots_boot_sync", function()
		local hero = newHero("H00J", 20)
		local warlock = SaveLoad.codeFor(P)
		SetHeroLevel(hero, 25, false)
		local later = SaveLoad.codeFor(P)
		SaveSlots.ROOT = AT_SaveRoot .. "\\boot"
		writeSlot(1, SlotFormat.encodePayload({name = "wl", seq = 3, played = 45000, code = warlock}))
		writeSlot(2, SlotFormat.encodePayload({name = "stolen", seq = 9, played = 0, code = SaveCodec.encode({2, 1, 5, 0, 0, 0}, "Thief")}))
		writeSlot(4, SlotFormat.encodePayload({name = "wl25", seq = 5, played = 60, code = later}))
		freshRoot("boot")
		local slots = SaveSlots.slots(P)
		AT_Equal(count(slots), 3, "three slots")
		AT_Equal(SaveSlots.label(slots[1]), "wl - Warlock 20 (12 h 30 min)", "label from the decoded code")
		AT_Equal(SaveSlots.label(slots[4]), "wl25 - Warlock 25 (1 min)", "second label")
		AT_Check(slots[2].damaged, "another player's code is damaged")
		local since = chat("-saves")
		AT_Check(AT_MessagesSince(since, "stolen - damaged save") ~= nil, "-saves lists the damaged slot")
		AT_Check(AT_MessagesSince(since, "wl25 - Warlock 25, 1 min") ~= nil, "-saves line")
		AT_Equal(SaveSlots.menu(P), nil, "no menu opens by itself")
		chat("-load")
		local menu = SaveSlots.menu(P)
		AT_Check(menu ~= nil, "-load opened the menu")
		AT_Equal(#menu.buttons, 2, "two loadable slots")
		AT_Equal(menu.slotOf[1], "wl25", "newest first")
		AT_Equal(SaveSlots.click(P, menu.cancel), nil, "Cancel")
		AT_Equal(udg_HeroPlayer[1], hero, "Cancel keeps the hero")
		chat("-load")
		menu = SaveSlots.menu(P)
		AT_Equal(SaveSlots.click(P, menu.buttons[2]), 1, "clicked wl")
		AT_Wait(0.3)
		AT_Check(udg_HeroPlayer[1] ~= hero, "the menu loaded a hero")
		AT_Equal(GetHeroLevel(udg_HeroPlayer[1]), 20, "slot wl level")
		AT_Equal(SaveSlots.bound(P), 1, "bound to wl")
		SetUnitInvulnerable(udg_HeroPlayer[1], true)
	end)

	AT_Test("slots_start_hint", function()
		newHero("H00J", 12)
		SaveSlots.ROOT = AT_SaveRoot .. "\\hint"
		writeSlot(3, SlotFormat.encodePayload({name = "go", seq = 1, played = 0, code = SaveLoad.codeFor(P)}))
		writeSlot(5, SlotFormat.encodePayload({name = "stolen", seq = 2, played = 0, code = SaveCodec.encode({2, 1, 5, 0, 0, 0}, "Thief")}))
		local keep = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = nil
		local since = #AT_Messages
		local ok, err = pcall(freshRoot, "hint")
		udg_HeroPlayer[1] = keep
		AT_Check(ok, err)
		AT_Equal(SaveSlots.menu(P), nil, "no menu at start")
		AT_Check(AT_MessagesSince(since, "You have 1 saved hero: type -load") ~= nil, "one hint line, damaged slot not counted")
		chat("-load")
		local menu = SaveSlots.menu(P)
		AT_Check(menu ~= nil, "-load opens the menu")
		AT_Equal(#menu.buttons, 1, "one slot button")
		AT_Equal(SaveSlots.click(P, menu.cancel), nil, "Cancel")
	end)

	-- Only with --only: the shown menu pauses the game until a capture watcher presses C (the Cancel hotkey).
	local captureTest = AT_Only and AT_Only.slots_menu_screenshot and AT_Test or function() end
	captureTest("slots_menu_screenshot", function()
		SaveSlots.ROOT = AT_SaveRoot .. "\\menu"
		local rows = {{"H00D", 87, "soul_warden1", 362000}, {"H00J", 45, "warlock", 7300}, {"H001", 12, "main", 900}}
		for i, row in ipairs(rows) do
			local hero = newHero(row[1], row[2])
			writeSlot(i, SlotFormat.encodePayload({name = row[3], seq = i, played = row[4], code = SaveLoad.codeFor(P)}))
			RemoveUnit(hero)
		end
		newHero("H001", 1)
		freshRoot("menu")
		local add = DialogAddButton
		DialogAddButton = function(d, text, key)
			return add(d, text, text == "Cancel" and 67 or key)
		end
		local ok, err = pcall(chat, "-load")
		DialogAddButton = add
		local menu = SaveSlots.menu(P)
		local buttons = menu and #menu.buttons
		if menu then
			AT_Log("INFO SCREENSHOT save_menu_load")
		end
		local closed = AT_WaitUntil(function() return SaveSlots.menu(P) == nil end, 30, 0.1)
		if not closed then
			SaveSlots.click(P, nil)
		end
		AT_Check(ok, err)
		AT_Equal(buttons, 3, "three slot buttons")
		AT_Check(closed, "Cancel closed the menu")
	end)

	AT_Test("slots_save_named_then_load", function()
		freshRoot("named")
		local hero = newHero("H00J", 20)
		local it = CreateItem(FourCC("I00H"), GetUnitX(hero), GetUnitY(hero))
		Items.bind(it, P)
		UnitAddItem(hero, it)
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, 555)
		chat("-save T1")
		AT_Equal(lastMessage(), "|cffffcc00Saved as 't1'.|r Load it with -load t1", "saved")
		local slots = SaveSlots.slots(P)
		AT_Equal(slots[1].name, "t1", "slot 1")
		AT_Equal(FileIO.read(SaveSlots.path(P, 1)), slots[1].raw, "file content matches the table")
		AT_Equal(SaveCodec.decode(slots[1].code, GetPlayerName(P))[3], 20, "code holds level 20")
		SetHeroLevel(hero, 30, false)
		RemoveItem(it)
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, 0)
		local since = chat("-load t1")
		AT_Wait(0.3)
		AT_Equal(AT_MessagesSince(since, "Load failed"), nil, "load failed")
		local loaded = udg_HeroPlayer[1]
		SetUnitInvulnerable(loaded, true)
		AT_Check(loaded ~= hero, "new hero")
		AT_Equal(GetHeroLevel(loaded), 20, "level back")
		AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD), 555, "gold back")
		local items = 0
		EnumItemsInRect(gg_rct_LoadingAreaRed, nil, function()
			if GetItemTypeId(GetEnumItem()) == FourCC("I00H") and Items.ownerOf(GetEnumItem()) == P then
				items = items + 1
			end
		end)
		AT_Equal(items, 1, "item back")
		AT_Equal(SaveSlots.bound(P), 1, "bound to t1")
		since = chat("-load nope")
		AT_Equal(lastMessage(), "No save called 'nope'. Your saves: t1.", "unknown name")
	end)

	AT_Test("slots_default_name_guard", function()
		freshRoot("guard")
		newHero("H00J", 20)
		chat("-save")
		AT_Equal(lastMessage(), "|cffffcc00Saved as 'warlock'.|r Load it with -load warlock", "class name by default")
		chat("-save")
		AT_Equal(lastMessage(), "|cffffcc00Saved over 'warlock'.|r", "bound slot")
		local code = AT_LastSaveCode
		chat("-load " .. code)
		AT_Wait(0.3)
		SetUnitInvulnerable(udg_HeroPlayer[1], true)
		AT_Equal(SaveSlots.bound(P), nil, "a code load binds nothing")
		AT_LastSaveCode = nil
		chat("-save")
		AT_Check(AT_LastSaveCode ~= nil, "the code is still printed")
		AT_Equal(lastMessage(), "|cffff4040Slot 'warlock' holds another hero:|r -save warlock to overwrite it or -save <new name>.", "guard")
		AT_Equal(count(SaveSlots.slots(P)), 1, "nothing written")
		chat("-save bad-name")
		AT_Equal(lastMessage(), "|cffff4040Save names use letters a-z, digits and _ (up to 12).|r", "name rule")
	end)

	AT_Test("slots_full", function()
		freshRoot("full")
		newHero("H00J", 20)
		for i = 1, SlotFormat.MAX_SLOTS do
			chat("-save s" .. i)
		end
		AT_Equal(count(SaveSlots.slots(P)), SlotFormat.MAX_SLOTS, "ten slots")
		chat("-save s11")
		AT_Equal(lastMessage(), "|cffff4040All 10 slots are used:|r -delete <name> or save over one.", "full")
		chat("-save s4")
		AT_Equal(lastMessage(), "|cffffcc00Saved over 's4'.|r", "save over one still works")
	end)

	AT_Test("slots_delete_and_backup", function()
		freshRoot("delete")
		local hero = newHero("H00J", 20)
		chat("-save d1")
		local first = SaveSlots.slots(P)[1].raw
		SetHeroLevel(hero, 22, false)
		chat("-save d1")
		AT_Equal(lastMessage(), "|cffffcc00Saved over 'd1'.|r", "overwrite")
		AT_Equal(FileIO.read(SaveSlots.backupPath(P, 1)), first, "backup holds the overwritten payload")
		chat("-delete d1")
		AT_Equal(lastMessage(), "Type -delete d1 again within 15 s to delete Warlock 22.", "asks first")
		AT_Check(SaveSlots.slots(P)[1], "not deleted yet")
		chat("-delete d1")
		AT_Equal(lastMessage(), "|cffffcc00Deleted 'd1'.|r", "deleted")
		AT_Equal(SaveSlots.slots(P)[1], false, "slot empty")
		AT_Equal(SaveSlots.bound(P), nil, "unbound")
		chat("-load d1")
		AT_Equal(lastMessage(), "No save called 'd1'. You have no saves yet: -save <name>.", "gone")
	end)

	AT_Test("slots_old_codes_load", function()
		newHero("H001", 1)
		local name = GetPlayerName(P)
		SetPlayerName(P, LEGACY_OWNER)
		local ok, err = pcall(function()
			local since = chat("-load " .. LEGACY_ELF)
			AT_Wait(0.3)
			AT_Equal(AT_MessagesSince(since, "Load failed"), nil, "legacy code loads")
			AT_Equal(GetUnitTypeId(udg_HeroPlayer[1]), FourCC("H002"), "Elf")
			AT_Equal(GetHeroLevel(udg_HeroPlayer[1]), 50, "level 50")
			AT_Equal(SaveSlots.bound(P), nil, "a code load binds no slot")
			SetUnitInvulnerable(udg_HeroPlayer[1], true)
		end)
		SetPlayerName(P, name)
		AT_Check(ok, err)
	end)

	-- Valid JASS with an edited payload; syntactically broken files are read only by slots_broken_file_probe.
	AT_Test("slots_damaged_file_and_delete_by_number", function()
		newHero("H00J", 20)
		SaveSlots.ROOT = AT_SaveRoot .. "\\broken"
		writeSlot(1, SlotFormat.encodePayload({name = "ok", seq = 1, played = 0, code = SaveLoad.codeFor(P)}))
		FileIO.write(SaveSlots.path(P, 3), SlotFormat.fileStrings("hand edited text", nil))
		freshRoot("broken")
		local slots = SaveSlots.slots(P)
		AT_Equal(slots[1].name, "ok", "the good slot")
		AT_Check(slots[3].damaged and slots[3].raw == "x", "foreign characters: damaged")
		AT_Check(BlzGetAbilityTooltip(FourCC("Amls"), 0) ~= FileIO.SENTINEL, "carrier restored")
		local since = chat("-saves")
		AT_Check(AT_MessagesSince(since, "#3 - damaged save") ~= nil, "-saves lists #3")
		chat("-delete #3")
		AT_Equal(lastMessage(), "Type -delete #3 again within 15 s to delete a damaged save.", "asks first")
		chat("-delete #3")
		AT_Equal(lastMessage(), "|cffffcc00Deleted '#3'.|r", "deleted by number")
		AT_Equal(slots[3], false, "slot 3 free")
		AT_Log("INFO DISKCHECK " .. SaveSlots.backupPath(P, 3) .. "|raw=hand edited text")
		chat("-load")
		AT_Check(SaveSlots.menu(P) ~= nil, "menu open")
		chat("-delete ok")
		chat("-delete ok")
		AT_Equal(SaveSlots.menu(P), nil, "a delete closes the menu")
		AT_Equal(slots[1], false, "ok deleted")
	end)

	AT_Test("slots_autosave_data", function()
		AT_Equal(AT_AutosaveDefault, true, "autosave is on in the map (the harness turns it off for other tests)")
		AT_Equal(SaveSlots.AUTOSAVE_PERIOD, 600.0, "autosave every 10 min")
		AT_Equal(SlotFormat.AUTOSAVE_NAME, "autosave", "slot name")
		AT_Equal(SaveSlots.AUTOSAVE_BINDS, true, "the autosave binds items like -save")
	end)

	AT_Test("slots_autosave", function()
		local hero = newHero("H00J", 18)
		SaveSlots.ROOT = AT_SaveRoot .. "\\auto"
		local seeded = SlotFormat.encodePayload({name = "autosave", seq = 0, played = 120, code = SaveLoad.codeFor(P)})
		FileIO.write(SaveSlots.path(P), SlotFormat.fileStrings(seeded, "autotest"))
		SetHeroLevel(hero, 20, false)
		freshRoot("auto")
		AT_Equal(SaveSlots.autosaved(P).level, 18, "the autosave file arrives with the slot table")
		chat("-save keep")
		local keep = SaveSlots.slots(P)[1].raw
		SaveSlots.AUTOSAVE = true
		local ok, err = pcall(function()
			SaveSlots.AUTOSAVE_PERIOD = 2.0
			SaveSlots.startAutosaveTimer()
			AT_Check(AT_WaitUntil(function() return SaveSlots.autosaved(P).level == 20 end, 5, 0.1), "the timer autosaved")
			SaveSlots.AUTOSAVE_PERIOD = 600.0
			SaveSlots.startAutosaveTimer()
			AT_Equal(lastMessage(), "Autosaved. Items you carry are now bound to you. -autosave off stops it.", "the first autosave says it binds")
			AT_Equal(SaveSlots.slots(P)[1].raw, keep, "the manual slot untouched")
			AT_Equal(FileIO.read(SaveSlots.backupPath(P)), seeded, "the game's first autosave backed up the one read at start")
			SetHeroLevel(hero, 21, false)
			AT_Check(AT_WaitUntil(function() return SaveSlots.autosaved(P).level == 21 end, 3, 0.1), "level-up autosaved")
			AT_Equal(lastMessage(), "|cff999999Autosaved.|r", "later autosaves: one short line")
			chat("-load keep")
			AT_Wait(SaveSlots.AUTOSAVE_LEVEL_DELAY + 0.5)
			SetUnitInvulnerable(udg_HeroPlayer[1], true)
			AT_Equal(GetHeroLevel(udg_HeroPlayer[1]), 20, "keep loaded")
			AT_Equal(SaveSlots.autosaved(P).level, 21, "the levels a load sets do not autosave")
			local since = chat("-saves")
			AT_Check(AT_MessagesSince(since, "autosave - Warlock 21") ~= nil and AT_MessagesSince(since, "(automatic)") ~= nil, "-saves marks the autosave")
			chat("-save autosave")
			AT_Equal(lastMessage(), "|cffff4040'autosave' is the automatic save:|r -save <another name>.", "-save autosave refused")
			chat("-load")
			local menu = SaveSlots.menu(P)
			AT_Equal(#menu.buttons, 2, "keep and the autosave")
			AT_Equal(menu.slotOf[2], "@auto", "the autosave last")
			AT_Equal(SaveSlots.click(P, menu.buttons[2]), "@auto", "clicked the autosave")
			AT_Wait(0.3)
			SetUnitInvulnerable(udg_HeroPlayer[1], true)
			AT_Equal(GetHeroLevel(udg_HeroPlayer[1]), 21, "the autosave loaded")
			AT_Equal(SaveSlots.bound(P), nil, "not bound to the autosave")
			chat("-save")
			AT_Equal(lastMessage(), "|cffffcc00Saved as 'warlock'.|r Load it with -load warlock", "-save as for a new hero")
			local autoCode = SaveSlots.autosaved(P).code
			chat("-delete autosave")
			chat("-delete autosave")
			AT_Equal(lastMessage(), "|cffffcc00Deleted 'autosave'.|r", "deleted")
			AT_Log("INFO DISKCHECK " .. SaveSlots.backupPath(P) .. "|manual=" .. autoCode)
			AT_Equal(SaveSlots.autosaved(P), false, "gone")
			chat("-load autosave")
			AT_Equal(lastMessage(), "No autosave yet: it is written every 10 min and on level-up.", "nothing to load")

			local owner = udg_HeroPlayer[1]
			local loose = CreateItem(FourCC("I00H"), GetUnitX(owner), GetUnitY(owner))
			UnitAddItem(owner, loose)
			AT_Check(UnitHasItem(owner, loose) and Items.ownerOf(loose) == nil, "an unbound drop in the hero's slots")
			local kept = CreateItem(FourCC("I017"), GetUnitX(owner), GetUnitY(owner))
			Items.bind(kept, P)
			UnitAddItem(owner, kept)
			AT_Check(UnitHasItem(owner, kept), "a bound item in the hero's slots")
			local pet = udg_Pet[1]
			AT_Check(pet ~= nil and UnitAlive(pet), "a pet with bags")
			local function petGets(code, charges)
				local it = CreateItem(FourCC(code), GetUnitX(pet), GetUnitY(pet))
				SetItemCharges(it, charges)
				Items.bind(it, P)
				UnitAddItem(pet, it)
				AT_Check(UnitHasItem(pet, it), "the pet took " .. code)
			end
			s__Bag_setCurrentBag(pet, 0)
			petGets("I018", 4)
			AT_Check(s__Bag_setCurrentBag(pet, 1), "bag 1 opened")
			petGets("I03I", 9)
			AT_Check(SaveSlots.autosave(P), "autosaved")
			AT_Equal(s__Bag_getCurrentBag(pet), 1, "the autosave leaves bag 1 open")
			AT_Equal(Items.ownerOf(loose), P, "the autosave binds the drop like -save")
			local data = SaveLoad.inspect(SaveSlots.autosaved(P).code, GetPlayerName(P))
			local function has(list, code)
				for i = 1, #list do
					if list[i] and list[i].id == FourCC(code) then
						return true
					end
				end
				return false
			end
			AT_Check(has(data.heroItems, "I00H") and has(data.heroItems, "I017"), "both hero items are in the code")
			AT_Check(has(data.bagItems, "I018") and has(data.bagItems, "I03I"), "the closed bag 0 and the open bag 1 are both in the code")
			UnitRemoveItem(owner, loose)
			local other = CreateUnit(Player(1), FourCC("H00J"), GetUnitX(owner) + 150, GetUnitY(owner), 0)
			SetHeroLevel(other, GetHeroLevel(owner), false)
			UnitAddItem(other, loose)
			local given = UnitHasItem(other, loose)
			RemoveUnit(other)
			AT_Check(not given, "another player's hero cannot take the bound drop")
			chat("-load autosave")
			AT_Wait(0.3)
			SetUnitInvulnerable(udg_HeroPlayer[1], true)
			local function boundCount(code)
				local n = 0
				for _, it in ipairs(Items.boundTo(P)) do
					if GetItemTypeId(it) == FourCC(code) then
						n = n + 1
					end
				end
				return n
			end
			AT_Equal(boundCount("I00H"), 1, "the drop comes back once")
			AT_Equal(boundCount("I017"), 1, "the bound item comes back once")
			AT_Equal(boundCount("I018") .. boundCount("I03I"), "11", "both bags' items come back once")
		end)
		SaveSlots.AUTOSAVE = false
		SaveSlots.AUTOSAVE_PERIOD = 600.0
		SaveSlots.startAutosaveTimer()
		AT_Check(ok, err)
	end)

	AT_Test("slots_autosave_toggle", function()
		local hero = newHero("H00J", 10)
		freshRoot("autotoggle")
		local autoPath = SaveSlots.path(P)
		local written = 0
		local write = FileIO.write
		FileIO.write = function(path, strings)
			if path == autoPath then
				written = written + 1
			end
			return write(path, strings)
		end
		SaveSlots.AUTOSAVE = true
		local ok, err = pcall(function()
			AT_Check(SaveSlots.autosaveOn(P), "on at game start")
			chat("-autosave")
			AT_Equal(lastMessage(), "Autosave is on: every 10 min and after a level-up. Saved items become bound to you.", "state line")
			chat("-autosave off")
			AT_Equal(lastMessage(), "Autosave is off. Only -save writes your hero.", "switched off")
			local since = #AT_Messages
			SaveSlots.AUTOSAVE_PERIOD = 1.0
			SaveSlots.startAutosaveTimer()
			AT_Wait(2.5)
			SetHeroLevel(hero, 11, false)
			AT_Wait(SaveSlots.AUTOSAVE_LEVEL_DELAY + 0.5)
			AT_Equal(written, 0, "off: no autosave file written by the timer or the level-up")
			AT_Equal(AT_MessagesSince(since, "Autosaved"), nil, "off: no Autosaved line")
			AT_Check(not SaveSlots.autosaved(P), "off: nothing autosaved")
			chat("-autosave")
			AT_Equal(lastMessage(), "Autosave is off. Only -save writes your hero.", "state line when off")
			SaveSlots.AUTOSAVE_PERIOD = 600.0
			SaveSlots.startAutosaveTimer()
			chat("-autosave on")
			AT_Equal(lastMessage(), "Autosave is on: every 10 min and after a level-up. Saved items become bound to you.", "switched on")
			SaveSlots.AUTOSAVE_PERIOD = 1.0
			SaveSlots.startAutosaveTimer()
			AT_Check(AT_WaitUntil(function() return written >= 1 end, 4, 0.1), "on: the timer writes again")
			SaveSlots.AUTOSAVE_PERIOD = 600.0
			SaveSlots.startAutosaveTimer()
			AT_Equal(lastMessage(), "Autosaved. Items you carry are now bound to you. -autosave off stops it.", "the first autosave says it binds")
			AT_Equal(SaveSlots.autosaved(P).level, 11, "autosaved at the current level")
			local before = written
			SetHeroLevel(hero, 12, false)
			AT_Check(AT_WaitUntil(function() return written > before end, 3, 0.1), "on: level-up autosaves again")
			AT_Equal(SaveSlots.autosaved(P).level, 12, "autosave at the new level")
			AT_Equal(lastMessage(), "|cff999999Autosaved.|r", "later autosaves: one short line")
		end)
		FileIO.write = write
		AT_Chat(P, "-autosave on")
		SaveSlots.AUTOSAVE = false
		SaveSlots.AUTOSAVE_PERIOD = 600.0
		SaveSlots.startAutosaveTimer()
		AT_Check(ok, err)
	end)

	AT_Test("slots_long_code_file", function()
		SaveSlots.ROOT = AT_SaveRoot .. "\\long"
		local code = string.rep("abcD-", 80)
		local payload = SlotFormat.encodePayload({name = "long", seq = 1, played = 0, code = code})
		writeSlot(1, payload)
		AT_Equal(FileIO.read(SaveSlots.path(P, 1)), payload, "400-char code through the file")
		AT_Log("INFO DISKCHECK " .. SaveSlots.path(P, 1) .. "|manual=" .. code)
	end)

	AT_Test("slots_codec_negative_hash_fact", function()
		local values = {1, 7, 17, 1777, 4321, 14, 0, 0, 84, 3, 0, 0, 0, 8}
		for _ = 1, 20 do
			values[#values + 1] = 0
		end
		values[#values + 1] = 93
		values[#values + 1] = 0
		local GAME = "hwsa-aspg-i2xr-Vipf-EA6u-ZVHF-gMpx-n8AH-AJWG-dUyo-xTgK-ZUbw"
		local PLAIN = "hwsa-aspg-i2xr-Vipf-EA6u-ZVHF-gMpx-n8AH-AJWG-dUyo-xTpD-ZUbw"
		local code = SaveCodec.encode(values, "Tester")
		AT_Log("FACT codec_negative_hash Tester = " .. code .. " (64-bit plain Lua: " .. PLAIN .. ")")
		AT_Equal(code, GAME, "this Mac's game code")
		AT_Equal(table.concat(SaveCodec.decode(GAME, "Tester"), ","), table.concat(values, ","), "game code decodes")
		AT_Equal(SaveCodec.decode(PLAIN, "Tester"), nil, "the plain-Lua code does not load in game")
		AT_Equal(SaveCodec.encode({1, 2, 3}, "Tester"), "hrd7-Pf2D-j", "a positive hash: same code in both")
	end)

	AT_Test("slots_engine_facts", function()
		local got = {}
		local t = CreateTrigger()
		BlzTriggerRegisterPlayerSyncEvent(t, P, "RSLF", false)
		TriggerAddAction(t, function()
			got[#got + 1] = BlzGetTriggerSyncData()
		end)
		BlzSendSyncData("RSLF", "a\nb|c=d")
		BlzSendSyncData("RSLF", string.rep("x", 300))
		AT_Check(AT_WaitUntil(function() return #got >= 2 end, 3, 0.05), "sync events fired")
		DestroyTrigger(t)
		AT_Equal(got[1], "a\nb|c=d", "newline and separators survive the sync")
		AT_Log("FACT sync_data_over_255 = " .. #got[2] .. " bytes arrive")
		AT_Check(#got[2] <= 255, "data over 255 bytes is cut")
	end)
end

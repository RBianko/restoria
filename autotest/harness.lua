-- Autotest runner, appended only to autotest builds (tools/autotest.py). Results go to CustomMapData via Preload.
AT_Only = AT_Only or nil
AT_SkipSlow = AT_SkipSlow or false
AT_SaveRoot = AT_SaveRoot or "RestoriaORPG_autotest\\manual"
SaveSlots.ROOT = AT_SaveRoot
AT_AutosaveDefault = SaveSlots.AUTOSAVE
SaveSlots.AUTOSAVE = false

do
	local RESULT_FILE = "restoria_autotest.txt"
	local lines = {}
	local tests = {}
	local luaErrors = {}
	local currentTest = nil

	local function flush()
		PreloadGenClear()
		PreloadGenStart()
		for _, line in ipairs(lines) do
			Preload(line)
		end
		PreloadGenEnd(RESULT_FILE)
	end

	-- deferred = true skips the file rewrite; the next AT_Flush or plain AT_Log writes it.
	function AT_Log(text, deferred)
		text = tostring(text):gsub('"', "'"):gsub("[\r\n]", " | ")
		while #text > 200 do
			lines[#lines + 1] = text:sub(1, 200)
			text = "  " .. text:sub(201)
		end
		lines[#lines + 1] = text
		if not deferred then
			flush()
		end
	end

	function AT_Flush()
		flush()
	end

	LuaErrorHook = function(message)
		luaErrors[#luaErrors + 1] = message
		AT_Log("LUAERROR [" .. tostring(currentTest) .. "] " .. message)
	end

	AT_Messages = {}
	local function captureText(name, textIndex)
		local native = _G[name]
		_G[name] = function(...)
			local text = select(textIndex, ...)
			AT_Messages[#AT_Messages + 1] = tostring(text)
			return native(...)
		end
	end
	captureText("DisplayTextToPlayer", 4)
	captureText("DisplayTimedTextToPlayer", 5)
	captureText("DisplayTextToForce", 2)
	captureText("DisplayTimedTextToForce", 3)

	function AT_MessagesSince(index, pattern)
		for i = index + 1, #AT_Messages do
			if AT_Messages[i]:find(pattern, 1, true) then
				return AT_Messages[i]
			end
		end
		return nil
	end

	AT_Damage = {}
	local originalDeal = Damage.deal
	Damage.deal = function(source, target, amount, kind, opts)
		AT_Damage[#AT_Damage + 1] = {source = source, target = target, amount = amount, kind = kind, noCrit = opts ~= nil and opts.noCrit}
		return originalDeal(source, target, amount, kind, opts)
	end

	AT_LastSaveCode = nil
	local originalEncode = SaveCodec.encode
	SaveCodec.encode = function(values, owner)
		local code = originalEncode(values, owner)
		AT_LastSaveCode = code
		return code
	end

	-- Tests that swap a hero into tier 2 skip its personal transition quest; call it before walking to the mentor.
	function AT_Tier2QuestDone(hero, profession)
		if profession.tier >= 2 then
			Tier2Quests.complete(GetOwningPlayer(hero), profession.id)
		end
	end

	local clock = nil
	function AT_Now()
		return clock and TimerGetElapsed(clock) or 0
	end

	-- AT_Only / AT_SkipSlow are prepended by `tools/autotest.py prepare --only/--fast`.
	function AT_Test(name, fn, options)
		options = options or {}
		local selected = AT_Only == nil or options.always or AT_Only[name]
		if AT_SkipSlow and options.slow then
			selected = false
		end
		if selected then
			tests[#tests + 1] = {name = name, fn = fn}
		end
	end

	function AT_Check(condition, message)
		if not condition then
			error("check failed: " .. tostring(message), 2)
		end
	end

	function AT_Equal(actual, expected, message)
		if actual ~= expected then
			error("check failed: " .. tostring(message) .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
		end
	end

	local function resume(co)
		local ok, err = coroutine.resume(co)
		if not ok then
			AT_Log("HARNESS ERROR " .. tostring(err))
		end
	end

	function AT_Wait(seconds)
		local co = coroutine.running()
		local t = CreateTimer()
		TimerStart(t, seconds, false, function()
			DestroyTimer(t)
			resume(co)
		end)
		coroutine.yield()
	end

	function AT_WaitUntil(predicate, timeout, step)
		step = step or 0.25
		local waited = 0
		while not predicate() do
			if waited >= timeout then
				return false
			end
			AT_Wait(step)
			waited = waited + step
		end
		return true
	end

	-- Chat events cannot be faked by natives, so record chat registrations and run matching triggers with patched event getters.
	local chatRegistrations = {}
	local fakeChat = nil

	local nativeRegisterChat = TriggerRegisterPlayerChatEvent
	function TriggerRegisterPlayerChatEvent(whichTrigger, whichPlayer, chatMessageToDetect, exactMatchOnly)
		chatRegistrations[#chatRegistrations + 1] = {trig = whichTrigger, player = whichPlayer, text = chatMessageToDetect, exact = exactMatchOnly}
		return nativeRegisterChat(whichTrigger, whichPlayer, chatMessageToDetect, exactMatchOnly)
	end

	local nativeGetTriggerPlayer = GetTriggerPlayer
	function GetTriggerPlayer()
		if fakeChat then
			return fakeChat.player
		end
		return nativeGetTriggerPlayer()
	end

	local nativeGetChatString = GetEventPlayerChatString
	function GetEventPlayerChatString()
		if fakeChat then
			return fakeChat.text
		end
		return nativeGetChatString()
	end

	local nativeGetChatMatched = GetEventPlayerChatStringMatched
	function GetEventPlayerChatStringMatched()
		if fakeChat then
			return fakeChat.matched
		end
		return nativeGetChatMatched()
	end

	function AT_Chat(player, text)
		local fired = 0
		for _, reg in ipairs(chatRegistrations) do
			local matches
			if reg.exact then
				matches = text == reg.text
			else
				matches = reg.text == "" or text:find(reg.text, 1, true) ~= nil
			end
			if matches and reg.player == player and IsTriggerEnabled(reg.trig) then
				fakeChat = {player = player, text = text, matched = reg.text}
				if TriggerEvaluate(reg.trig) then
					TriggerExecute(reg.trig)
					fired = fired + 1
				end
				fakeChat = nil
			end
		end
		return fired
	end

	local function run()
		AT_Log("BEGIN tests=" .. #tests)
		local passed, failed = 0, 0
		for _, test in ipairs(tests) do
			currentTest = test.name
			local errorsBefore = #luaErrors
			local started = AT_Now()
			local ok, err = pcall(test.fn)
			if ok and #luaErrors > errorsBefore then
				ok, err = false, (#luaErrors - errorsBefore) .. " Lua error(s) during test"
			end
			if SaveSlots.menu(Player(0)) ~= nil then
				SaveSlots.click(Player(0), nil)
				ok, err = false, (ok and "" or tostring(err) .. "; ") .. "the saves menu was left open (a shown dialog pauses the game)"
			end
			local took = string.format(" (%.1f s)", AT_Now() - started)
			if ok then
				passed = passed + 1
				AT_Log("PASS " .. test.name .. took)
			else
				failed = failed + 1
				AT_Log("FAIL " .. test.name .. took .. ": " .. tostring(err))
			end
		end
		currentTest = "after tests"
		AT_Log("DONE passed=" .. passed .. " failed=" .. failed .. " luaerrors=" .. #luaErrors)
	end

	local originalMain = main
	function main()
		originalMain()
		clock = CreateTimer()
		TimerStart(clock, 100000.0, false, nil)
		local t = CreateTimer()
		TimerStart(t, 2.0, false, function()
			DestroyTimer(t)
			resume(coroutine.create(run))
		end)
	end
end

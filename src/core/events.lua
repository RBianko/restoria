Events = {}

do
	local unitHandlers = {}
	local unitEvents = {}
	local chatHandlers = {}
	local chatTrigger = nil
	local started = false

	local function runAll(handlers, ...)
		for i = 1, #handlers do
			SafeCall(handlers[i], ...)
		end
	end

	local function createUnitTrigger(event, handlers)
		local t = CreateTrigger()
		for i = 0, bj_MAX_PLAYER_SLOTS - 1 do
			TriggerRegisterPlayerUnitEvent(t, Player(i), event, nil)
		end
		TriggerAddAction(t, function()
			runAll(handlers, GetTriggerUnit())
		end)
	end

	local function chatMatches(entry, message)
		if entry.exact then
			return message == entry.text
		end
		return message:sub(1, #entry.text) == entry.text
	end

	local function dispatchChat()
		local player, message = GetTriggerPlayer(), GetEventPlayerChatString()
		for i = 1, #chatHandlers do
			local entry = chatHandlers[i]
			if chatMatches(entry, message) then
				SafeCall(entry.handler, player, message)
			end
		end
	end

	local function createChatTrigger()
		chatTrigger = CreateTrigger()
		for i = 0, bj_MAX_PLAYERS - 1 do
			TriggerRegisterPlayerChatEvent(chatTrigger, Player(i), "", false)
		end
		TriggerAddAction(chatTrigger, dispatchChat)
	end

	function Events.onUnit(event, handler)
		assert(event ~= nil, "Events.onUnit: nil event")
		assert(type(handler) == "function", "Events.onUnit: handler must be a function")
		local handlers = unitHandlers[event]
		if handlers == nil then
			handlers = {}
			unitHandlers[event] = handlers
			unitEvents[#unitEvents + 1] = event
			if started then
				createUnitTrigger(event, handlers)
			end
		end
		handlers[#handlers + 1] = handler
	end

	-- exactMatch false matches messages that start with text (the engine would match any substring).
	function Events.onPlayerChat(text, exactMatch, handler)
		assert(type(text) == "string", "Events.onPlayerChat: text must be a string")
		assert(type(handler) == "function", "Events.onPlayerChat: handler must be a function")
		chatHandlers[#chatHandlers + 1] = {text = text, exact = exactMatch == true, handler = handler}
		if started and chatTrigger == nil then
			createChatTrigger()
		end
	end

	function Events.init()
		started = true
		for i = 1, #unitEvents do
			createUnitTrigger(unitEvents[i], unitHandlers[unitEvents[i]])
		end
		if #chatHandlers > 0 then
			createChatTrigger()
		end
	end
end

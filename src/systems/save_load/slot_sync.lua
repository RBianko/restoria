SlotSync = {
	PREFIX = "RSL",
	PERIOD = 0.1,
	PER_TICK = 4,
}

do
	local outbox = {}
	local handlers = {}
	local streams = {}

	-- Local only: fills the owner's queue, so the pump sends from his client alone.
	function SlotSync.send(packets)
		for i = 1, #packets do
			outbox[#outbox + 1] = packets[i]
		end
	end

	local function pump()
		if #outbox == 0 then
			return
		end
		local rest = {}
		for i = 1, #outbox do
			if i <= SlotSync.PER_TICK then
				BlzSendSyncData(SlotSync.PREFIX, outbox[i])
			else
				rest[#rest + 1] = outbox[i]
			end
		end
		outbox = rest
	end

	function SlotSync.onComplete(handler)
		handlers[#handlers + 1] = handler
	end

	function SlotSync.reset(p)
		streams[GetPlayerId(p)] = SlotFormat.reassembler()
	end

	function SlotSync.init(players)
		local t = CreateTrigger()
		for i = 1, #players do
			BlzTriggerRegisterPlayerSyncEvent(t, players[i], SlotSync.PREFIX, false)
			SlotSync.reset(players[i])
		end
		TriggerAddAction(t, function()
			local p = GetTriggerPlayer()
			local stream = streams[GetPlayerId(p)]
			local text = stream and stream:add(BlzGetTriggerSyncData()) or nil
			if text ~= nil then
				for i = 1, #handlers do
					SafeCall(handlers[i], p, text)
				end
			end
		end)
		TimerStart(CreateTimer(), SlotSync.PERIOD, true, pump)
	end
end

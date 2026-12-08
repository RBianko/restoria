Clock = {
	FINE_PERIOD = 1024.00,
}

do
	local timer = nil
	local fineTimer = nil
	local wraps = 0
	local last = 0

	-- Timer reals are 32-bit: elapsed time on the 1e6 s timer moves in steps of 1/16 s.
	function Clock.now()
		if timer == nil then
			timer = CreateTimer()
			TimerStart(timer, 1000000.00, false, nil)
		end
		return TimerGetElapsed(timer)
	end

	function Clock.fine()
		if fineTimer == nil then
			fineTimer = CreateTimer()
			TimerStart(fineTimer, Clock.FINE_PERIOD, true, function()
				wraps = wraps + 1
			end)
		end
		local t = wraps * Clock.FINE_PERIOD + TimerGetElapsed(fineTimer)
		-- The period may roll over before its callback has counted the wrap.
		if t < last - Clock.FINE_PERIOD / 2 then
			t = t + Clock.FINE_PERIOD
		end
		last = t
		return t
	end
end

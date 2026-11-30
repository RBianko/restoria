Clock = {}

do
	local timer = nil

	function Clock.now()
		if timer == nil then
			timer = CreateTimer()
			TimerStart(timer, 1000000.00, false, nil)
		end
		return TimerGetElapsed(timer)
	end
end

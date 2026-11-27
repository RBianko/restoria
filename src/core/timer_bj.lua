-- Blizzard's StartTimerBJ/CreateTimerBJ orphan the root-created bj_lastStartedTimer, which gets garbage-collected and desyncs in Lua mode.
do
	local lastStartedTimer = nil

	function StartTimerBJ(t, periodic, timeout)
		lastStartedTimer = t
		TimerStart(t, timeout, periodic, nil)
		return t
	end

	function CreateTimerBJ(periodic, timeout)
		lastStartedTimer = CreateTimer()
		TimerStart(lastStartedTimer, timeout, periodic, nil)
		return lastStartedTimer
	end

	function GetLastCreatedTimerBJ()
		return lastStartedTimer
	end
end

--library TimerUtils:
--*********************************************************************
--* TimerUtils (red+blue+orange flavors for 1.24b+) 2.0
--* ----------
--*
--*  To implement it , create a custom text trigger called TimerUtils
--* and paste the contents of this script there.
--*
--*  To copy from a map to another, copy the trigger holding this
--* library to your map.
--*
--* (requires vJass)   More scripts: htt://www.wc3c.net
--*
--* For your timer needs:
--*  * Attaching
--*  * Recycling (with double-free protection)
--*
--* set t=NewTimer()      : Get a timer (alternative to CreateTimer)
--* set t=NewTimerEx(x)   : Get a timer (alternative to CreateTimer), call
--*                            Initialize timer data as x, instead of 0.
--*
--* ReleaseTimer(t)       : Relese a timer (alt to DestroyTimer)
--* SetTimerData(t,2)     : Attach value 2 to timer
--* GetTimerData(t)       : Get the timer's value.
--*                         You can assume a timer's value is 0
--*                         after NewTimer.
--*
--* Multi-flavor:
--*    Set USE_HASH_TABLE to true if you don't want to complicate your life.
--*
--* If you like speed and giberish try learning about the other flavors.
--*
--********************************************************************
--================================================================
--==================================================================================================
--It is dependent on jasshelper's recent inlining optimization in order to perform correctly.
function SetTimerData(t, value)
	-- new blue
	SaveInteger(TimerUtils__ht, 0, GetHandleId(t), value)
end

function GetTimerData(t)
	-- new blue
	return LoadInteger(TimerUtils__ht, 0, GetHandleId(t))
end

--==========================================================================================
--==========================================================================================
-- I needed to decide between duplicating code ignoring the "Once and only once" rule
-- and using the ugly textmacros. I guess textmacros won.
--
function NewTimerEx(value)
	if TimerUtils__tN == 0 then
		if not TimerUtils__didinit then
			--This extra if shouldn't represent a major performance drawback
			--because QUANTITY rule is not supposed to be broken every day. 
			TriggerEvaluate(st___prototype22[1])
			TimerUtils__tN = TimerUtils__tN - 1
		else
			--If this happens then the QUANTITY rule has already been broken, try to fix the
			-- issue, else fail.
			s__TimerUtils__tT[0] = CreateTimer()
		end
	else
		TimerUtils__tN = TimerUtils__tN - 1
	end
	SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[TimerUtils__tN]), value)
	return s__TimerUtils__tT[TimerUtils__tN]
end

function NewTimer()
	return NewTimerEx(0)
end

--==========================================================================================
function ReleaseTimer(t)
	if t == nil then
		return
	end
	if TimerUtils__tN == TimerUtils__ARRAY_SIZE then
		--stack is full, the map already has much more troubles than the chance of bug
		DestroyTimer(t)
	else
		PauseTimer(t)
		if LoadInteger(TimerUtils__ht, 0, GetHandleId(t)) == TimerUtils__HELD then
			return
		end
		SaveInteger(TimerUtils__ht, 0, GetHandleId(t), TimerUtils__HELD)
		s__TimerUtils__tT[TimerUtils__tN] = t
		TimerUtils__tN = TimerUtils__tN + 1
	end
end

function TimerUtils__init()
	local i = 0
	local o = -1
	local oops = false
	if TimerUtils__didinit then
		return
	else
		TimerUtils__didinit = true
	end
	TimerUtils__ht = InitHashtable()
	while true do
		if i == TimerUtils__QUANTITY then break end
		s__TimerUtils__tT[i] = CreateTimer()
		SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[i]), TimerUtils__HELD)
		i = i + 1
	end
	TimerUtils__tN = TimerUtils__QUANTITY
end

--library TimerUtils ends

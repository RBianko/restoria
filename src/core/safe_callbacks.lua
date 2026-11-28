-- A Lua error silently kills the thread it runs in; route every engine callback through pcall and print the error instead.
LuaErrorHook = nil

do
	local reportCount = {}

	local function report(err)
		local message = tostring(err)
		local count = (reportCount[message] or 0) + 1
		reportCount[message] = count
		if LuaErrorHook then
			LuaErrorHook(message)
		end
		if count <= 3 then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cffff4040Lua error:|r " .. message)
		end
	end

	function SafeCall(callback, ...)
		local ok, result = pcall(callback, ...)
		if ok then
			return result
		end
		report(result)
	end

	local function guard(callback)
		if type(callback) ~= "function" then
			return callback
		end
		return function(...)
			return SafeCall(callback, ...)
		end
	end

	-- JASS returned the same boolexpr for the same function; Lua allocates a new one per call, which leaks in hot paths.
	local cachedBoolexprs = setmetatable({}, {__mode = "k"})

	local function cachedBoolexpr(native)
		local cache = setmetatable({}, {__mode = "k"})
		return function(callback)
			if type(callback) ~= "function" then
				return native(callback)
			end
			local boolexpr = cache[callback]
			if boolexpr == nil then
				boolexpr = native(guard(callback))
				cache[callback] = boolexpr
				cachedBoolexprs[boolexpr] = true
			end
			return boolexpr
		end
	end

	Condition = cachedBoolexpr(Condition)
	Filter = cachedBoolexpr(Filter)

	-- Blizzard and YDWE "...Matching" helpers destroy the filter they were given; a shared cached one must survive that.
	local nativeDestroyBoolExpr = DestroyBoolExpr
	function DestroyBoolExpr(e)
		if not cachedBoolexprs[e] then
			nativeDestroyBoolExpr(e)
		end
	end

	local nativeTriggerAddAction = TriggerAddAction
	function TriggerAddAction(whichTrigger, actionFunc)
		return nativeTriggerAddAction(whichTrigger, guard(actionFunc))
	end

	local nativeTimerStart = TimerStart
	function TimerStart(whichTimer, timeout, periodic, handlerFunc)
		return nativeTimerStart(whichTimer, timeout, periodic, guard(handlerFunc))
	end

	local nativeForGroup = ForGroup
	function ForGroup(whichGroup, callback)
		return nativeForGroup(whichGroup, guard(callback))
	end

	local nativeForForce = ForForce
	function ForForce(whichForce, callback)
		return nativeForForce(whichForce, guard(callback))
	end

	local nativeEnumItemsInRect = EnumItemsInRect
	function EnumItemsInRect(r, filter, actionFunc)
		return nativeEnumItemsInRect(r, filter, guard(actionFunc))
	end

	local nativeEnumDestructablesInRect = EnumDestructablesInRect
	function EnumDestructablesInRect(r, filter, actionFunc)
		return nativeEnumDestructablesInRect(r, filter, guard(actionFunc))
	end
end

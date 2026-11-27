-- Lua globals never fire "Value of Real Variable" events; route watched globals through _G metatable so assignments fire triggers like JASS.
do
	local watchers = {}
	local values = {}
	local function passes(op, v, limit)
		if op == EQUAL then return v == limit end
		if op == NOT_EQUAL then return v ~= limit end
		if op == LESS_THAN then return v < limit end
		if op == LESS_THAN_OR_EQUAL then return v <= limit end
		if op == GREATER_THAN then return v > limit end
		if op == GREATER_THAN_OR_EQUAL then return v >= limit end
		return false
	end
	local mt = getmetatable(_G) or {}
	local prevIndex, prevNewIndex = mt.__index, mt.__newindex
	mt.__index = function(t, k)
		if watchers[k] then return values[k] end
		if type(prevIndex) == "function" then return prevIndex(t, k) end
		if prevIndex then return prevIndex[k] end
	end
	mt.__newindex = function(t, k, v)
		local list = watchers[k]
		if not list then
			if prevNewIndex then prevNewIndex(t, k, v) else rawset(t, k, v) end
			return
		end
		values[k] = v
		for i = 1, #list do
			local w = list[i]
			if passes(w.op, v, w.limit) and IsTriggerEnabled(w.trig) and TriggerEvaluate(w.trig) then
				TriggerExecute(w.trig)
			end
		end
	end
	setmetatable(_G, mt)
	function TriggerRegisterVariableEvent(trig, name, op, limit)
		if not watchers[name] then
			values[name] = rawget(_G, name)
			rawset(_G, name, nil)
			watchers[name] = {}
		end
		local list = watchers[name]
		list[#list + 1] = {trig = trig, op = op, limit = limit}
	end
end

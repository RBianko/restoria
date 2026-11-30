Channel = {}

do
	function Channel.step(state)
		if not state.casterAlive then
			return "died"
		end
		if state.order ~= state.expected then
			return "interrupted"
		end
		if state.target ~= nil then
			if not state.targetAlive then
				return "lost"
			end
			if state.breakRange ~= nil and state.distance2 > state.breakRange * state.breakRange then
				return "range"
			end
		end
		return "tick"
	end

	-- The channel holds while the caster's current order stays the one it had at this call (call it from the spell effect).
	function Channel.track(caster, opts)
		local expected = opts.order or GetUnitCurrentOrder(caster)
		local target = opts.target
		local timer = CreateTimer()
		local done = 0
		local function finish(reason)
			PauseTimer(timer)
			DestroyTimer(timer)
			if opts.onEnd ~= nil then
				SafeCall(opts.onEnd, done, reason)
			end
		end
		TimerStart(timer, opts.interval, true, function()
			local distance2 = 0.00
			if target ~= nil then
				local dx, dy = GetUnitX(target) - GetUnitX(caster), GetUnitY(target) - GetUnitY(caster)
				distance2 = dx * dx + dy * dy
			end
			local next = Channel.step({
				casterAlive = UnitAlive(caster), order = GetUnitCurrentOrder(caster), expected = expected,
				target = target, targetAlive = target ~= nil and UnitAlive(target), distance2 = distance2,
				breakRange = opts.breakRange,
			})
			if next ~= "tick" then
				finish(next)
				return
			end
			done = done + 1
			if opts.onTick ~= nil and SafeCall(opts.onTick, done) == false then
				finish("stopped")
				return
			end
			if done >= opts.ticks then
				finish("done")
			end
		end)
		return expected
	end
end

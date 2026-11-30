GrifRules = {}

-- Rootbind targets for n heroes in range; the tank is never bound when another hero can be.
function GrifRules.binds(n, phase)
	if n <= 0 then
		return 0
	end
	local count = (n <= 3 and 1) or (n <= 5 and 2) or 3
	if phase >= 2 then
		count = count + 1
	end
	return math.min(count, n >= 2 and n - 1 or n)
end

function GrifRules.deadfallCircles(n, phase)
	if n <= 0 then
		return 0
	end
	return phase >= 3 and 2 * n or n
end

function GrifRules.bindEvery(tuning, phase)
	return phase >= 2 and tuning.bindEveryLate or tuning.bindEvery
end

function GrifRules.fallEvery(tuning, phase)
	return phase >= 3 and tuning.fallEveryLast or tuning.fallEvery
end

function GrifRules.newBind()
	return {elapsed = 0, drains = 0}
end

-- One tick of a bind: "snap" wins over everything; otherwise drains due this tick (one per full second), then "fail" at bindFail.
function GrifRules.tickBind(bind, dt, dist, tuning)
	if dist > tuning.snapRange then
		return "snap", 0
	end
	bind.elapsed = bind.elapsed + dt
	local due = math.floor(bind.elapsed / tuning.drainEvery + 0.0001) - bind.drains
	bind.drains = bind.drains + due
	if bind.elapsed >= tuning.bindFail - 0.0001 then
		return "fail", due
	end
	return nil, due
end

-- Adds a pool and returns the pools pushed out (oldest first) to keep at most max.
function GrifRules.addPool(pools, pool, max)
	pools[#pools + 1] = pool
	local removed = {}
	while #pools > max do
		removed[#removed + 1] = table.remove(pools, 1)
	end
	return removed
end

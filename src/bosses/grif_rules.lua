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

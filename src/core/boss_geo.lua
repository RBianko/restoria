BossGeo = {}

do
	function BossGeo.dist(ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		return math.sqrt(dx * dx + dy * dy)
	end

	function BossGeo.polar(x, y, distance, degrees)
		local a = math.rad(degrees)
		return x + distance * math.cos(a), y + distance * math.sin(a)
	end

	function BossGeo.angleTo(ax, ay, bx, by)
		return math.deg(math.atan(by - ay, bx - ax))
	end

	-- Smallest difference between two angles in degrees, 0..180.
	function BossGeo.angleDiff(a, b)
		local d = (a - b) % 360
		if d > 180 then
			d = 360 - d
		end
		return d
	end

	function BossGeo.distToSegment(px, py, ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		local len2 = dx * dx + dy * dy
		if len2 == 0 then
			return BossGeo.dist(px, py, ax, ay)
		end
		local t = ((px - ax) * dx + (py - ay) * dy) / len2
		t = math.max(0, math.min(1, t))
		return BossGeo.dist(px, py, ax + t * dx, ay + t * dy)
	end

	function BossGeo.inCone(px, py, ox, oy, facing, angle, length)
		local d = BossGeo.dist(ox, oy, px, py)
		if d > length then
			return false
		end
		if d == 0 then
			return true
		end
		return BossGeo.angleDiff(BossGeo.angleTo(ox, oy, px, py), facing) <= angle / 2
	end

	function BossGeo.split(total, count)
		if count <= 0 then
			return 0
		end
		return total / count
	end

	-- Farthest point from a towards b reached in `step` samples before the first blocked(x, y); a itself is never tested.
	function BossGeo.reach(ax, ay, bx, by, step, blocked)
		local length = BossGeo.dist(ax, ay, bx, by)
		if length == 0 then
			return ax, ay
		end
		local rx, ry = ax, ay
		local d = 0
		while d < length do
			d = math.min(d + step, length)
			local x, y = ax + (bx - ax) * d / length, ay + (by - ay) * d / length
			if blocked(x, y) then
				break
			end
			rx, ry = x, y
		end
		return rx, ry
	end

	function BossGeo.ringPoints(x, y, radius, spacing)
		local n = math.max(8, math.ceil(2 * math.pi * radius / spacing))
		local points = {}
		for i = 0, n - 1 do
			local px, py = BossGeo.polar(x, y, radius, 360 * i / n)
			points[#points + 1] = {x = px, y = py}
		end
		return points
	end

	function BossGeo.linePoints(ax, ay, bx, by, count)
		local points = {}
		for i = 0, count - 1 do
			local t = count == 1 and 0.5 or i / (count - 1)
			points[#points + 1] = {x = ax + (bx - ax) * t, y = ay + (by - ay) * t}
		end
		return points
	end

	function BossGeo.conePoints(x, y, facing, angle, length, rays, perRay)
		local points = {}
		for r = 0, rays - 1 do
			local a = rays == 1 and facing or facing - angle / 2 + angle * r / (rays - 1)
			for i = 1, perRay do
				local px, py = BossGeo.polar(x, y, length * i / perRay, a)
				points[#points + 1] = {x = px, y = py}
			end
		end
		return points
	end

	-- random(lo, hi) returns an integer in lo..hi, like GetRandomInt.
	function BossGeo.shuffle(list, random)
		for i = #list, 2, -1 do
			local j = random(1, i)
			list[i], list[j] = list[j], list[i]
		end
		return list
	end

	-- candidates: {{unit, dist}}; opts: count, avoid (a unit picked only to fill up), strict (never fill with avoid), farthest.
	function BossGeo.pick(candidates, opts, random)
		local pool, spare = {}, {}
		for i = 1, #candidates do
			local c = candidates[i]
			if opts.avoid ~= nil and c.unit == opts.avoid then
				spare[#spare + 1] = c
			else
				pool[#pool + 1] = c
			end
		end
		if opts.farthest then
			table.sort(pool, function(a, b) return a.dist > b.dist end)
		else
			BossGeo.shuffle(pool, random)
		end
		if not opts.strict then
			for i = 1, #spare do
				pool[#pool + 1] = spare[i]
			end
		end
		local picked = {}
		for i = 1, math.min(opts.count or 1, #pool) do
			picked[i] = pool[i].unit
		end
		return picked
	end

	function BossGeo.pairCount(n)
		if n >= 5 then
			return 2
		elseif n >= 2 then
			return 1
		end
		return 0
	end

	-- The avoided unit (the boss's target) is linked only when no pair can be made without it.
	function BossGeo.pickPairs(units, avoid, random)
		local others, hasAvoid = {}, false
		for i = 1, #units do
			if units[i] == avoid then
				hasAvoid = true
			else
				others[#others + 1] = units[i]
			end
		end
		BossGeo.shuffle(others, random)
		local count = math.min(BossGeo.pairCount(#units), math.floor(#others / 2))
		if count == 0 and #units >= 2 and hasAvoid then
			others[#others + 1] = avoid
			count = 1
		end
		local linked = {}
		for i = 1, count do
			linked[i] = {others[2 * i - 1], others[2 * i]}
		end
		return linked
	end

	function BossGeo.product(list, key)
		local p = 1
		for i = 1, #list do
			p = p * list[i][key]
		end
		return p
	end

	function BossGeo.absorb(amount, left)
		local taken = math.min(amount, left)
		return amount - taken, left - taken
	end

	function BossGeo.reflect(amount, ratio, perHit, left)
		return math.max(0, math.min(amount * ratio, perHit, left))
	end
end

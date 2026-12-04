HoldMoveRules = {
	TUNING = {
		TICK = 0.05,
		DELAY = 0.25,
		REPEAT = 0.10,
		STEP = 48.00,
		CLICK_WINDOW = 0.50,
		CLICK_MATCH = 256.00,
		OWN_MATCH = 1.00,
		ARROW_GAP = 0.35,
		ARROW_LIFE = 0.55,
	},
}

do
	local T = HoldMoveRules.TUNING

	function HoldMoveRules.new(bounds)
		return {enabled = true, down = false, phase = "idle", followers = {}, clicks = {}, bounds = bounds}
	end

	local function near(ax, ay, bx, by, r)
		local dx, dy = ax - bx, ay - by
		return dx * dx + dy * dy <= r * r
	end

	-- A cursor over UI or off the map is assumed to read 0,0 or a point outside the bounds.
	function HoldMoveRules.validPoint(x, y, bounds)
		if x == nil or y == nil or (x == 0 and y == 0) then
			return false
		end
		if bounds ~= nil and (x < bounds.minX or x > bounds.maxX or y < bounds.minY or y > bounds.maxY) then
			return false
		end
		return true
	end

	local function findFollower(s, unit)
		for i = 1, #s.followers do
			if s.followers[i].unit == unit then
				return i, s.followers[i]
			end
		end
		return nil, nil
	end

	local function drop(s, unit)
		local i = findFollower(s, unit)
		if i ~= nil then
			table.remove(s.followers, i)
		end
		if s.phase == "follow" and #s.followers == 0 then
			s.phase = "idle"
		end
	end

	local function stop(s)
		s.phase = "idle"
		s.followers = {}
		s.arrowX, s.arrowY = nil, nil
	end

	local function adopt(s, unit, kind, at, x, y)
		if kind ~= "ground" then
			drop(s, unit)
			return
		end
		if at - s.downAt > T.CLICK_WINDOW or not near(x, y, s.downX, s.downY, T.CLICK_MATCH) then
			return
		end
		local _, f = findFollower(s, unit)
		if f == nil then
			s.followers[#s.followers + 1] = {unit = unit, x = x, y = y, at = at}
		else
			f.x, f.y, f.at = x, y, at
		end
	end

	local function pruneClicks(s, now)
		for i = #s.clicks, 1, -1 do
			if now - s.clicks[i].at > T.CLICK_WINDOW then
				table.remove(s.clicks, i)
			end
		end
	end

	function HoldMoveRules.down(s, now, x, y)
		s.down = true
		s.followers = {}
		s.arrowAt, s.arrowX, s.arrowY = nil, nil, nil
		if not s.enabled or not HoldMoveRules.validPoint(x, y, s.bounds) then
			s.phase = "idle"
			return
		end
		s.phase = "pending"
		s.downAt, s.downX, s.downY = now, x, y
		s.cursorX, s.cursorY = x, y
		pruneClicks(s, now)
		for i = 1, #s.clicks do
			local c = s.clicks[i]
			adopt(s, c.unit, c.kind, now, c.x, c.y)
		end
		s.clicks = {}
	end

	function HoldMoveRules.up(s)
		s.down = false
		stop(s)
	end

	function HoldMoveRules.left(s)
		stop(s)
	end

	function HoldMoveRules.move(s, x, y)
		if s.down and s.phase ~= "idle" and HoldMoveRules.validPoint(x, y, s.bounds) then
			s.cursorX, s.cursorY = x, y
		end
	end

	function HoldMoveRules.lost(s, unit)
		drop(s, unit)
	end

	function HoldMoveRules.setEnabled(s, on)
		s.enabled = on
		if not on then
			stop(s)
			s.clicks = {}
		end
	end

	function HoldMoveRules.order(s, now, unit, kind, x, y, own)
		local _, f = findFollower(s, unit)
		if f ~= nil and f.own ~= nil and kind == "ground" then
			if own or near(x, y, f.own.x, f.own.y, T.OWN_MATCH) then
				f.own = nil
				return
			end
		elseif own then
			return
		end
		if s.phase == "follow" then
			if kind ~= "ground" then
				drop(s, unit)
			end
		elseif s.phase == "pending" then
			adopt(s, unit, kind, now, x or 0, y or 0)
		elseif kind == "ground" or kind == "widget" then
			pruneClicks(s, now)
			s.clicks[#s.clicks + 1] = {unit = unit, kind = kind, at = now, x = x or 0, y = y or 0}
		end
	end

	function HoldMoveRules.tick(s, now, paused)
		local orders = {}
		if s.phase == "pending" and #s.followers == 0 and now - s.downAt > T.CLICK_WINDOW then
			s.phase = "idle"
		elseif s.phase == "pending" and s.down and now - s.downAt >= T.DELAY - 1e-6 and #s.followers > 0 then
			s.phase = "follow"
		end
		if s.phase ~= "follow" then
			s.arrowX, s.arrowY = nil, nil
			return orders, nil
		end
		for i = 1, #s.followers do
			local f = s.followers[i]
			if not (paused ~= nil and paused(f.unit)) and now - f.at >= T.REPEAT - 1e-6
				and not near(f.x, f.y, s.cursorX, s.cursorY, T.STEP) then
				f.x, f.y, f.at = s.cursorX, s.cursorY, now
				f.own = {x = f.x, y = f.y}
				orders[#orders + 1] = {unit = f.unit, x = f.x, y = f.y}
				s.arrowX, s.arrowY = f.x, f.y
			end
		end
		-- The latest unmarked order point waits out the gap, so a stopped cursor still gets its mark.
		local arrow = nil
		if s.arrowX ~= nil and (s.arrowAt == nil or now - s.arrowAt >= T.ARROW_GAP - 1e-6) then
			arrow = {x = s.arrowX, y = s.arrowY}
			s.arrowAt, s.arrowX, s.arrowY = now, nil, nil
		end
		return orders, arrow
	end

	function HoldMoveRules.following(s)
		return s.phase == "follow"
	end
end

Dash = {
	STEP = 0.03,
	SAMPLE = 16.00,
}

do
	local CROW_FORM = FourCC("Amrf")

	function Dash.path(x0, y0, x1, y1, duration, step)
		local steps = math.max(1, math.floor(duration / step + 0.5))
		local points = {}
		for i = 1, steps do
			local f = i / steps
			points[i] = {x = x0 + (x1 - x0) * f, y = y0 + (y1 - y0) * f, f = f}
		end
		return points
	end

	function Dash.arcHeight(f, peak)
		return 4.00 * peak * f * (1.00 - f)
	end

	-- Slides and arcs alike stop before the first unwalkable point, so an arc never crosses a wall or a blocker.
	function Dash.stopIndex(points, walkable, x0, y0)
		local px, py = x0, y0
		for i = 1, #points do
			local p = points[i]
			if px ~= nil then
				local dx, dy = p.x - px, p.y - py
				local n = math.floor(math.sqrt(dx * dx + dy * dy) / Dash.SAMPLE)
				for k = 1, n do
					if not walkable(px + dx * k / (n + 1), py + dy * k / (n + 1)) then
						return i - 1
					end
				end
			end
			if not walkable(p.x, p.y) then
				return i - 1
			end
			px, py = p.x, p.y
		end
		return #points
	end

	local PROBE = FourCC("ratc")
	local probe, area = nil, nil
	local hidden = {}

	local function hideItem()
		local it = GetEnumItem()
		if it ~= probe and IsItemVisible(it) then
			hidden[#hidden + 1] = it
			SetItemVisible(it, false)
		end
	end

	-- IsTerrainPathable misses closed gates and pathing blockers; an item placed on them is pushed aside.
	function Dash.walkable(x, y)
		if IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY) then
			return false
		end
		if probe == nil then
			probe = CreateItem(PROBE, x, y)
			if probe == nil then
				return true
			end
			area = Rect(0.00, 0.00, 128.00, 128.00)
		end
		MoveRectTo(area, x, y)
		EnumItemsInRect(area, nil, hideItem)
		SetItemVisible(probe, true)
		SetItemPosition(probe, x, y)
		local dx, dy = GetItemX(probe) - x, GetItemY(probe) - y
		SetItemVisible(probe, false)
		for i = #hidden, 1, -1 do
			SetItemVisible(hidden[i], true)
			hidden[i] = nil
		end
		return dx * dx + dy * dy <= 100.00
	end

	function Dash.move(unit, x, y, opts)
		opts = opts or {}
		local duration = opts.duration or 0.30
		local height = opts.height or 0.00
		local x0, y0 = GetUnitX(unit), GetUnitY(unit)
		local points = Dash.path(x0, y0, x, y, duration, Dash.STEP)
		local last = Dash.stopIndex(points, Dash.walkable, x0, y0)
		local stopped = last < #points
		if height > 0 and stopped and last > 0 then
			points = Dash.path(x0, y0, points[last].x, points[last].y, duration, Dash.STEP)
			last = #points
		end
		local baseHeight = GetUnitFlyHeight(unit)
		if height > 0 and UnitAddAbility(unit, CROW_FORM) then
			UnitRemoveAbility(unit, CROW_FORM)
		end
		SetUnitFacing(unit, bj_RADTODEG * Atan2(y - y0, x - x0))
		BlzPauseUnitEx(unit, true)
		local timer = CreateTimer()
		local i = 0
		local function finish()
			PauseTimer(timer)
			DestroyTimer(timer)
			BlzPauseUnitEx(unit, false)
			if height > 0 then
				SetUnitFlyHeight(unit, baseHeight, 0.00)
			end
			local ex, ey = GetUnitX(unit), GetUnitY(unit)
			if opts.onLand ~= nil and UnitAlive(unit) then
				opts.onLand(unit, ex, ey, stopped)
			end
		end
		if last == 0 then
			finish()
			return
		end
		TimerStart(timer, Dash.STEP, true, function()
			i = i + 1
			if not UnitAlive(unit) then
				finish()
				return
			end
			local point = points[i]
			SetUnitX(unit, point.x)
			SetUnitY(unit, point.y)
			if height > 0 then
				SetUnitFlyHeight(unit, baseHeight + Dash.arcHeight(point.f, height), 0.00)
			end
			if i >= last then
				finish()
			end
		end)
	end
end

Dash = {
	STEP = 0.03,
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

	-- A slide stops before the first unwalkable point; an arc flies over and lands on the last walkable one.
	function Dash.stopIndex(points, walkable, arc)
		if arc then
			for i = #points, 1, -1 do
				if walkable(points[i].x, points[i].y) then
					return i
				end
			end
			return 0
		end
		for i = 1, #points do
			if not walkable(points[i].x, points[i].y) then
				return i - 1
			end
		end
		return #points
	end

	local function walkable(x, y)
		return not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
	end

	function Dash.move(unit, x, y, opts)
		opts = opts or {}
		local duration = opts.duration or 0.30
		local height = opts.height or 0.00
		local x0, y0 = GetUnitX(unit), GetUnitY(unit)
		local points = Dash.path(x0, y0, x, y, duration, Dash.STEP)
		local last = Dash.stopIndex(points, walkable, height > 0)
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

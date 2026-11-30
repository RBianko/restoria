Targets = {}

do
	local scratch = nil

	function Targets.segmentDistance2(px, py, ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		local length2 = dx * dx + dy * dy
		local t = 0.00
		if length2 > 0 then
			t = ((px - ax) * dx + (py - ay) * dy) / length2
			if t < 0 then
				t = 0.00
			elseif t > 1 then
				t = 1.00
			end
		end
		local cx, cy = ax + t * dx - px, ay + t * dy - py
		return cx * cx + cy * cy, t
	end

	-- Entries {unit, d, n}: stable by d, ties keep enumeration order (the same on every client).
	function Targets.sort(list)
		table.sort(list, function(a, b)
			if a.d ~= b.d then
				return a.d < b.d
			end
			return a.n < b.n
		end)
		return list
	end

	local function enum(x, y, radius, visit)
		if scratch == nil then
			scratch = CreateGroup()
		end
		GroupEnumUnitsInRange(scratch, x, y, radius, nil)
		ForGroup(scratch, function()
			visit(GetEnumUnit())
		end)
		GroupClear(scratch)
	end

	function Targets.near(x, y, radius, keep)
		local list = {}
		enum(x, y, radius, function(u)
			if keep(u) then
				local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
				list[#list + 1] = {unit = u, d = dx * dx + dy * dy, n = #list}
			end
		end)
		return Targets.sort(list)
	end

	-- d is the distance along the line from (x1, y1).
	function Targets.line(x1, y1, x2, y2, halfWidth, keep)
		local dx, dy = x2 - x1, y2 - y1
		local length = math.sqrt(dx * dx + dy * dy)
		local list = {}
		enum((x1 + x2) / 2, (y1 + y2) / 2, length / 2 + halfWidth, function(u)
			local d2, t = Targets.segmentDistance2(GetUnitX(u), GetUnitY(u), x1, y1, x2, y2)
			if d2 <= halfWidth * halfWidth and keep(u) then
				list[#list + 1] = {unit = u, d = t * length, n = #list}
			end
		end)
		return Targets.sort(list)
	end

	function Targets.enemiesOf(caster)
		local owner = GetOwningPlayer(caster)
		return function(u)
			return UnitAlive(u) and IsUnitEnemy(u, owner) and not IsUnitHidden(u)
				and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and not IsUnitType(u, UNIT_TYPE_MAGIC_IMMUNE)
		end
	end

	function Targets.alliesOf(caster)
		local owner = GetOwningPlayer(caster)
		return function(u)
			return UnitAlive(u) and not IsUnitEnemy(u, owner) and not IsUnitHidden(u)
				and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
		end
	end

	function Targets.pointBefore(ax, ay, bx, by, gap)
		local dx, dy = bx - ax, by - ay
		local length = math.sqrt(dx * dx + dy * dy)
		if length <= gap then
			return ax, ay
		end
		local f = (length - gap) / length
		return ax + dx * f, ay + dy * f
	end
end

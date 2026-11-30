Zones = {}

do
	local TIMED_LIFE = FourCC("BTLF")
	local live = {}

	-- The first tick comes one interval after the start.
	function Zones.tickCount(duration, interval)
		return math.floor(duration / interval + 0.0001)
	end

	function Zones.contains(zone, x, y)
		local dx, dy = x - zone.x, y - zone.y
		return dx * dx + dy * dy <= zone.radius * zone.radius
	end

	local function forget(zone)
		for i = #live, 1, -1 do
			if live[i] == zone then
				table.remove(live, i)
			end
		end
	end

	function Zones.stop(zone)
		if zone.stopped then
			return
		end
		zone.stopped = true
		forget(zone)
		if zone.timer ~= nil then
			PauseTimer(zone.timer)
			DestroyTimer(zone.timer)
			zone.timer = nil
		end
		if zone.effect ~= nil then
			DestroyEffect(zone.effect)
			zone.effect = nil
		end
		if zone.ward ~= nil and UnitAlive(zone.ward) then
			KillUnit(zone.ward)
		end
		if zone.onEnd ~= nil then
			SafeCall(zone.onEnd, zone)
		end
	end

	-- A ward or a followed unit ends the zone when it dies.
	function Zones.start(opts)
		local zone = {
			owner = opts.owner, x = opts.x, y = opts.y, radius = opts.radius, tag = opts.tag, follow = opts.follow,
			onTick = opts.onTick, onEnd = opts.onEnd, ticks = 0, data = opts.data or {},
		}
		if zone.follow ~= nil then
			zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
		end
		local interval = opts.interval or opts.duration
		zone.maxTicks = Zones.tickCount(opts.duration, interval)
		if opts.ward ~= nil then
			zone.ward = CreateUnit(GetOwningPlayer(opts.owner), FourCC(opts.ward), zone.x, zone.y, bj_UNIT_FACING)
			UnitApplyTimedLife(zone.ward, TIMED_LIFE, opts.duration + 0.10)
		end
		if opts.effect ~= nil then
			zone.effect = AddSpecialEffect(opts.effect, zone.x, zone.y)
		end
		live[#live + 1] = zone
		zone.timer = CreateTimer()
		TimerStart(zone.timer, interval, true, function()
			if zone.follow ~= nil then
				if not UnitAlive(zone.follow) then
					Zones.stop(zone)
					return
				end
				zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
			end
			if zone.ward ~= nil and not UnitAlive(zone.ward) then
				Zones.stop(zone)
				return
			end
			zone.ticks = zone.ticks + 1
			if zone.onTick ~= nil then
				SafeCall(zone.onTick, zone)
			end
			if zone.ticks >= zone.maxTicks then
				Zones.stop(zone)
			end
		end)
		return zone
	end

	function Zones.units(zone, keep)
		if zone.follow ~= nil and UnitAlive(zone.follow) then
			zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
		end
		return Targets.near(zone.x, zone.y, zone.radius, keep)
	end

	function Zones.covering(unit, tag, alliedOnly)
		local x, y = GetUnitX(unit), GetUnitY(unit)
		for i = 1, #live do
			local zone = live[i]
			if zone.tag == tag then
				if zone.follow ~= nil and UnitAlive(zone.follow) then
					zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
				end
				if Zones.contains(zone, x, y) and (not alliedOnly or not IsUnitEnemy(unit, GetOwningPlayer(zone.owner))) then
					return zone
				end
			end
		end
		return nil
	end

	-- stats.damage is the base damage, before dice.
	function Zones.summon(player, code, x, y, duration, stats)
		local unit = CreateUnit(player, FourCC(code), x, y, bj_UNIT_FACING)
		stats = stats or {}
		if stats.life ~= nil then
			BlzSetUnitMaxHP(unit, math.floor(stats.life + 0.5))
			SetWidgetLife(unit, stats.life)
		end
		if stats.damage ~= nil then
			BlzSetUnitBaseDamage(unit, math.floor(stats.damage + 0.5), 0)
		end
		if stats.armor ~= nil then
			BlzSetUnitArmor(unit, stats.armor)
		end
		if duration ~= nil then
			UnitApplyTimedLife(unit, TIMED_LIFE, duration)
		end
		return unit
	end
end

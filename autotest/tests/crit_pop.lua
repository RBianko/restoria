do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local C = CritPop.CURVE

	local bonus = {}
	Stats.addSource(function(unit, totals)
		local b = bonus[unit]
		if b ~= nil then
			for stat, value in pairs(b) do
				totals[stat] = totals[stat] + value
			end
		end
	end, {live = true})

	local spotAt = nil
	local spawned = {}
	local originalRandom = CombatStats.random

	local function spot()
		if spotAt ~= nil then
			return spotAt[1], spotAt[2]
		end
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function forceRolls(value)
		CombatStats.random = function()
			return value
		end
	end

	local function withHero(fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x - 50, y, 0)
		spawned[#spawned + 1] = hero
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, 20, false)
		PauseUnit(hero, true)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		bonus[hero] = {critChance = 0.20, critDamage = 0.50, spellCritChance = 0.20, spellCritDamage = 0.50}
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		CombatStats.random = originalRandom
		bonus[hero] = nil
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
		if not ok then
			error(err, 0)
		end
	end

	local function dummy(owner, dx, dy, life)
		local x, y = spot()
		local u = CreateUnit(owner, FourCC("hfoo"), x + dx, y + dy, 180)
		BlzSetUnitMaxHP(u, 1000000)
		SetWidgetLife(u, life or 1000000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		BlzSetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE, 4)
		BlzSetUnitArmor(u, 0)
		PauseUnit(u, true)
		spawned[#spawned + 1] = u
		return u
	end

	-- Records every tag the printers create and every size and velocity the script sets on it while fn runs.
	-- BJ wrappers call the natives through the globals, so a call made inside a recorded one is not recorded again.
	local function withTagLog(fn)
		local log = {tags = {}, byTag = {}}
		local natives = {
			CreateTextTagUnitBJ = CreateTextTagUnitBJ,
			SetTextTagText = SetTextTagText,
			SetTextTagVelocityBJ = SetTextTagVelocityBJ,
			SetTextTagVelocity = SetTextTagVelocity,
		}
		local busy = false
		local function wrap(name, record)
			local native = natives[name]
			_G[name] = function(...)
				if busy then
					return native(...)
				end
				busy = true
				local ok, result = pcall(native, ...)
				if ok then
					ok, result = pcall(record, result, ...)
				end
				busy = false
				if not ok then
					error(result, 0)
				end
				return result
			end
		end
		wrap("CreateTextTagUnitBJ", function(tag, text, u, z, size, r, g, b)
			local t = {tag = tag, text = text, unit = u, z = z, size = size, r = r, g = g, b = b, born = AT_Now(), heights = {}, velocities = {}}
			log.tags[#log.tags + 1] = t
			if tag ~= nil then
				log.byTag[tag] = t
			end
			return tag
		end)
		wrap("SetTextTagText", function(result, tag, text, height)
			local t = log.byTag[tag]
			if t ~= nil then
				t.heights[#t.heights + 1] = {height = height, at = AT_Now()}
			end
			return result
		end)
		wrap("SetTextTagVelocityBJ", function(result, tag, speed, angle)
			local t = log.byTag[tag]
			if t ~= nil then
				t.velocities[#t.velocities + 1] = {speed = speed, angle = angle, at = AT_Now()}
			end
			return result
		end)
		wrap("SetTextTagVelocity", function(result, tag, xvel, yvel)
			local t = log.byTag[tag]
			if t ~= nil then
				t.velocities[#t.velocities + 1] = {x = xvel, y = yvel, at = AT_Now()}
			end
			return result
		end)
		local ok, err = pcall(fn, log)
		for name, native in pairs(natives) do
			_G[name] = native
		end
		if not ok then
			error(err, 0)
		end
	end

	local function tagsOn(log, unit)
		local list = {}
		for _, t in ipairs(log.tags) do
			if t.unit == unit then
				list[#list + 1] = t
			end
		end
		return list
	end

	local function factor(t, base)
		local last = t.heights[#t.heights]
		return last and last.height / TextTagSize2Height(base) or nil
	end

	local function fmt(v)
		return v and string.format("%.3f", v) or "nil"
	end

	local function sameColor(t, source, crit)
		local r, g, b = CritPop.color(source, crit)
		return math.abs(t.r - r) < 0.01 and math.abs(t.g - g) < 0.01 and math.abs(t.b - b) < 0.01
	end

	AT_Test("crit_pop_kinds", function()
		withHero(function(hero)
			local creep = dummy(AGGRO, 150, 120)
			local unit = dummy(P, 150, -120)
			local magic = dummy(AGGRO, 300, 0)
			local ally = dummy(P, -150, 0, 300)
			AT_Check(not CritPop.running() and CritPop.liveCount() == 0, "the pop timer sleeps before the test")
			withTagLog(function(log)
				forceRolls(0.00)
				local cases = {
					{name = "physical on a creep", target = creep, source = "creep", base = udg_TextSize_dmg * 1.60},
					{name = "physical on a player's unit", target = unit, source = "unit", base = udg_TextSize_dmg * 1.60},
					{name = "magic", target = magic, source = "magic", base = 15.00},
					{name = "heal", target = ally, source = "heal", base = 15.00},
				}
				local _, physical = Damage.deal(hero, creep, 100, Damage.PHYSICAL)
				Damage.deal(hero, unit, 100, Damage.PHYSICAL)
				Damage.deal(hero, magic, 100, Damage.ELEMENTAL)
				local _, healCrit = Heal.apply(hero, ally, 100)
				AT_Check(math.abs(physical - 200) < 0.01 and healCrit, "forced crits: physical " .. tostring(physical) .. ", heal " .. tostring(healCrit))
				AT_Equal(CritPop.liveCount(), 4, "live pops")
				AT_Check(CritPop.running(), "the pop timer runs")
				for _, c in ipairs(cases) do
					local list = tagsOn(log, c.target)
					AT_Equal(#list, 1, c.name .. ": tags")
					local t = list[1]
					c.tag = t
					AT_Check(t.tag ~= nil, c.name .. ": no tag")
					AT_Check(sameColor(t, c.source, true), c.name .. ": colour " .. t.r .. ", " .. t.g .. ", " .. t.b)
					AT_Check(not (t.r == 100 and t.g == 75 and t.b == 0), c.name .. ": gold")
					AT_Check(math.abs(t.size - c.base * C.start) < 0.001, c.name .. ": created at " .. t.size .. ", expected " .. c.base * C.start)
					AT_Check(t.z == 0, c.name .. ": overhead anchor z " .. tostring(t.z))
					AT_Equal(#t.velocities, 1, c.name .. ": velocity calls at creation")
					local v = t.velocities[1]
					AT_Check((v.angle == 0 or v.angle == 180) and v.speed <= CritPop.OFFSET / C.peakAt + 0.001, c.name .. ": only a sideways kick, speed " .. tostring(v.speed) .. " angle " .. tostring(v.angle))
				end

				local samples = {0.05, 0.11, 0.30}
				local seen = {}
				local start = AT_Now()
				for i, at in ipairs(samples) do
					AT_Wait(math.max(0.01, start + at - AT_Now()))
					for _, c in ipairs(cases) do
						seen[c.name] = seen[c.name] or {}
						seen[c.name][i] = factor(c.tag, c.base)
					end
				end
				for _, c in ipairs(cases) do
					local s = seen[c.name]
					AT_Log("INFO crit_pop_kinds " .. c.name .. ": factor " .. fmt(s[1]) .. " / " .. fmt(s[2]) .. " / " .. fmt(s[3]) .. ", " .. #c.tag.heights .. " sizes set", true)
					AT_Check(s[1] ~= nil and s[1] > C.start and s[1] < C.peak, c.name .. ": growing at 0.05 s: " .. fmt(s[1]))
					AT_Check(s[2] ~= nil and s[2] >= 1.20, c.name .. ": overshoot at 0.11 s: " .. fmt(s[2]))
					AT_Check(s[3] ~= nil and math.abs(s[3] - 1.00) < 0.0001, c.name .. ": settled at 0.30 s: " .. fmt(s[3]))
					local peak = 0
					for _, h in ipairs(c.tag.heights) do
						peak = math.max(peak, h.height / TextTagSize2Height(c.base))
					end
					AT_Check(peak >= 1.30 and peak <= C.peak + 0.0001, c.name .. ": peak " .. fmt(peak))
					local stop = c.tag.velocities[2]
					AT_Check(stop ~= nil and stop.x == 0 and stop.y == 0 and stop.at - c.tag.born >= C.peakAt - 0.03, c.name .. ": stops still after the growth")
					AT_Equal(#c.tag.velocities, 2, c.name .. ": velocity calls")
				end
				AT_Flush()
				AT_Check(not CritPop.running() and CritPop.liveCount() == 0, "the pop timer sleeps when no pop is live")
				local counts = {}
				for _, c in ipairs(cases) do
					counts[c.name] = #c.tag.heights
				end
				AT_Wait(0.50)
				for _, c in ipairs(cases) do
					AT_Equal(#c.tag.heights, counts[c.name], c.name .. ": sizes set after it settled")
				end
			end)
		end)
	end)

	AT_Test("crit_pop_normal_unchanged", function()
		withHero(function(hero)
			local creep = dummy(AGGRO, 150, 120)
			local unit = dummy(P, 150, -120)
			local magic = dummy(AGGRO, 300, 0)
			local ally = dummy(P, -150, 0, 300)
			local summed = dummy(P, -300, 0, 300)
			withTagLog(function(log)
				forceRolls(0.99)
				Damage.deal(hero, creep, 100, Damage.PHYSICAL)
				Damage.deal(hero, unit, 100, Damage.PHYSICAL)
				Damage.deal(hero, magic, 100, Damage.ELEMENTAL)
				local _, healCrit = Heal.apply(hero, ally, 100)
				AT_Check(not healCrit, "the heal crit")
				Heal.apply(hero, summed, 50, Heal.QUIET)
				Heal.apply(hero, summed, 50, Heal.QUIET)
				AT_Equal(#tagsOn(log, summed), 0, "a quiet heal prints nothing")
				Heal.showNumber(summed, 100)
				AT_Check(not CritPop.running() and CritPop.liveCount() == 0, "a normal number wakes the pop timer")
				local expected = {
					{target = creep, rgb = {100, 30, 30}, size = udg_TextSize_dmg, text = "100"},
					{target = unit, rgb = {90, 90, 90}, size = udg_TextSize_dmg, text = "100"},
					{target = magic, rgb = {60, 60, 100}, size = 11, text = "100"},
					{target = ally, rgb = {5, 100, 10}, size = 11, text = "+100"},
					{target = summed, rgb = {5, 100, 10}, size = 11, text = "+100"},
				}
				for i, e in ipairs(expected) do
					local list = tagsOn(log, e.target)
					AT_Equal(#list, 1, "case " .. i .. ": tags")
					local t = list[1]
					local value = tonumber((t.text:gsub("^%+", "")))
					AT_Check(t.text:sub(1, 1) == e.text:sub(1, 1) and value ~= nil and math.abs(value - tonumber((e.text:gsub("^%+", "")))) <= 1, "case " .. i .. ": text " .. t.text)
					AT_Check(t.r == e.rgb[1] and t.g == e.rgb[2] and t.b == e.rgb[3], "case " .. i .. ": colour " .. t.r .. ", " .. t.g .. ", " .. t.b)
					AT_Check(math.abs(t.size - e.size) < 0.001, "case " .. i .. ": size " .. t.size)
					AT_Equal(#t.velocities, 1, "case " .. i .. ": velocity calls")
					local v = t.velocities[1]
					if i <= 2 then
						AT_Check(v.speed == 100 and v.angle == 90, "case " .. i .. ": floats straight up at 100")
					else
						AT_Check(v.speed >= 50 and v.speed <= 100 and v.angle >= 45 and v.angle <= 135, "case " .. i .. ": floats up with a spread")
					end
				end
				AT_Wait(0.30)
				for i, e in ipairs(expected) do
					AT_Equal(#tagsOn(log, e.target)[1].heights, 0, "case " .. i .. ": resized")
				end
			end)
		end)
	end)

	local function tileName(id)
		return string.char((id >> 24) & 255, (id >> 16) & 255, (id >> 8) & 255, id & 255)
	end

	local function clear(x, y)
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, x, y, 500, nil)
		local empty = FirstOfGroup(g) == nil
		DestroyGroup(g)
		if not empty then
			return false
		end
		local r = Rect(x - 350, y - 350, x + 350, y + 350)
		local n = 0
		EnumDestructablesInRect(r, nil, function()
			n = n + 1
		end)
		RemoveRect(r)
		return n == 0
	end

	-- First walkable point in the boxes whose tile and the tiles 200 around it match the pattern, with no unit or tree near.
	local function findTile(boxes, pattern)
		for _, box in ipairs(boxes) do
			for x = box[1] + 300, box[3] - 300, 192 do
				for y = box[2] + 300, box[4] - 300, 192 do
					local ok = true
					for _, d in ipairs({{0, 0}, {200, 0}, {-200, 0}, {0, 200}, {0, -200}}) do
						local px, py = x + d[1], y + d[2]
						ok = ok and tileName(GetTerrainType(px, py)):find(pattern) ~= nil and not IsTerrainPathable(px, py, PATHING_TYPE_WALKABILITY)
					end
					if ok and clear(x, y) then
						return x, y, tileName(GetTerrainType(x, y))
					end
				end
			end
		end
		return nil
	end

	local GRASS_BOXES = {{-2560, -768, 2816, 5632}, {-2304, -9984, 1792, -6144}, {-5376, -12800, -1024, -5888}, {-19968, -7680, -10240, -1024}}
	local SNOW_BOXES = {{-17664, -20320, -10336, -14500}, {-20608, -10496, -17664, -8448}, {-21792, -20320, -10336, -7520}}

	-- Frames after a physical, a magic and a heal crit, with a plain physical hit next to them; the watcher captures each SCREENSHOT line.
	local function capturePops(prefix, x, y, tile)
		spotAt = {x, y}
		local ok, err = pcall(withHero, function(hero)
			local physical = dummy(AGGRO, 150, 120)
			local plain = dummy(AGGRO, 300, 120)
			local magic = dummy(AGGRO, 150, -120)
			local ally = dummy(P, -150, 0, 300)
			ClearSelection()
			SetCameraPosition(x, y)
			-- The zone title of the new spot fades out after 6.9 s.
			AT_Wait(7.0)
			SetCameraPosition(x, y)
			ClearTextMessages()
			AT_Log("INFO " .. prefix .. " at " .. R2I(x) .. ", " .. R2I(y) .. " on " .. tostring(tile))
			local function volley()
				SetWidgetLife(ally, 300)
				forceRolls(0.99)
				Damage.deal(hero, plain, 120, Damage.PHYSICAL)
				forceRolls(0.00)
				Damage.deal(hero, physical, 120, Damage.PHYSICAL)
				Damage.deal(hero, magic, 120, Damage.ELEMENTAL)
				Heal.apply(hero, ally, 120)
				return AT_Now()
			end
			local function frame(name, born)
				AT_Log("INFO SCREENSHOT " .. prefix .. "_" .. name .. " (" .. string.format("%.2f", AT_Now() - born) .. " s after the crits)")
			end
			local born = volley()
			frame("early", born)
			AT_Wait(2.2)
			born = volley()
			AT_Wait(0.30)
			frame("settled", born)
			AT_Wait(2.2)
			born = volley()
			AT_Wait(1.00)
			frame("hold", born)
			AT_Wait(2.2)
			local scale = CritPop.scale
			CritPop.scale = function(t)
				return t < C.peakAt and scale(t) or C.peak
			end
			local held, heldErr = pcall(function()
				born = volley()
				AT_Wait(0.30)
				frame("peak_held", born)
				AT_Wait(0.60)
			end)
			CritPop.scale = scale
			if not held then
				error(heldErr, 0)
			end
			AT_Wait(1.6)
		end)
		spotAt = nil
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("crit_pop_screenshot", function()
		local x, y, tile = findTile(GRASS_BOXES, "gr")
		if x == nil then
			x, y = spot()
		end
		capturePops("crit_pop", x, y, tile)
	end)

	AT_Test("crit_pop_snow_screenshot", function()
		local x, y, tile = findTile(SNOW_BOXES, "^cWc")
		AT_Check(x ~= nil, "no snow spot found")
		capturePops("crit_pop_snow", x, y, tile)
	end)
end

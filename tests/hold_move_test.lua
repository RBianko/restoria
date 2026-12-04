local root = arg[1]

dofile(root .. "/src/systems/hold_move_rules.lua")

local R = HoldMoveRules
local T = R.TUNING
local passed = 0

local function test(name, fn)
	local ok, err = pcall(fn)
	if not ok then
		error(name .. ": " .. tostring(err), 0)
	end
	passed = passed + 1
end

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local HERO, PET, FOE = {name = "hero"}, {name = "pet"}, {name = "foe"}
local BOUNDS = {minX = -5000, maxX = 5000, minY = -5000, maxY = 5000}

-- Runs ticks every TICK from `from` to `to`, applying the orders as the glue would (own orders echo back).
local function run(s, from, to, paused, sink)
	local issued = sink or {}
	local now = from
	while now <= to + 1e-9 do
		local orders = R.tick(s, now, paused)
		for _, o in ipairs(orders) do
			issued[#issued + 1] = {unit = o.unit, x = o.x, y = o.y, at = now}
			R.order(s, now, o.unit, "ground", o.x, o.y, false)
		end
		now = now + T.TICK
	end
	return issued
end

local function groundClick(s, now, x, y, units)
	R.down(s, now, x, y)
	for _, u in ipairs(units or {HERO}) do
		R.order(s, now, u, "ground", x, y, false)
	end
end

test("no orders before the delay, none for a still cursor", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	check(#run(s, 0, T.DELAY - 0.05) == 0, "ordered before the delay")
	check(not R.following(s), "following before the delay")
	check(#run(s, T.DELAY, 1.0) == 0, "still cursor issued orders")
	check(R.following(s), "not following after the delay")
end)

test("follows the cursor after the delay", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	local issued = run(s, 0, 0.3)
	check(#issued == 1, "orders " .. #issued)
	check(issued[1].unit == HERO and issued[1].x == 400 and issued[1].y == 100, "order point")
	check(issued[1].at >= T.DELAY - 1e-6, "order at " .. issued[1].at)
end)

test("order arriving before the mouse down counts as the click", function()
	local s = R.new(BOUNDS)
	R.order(s, 0, HERO, "ground", 100, 100, false)
	R.down(s, 0.1, 100, 100)
	R.move(s, 400, 100)
	check(#run(s, 0.1, 0.5) == 1, "late down did not follow")
	local stale = R.new(BOUNDS)
	R.order(stale, 0, HERO, "ground", 100, 100, false)
	R.down(stale, T.CLICK_WINDOW + 0.2, 100, 100)
	R.move(stale, 400, 100)
	check(#run(stale, 1.0, 1.5) == 0, "stale order adopted")
end)

test("throttle by time and distance", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 0 + 100, 100)
	R.move(s, 400, 100)
	local issued = run(s, 0, 0.25)
	check(#issued == 1, "first order")
	R.move(s, 800, 100)
	run(s, 0.30, 0.30, nil, issued)
	check(#issued == 1, "re-ordered within REPEAT")
	run(s, 0.35, 0.35, nil, issued)
	check(#issued == 2 and issued[2].x == 800, "no re-order after REPEAT")
	R.move(s, 800 + T.STEP - 1, 100)
	run(s, 0.50, 0.80, nil, issued)
	check(#issued == 2, "re-ordered for a move under STEP")
	R.move(s, 800 + T.STEP + 1, 100)
	run(s, 0.85, 0.85, nil, issued)
	check(#issued == 3, "no re-order for a move over STEP")
end)

test("widget-target click does not follow", function()
	local s = R.new(BOUNDS)
	R.down(s, 0, 100, 100)
	R.order(s, 0, HERO, "widget", 0, 0, false)
	R.move(s, 600, 600)
	check(#run(s, 0, 1.0) == 0, "followed after a widget click")
	local early = R.new(BOUNDS)
	R.order(early, 0, HERO, "widget", 0, 0, false)
	R.down(early, 0.05, 100, 100)
	R.move(early, 600, 600)
	check(#run(early, 0.05, 1.0) == 0, "followed after an earlier widget click")
	check(early.phase == "idle", "still pending after the click window")
	R.order(early, 1.1, HERO, "ground", 100, 100, false)
	R.move(early, 600, 600)
	check(#run(early, 1.1, 2.0) == 0, "a later ground order revived the hold")
end)

test("click point far from the cursor (minimap) does not follow", function()
	local s = R.new(BOUNDS)
	R.down(s, 0, 100, 100)
	R.order(s, 0, HERO, "ground", 3000, 3000, false)
	R.move(s, 600, 600)
	check(#run(s, 0, 1.0) == 0, "followed a minimap click")
end)

test("invalid cursor points are ignored", function()
	local s = R.new(BOUNDS)
	R.down(s, 0, 0, 0)
	R.order(s, 0, HERO, "ground", 0, 0, false)
	R.move(s, 600, 600)
	check(#run(s, 0, 1.0) == 0, "followed from a 0,0 down")
	s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 0, 0)
	R.move(s, 9000, 100)
	check(#run(s, 0, 1.0) == 0, "ordered to an invalid point")
	check(R.validPoint(1, 0, BOUNDS) and not R.validPoint(0, 0, BOUNDS) and not R.validPoint(100, -6000, BOUNDS), "validPoint")
end)

test("release stops", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	check(#run(s, 0, 0.3) == 1, "first order")
	R.up(s)
	R.move(s, 900, 100)
	check(#run(s, 0.35, 1.0) == 0, "ordered after release")
	check(not R.following(s), "still following")
end)

test("left click stops until the next right down", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	run(s, 0, 0.3)
	R.left(s)
	R.move(s, 900, 100)
	check(#run(s, 0.35, 1.0) == 0, "ordered after a left click")
end)

test("foreign order stops that unit, own order does not", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100, {HERO, PET})
	R.move(s, 400, 100)
	local issued = run(s, 0, 0.3)
	check(#issued == 2, "both ordered: " .. #issued)
	check(R.following(s), "own orders stopped following")
	R.order(s, 0.35, HERO, "other", 0, 0, false)
	R.move(s, 900, 100)
	local after = run(s, 0.40, 0.60)
	check(#after == 1 and after[1].unit == PET, "hero kept following after a foreign order")
	R.order(s, 0.65, PET, "widget", 0, 0, false)
	check(not R.following(s), "following without units")
end)

test("own order flagged by the glue is ignored", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	R.tick(s, 0.25)
	R.order(s, 0.25, HERO, "ground", 400.4, 100, true)
	check(R.following(s), "own flagged order stopped following")
	R.order(s, 0.3, HERO, "ground", 123, 456, false)
	check(R.following(s), "foreign move stopped following")
end)

test("cast pauses and resumes", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	local casting = true
	local function paused(u) return u == HERO and casting end
	R.move(s, 400, 100)
	check(#run(s, 0, 1.0, paused) == 0, "ordered during a cast")
	check(R.following(s), "cast ended following")
	casting = false
	local issued = run(s, 1.05, 1.05, paused)
	check(#issued == 1 and issued[1].x == 400, "no order after the cast")
end)

test("toggle off", function()
	local s = R.new(BOUNDS)
	R.setEnabled(s, false)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	check(#run(s, 0, 1.0) == 0, "followed while off")
	R.up(s)
	R.setEnabled(s, true)
	groundClick(s, 2, 100, 100)
	R.move(s, 400, 100)
	check(#run(s, 2, 2.3) == 1, "did not follow after turning back on")
	R.setEnabled(s, false)
	R.move(s, 900, 100)
	check(#run(s, 2.35, 3) == 0, "followed after turning off mid-hold")
end)

test("lost unit (death, deselect) stops it", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100, {HERO, PET})
	run(s, 0, 0.3)
	R.lost(s, HERO)
	R.move(s, 400, 100)
	local issued = run(s, 0.35, 0.5)
	check(#issued == 1 and issued[1].unit == PET, "lost hero still ordered")
	R.lost(s, PET)
	check(not R.following(s), "following without units")
end)

test("order of an unrelated unit before the window does not follow", function()
	local s = R.new(BOUNDS)
	R.down(s, 0, 100, 100)
	R.order(s, T.CLICK_WINDOW + 0.1, FOE, "ground", 100, 100, false)
	R.move(s, 400, 100)
	check(#run(s, 0.7, 1.2) == 0, "late ground order adopted")
end)

local function runArrows(s, from, to, step)
	local arrows = {}
	local now = from
	while now <= to + 1e-9 do
		if step ~= nil then
			step(now)
		end
		local orders, arrow = R.tick(s, now)
		for _, o in ipairs(orders) do
			R.order(s, now, o.unit, "ground", o.x, o.y, false)
		end
		if arrow ~= nil then
			arrows[#arrows + 1] = {x = arrow.x, y = arrow.y, at = now}
		end
		now = now + T.TICK
	end
	return arrows
end

test("arrows: first follow order marks, then at most one per gap", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	local first = runArrows(s, 0, T.DELAY)
	check(#first == 1 and first[1].x == 400 and first[1].at >= T.DELAY - 1e-6, "first follow order not marked")
	local x = 400
	local arrows = runArrows(s, T.DELAY + T.TICK, T.DELAY + 1.5, function()
		x = x + 30
		R.move(s, x, 100)
	end)
	check(#arrows >= 3, "too few arrows while dragging: " .. #arrows)
	local last = first[1].at
	for _, a in ipairs(arrows) do
		check(a.at - last >= T.ARROW_GAP - 1e-6, "arrow inside the gap at " .. a.at)
		last = a.at
	end
end)

test("arrows: an order inside the gap is not marked, the next one after it is", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	check(#runArrows(s, 0, T.DELAY) == 1, "first")
	R.move(s, 600, 100)
	local _, arrow = R.tick(s, T.DELAY + T.REPEAT)
	check(arrow == nil, "marked inside the gap")
	R.move(s, 800, 100)
	local orders
	orders, arrow = R.tick(s, T.DELAY + 2 * T.REPEAT)
	check(#orders == 1 and arrow == nil, "second order inside the gap")
	R.move(s, 1000, 100)
	orders, arrow = R.tick(s, T.DELAY + T.ARROW_GAP)
	check(#orders == 1 and arrow ~= nil and arrow.x == 1000, "order after the gap not marked")
end)

test("arrows: a stopped cursor gets one final mark and no more", function()
	local s = R.new(BOUNDS)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	runArrows(s, 0, T.DELAY)
	R.move(s, 700, 100)
	local arrows = runArrows(s, T.DELAY + T.REPEAT, T.DELAY + 2.0)
	check(#arrows == 1, "final marks: " .. #arrows)
	check(arrows[1].x == 700 and arrows[1].at >= T.DELAY + T.ARROW_GAP - 1e-6, "final mark point or time")
end)

test("arrows: none while off, after release or after a left click", function()
	local s = R.new(BOUNDS)
	R.setEnabled(s, false)
	groundClick(s, 0, 100, 100)
	R.move(s, 400, 100)
	check(#runArrows(s, 0, 1.0) == 0, "arrow while off")
	R.up(s)
	R.setEnabled(s, true)
	groundClick(s, 2, 100, 100)
	R.move(s, 400, 100)
	check(#runArrows(s, 2, 2 + T.DELAY) == 1, "first arrow after turning back on")
	R.move(s, 700, 100)
	R.tick(s, 2 + T.DELAY + T.REPEAT)
	R.up(s)
	check(#runArrows(s, 2.5, 4) == 0, "pending arrow shown after release")
	groundClick(s, 5, 100, 100)
	R.move(s, 400, 100)
	check(#runArrows(s, 5, 5 + T.DELAY) == 1, "new hold not marked at once")
	R.move(s, 700, 100)
	R.tick(s, 5 + T.DELAY + T.REPEAT)
	R.setEnabled(s, false)
	check(#runArrows(s, 5.5, 7) == 0, "pending arrow shown after turning off")
	R.setEnabled(s, true)
	groundClick(s, 8, 100, 100)
	R.move(s, 400, 100)
	runArrows(s, 8, 8 + T.DELAY)
	R.move(s, 700, 100)
	R.tick(s, 8 + T.DELAY + T.REPEAT)
	R.left(s)
	check(#runArrows(s, 8.5, 10) == 0, "pending arrow shown after a left click")
end)

print("hold_move: " .. passed .. " tests passed")

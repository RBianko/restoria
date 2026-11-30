dofile(arg[1] .. "/src/core/boss_geo.lua")

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 1e-6)
end

local function firstRandom(lo, hi) return lo end
local function lastRandom(lo, hi) return hi end

check(near(BossGeo.dist(0, 0, 3, 4), 5), "dist")
local px, py = BossGeo.polar(10, 10, 100, 90)
check(near(px, 10) and near(py, 110), "polar")
check(near(BossGeo.angleDiff(350, 10), 20) and near(BossGeo.angleDiff(10, 350), 20) and near(BossGeo.angleDiff(90, 270), 180), "angle difference wraps")

check(near(BossGeo.distToSegment(5, 3, 0, 0, 10, 0), 3), "distance to the middle of a segment")
check(near(BossGeo.distToSegment(-3, 4, 0, 0, 10, 0), 5), "distance past the start clamps to the start")
check(near(BossGeo.distToSegment(13, 4, 0, 0, 10, 0), 5), "distance past the end clamps to the end")
check(near(BossGeo.distToSegment(3, 4, 0, 0, 0, 0), 5), "a zero-length segment is a point")

check(BossGeo.inCone(300, 0, 0, 0, 0, 90, 450), "straight ahead is in the cone")
check(BossGeo.inCone(300, 290, 0, 0, 0, 90, 450), "44 degrees off is in a 90 degree cone")
check(not BossGeo.inCone(300, 320, 0, 0, 0, 90, 450), "47 degrees off is outside")
check(not BossGeo.inCone(-300, 0, 0, 0, 0, 90, 450), "behind is outside")
check(not BossGeo.inCone(460, 0, 0, 0, 0, 90, 450), "too far is outside")
check(BossGeo.inCone(0, 0, 0, 0, 0, 90, 450), "the origin is inside")
check(BossGeo.inCone(-300, 10, 0, 0, 175, 90, 450) and BossGeo.inCone(-300, -10, 0, 0, -175, 90, 450), "facing across 180 degrees")

local rx, ry = BossGeo.reach(0, 0, 900, 0, 25, function() return false end)
check(near(rx, 900) and near(ry, 0), "an open line is reached to its end")
rx, ry = BossGeo.reach(0, 0, 900, 0, 25, function(x) return x > 610 end)
check(near(rx, 600) and near(ry, 0), "the line stops at the last open sample before a wall: " .. rx)
rx, ry = BossGeo.reach(0, 0, 900, 0, 25, function(x) return x > 300 and x < 400 end)
check(near(rx, 300), "nothing past a wall is reached, even if open")
rx, ry = BossGeo.reach(10, 20, 10, 20, 25, function() return true end)
check(rx == 10 and ry == 20, "a zero-length line stays at its start")
rx, ry = BossGeo.reach(0, 0, 0, 40, 25, function() return true end)
check(rx == 0 and ry == 0, "a wall right away keeps the start")
rx, ry = BossGeo.reach(0, 0, 0, 40, 25, function(x, y) return false end)
check(near(ry, 40), "the last step is shortened to the end")

check(BossGeo.split(1000, 3) == 1000 / 3 and BossGeo.split(1000, 1) == 1000 and BossGeo.split(1000, 0) == 0, "split")

local ring = BossGeo.ringPoints(100, 200, 300, 60)
check(#ring == 32, "ring of radius 300 every 60: " .. #ring)
for _, p in ipairs(ring) do
	check(near(BossGeo.dist(100, 200, p.x, p.y), 300, 1e-6), "ring point on the circle")
end
check(#BossGeo.ringPoints(0, 0, 10, 60) == 8, "small rings keep 8 points")
local line = BossGeo.linePoints(0, 0, 100, 0, 5)
check(#line == 5 and near(line[1].x, 0) and near(line[5].x, 100) and near(line[3].x, 50), "line points include both ends")
local cone = BossGeo.conePoints(0, 0, 0, 90, 450, 5, 3)
check(#cone == 15, "cone points: rays x points")
for _, p in ipairs(cone) do
	check(BossGeo.inCone(p.x, p.y, 0, 0, 0, 90.001, 450.001), "cone point inside the cone")
end

local A, B, C, T = {name = "a"}, {name = "b"}, {name = "c"}, {name = "t"}
local function list(...)
	local result = {}
	for i, u in ipairs({...}) do
		result[i] = {unit = u, dist = i * 100}
	end
	return result
end
local picked = BossGeo.pick(list(T, A, B), {count = 2, avoid = T}, firstRandom)
check(#picked == 2 and picked[1] ~= T and picked[2] ~= T, "avoid keeps the target out while others are left")
picked = BossGeo.pick(list(T, A), {count = 2, avoid = T}, firstRandom)
check(#picked == 2 and picked[2] == T, "the target fills up when nobody else is left")
picked = BossGeo.pick(list(T), {count = 1, avoid = T, strict = true}, firstRandom)
check(#picked == 0, "strict never picks the target")
picked = BossGeo.pick(list(T), {count = 1, avoid = T}, firstRandom)
check(picked[1] == T, "a lone target is picked when not strict")
picked = BossGeo.pick(list(A, B, C), {count = 1, farthest = true}, firstRandom)
check(picked[1] == C, "farthest picks the largest distance")
picked = BossGeo.pick(list(A, B, C, T), {count = 1, avoid = T, farthest = true}, firstRandom)
check(picked[1] == C, "farthest skips the avoided unit even when it is farther")
check(#BossGeo.pick({}, {count = 2}, firstRandom) == 0, "no candidates, no picks")

check(BossGeo.pairCount(1) == 0 and BossGeo.pairCount(2) == 1 and BossGeo.pairCount(4) == 1 and BossGeo.pairCount(5) == 2 and BossGeo.pairCount(7) == 2, "pair counts")
local function hasUnit(pairs, u)
	for _, p in ipairs(pairs) do
		if p[1] == u or p[2] == u then
			return true
		end
	end
	return false
end
local D, E = {name = "d"}, {name = "e"}
for _, random in ipairs({firstRandom, lastRandom}) do
	local p = BossGeo.pickPairs({T, A, B}, T, random)
	check(#p == 1 and not hasUnit(p, T), "three heroes: one pair without the target")
	p = BossGeo.pickPairs({A, T}, T, random)
	check(#p == 1 and hasUnit(p, T) and hasUnit(p, A), "two heroes: the only pair includes the target")
	p = BossGeo.pickPairs({A, B, T, C}, T, random)
	check(#p == 1 and not hasUnit(p, T), "four heroes: one pair without the target")
	p = BossGeo.pickPairs({A, B, T, C, D}, T, random)
	check(#p == 2 and not hasUnit(p, T), "five heroes: two pairs without the target")
	p = BossGeo.pickPairs({A, B, C, D, E}, nil, random)
	check(#p == 2 and p[1][1] ~= p[1][2] and p[2][1] ~= p[1][1] and p[2][1] ~= p[1][2], "five heroes, no target: two distinct pairs")
	p = BossGeo.pickPairs({A}, nil, random)
	check(#p == 0, "one hero: no pair")
	p = BossGeo.pickPairs({A, B}, nil, random)
	check(#p == 1, "two heroes without a target: one pair")
end

check(BossGeo.product({}, "taken") == 1 and near(BossGeo.product({{taken = 1.25}, {taken = 1.2}}, "taken"), 1.5), "modifiers multiply")
local landed, left = BossGeo.absorb(300, 800)
check(landed == 0 and left == 500, "a shield absorbs a smaller hit whole")
landed, left = BossGeo.absorb(300, 100)
check(landed == 200 and left == 0, "a broken shield lets the rest through")
check(BossGeo.reflect(100, 0.5, 120, 300) == 50, "reflect half")
check(BossGeo.reflect(1000, 0.5, 120, 300) == 120, "reflect capped per hit")
check(BossGeo.reflect(1000, 0.5, 120, 60) == 60, "reflect capped by what is left of the total")
check(BossGeo.reflect(1000, 0.5, 120, -5) == 0, "nothing reflected past the total")

print("BOSS_GEO_OK")

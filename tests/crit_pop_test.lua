local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b, tolerance) return math.abs(a - b) < (tolerance or 1e-9) end

local now = 0
Clock = {now = function() return now end, fine = function() return now end}
local timers, started, paused = 0, 0, 0
local callback = nil
function CreateTimer() timers = timers + 1 return {} end
function TimerStart(t, period, periodic, fn) started, callback = started + 1, fn end
function PauseTimer() paused = paused + 1 end
local tags, texts, stops = {}, {}, {}
function CreateTextTagUnitBJ(text, u, z, size, r, g, b, transparency)
	tags[#tags + 1] = {text = text, unit = u, z = z, size = size, color = {r, g, b}}
	return tags[#tags]
end
function SetTextTagVelocityBJ(tag, speed, angle) tag.speed, tag.angle = speed, angle end
function SetTextTagVelocity(tag, x, y) stops[#stops + 1] = {tag = tag, x = x, y = y, at = now} end
function SetTextTagText(tag, text, height) texts[#texts + 1] = {tag = tag, text = text, height = height, at = now} end
function SetTextTagPermanent(tag, permanent) tag.permanent = permanent end
function SetTextTagLifespan(tag, t) tag.lifespan = t end
function SetTextTagFadepoint(tag, t) tag.fadepoint = t end
function TextTagSize2Height(size) return size * 0.023 / 10 end
local randoms = {}
function GetRandomReal(a, b) return table.remove(randoms, 1) or a end

dofile(root .. "/src/core/crit_pop.lua")
local C = CritPop.CURVE

-- The curve.
check(near(CritPop.scale(0), 0.6) and near(CritPop.scale(-1), 0.6), "starts at 0.6")
check(near(CritPop.scale(0.10), 1.35) and near(CritPop.scale(0.0999999), 1.35, 1e-4), "peaks at 1.35 at 0.10 s")
check(CritPop.scale(0.05) > 0.6 and CritPop.scale(0.05) < 1.35, "grows in between")
check(CritPop.scale(0.05) > (0.6 + 1.35) / 2, "grows fast first (ease out)")
check(near(CritPop.scale(0.15), (1.35 + 1.0) / 2), "settles linearly")
check(CritPop.scale(0.20) == 1.0 and CritPop.scale(0.9) == 1.0 and CritPop.scale(5) == 1.0, "final size from 0.20 s on")
local previous = CritPop.scale(0)
for i = 1, 10 do
	local s = CritPop.scale(i * 0.01)
	check(s > previous, "grows monotonically at " .. i * 0.01)
	previous = s
end
for i = 11, 20 do
	local s = CritPop.scale(i * 0.01)
	check(s < previous + 1e-12, "shrinks monotonically at " .. i * 0.01)
	previous = s
end
check(CritPop.alpha(0) == 1 and CritPop.alpha(0.9) == 1, "opaque until 0.9 s")
check(near(CritPop.alpha(1.1), 0.5) and CritPop.alpha(1.3) == 0 and CritPop.alpha(2) == 0, "fades out by 1.3 s")
check(C.endAt <= 2.0 and C.endAt <= 2.7, "a pop never lives longer than a floating number (2.0 s physical, 2.7 s magic and heal)")

-- Colours: the crit is the same family as its source's number, a little more accented, and never gold.
local function hsv(c)
	local r, g, b = c[1] / 100, c[2] / 100, c[3] / 100
	local max, min = math.max(r, g, b), math.min(r, g, b)
	local d = max - min
	local h = 0
	if d > 0 then
		if max == r then
			h = 60 * (((g - b) / d) % 6)
		elseif max == g then
			h = 60 * ((b - r) / d + 2)
		else
			h = 60 * ((r - g) / d + 4)
		end
	end
	return h, max > 0 and d / max or 0, max
end
local function luminance(c) return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3] end
local function hueGap(a, b) local d = math.abs(a - b) % 360 return math.min(d, 360 - d) end
check(select(1, CritPop.color("creep", false)) == 100 and select(2, CritPop.color("creep", false)) == 30, "normal colours unchanged: creep 100, 30, 30")
for source, normal in pairs({creep = {100, 30, 30}, unit = {90, 90, 90}, magic = {60, 60, 100}, heal = {5, 100, 10}}) do
	local n, c = CritPop.COLORS[source].normal, CritPop.COLORS[source].crit
	check(n[1] == normal[1] and n[2] == normal[2] and n[3] == normal[3], source .. ": normal colour unchanged")
	local nh, ns, nv = hsv(n)
	local ch, cs, cv = hsv(c)
	check(n[1] ~= c[1] or n[2] ~= c[2] or n[3] ~= c[3], source .. ": the crit colour differs")
	check(cs > ns or luminance(c) > luminance(n), source .. ": the crit is more saturated or brighter")
	if ns > 0 then
		check(hueGap(nh, ch) <= 20, source .. ": same family, hue " .. nh .. " vs " .. ch)
	else
		check(cs < 0.05 and cv > nv, source .. ": a grey number's crit is a brighter grey")
	end
	check(not (c[1] >= 90 and c[2] >= 60 and c[2] <= 90 and c[3] <= 20), source .. ": not gold")
end

-- A pop: one tag, the start size, only a sideways kick, no longer than its curve.
randoms = {-12}
local tag = CritPop.show("150", "u1", 12, "unit")
check(#tags == 1 and tag == tags[1] and tag.text == "150" and tag.unit == "u1" and tag.z == 0, "one tag at the overhead anchor")
check(near(tag.size, 12 * 0.6), "created at 0.6 of its size")
local r, g, b = CritPop.color("unit", true)
check(tag.color[1] == r and tag.color[2] == g and tag.color[3] == b, "in the crit colour")
check(tag.angle == 180 and near(tag.speed, 120), "moves 12 to the left over the growth")
check(tag.permanent == false and tag.lifespan == C.endAt and tag.fadepoint == C.fadeAt, "lifespan 1.3 s, fade from 0.9 s")
check(timers == 1 and started == 1 and CritPop.running() and CritPop.liveCount() == 1, "the shared timer runs")

now = 0.05
randoms = {20}
CritPop.show("+80", "u2", 15, "heal")
check(timers == 1 and started == 1 and CritPop.liveCount() == 2, "a second pop joins the running timer")
local height = TextTagSize2Height(12)
local function lastHeight(t)
	for i = #texts, 1, -1 do
		if texts[i].tag == t then
			return texts[i].height
		end
	end
end
now = 0.06
callback()
check(near(lastHeight(tag), height * CritPop.scale(0.06)), "the first pop at its own age")
check(near(lastHeight(tags[2]), TextTagSize2Height(15) * CritPop.scale(0.01)), "the second pop at its own age")
check(#stops == 0, "still moving while it grows")
now = 0.10
callback()
check(near(lastHeight(tag), height * 1.35), "peak")
check(#stops == 1 and stops[1].tag == tag and stops[1].x == 0 and stops[1].y == 0, "stops at the peak")
now = 0.20
callback()
check(near(lastHeight(tag), height) and CritPop.liveCount() == 1, "the first settles to its size and leaves")
check(CritPop.running() and paused == 0, "the timer keeps running for the second")
local count = #texts
now = 0.26
callback()
check(CritPop.liveCount() == 0 and not CritPop.running() and paused == 1, "the timer sleeps when no pop is live")
check(near(lastHeight(tags[2]), TextTagSize2Height(15)), "the second ends at its size")
check(#texts == count + 1, "a settled pop is not touched again")

randoms = {5}
CritPop.show("99", "u3", 15, "magic")
check(timers == 1 and started == 2 and CritPop.running(), "the next pop wakes the same timer")
check(tags[3].angle == 0 and near(tags[3].speed, 50), "moves 5 to the right")

print("CRIT_POP_OK")

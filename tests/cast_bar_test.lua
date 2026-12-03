local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 1e-9) end

local now = 0
local timers = {}
function CreateTimer() local t = {} timers[#timers + 1] = t return t end
function TimerStart(t, timeout, periodic, fn) t.at, t.every, t.fn, t.periodic, t.live = now + timeout, timeout, fn, periodic, true end
function PauseTimer(t) t.live = false end
function DestroyTimer(t) t.live = false end
local function advance(seconds)
	local stop = now + seconds
	while true do
		local next = nil
		for _, t in ipairs(timers) do
			if t.live and t.at <= stop + 1e-9 and (next == nil or t.at < next.at) then
				next = t
			end
		end
		if next == nil then
			break
		end
		now = next.at
		if next.periodic then
			next.at = next.at + next.every
		else
			next.live = false
		end
		next.fn()
	end
	now = stop
end
local function running()
	local n = 0
	for _, t in ipairs(timers) do
		if t.live then
			n = n + 1
		end
	end
	return n
end

Clock = {now = function() return now end}
function SafeCall(fn, ...) return fn(...) end
Damage = {onAfter = function() end}
Boss = {LINE_SIZE = 0.026, lineWidth = function(text) return #text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") * 20 end}

local tags = {}
local live = 0
function CreateTextTag() local t = {} tags[#tags + 1] = t live = live + 1 return t end
function DestroyTextTag(t) t.destroyed = true live = live - 1 end
function SetTextTagPermanent(t, v) t.permanent = v end
function SetTextTagText(t, text, size) t.text, t.size = text, size end
function SetTextTagPos(t, x, y, z) t.x, t.y, t.z = x, y, z end
function SetTextTagVisibility(t, v) t.visible = v end
function GetLocalPlayer() return 0 end
function IsUnitVisible(u, p) return u.unseen ~= true end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetUnitFlyHeight(u) return u.fly or 0 end
function GetUnitTypeId(u) return u.removed and 0 or 1 end
function UnitAlive(u) return u.alive end

dofile(root .. "/src/core/cast_bar.lua")
dofile(root .. "/src/core/cast.lua")

local bx, bz, lx, lz = CastBar.overheadPos(1000, 340, 100)
check(near(bx, 895) and near(bz, 255) and near(lx, 950) and near(lz, 220), "layout: " .. bx .. " " .. bz .. " " .. lx .. " " .. lz)
check(bz < 340 - 40 and lz < bz, "bar under the health bar, label under the bar")
check(CastBar.overheadText("Shockwave", 1.44) == "|cffffdc78Shockwave  1.4|r", "label: " .. CastBar.overheadText("Shockwave", 1.44))
check(CastBar.overheadText("Frost Breath", -0.2) == "|cffffdc78Frost Breath  0.0|r", "label never negative")
check(CastBar.tagText(0.5, "|cffff6a00", 20) == "|cffff6a00" .. string.rep("l", 10) .. "|r|cff8c8c8c" .. string.rep("l", 10) .. "|r", "half filled cells")
check(CastBar.tagText(CastBar.fill(0, 4, 1), "|cffff6a00") == "|cffff6a00" .. string.rep("l", 5) .. "|r|cff8c8c8c" .. string.rep("l", 15) .. "|r", "a quarter of 4 s")

local boss = {x = 100, y = 200, alive = true}
local bar = CastBar.overhead(boss, "Shockwave", 2.0, 340)
check(live == 2 and running() == 1, "two tags and the tick")
local cells, label = tags[1], tags[2]
check(cells.permanent and label.permanent and cells.visible and label.visible, "permanent, visible to a player who sees the unit")
check(near(cells.x, 100 - 105) and near(cells.z, 255) and cells.size == 0.018, "cells placed")
check(label.text == "|cffffdc78Shockwave  2.0|r" and near(label.z, 220), "label placed: " .. tostring(label.text))
local seen = CastBar.overheadOf(boss)
check(seen.label == "Shockwave" and near(seen.remaining, 2.0) and seen.tag and seen.labelTag, "state for tests")

advance(1.0)
check(label.text == "|cffffdc78Shockwave  1.0|r", "countdown: " .. label.text)
check(cells.text:find(string.rep("l", 10), 1, true) == 11, "half the cells filled after 1 of 2 s")
boss.x = 500
boss.unseen = true
advance(0.05)
check(near(cells.x, 500 - 105) and not cells.visible and not label.visible, "follows the unit, hidden without vision")
boss.unseen = false

local again = CastBar.overhead(boss, "Frost Breath", 1.5, 340)
check(live == 2 and cells.destroyed and label.destroyed and CastBar.overheadCount() == 1, "a second bar replaces the first")
bar:cancel()
check(live == 2 and CastBar.overheadOf(boss).label == "Frost Breath", "cancelling the replaced bar leaves the new one")
advance(1.4)
check(CastBar.overheadOf(boss) ~= nil, "still up before the end")
advance(0.15)
check(CastBar.overheadOf(boss) == nil and live == 0 and running() == 0, "gone after its seconds, tick stopped")
again:cancel()

CastBar.overhead(boss, "Glacial Shatter", 8.0, 425)
CastBar.overhead({x = 0, y = 0, alive = true}, "Deadfall", 2.0)
check(live == 4 and CastBar.overheadCount() == 2, "one bar per unit")
local handle = CastBar.overhead(boss, "Glacial Shatter", 8.0, 425)
handle:cancel()
check(live == 2 and CastBar.overheadOf(boss) == nil, "cancel removes at once")
advance(2.1)
check(live == 0, "other unit's bar ended")

CastBar.overhead(boss, "Avalanche", 3.0, 425)
boss.alive = false
advance(0.05)
check(live == 0 and CastBar.overheadOf(boss) == nil, "gone when the unit dies")
boss.alive = true
CastBar.overhead(boss, "Avalanche", 3.0, 425)
boss.removed = true
advance(0.05)
check(live == 0 and running() == 0, "gone when the unit is removed")

print("CAST_BAR_OK")

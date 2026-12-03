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
local effects = {}
local liveEffects = 0
function AddSpecialEffect(path, x, y) local e = {path = path, x = x, y = y, alpha = 255} effects[#effects + 1] = e liveEffects = liveEffects + 1 return e end
function DestroyEffect(e) e.destroyed = true liveEffects = liveEffects - 1 end
function BlzSetSpecialEffectScale(e, s) e.scale = s end
function BlzSetSpecialEffectColor(e, r, g, b) e.color = {r, g, b} end
function BlzSetSpecialEffectTimeScale(e, s) e.timeScale = s end
function BlzSetSpecialEffectTime(e, t) e.time = t end
function BlzSetSpecialEffectAlpha(e, a) e.alpha = a end
function BlzSetSpecialEffectPosition(e, x, y, z) e.x, e.y, e.z = x, y, z end
function Location(x, y) return {x = x, y = y} end
function MoveLocation(l, x, y) l.x, l.y = x, y end
function GetLocationZ(l) return 30 end
function GetLocalPlayer() return 0 end
CAMERA_FIELD_TARGET_DISTANCE = 0
local distance = 1650
function GetCameraField(field) return distance end
function IsUnitVisible(u, p) return u.unseen ~= true end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetUnitFlyHeight(u) return u.fly or 0 end
function GetUnitTypeId(u) return u.removed and 0 or 1 end
function UnitAlive(u) return u.alive end

dofile(root .. "/src/core/cast_bar.lua")
dofile(root .. "/src/core/cast.lua")

local bx, bz, lx, lz = CastBar.overheadPos(1000, 340, 100)
check(near(bx, 984) and near(bz, 253) and near(lx, 934) and near(lz, 190), "layout: " .. bx .. " " .. bz .. " " .. lx .. " " .. lz)
local _, fz, flx, flz = CastBar.overheadPos(1000, 340, 100, 2500 / 1650)
check(fz < bz and flz < lz and near(296 - fz, (296 - bz) * 2500 / 1650), "gaps under the health bar grow with the camera distance")
check(near(flx, 984 - 50 * 2500 / 1650), "label centred under the bar at any distance")
check(CastBar.overheadText("Shockwave", 1.44) == "|cffffdc78Shockwave  1.4|r", "label: " .. CastBar.overheadText("Shockwave", 1.44))
check(CastBar.overheadText("Frost Breath", -0.2) == "|cffffdc78Frost Breath  0.0|r", "label never negative")
check(CastBar.shownTo(1, 2, true) and not CastBar.shownTo(1, 1, true) and not CastBar.shownTo(1, 2, false), "hero bar for other players who see the caster")
CastBar.TAG_FOR_OWNER = true
check(CastBar.shownTo(1, 1, true), "owner sees it when asked")
CastBar.TAG_FOR_OWNER = false

local boss = {x = 100, y = 200, alive = true}
local bar = CastBar.overhead(boss, "Shockwave", 2.0, 340)
local e, label = effects[#effects], tags[#tags]
check(liveEffects == 1 and live == 1 and running() == 1 and CastBar.barCount() == 1, "one bar effect, one label tag and the tick")
check(e.path == CastBar.BAR.path and near(e.scale, CastBar.BAR.scale) and e.timeScale == 0 and e.color[1] == 255, "effect set up frozen")
check(near(e.x, 84) and near(e.z, 30 + 253) and near(e.time, 0) and e.alpha == 255, "under the health bar: " .. e.x .. " " .. e.z)
check(label.permanent and label.visible and label.text == "|cffffdc78Shockwave  2.0|r" and near(label.z, 190), "label placed: " .. tostring(label.text))
local seen = CastBar.overheadOf(boss)
check(seen.label == "Shockwave" and near(seen.remaining, 2.0) and seen.effect and seen.labelTag and seen.height == 340, "state for tests")
distance = 2500
advance(1.0)
check(near(e.time, CastBar.BAR.time(0.5), 1e-6) and label.text == "|cffffdc78Shockwave  1.0|r", "fill and countdown: " .. e.time)
check(near(e.scale, CastBar.BAR.scale * (2500 / 1650) ^ 0.56), "scaled with the camera distance")
distance = 1650
boss.x = 500
boss.unseen = true
advance(0.05)
check(near(e.x, 484) and e.alpha == 0 and not label.visible, "follows the unit, hidden without vision")
boss.unseen = false

local again = CastBar.overhead(boss, "Frost Breath", 1.5, 340)
check(e.destroyed and e.alpha == 0 and label.destroyed and liveEffects == 1 and live == 1 and CastBar.overheadCount() == 1, "a second bar replaces the first, hidden before it goes")
bar:cancel()
check(liveEffects == 1 and CastBar.overheadOf(boss).label == "Frost Breath", "cancelling the replaced bar leaves the new one")
advance(1.4)
check(CastBar.overheadOf(boss) ~= nil, "still up before the end")
advance(0.15)
check(CastBar.overheadOf(boss) == nil and live == 0 and liveEffects == 0 and running() == 0, "gone after its seconds, tick stopped")
again:cancel()

CastBar.overhead(boss, "Glacial Shatter", 8.0, 425)
CastBar.overhead({x = 0, y = 0, alive = true}, "Deadfall", 2.0)
check(liveEffects == 2 and CastBar.overheadCount() == 2, "one bar per unit")
local handle = CastBar.overhead(boss, "Glacial Shatter", 8.0, 425)
handle:cancel()
check(liveEffects == 1 and CastBar.overheadOf(boss) == nil, "cancel removes at once")
advance(2.1)
check(liveEffects == 0 and live == 0, "other unit's bar ended")

CastBar.overhead(boss, "Avalanche", 3.0, 425)
boss.alive = false
advance(0.05)
check(liveEffects == 0 and CastBar.overheadOf(boss) == nil, "gone when the unit dies")
boss.alive = true
CastBar.overhead(boss, "Avalanche", 3.0, 425)
boss.removed = true
advance(0.05)
check(liveEffects == 0 and live == 0 and running() == 0 and CastBar.barCount() == 0, "gone when the unit is removed")

print("CAST_BAR_OK")

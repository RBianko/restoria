local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b, eps) return math.abs(a - b) <= (eps or 1e-9) end

function FourCC(s) return s end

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
			if t.live and t.at <= stop and (next == nil or t.at < next.at) then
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

Clock = {now = function() return now end, fine = function() return now end}
function SafeCall(fn, ...) return fn(...) end
local handlers = {}
Events = {onUnit = function(event, fn)
	handlers[event] = handlers[event] or {}
	table.insert(handlers[event], fn)
end}
local afterDamage = {}
Damage = {onAfter = function(fn) afterDamage[#afterDamage + 1] = fn end}
EVENT_PLAYER_UNIT_SPELL_EFFECT, EVENT_PLAYER_UNIT_SPELL_CHANNEL, EVENT_PLAYER_UNIT_SPELL_ENDCAST = "effect", "channel", "endcast"
UNIT_STATE_MANA = "mana"
ABILITY_RLF_CAST_RANGE, ABILITY_RLF_FOLLOW_THROUGH_TIME = "range", "follow"
PlayerUtils__OriginalHex = {[0] = "|cffff0303"}

local function unit(x, y, owner)
	return {x = x, y = y, alive = true, owner = owner or 0, mana = 500, cd = {}, levels = {}, orders = {}, follow = {}, cost = 40, range = 600}
end
local spell = {}
function GetSpellAbilityId() return spell.id end
function GetSpellTargetUnit() return spell.target end
function GetSpellTargetX() return spell.x end
function GetSpellTargetY() return spell.y end
function GetUnitAbilityLevel(u, id) return u.levels[id] or 0 end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function UnitAlive(u) return u.alive end
function IsUnitHidden(u) return u.hidden == true end
function IsUnitVisible(u) return u.unseen ~= true end
function GetOwningPlayer(u) return u.owner end
function GetPlayerId(p) return p end
function GetLocalPlayer() return 0 end
function IsUnitEnemy(a, p) return a.owner ~= p end
function GetUnitState(u) return u.mana end
function SetUnitState(u, _, v) u.mana = v end
function BlzGetUnitAbilityManaCost(u) return u.cost end
function BlzEndUnitAbilityCooldown(u, id) u.cd[id] = 0 end
function BlzStartUnitAbilityCooldown(u, id, t) u.cd[id] = t u.cdAt = u.cdAt or {} u.cdAt[id] = now end
function BlzGetUnitAbility(u, id) return {unit = u, id = id} end
function BlzGetAbilityRealLevelField(a, field) return a.unit.range end
function BlzSetAbilityRealLevelField(a, field, level, v) a.unit.follow[level] = v return true end
function IssueImmediateOrder(u, order) u.orders[#u.orders + 1] = order return true end
function GetObjectName(id) return "Name " .. id end
function GetUnitCurrentOrder(u) return u.order or 0 end
ORDER_stunned = 851973
local bars = 0
local lastBar = nil
function AddSpecialEffect(path) bars = bars + 1 lastBar = {path = path} return lastBar end
function DestroyEffect(e) bars = bars - 1 e.destroyed = true end
function BlzSetSpecialEffectScale(e, v) e.scale = v end
function BlzSetSpecialEffectColor() end
function BlzSetSpecialEffectTimeScale() end
function BlzSetSpecialEffectTime(e, t) e.time = t end
function BlzSetSpecialEffectAlpha(e, a) e.alpha = a end
function BlzSetSpecialEffectPosition(e, x, y, z) e.x, e.y, e.z = x, y, z end
function Location() return {} end
function MoveLocation() end
function GetLocationZ() return 0 end
function GetUnitFlyHeight() return 0 end
CAMERA_FIELD_TARGET_DISTANCE = 0
function GetCameraField() return 1650 end
local frames = {}
function BlzFrameSetVisible(f, v) f.visible = v end
function BlzFrameSetValue(f, v) f.value = v f.sets = (f.sets or 0) + 1 end
function BlzFrameSetText(f, v) f.text = v end
function BlzFrameSetTexture(f, v) f.texture = v end

Stats = {get = function(u, stat) return stat == "castingSpeed" and (u.castingSpeed or 0) or 0 end}
dofile(root .. "/src/core/spells.lua")
dofile(root .. "/src/core/cast_bar.lua")
dofile(root .. "/src/core/cast.lua")
dofile(root .. "/src/core/marks.lua")

local function fire(event, caster, id, target, x, y)
	spell.id, spell.target, spell.x, spell.y = id, target, x, y
	for _, fn in ipairs(handlers[event] or {}) do
		fn(caster)
	end
end

-- Pure parts.
local def = {id = "A3C1", castTime = 1.5}
check(near(Cast.timeFor(def, 1), 1.5), "plain time")
check(Cast.timeFor(def, 1, {instant = true}) == 0, "instant charge")
check(near(Cast.timeFor(def, 1, {factor = 0.8}), 1.2), "haste factor")
check(near(Cast.timeFor({castTime = {1.0, 1.5}}, 2), 1.5) and near(Cast.timeFor({castTime = {1.0, 1.5}}, 4), 1.5), "per level, last level carries on")
check(near(Cast.timeFor({castTime = function(level) return level * 0.5 end}, 3), 1.5), "function of the level")
check(near(Cast.timeFor(def, 1, {castingSpeed = 0.5}), 1.0) and near(Cast.timeFor(def, 1, {castingSpeed = 0}), 1.5), "casting speed divides by 1 + speed")
check(near(Cast.timeFor(def, 1, {castingSpeed = 0.5, factor = 0.8}), 0.8) and Cast.timeFor(def, 1, {castingSpeed = 1.0, instant = true}) == 0, "casting speed with a factor and an instant charge")
check(Cast.SPEED_CAP == nil and Cast.cappedSpeed == nil, "Casting Speed has no cap")
check(near(Cast.timeFor(def, 1, {castingSpeed = 1.0}), 0.75) and near(Cast.timeFor(def, 1, {castingSpeed = 2.0}), 0.5) and near(Cast.timeFor(def, 1, {castingSpeed = 3.0}), 0.375), "100 % halves the time, 200 % a third, 300 % a quarter")
check(near(Cast.timeFor(def, 1, {castingSpeed = 1.0, factor = 0.8}), 0.6) and near(Cast.timeFor(def, 1, {castingSpeed = -0.5}), 1.5), "speed above 50 % with a factor; a negative speed never lengthens the cast")
check(Cast.timeFor(def, 1, {castingSpeed = 1000}) > 0, "no Casting Speed makes a cast instant")
do
	local t = Cast.timeFor({castTime = 1.5, filler = true}, 1, {castingSpeed = 4.0})
	local s = {alive = true, now = 0.0625, deadline = t, cost = 10, mana = 10}
	check(near(t, 0.3) and near(Cast.fillerCooldown({filler = true}, t), 0.3) and Cast.step(s) == "tick", "a filler at 400 %: 0.3 s, its cooldown the same")
	s.now = 0.3125
	check(Cast.step(s) == "done", "a filler at 400 % lands on the first tick past its deadline")
end
check(near(Cast.fillerCooldown({filler = true}, 1.2), 1.2) and Cast.fillerCooldown({}, 1.2) == nil and Cast.fillerCooldown({filler = true}, 0) == nil, "a filler's cooldown is its own cast time")
dofile(root .. "/src/systems/stat_panel_rules.lua")
check(StatPanelRules.CASTING_SPEED_CAP == nil, "the stat panel has no Casting Speed cap")

do
	local lockNow = 0
	local store = SkillMarks.newStore(function() return lockNow end)
	local a, b, creep, other = {}, {}, {}, {}
	check(Cast.takeControl(a, creep, store), "first filler stun lands")
	lockNow = 2
	check(not Cast.takeControl(a, creep, store), "the same caster's filler within 10 s does not stun again")
	check(Cast.takeControl(b, creep, store), "another caster has his own lock")
	check(Cast.takeControl(a, other, store), "another target is free")
	lockNow = 9.9
	check(not Cast.takeControl(a, creep, store), "still locked just before 10 s")
	lockNow = 10.1
	check(Cast.takeControl(a, creep, store), "the lock runs out after 10 s")
	lockNow = 12
	check(not Cast.takeControl(a, creep, store), "and starts again with that stun")
	check(near(Cast.FILLER_CC_LOCK, 10), "lock 10 s")
end
Cast.TIME_SCALE = 0.1
check(near(Cast.timeFor(def, 1), 0.15), "time scale")
Cast.TIME_SCALE = 1.0

local base = {alive = true, now = 1.0, deadline = 2.0, moved2 = 0}
local function step(extra)
	local s = {}
	for k, v in pairs(base) do s[k] = v end
	for k, v in pairs(extra or {}) do s[k] = v end
	return Cast.step(s)
end
check(step() == "tick", "holding")
check(step({now = 2.0}) == "done", "deadline")
check(step({alive = false, now = 2.0}) == "died", "death first")
check(step({ended = true}) == "cancel", "end-cast before the deadline")
check(step({ended = true, now = 1.96}) == "done", "end-cast within a tick of the deadline")
check(step({moved2 = 51 * 51}) == "moved" and step({moved2 = 49 * 49}) == "tick", "displaced over 50")
local t = {target = {}, targetAlive = true, targetSeen = true, range = 600, distance2 = 0}
check(step(t) == "tick", "target in range")
t.targetAlive = false
check(step(t) == "lost", "target died")
t.targetAlive, t.targetSeen = true, false
check(step(t) == "lost", "target unseen")
t.targetSeen, t.distance2 = true, 901 * 901
check(step(t) == "range", "beyond range + 300")
t.distance2 = 899 * 899
check(step(t) == "tick", "inside range + 300")

check(step({cost = 40, mana = 39}) == "mana" and step({cost = 40, mana = 40}) == "tick", "below the cost fails, exactly the cost holds")
check(step({cost = 40, mana = 39.995}) == "tick" and step({cost = 40, mana = 39.98}) == "mana", "only float error is forgiven")
check(step({cost = 0, mana = 0}) == "tick" and step({mana = 0}) == "tick", "a free cast never checks mana")
check(step({now = 2.0, cost = 40, mana = 10}) == "mana", "at the deadline short mana fails instead of landing")
check(step({alive = false, cost = 40, mana = 0}) == "died", "death before mana")
check(step({moved2 = 51 * 51, cost = 40, mana = 10}) == "mana", "mana before movement")
check(step({ended = true, now = 1.96, cost = 40, mana = 10}) == "mana", "end-cast at the deadline with short mana")
check(step({ended = true, cost = 40, mana = 10}) == "cancel", "early end-cast stays a cancel")

for _, reason in ipairs({"cancel", "moved", "lost", "range", "script", "mana", "died"}) do
	local charge, cd = Cast.settle(reason)
	check(not charge and cd, reason .. ": no mana charged, cooldown back")
end
local charge, cd = Cast.settle("done")
check(charge and not cd, "a landed cast pays its mana and keeps the cooldown")
charge, cd = Cast.settle("removed")
check(not charge and not cd, "a removed caster pays nothing and keeps the cooldown")

local grants = {{codes = {A2S1 = true}, charges = 1, expires = 5}, {charges = 2}}
check(Cast.takeInstant(grants, "A2S1", 1) and #grants == 1, "matching charge used and dropped")
check(Cast.takeInstant(grants, "A2E1", 1) and grants[1].charges == 1, "any-code grant")
check(Cast.takeInstant(grants, "A2E1", 1) and #grants == 0 and not Cast.takeInstant(grants, "A2E1", 1), "charges run out")
check(not Cast.takeInstant({{charges = 1, expires = 5}}, "A2E1", 6), "expired")
check(not Cast.takeInstant(nil, "A2E1", 1), "no grants")

local pushedState = {started = 0, time = 1.5, deadline = 1.5}
check(near(Cast.pushed(pushedState, 0.5), 0.5) and near(Cast.pushed(pushedState, 0.5), 0.3) and near(Cast.pushed(pushedState, 0.5), 0), "pushback capped")

check(CastBar.fill(10, 12, 11) == 0.5 and CastBar.fill(10, 12, 9) == 0 and CastBar.fill(10, 12, 13) == 1 and CastBar.fill(10, 10, 10) == 1, "fill")
check(CastBar.label("Bolt", 0.72) == "Bolt  0.7" and CastBar.label("Bolt", -1) == "Bolt  0.0", "label")

-- Flow with fake natives.
local fx = {}
local fakeFrames = {bg = {}, track = {}, fg = {}, done = {}, failed = {}, border = {}, text = {}}
function BlzGetFrameByName() return {} end
function BlzGetOriginFrame() return {} end
local made = 0
function BlzCreateFrameByType() made = made + 1 return ({fakeFrames.bg, fakeFrames.track, fakeFrames.fg, fakeFrames.done, fakeFrames.failed, fakeFrames.border, fakeFrames.text})[made] end
function BlzFrameSetSize() end
function BlzFrameSetAbsPoint() end
function BlzFrameClearAllPoints() end
function BlzFrameSetMinMaxValue() end
function BlzFrameSetVertexColor() end
function BlzConvertColor() return 0 end
function BlzFrameSetTextAlignment() end
function BlzFrameSetFont() end
function BlzFrameSetEnable() end
local deindex = nil
function OnUnitDeindex(fn) deindex = fn end
Cast.init()
advance(0)
check(made == 7, "bar frames made at elapsed 0")

local effects = {}
local casts = {}
local events = {}
Spells.register("A3C1", function(caster, target, level, x, y)
	effects[#effects + 1] = {caster = caster, target = target, level = level, at = now}
end, {castTime = 1.0, label = "Bolt"})
Spells.register("A005", function() effects[#effects + 1] = {instant = true, at = now} end)
Spells.onCast(function(caster, id) casts[#casts + 1] = id end)
Cast.on(function(event, state, reason) events[#events + 1] = event .. ":" .. (reason or state.id) end)

local hero, foe = unit(0, 0, 0), unit(300, 0, 1)
hero.levels.A3C1, hero.levels.A005 = 1, 1

fire("effect", hero, "A005", foe, 0, 0)
check(#effects == 1 and effects[1].instant and casts[1] == "A005", "instant skill: handler and onCast at the effect")
fire("effect", hero, "A0XX", nil, 0, 0)
check(casts[2] == "A0XX", "onCast for every spell effect")

fire("channel", hero, "A3C1", foe)
check(near(hero.follow[0], 2.0), "hold set to cast time + 1 s at the channel event")
hero.mana = 460
fire("effect", hero, "A3C1", foe, 300, 0)
check(#effects == 1 and Cast.active(hero) ~= nil and events[#events] == "start:A3C1", "no effect at the start")
check(hero.mana == 500 and Cast.active(hero).owed, "the engine's charge goes back at the start")
check(fakeFrames.fg.visible and fakeFrames.text.text == "Bolt  1.0" and bars == 0, "bar shown, no bar over the caster")
local setsBefore = fakeFrames.fg.sets or 0
advance(0.5)
check(#effects == 1 and near(fakeFrames.fg.value, 50, 2), "half way: no effect, bar ~50: " .. tostring(fakeFrames.fg.value))
local draws = fakeFrames.fg.sets - setsBefore
check(draws >= 29 and draws <= 31, "the bar redraws at 60 per second: " .. draws .. " in 0.5 s")
check(hero.mana == 500, "mana untouched during the cast")
advance(0.55)
check(#effects == 2 and effects[2].target == foe and effects[2].level == 1, "effect after the deadline")
check(Cast.active(hero) == nil and hero.orders[#hero.orders] == "stop" and casts[3] == "A3C1", "hold stopped, onCast at the finish")
check(events[#events] == "finish:A3C1" and fakeFrames.done.visible and not fakeFrames.fg.visible and bars == 0 and lastBar == nil, "green flash, no bar over the caster")
fire("endcast", hero, "A3C1", foe)
check(events[#events] == "finish:A3C1" and hero.mana == 460, "the stop's end-cast is ignored, the cost charged once")
check(CastBar.drawCount() == 0, "the draw timer has nothing left")
advance(0.7)
check(fakeFrames.fg.visible == false and fakeFrames.done.visible == false and fakeFrames.border.visible == false, "bar hidden after the flash")

local function startCast()
	hero.cd.A3C1 = 10
	hero.mana = 460
	fire("channel", hero, "A3C1", foe)
	fire("effect", hero, "A3C1", foe, 300, 0)
end

startCast()
advance(0.3)
fire("endcast", hero, "A3C1", foe)
check(Cast.active(hero) == nil and hero.mana == 500 and hero.cd.A3C1 == 0 and events[#events] == "interrupt:cancel", "cancel: mana never left, cooldown back")
check(fakeFrames.text.text == "Interrupted" and fakeFrames.failed.visible and near(fakeFrames.failed.value, 30, 6), "red flash at the reached fill")
advance(2)
check(#effects == 2, "no effect after a cancel")

startCast()
advance(0.3)
hero.order = ORDER_stunned
local stunStops = #hero.orders
fire("endcast", hero, "A3C1", foe)
check(#hero.orders == stunStops, "no stop inside the end-cast")
advance(0.01)
check(hero.orders[#hero.orders] == "stop" and #hero.orders == stunStops + 1, "a stunned caster gets a stop so it does not re-cast after the stun")
hero.order = nil
advance(0.01)

startCast()
advance(0.3)
hero.alive = false
fire("endcast", hero, "A3C1", foe)
check(hero.mana == 500 and hero.cd.A3C1 == 0 and events[#events] == "interrupt:died", "death: no mana spent, cooldown back")
hero.alive = true

startCast()
local stops = #hero.orders
advance(0.2)
hero.x = 60
advance(0.1)
check(events[#events] == "interrupt:moved" and hero.mana == 500 and #hero.orders == stops + 1, "displaced: nothing charged, stop the hold")
hero.x = 0

startCast()
advance(0.2)
foe.alive = false
advance(0.1)
check(events[#events] == "interrupt:lost" and hero.mana == 500, "target died")
foe.alive = true

startCast()
advance(0.2)
foe.x = 1000
advance(0.1)
check(events[#events] == "interrupt:range", "target ran out of range")
foe.x = 300

startCast()
advance(0.3)
hero.mana = 30
stops = #hero.orders
advance(0.05)
check(Cast.active(hero) == nil and events[#events] == "interrupt:mana" and hero.mana == 30 and hero.cd.A3C1 == 0, "burned below the cost: fails at the next tick, nothing charged, cooldown back")
check(#hero.orders == stops + 1 and fakeFrames.failed.visible and fakeFrames.text.text == "Not enough mana", "the hold stops, red flash with its own text")
advance(1.0)
check(#effects == 2, "a failed cast lands nothing")

startCast()
advance(0.95)
hero.mana = 39
advance(0.1)
check(events[#events] == "interrupt:mana" and hero.mana == 39 and #effects == 2, "short on the deadline tick: fails rather than lands")

startCast()
advance(0.97)
hero.mana = 10
fire("endcast", hero, "A3C1", foe)
check(events[#events] == "interrupt:mana" and hero.mana == 10 and #effects == 2, "end-cast at the deadline with short mana fails")

hero.cd.A3C1 = 10
hero.mana = 0
fire("channel", hero, "A3C1", foe)
fire("effect", hero, "A3C1", foe, 300, 0)
check(hero.mana == 40, "exactly the cost: given back")
local exact = Cast.active(hero)
advance(1.05)
check(#effects == 3 and hero.mana == 0 and exact.charged == 40 and not exact.owed, "exactly the cost: lands and ends at 0")
check(events[#events] == "finish:A3C1", "exact cost finished")

hero.cost = 0
startCast()
check(hero.mana == 460 and not Cast.active(hero).owed, "a free cast gives nothing back")
hero.mana = 0
advance(1.05)
check(#effects == 4 and hero.mana == 0, "a free cast lands with no mana")
hero.cost = 40

hero.mana = 500
startCast()
check(hero.mana == 500, "given back")
advance(0.5)
hero.mana = 520
advance(0.55)
check(#effects == 5 and hero.mana == 480, "regeneration during the cast is kept")

Cast.grantInstant(hero, {codes = {"A3C1"}, charges = 1, duration = 5})
check(Cast.instantCharges(hero) == 1, "one charge")
local before = #effects
startCast()
check(#effects == before + 1 and Cast.active(hero) == nil and Cast.instantCharges(hero) == 0, "instant charge: effect at once")
check(hero.mana == 460, "instant charge: the engine's charge stands, nothing given back or charged again")
local orders = #hero.orders
advance(0.01)
check(#hero.orders == orders + 1 and hero.orders[#hero.orders] == "stop", "instant charge: hold stopped on a 0 s timer")
startCast()
check(Cast.active(hero) ~= nil, "next cast normal")
advance(1.1)
check(#effects == before + 2, "and finishes")

Cast.PUSHBACK = 0.5
startCast()
advance(0.5)
for _, fn in ipairs(afterDamage) do fn({source = foe, target = hero, amount = 10}) end
advance(0.6)
check(Cast.active(hero) ~= nil, "pushback delays the effect")
advance(0.5)
check(Cast.active(hero) == nil, "and it still lands")
Cast.PUSHBACK = 0

hero.castingSpeed = 1.0
local effectsBefore = #effects
startCast()
check(near(Cast.active(hero).time, 0.5) and near(hero.follow[0], 0.5 + 1.0), "casting speed +100 % halves the cast, hold follows")
check(fakeFrames.text.text == "Bolt  0.5", "the bar shows the shortened time: " .. tostring(fakeFrames.text.text))
advance(0.4)
check(#effects == effectsBefore, "no effect before the shortened deadline")
advance(0.15)
check(#effects == effectsBefore + 1 and Cast.active(hero) == nil, "the cast lands after 0.5 s")
check(hero.cd.A3C1 == 10, "the cooldown of a skill that is no filler is left alone")
hero.castingSpeed = nil
advance(1)

-- A filler restarts its cooldown to its own cast; the engine refuses the order while it runs.
Spells.register("A3F1", function(caster) effects[#effects + 1] = {filler = true, at = now} end, {castTime = 1.0, label = "Filler", filler = true})
local mage = unit(0, 0, 0)
mage.levels.A3F1 = 1
local function remaining(u, id)
	return math.max(0, (u.cd[id] or 0) - (now - ((u.cdAt or {})[id] or now)))
end
local begins = 0
Cast.on(function(event, s) if event == "start" and s.caster == mage then begins = begins + 1 end end)
local function press()
	if remaining(mage, "A3F1") > 0 then
		return false
	end
	mage.cd.A3F1, mage.cdAt = 9, mage.cdAt or {}
	mage.cdAt.A3F1 = now
	fire("channel", mage, "A3F1", foe)
	fire("effect", mage, "A3F1", foe, 300, 0)
	return true
end
local fillerHits = #effects
check(press() and begins == 1 and near(remaining(mage, "A3F1"), 1.0), "filler: the engine's 9 s cooldown becomes the 1.0 s cast")
local first = Cast.active(mage)
advance(0.4)
check(not press() and begins == 1 and Cast.active(mage) == first, "a press during the cast is refused and the cast goes on")
advance(0.65)
check(#effects == fillerHits + 1 and Cast.active(mage) == nil and remaining(mage, "A3F1") <= 0.05, "the filler lands with its cooldown over")
check(press() and begins == 2, "the next press starts the next cast at once")
advance(0.3)
fire("endcast", mage, "A3F1", foe)
check(events[#events] == "interrupt:cancel" and mage.cd.A3F1 == 0, "an interrupted filler gives the cooldown back")
mage.castingSpeed = 0.25
check(press() and near(remaining(mage, "A3F1"), 0.8) and near(Cast.active(mage).time, 0.8), "Casting Speed 25 %: cast and cooldown 0.8 s")
advance(0.85)
mage.castingSpeed = 4.0
fillerHits = #effects
check(press() and near(remaining(mage, "A3F1"), 0.2) and near(Cast.active(mage).time, 0.2), "Casting Speed 400 %: cast and cooldown 0.2 s")
advance(0.25)
check(#effects == fillerHits + 1 and Cast.active(mage) == nil and remaining(mage, "A3F1") <= 0.05, "the filler at 400 % lands with its cooldown over")
check(press() and near(remaining(mage, "A3F1"), 0.2), "and the next press starts at once")
mage.castingSpeed = nil
function GetIndexedUnit() return mage end
deindex()
check(Cast.active(mage) == nil and near(mage.cd.A3F1, 0.2), "a removed filler keeps its cooldown")
advance(1)

startCast()
local state = Cast.active(hero)
spell.id = nil
function GetIndexedUnit() return hero end
deindex()
check(Cast.active(hero) == nil and state.result == "removed" and bars == 0, "deindex drops the cast")

check(not pcall(Spells.register, "A3C1", function() end, {castTime = 1}), "duplicate cast skill rejected")
print("CAST_OK")

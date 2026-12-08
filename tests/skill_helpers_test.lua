local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
local function code(id) return string.pack(">I4", id) end
local function near(a, b) return math.abs(a - b) < 1e-6 end
local errors = {}
function SafeCall(f, ...)
	local ok, result = pcall(f, ...)
	if ok then return result end
	errors[#errors + 1] = result
end

local now = 0
local timers = {}
function CreateTimer() return {} end
function TimerStart(t, timeout, periodic, fn)
	t.timeout, t.periodic, t.fn, t.due, t.started = timeout, periodic, fn, now + timeout, now
	t.live = fn ~= nil
	timers[#timers + 1] = t
end
function TimerGetElapsed(t) return t.periodic and (now - t.started) % t.timeout or now - t.started end
function PauseTimer(t) t.live = false end
function DestroyTimer(t) t.live = false; t.destroyed = true end
local function advance(seconds)
	local stop = now + seconds
	while true do
		local nextTimer = nil
		for _, t in ipairs(timers) do
			if t.live and t.due <= stop + 1e-9 and (nextTimer == nil or t.due < nextTimer.due) then nextTimer = t end
		end
		if nextTimer == nil then break end
		now = nextTimer.due
		if nextTimer.periodic then nextTimer.due = now + nextTimer.timeout else nextTimer.live = false end
		nextTimer.fn()
	end
	now = stop
end

local deindex = {}
function OnUnitDeindex(fn) deindex[#deindex + 1] = fn end
local indexed
function GetIndexedUnit() return indexed end
local function removeUnit(u)
	u.removed = true
	indexed = u
	for _, fn in ipairs(deindex) do fn() end
end

local units = {}
local function unit(fields)
	fields.life = fields.life or 100
	fields.maxLife = fields.maxLife or 100
	fields.abilities = fields.abilities or {}
	units[#units + 1] = fields
	return fields
end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function SetUnitX(u, x) u.x = x end
function SetUnitY(u, y) u.y = y end
function UnitAlive(u) return not u.removed and u.life > 0.405 end
function GetUnitTypeId(u) return u.removed and 0 or 1 end
function GetOwningPlayer(u) return u.owner end
function IsUnitEnemy(u, p) return u.owner ~= p end
function IsUnitHidden(u) return false end
function IsUnitType(u, t) return u.types ~= nil and u.types[t] == true end
UNIT_TYPE_STRUCTURE, UNIT_TYPE_MAGIC_IMMUNE = "structure", "magic immune"
local enumOrder
function CreateGroup() return {} end
function GroupClear(g) for i = #g, 1, -1 do g[i] = nil end end
function GroupEnumUnitsInRange(g, x, y, r)
	for _, u in ipairs(enumOrder or units) do
		local dx, dy = u.x - x, u.y - y
		if not u.removed and dx * dx + dy * dy <= r * r then g[#g + 1] = u end
	end
end
local enumUnit
function ForGroup(g, fn) for _, u in ipairs(g) do enumUnit = u; fn() end end
function GetEnumUnit() return enumUnit end

dofile(root .. "/src/core/clock.lua")
dofile(root .. "/src/core/targets.lua")
dofile(root .. "/src/core/marks.lua")
dofile(root .. "/src/core/unit_deltas.lua")
dofile(root .. "/src/core/dash.lua")
dofile(root .. "/src/core/zones.lua")
dofile(root .. "/src/core/dummy_cast.lua")
dofile(root .. "/src/core/channel.lua")

local function names(list)
	local out = {}
	for i = 1, #list do out[i] = list[i].unit.name end
	return table.concat(out, ",")
end

-- Clock
local t0 = Clock.now()
advance(2.5)
assert(near(Clock.now() - t0, 2.5), "clock follows game time")
local f0 = Clock.fine()
advance(0.02)
assert(near(Clock.fine() - f0, 0.02), "fine clock follows game time")
advance(Clock.FINE_PERIOD * 2 + 3)
assert(near(Clock.fine() - f0, Clock.FINE_PERIOD * 2 + 3.02), "fine clock counts its periods")

-- Targets
local d2, t = Targets.segmentDistance2(5, 3, 0, 0, 10, 0)
assert(near(d2, 9) and near(t, 0.5), "point beside the middle of a segment")
d2, t = Targets.segmentDistance2(-4, 3, 0, 0, 10, 0)
assert(near(d2, 25) and t == 0, "point behind the start: distance to the start")
d2, t = Targets.segmentDistance2(13, 4, 0, 0, 10, 0)
assert(near(d2, 25) and t == 1, "point past the end")
assert(near(Targets.segmentDistance2(3, 4, 0, 0, 0, 0), 25), "zero-length segment")
local px, py = Targets.pointBefore(0, 0, 300, 400, 100)
assert(near(px, 240) and near(py, 320), "100 short of the target")
px, py = Targets.pointBefore(0, 0, 30, 40, 100)
assert(px == 0 and py == 0, "already closer than the gap")
assert(Targets.lowestShare({{unit = "a", life = 500, max = 1000}, {unit = "b", life = 300, max = 400}, {unit = "c", life = 200, max = 1000}}) == "c", "lowest life share wins")
assert(Targets.lowestShare({{unit = "a", life = 100, max = 100}, {unit = "b", life = 50, max = 50}}) == nil, "nobody injured: nil")
assert(Targets.lowestShare({{unit = "a", life = 40, max = 100}, {unit = "b", life = 20, max = 50}}) == "a", "tie keeps list order")

local me, foe = {id = 1}, {id = 2}
local caster = unit({name = "caster", x = 0, y = 0, owner = me})
local a = unit({name = "a", x = 300, y = 10, owner = foe})
local b = unit({name = "b", x = 100, y = -50, owner = foe})
local c = unit({name = "c", x = 600, y = 200, owner = foe})
local d = unit({name = "d", x = 700, y = 0, owner = foe, types = {structure = true}})
local friend = unit({name = "friend", x = 200, y = 0, owner = me})
local e = unit({name = "e", x = 300, y = -10, owner = foe})
assert(names(Targets.line(0, 0, 1000, 0, 100, Targets.enemiesOf(caster))) == "b,a,e", "line: enemies within 100, ordered along it, ties in enum order")
assert(names(Targets.line(0, 0, 1000, 0, 250, Targets.enemiesOf(caster))) == "b,a,e,c", "wider line takes c, not the structure")
assert(names(Targets.near(0, 0, 320, Targets.enemiesOf(caster))) == "b,a,e", "near: nearest first, equal distance keeps enum order")
assert(names(Targets.near(0, 0, 320, Targets.alliesOf(caster))) == "caster,friend", "allies include the caster")
enumOrder = {caster, e, a, b}
assert(names(Targets.near(0, 0, 320, Targets.enemiesOf(caster))) == "b,e,a", "tie order follows the enumeration")
enumOrder = nil
local lineD = Targets.line(0, 0, 1000, 0, 100, Targets.enemiesOf(caster))
assert(near(lineD[1].d, 100) and near(lineD[2].d, 300), "line d is the distance along it")

-- SkillMarks (pure store)
local clock = 0
local store = SkillMarks.newStore(function() return clock end)
local warden, seer, other = {name = "warden"}, {name = "seer"}, {name = "other"}
local target = {name = "target"}
store.add(target, "static", {owner = seer, max = 3, duration = 8})
store.add(target, "static", {owner = seer, max = 3, duration = 8})
assert(store.stacks(target, "static", seer) == 2, "stacks add")
store.add(target, "static", {owner = seer, stacks = 5, max = 3, duration = 8})
assert(store.stacks(target, "static", seer) == 3, "capped at max")
assert(store.stacks(target, "static", other) == 0, "other owners have none")
clock = 7
store.add(target, "static", {owner = seer, max = 3, duration = 8})
clock = 14
assert(store.stacks(target, "static", seer) == 3, "each add refreshes the expiry")
clock = 15.5
assert(store.stacks(target, "static", seer) == 0, "expired marks read as absent")
local expired = {}
store.add(target, "bound", {owner = warden, duration = 6, data = {reduction = 0.20}, onExpire = function(m) expired[#expired + 1] = m.owner.name .. ":" .. m.stacks end})
store.add(target, "bound", {owner = other, duration = 3, onExpire = function(m) expired[#expired + 1] = m.owner.name end})
local bound = store.get(target, "bound")
assert(bound.owner == warden and bound.data.reduction == 0.20, "get without owner: the oldest live mark, with its data")
clock = 19
assert(store.sweep() == 1 and table.concat(expired, " ") == "other", "sweep expires the short one, one mark left waiting")
assert(store.get(target, "bound") == bound, "the other one still there")
clock = 30
assert(store.sweep() == 0 and table.concat(expired, " ") == "other warden:1", "onExpire sees the stacks it had")
assert(store.get(target, "bound") == nil, "gone after expiry")
store.add(target, "brand", {owner = seer, data = {seen = {}}})
store.get(target, "brand").data.seen[warden] = true
assert(store.get(target, "brand").data.seen[warden], "data is kept between reads")
local stacks = store.consume(target, "brand", seer)
assert(stacks == 1 and store.get(target, "brand") == nil, "consume removes and returns the stacks")
assert(store.consume(target, "brand", seer) == 0, "consuming nothing")
store.add(target, "souls", {max = 3})
store.add(target, "souls", {max = 3})
clock = 1000
assert(store.stacks(target, "souls") == 2, "no duration: never expires")
store.clear(target)
assert(store.stacks(target, "souls") == 0, "clear drops every mark of the target")
local quick = {name = "quick"}
store.add(quick, "x", {duration = 1, onExpire = function() expired[#expired + 1] = "quick" end})
store.remove(quick, "x")
clock = 1002
store.sweep()
assert(expired[#expired] ~= "quick", "a removed mark never expires")

-- SkillMarks (game layer: timer sweep and deindex)
local victim = unit({name = "victim", x = 0, y = 0, owner = foe})
local fired = 0
SkillMarks.add(victim, "exposed", {owner = caster, duration = 6, onExpire = function() fired = fired + 1 end})
advance(5.9)
assert(SkillMarks.stacks(victim, "exposed") == 1 and fired == 0, "alive before 6 s")
advance(0.3)
assert(SkillMarks.stacks(victim, "exposed") == 0 and fired == 1, "expired and called back after 6 s")
SkillMarks.add(victim, "permanent", {})
removeUnit(victim)
assert(SkillMarks.stacks(victim, "permanent") == 0, "deindex clears the unit's marks")

-- UnitDeltas
local ledger = UnitDeltas.newLedger()
assert(ledger.set("A008", 4) == 4 and ledger.set("A008", 5) == 1 and ledger.set("trample", -4) == -4, "changes per source")
assert(ledger.total == 1 and ledger.get("A008") == 5, "total and per-source amounts")
assert(ledger.set("A008", 0) == -5 and ledger.get("A008") == 0 and ledger.total == -4, "0 takes the source back")
UNIT_RF_DEFENSE = "defense"
function BlzGetUnitRealField(u, f) assert(f == UNIT_RF_DEFENSE); return u.defense end
function BlzSetUnitRealField(u, f, v) assert(f == UNIT_RF_DEFENSE); u.defense = v end
function BlzGetUnitMaxHP(u) return u.maxLife end
function BlzSetUnitMaxHP(u, v) u.maxLife = v; if u.life > v then u.life = v end end
function GetWidgetLife(u) return u.life end
function SetWidgetLife(u, v) u.life = math.min(v, u.maxLife) end
local tank = unit({name = "tank", x = 0, y = 0, owner = me, defense = 10, life = 500, maxLife = 1000})
UnitDeltas.set(tank, "bulwark", "armor", 4.5)
tank.defense = tank.defense + 3
UnitDeltas.set(tank, "bulwark", "armor", 5)
assert(near(tank.defense, 18), "only the source's own change is applied (item armor kept)")
UnitDeltas.set(tank, "bulwark", "armor", 0)
assert(near(tank.defense, 13), "taking it back leaves the other +3")
UnitDeltas.set(tank, "bulwark", "maxLife", 60.4)
assert(tank.maxLife == 1060 and near(tank.life, 530), "max life +60, life keeps its share")
assert(UnitDeltas.get(tank, "bulwark", "maxLife") == 60, "integer field stores the rounded amount")
tank.maxLife = 1560
UnitDeltas.set(tank, "bulwark", "maxLife", 80)
assert(tank.maxLife == 1580, "recomputed on top of an item's +500")
local undo = UnitDeltas.timed(tank, "armor", -4, 6)
assert(near(tank.defense, 9) and near(UnitDeltas.total(tank, "armor"), -4), "timed shred applied")
UnitDeltas.timed(tank, "armor", -1, 3)
advance(3.1)
assert(near(tank.defense, 9), "the 3 s shred is back")
advance(3)
assert(near(tank.defense, 13), "the 6 s shred is back")
undo()
assert(near(tank.defense, 13), "undo after expiry does nothing")
UnitDeltas.timed(tank, "armor", -2, 5)
removeUnit(tank)
advance(6)
assert(near(tank.defense, 11) and UnitDeltas.total(tank, "armor") == 0, "a removed unit is not touched and its ledger is gone")

-- Dash (pure)
local path = Dash.path(0, 0, 300, 0, 0.3, 0.03)
assert(#path == 10 and near(path[10].x, 300) and near(path[1].x, 30) and near(path[10].f, 1), "10 steps, last on the target")
assert(near(Dash.arcHeight(0.5, 200), 200) and near(Dash.arcHeight(0, 200), 0) and near(Dash.arcHeight(1, 200), 0) and near(Dash.arcHeight(0.25, 200), 150), "arc")
local function wall(from, to) return function(x) return x < from or x > to end end
assert(Dash.stopIndex(path, wall(150, 200)) == 4, "stops before a thin wall with open ground behind it")
assert(Dash.stopIndex(path, wall(280, 1000)) == 9, "stops before the blocked end")
assert(Dash.stopIndex(path, wall(-1, 1000)) == 0, "blocked at once")
assert(Dash.stopIndex(path, function() return true end) == 10, "free way")
assert(Dash.stopIndex(path, wall(130, 140)) == 4, "samples between the points see a 10-wide blocker")
assert(Dash.stopIndex(path, wall(10, 20)) == 10 and Dash.stopIndex(path, wall(10, 20), 0, 0) == 0, "the start point opens the first segment")

-- Dash (game: stubs record what the unit did)
PATHING_TYPE_WALKABILITY = "walk"
local blocked = nil
function IsTerrainPathable(x, y) return blocked ~= nil and x >= blocked end
local itemBlocked = function() return false end
function CreateItem(id, x, y) return {x = x, y = y, visible = true} end
function Rect() return {} end
function MoveRectTo() end
function EnumItemsInRect() end
function IsItemVisible(it) return it.visible end
function SetItemVisible(it, v) it.visible = v end
function SetItemPosition(it, x, y) it.x, it.y = x + (itemBlocked(x) and 50 or 0), y end
function GetItemX(it) return it.x end
function GetItemY(it) return it.y end
function GetUnitFlyHeight(u) return u.height or 0 end
function SetUnitFlyHeight(u, h) u.height = h; u.peak = math.max(u.peak or 0, h) end
function UnitAddAbility(u, id) u.abilities[code(id)] = 1; return true end
function UnitRemoveAbility(u, id) u.abilities[code(id)] = nil; return true end
function SetUnitFacing(u, f) u.facing = f end
function BlzPauseUnitEx(u, flag) u.paused = flag end
function Atan2(y, x) return math.atan(y, x) end
bj_RADTODEG = 180 / math.pi
local runner = unit({name = "runner", x = 0, y = 0, owner = me})
local landed = nil
Dash.move(runner, 300, 0, {duration = 0.3, onLand = function(u, x, y, stopped) landed = {x = x, stopped = stopped} end})
assert(runner.paused and landed == nil, "paused while sliding")
advance(0.31)
assert(not runner.paused and near(runner.x, 300) and landed.stopped == false, "slide ends on the point")
blocked = 150
Dash.move(runner, 600, 0, {onLand = function(u, x, y, stopped) landed = {x = x, stopped = stopped} end})
advance(0.5)
assert(near(runner.x, 300) and landed.stopped and not runner.paused, "blocked at once: stays, unpaused, reports stopped")
runner.x = 0
Dash.move(runner, 300, 0, {duration = 0.3, onLand = function(u, x, y, stopped) landed = {x = x, stopped = stopped} end})
advance(0.5)
assert(near(runner.x, 120) and landed.stopped, "slide stops before unwalkable ground")
blocked = 280
runner.x = 0
Dash.move(runner, 400, 0, {duration = 0.3, height = 150, onLand = function(u, x, y, stopped) landed = {x = x, stopped = stopped} end})
advance(0.5)
assert(near(runner.x, 240) and landed.stopped and runner.height == 0 and runner.peak > 100, "arc lands before the blocked part, back on the ground: " .. runner.x)
assert(runner.abilities.Amrf == nil, "crow form trick leaves nothing behind")
blocked = nil
local thin = function(x) return x >= 150 and x <= 180 end
function IsTerrainPathable(x, y) return thin(x) end
runner.x, runner.peak = 0, 0
Dash.move(runner, 400, 0, {duration = 0.3, height = 150, onLand = function(u, x, y, stopped) landed = {x = x, stopped = stopped} end})
advance(0.5)
assert(near(runner.x, 120) and landed.stopped and runner.height == 0, "an arc does not cross a thin blocker with open ground behind it: " .. runner.x)
assert(near(runner.peak, 150), "the shortened arc still reaches its full height: " .. runner.peak)
function IsTerrainPathable(x, y) return blocked ~= nil and x >= blocked end
itemBlocked = function(x) return x >= 130 and x <= 140 end
runner.x, runner.peak = 0, 0
Dash.move(runner, 300, 0, {duration = 0.3, onLand = function(u, x, y, stopped) landed = {x = x, stopped = stopped} end})
advance(0.5)
assert(near(runner.x, 120) and landed.stopped, "a gate the terrain check misses stops the slide: " .. runner.x)
itemBlocked = function() return false end

-- Zones
assert(Zones.tickCount(6, 1) == 6 and Zones.tickCount(15, 1.5) == 10 and Zones.tickCount(4, 0.5) == 8, "tick counts")
assert(Zones.contains({x = 0, y = 0, radius = 250}, 150, 200) and not Zones.contains({x = 0, y = 0, radius = 250}, 200, 200), "contains")
function CreateUnit(p, id, x, y, f) return unit({name = "ward " .. code(id), owner = p, x = x, y = y, typeCode = code(id), facing = f}) end
function UnitApplyTimedLife(u, buff, d) u.timedLife = d end
function KillUnit(u) u.life = 0 end
function AddSpecialEffect(path, x, y) return {path = path} end
function DestroyEffect(e) e.destroyed = true end
bj_UNIT_FACING = 270
local ticks = {}
local ended = false
local zone = Zones.start({owner = caster, x = 0, y = 0, radius = 250, duration = 6, interval = 1, tag = "sanctuary",
	ward = "h0W1", effect = "x.mdl",
	onTick = function(z) ticks[#ticks + 1] = names(Zones.units(z, Targets.enemiesOf(caster))) end,
	onEnd = function() ended = true end})
assert(zone.ward.owner == me and zone.ward.timedLife > 6 and zone.ward.typeCode == "h0W1", "ward planted for the zone's life")
local inside = unit({name = "inside", x = 100, y = 0, owner = foe})
assert(Zones.covering(inside, "sanctuary") == zone and Zones.covering(inside, "banner") == nil, "covering by tag")
assert(Zones.covering(inside, "sanctuary", true) == nil, "allied-only skips an enemy inside")
assert(Zones.covering(caster, "sanctuary", true) == zone, "allied-only finds the owner's side")
advance(6.05)
assert(#ticks == 6 and ticks[1]:find("inside", 1, true), "6 ticks with the unit inside")
assert(ended and zone.effect == nil and zone.ward.life == 0 and Zones.covering(inside, "sanctuary") == nil, "ended: effect gone, ward killed, no longer covering")
local holder = unit({name = "holder", x = 0, y = 0, owner = me})
local follow = Zones.start({owner = caster, radius = 200, duration = 8, interval = 1, follow = holder, onTick = function(z) ticks[#ticks + 1] = z.x end})
ticks = {}
advance(2.05)
holder.x = 500
advance(1)
assert(ticks[3] == 500, "a following zone moves with its unit")
holder.life = 0
advance(1)
assert(follow.stopped and #ticks == 3, "and ends when it dies")
local early = Zones.start({owner = caster, x = 0, y = 0, radius = 100, duration = 15, interval = 1.5, ward = "h0W2"})
advance(3.1)
early.ward.life = 0
advance(1.5)
assert(early.stopped and early.ticks == 2, "a dead ward ends its zone")
BlzSetUnitBaseDamage = function(u, v, i) u.damage = v end
BlzSetUnitArmor = function(u, v) u.armor = v end
local treant = Zones.summon(me, "e0T1", 10, 20, 25, {life = 400 + 6 * 80, damage = 20 + 0.25 * 80, armor = 2})
assert(treant.maxLife == 880 and treant.life == 880 and treant.damage == 40 and treant.armor == 2 and treant.timedLife == 25, "scaled summon")

-- Channel
local base = {casterAlive = true, order = 852487, expected = 852487, target = {}, targetAlive = true, distance2 = 700 * 700, breakRange = 800}
local function with(change)
	local s = {}
	for k, v in pairs(base) do s[k] = v end
	for k, v in pairs(change) do s[k] = v end
	return Channel.step(s)
end
assert(with({}) == "tick", "channel holds")
assert(with({casterAlive = false}) == "died" and with({order = 0}) == "interrupted", "died, interrupted")
assert(with({targetAlive = false}) == "lost" and with({distance2 = 801 * 801}) == "range", "target lost, out of range")
assert(with({target = nil, targetAlive = false, order = 852487}) ~= nil and Channel.step({casterAlive = true, order = 1, expected = 1}) == "tick", "no target: only the order counts")
local orderNow = 852487
function GetUnitCurrentOrder(u) return orderNow end
local channeler = unit({name = "channeler", x = 0, y = 0, owner = me})
local drained = unit({name = "drained", x = 300, y = 0, owner = foe})
local tickCount, endReason = 0, nil
Channel.track(channeler, {interval = 0.5, ticks = 8, target = drained, breakRange = 800,
	onTick = function() tickCount = tickCount + 1 end, onEnd = function(n, reason) endReason = reason .. " " .. n end})
advance(4.05)
assert(tickCount == 8 and endReason == "done 8", "full channel: 8 ticks")
tickCount = 0
Channel.track(channeler, {interval = 0.5, ticks = 8, target = drained, breakRange = 800,
	onTick = function() tickCount = tickCount + 1 end, onEnd = function(n, reason) endReason = reason .. " " .. n end})
advance(1.6)
orderNow = 851972
advance(1)
assert(tickCount == 3 and endReason == "interrupted 3", "moving stops the ticks: " .. endReason)
orderNow = 852487
Channel.track(channeler, {interval = 0.5, ticks = 8, target = drained, breakRange = 800,
	onEnd = function(n, reason) endReason = reason .. " " .. n end})
advance(1.1)
drained.x = 900
advance(0.5)
assert(endReason == "range 2", "tether breaks beyond the range: " .. endReason)
Channel.track(channeler, {interval = 1, ticks = 5, onTick = function(n) return n < 2 end, onEnd = function(n, reason) endReason = reason .. " " .. n end})
advance(3)
assert(endReason == "stopped 2", "onTick false stops the channel")

-- DummyCast
local cast = {}
function SetUnitAbilityLevel(u, id, l) u.abilities[code(id)] = l end
function IssueTargetOrder(u, order, target) cast = {unit = u, order = order, target = target}; return true end
function IssuePointOrder(u, order, x, y) cast = {unit = u, order = order, x = x, y = y}; return true end
function IssueImmediateOrder(u, order) cast = {unit = u, order = order}; return true end
function BlzSetUnitAbilityManaCost(u, id, l, v) u.manaCost = u.manaCost or {}; u.manaCost[code(id) .. l] = v end
function BlzSetUnitAbilityCooldown(u, id, l, v) u.cooldown = u.cooldown or {}; u.cooldown[code(id) .. l] = v end
local sorcerer = unit({name = "sorcerer", x = 0, y = 0, owner = me})
local mob = unit({name = "mob", x = 0, y = 200, owner = foe})
local ok, dummy = DummyCast.target(sorcerer, "A0S1", 2, "thunderbolt", mob)
assert(ok and cast.unit == dummy and cast.target == mob and cast.order == "thunderbolt", "dummy ordered on the target")
assert(dummy.typeCode == "h01T" and dummy.owner == me and dummy.abilities.A0S1 == 2 and near(dummy.facing, 90), "dummy of the caster's owner, ability at level 2, facing the target")
assert(dummy.timedLife == DummyCast.LIFE, "dummy expires on its own")
assert(dummy.manaCost.A0S11 == 0 and dummy.cooldown.A0S11 == 0, "the cast level (index 1) costs no mana and has no cooldown")
ok, dummy = DummyCast.point(sorcerer, "A0S2", 1, "flamestrike", 100, 0)
assert(ok and cast.x == 100 and dummy.abilities.A0S2 == 1 and near(dummy.facing, 0), "point cast")
assert(dummy.manaCost.A0S20 == 0 and dummy.cooldown.A0S20 == 0, "level 1 is index 0")
ok, dummy = DummyCast.instant(sorcerer, "A0S3", 1, "stomp", 50, 60)
assert(ok and cast.order == "stomp" and dummy.x == 50 and dummy.y == 60, "instant cast at a point")

assert(#errors == 0, "callback errors: " .. table.concat(errors, "; "))
print("SKILL_HELPERS_OK")

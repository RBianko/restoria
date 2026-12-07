local now = 0
local timers = {}
local seq = 0

function CreateTimer()
	local t = {running = false}
	timers[#timers + 1] = t
	return t
end
function TimerStart(t, seconds, periodic, fn)
	seq = seq + 1
	t.at, t.interval, t.periodic, t.fn, t.running, t.seq, t.startedAt = now + seconds, seconds, periodic, fn, true, seq, now
end
function PauseTimer(t) t.running = false end
function DestroyTimer(t) t.running, t.destroyed = false, true end
function TimerGetElapsed(t) return now - t.startedAt end

local function advance(dt)
	local target = now + dt
	while true do
		local next = nil
		for _, t in ipairs(timers) do
			if t.running and t.at <= target and (next == nil or t.at < next.at or (t.at == next.at and t.seq < next.seq)) then
				next = t
			end
		end
		if next == nil then
			break
		end
		now = next.at
		if next.periodic then
			next.at = next.at + next.interval
		else
			next.running = false
		end
		if next.fn then
			next.fn()
		end
	end
	now = target
end

MAP_CONTROL_USER, MAP_CONTROL_COMPUTER = "user", "computer"
PLAYER_NEUTRAL_AGGRESSIVE = 12
UNIT_TYPE_HERO = "hero"
UNIT_STATE_LIFE, UNIT_STATE_MAX_LIFE, UNIT_STATE_MANA, UNIT_STATE_MAX_MANA = "life", "maxLife", "mana", "maxMana"
EVENT_PLAYER_UNIT_DEATH, EVENT_PLAYER_UNIT_ATTACKED = "death", "attacked"
bj_UNIT_FACING = 270

local players = {}
function Player(i)
	players[i] = players[i] or {id = i, controller = i < 12 and MAP_CONTROL_USER or MAP_CONTROL_COMPUTER}
	return players[i]
end
function GetPlayerController(p) return p.controller end
function FourCC(s) return s end
function GetLocalPlayer() return Player(0) end
function DisplayTimedTextToPlayer() end

local units = {}
function CreateUnit(owner, typeId, x, y, facing)
	local u = {owner = owner, typeId = typeId, x = x, y = y, facing = facing, life = 1000, maxLife = 1000, mana = 100, maxMana = 100}
	units[#units + 1] = u
	return u
end
function RemoveUnit(u) u.removed = true end
function GetUnitTypeId(u) return u.removed and 0 or u.typeId end
function UnitAlive(u) return u ~= nil and not u.removed and not u.dead end
function IsUnitType(u, t) return t == UNIT_TYPE_HERO and u.hero == true end
function GetOwningPlayer(u) return u.owner end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function BlzGetUnitZ(u) return 0 end
function SetUnitPosition(u, x, y) u.x, u.y = x, y end
function SetUnitFacing(u, f) u.facing = f end
function IssueImmediateOrder() return true end
function SetUnitInvulnerable() end
function UnitRemoveBuffs() end
function UnitRemoveAbility() return true end
function BlzGetUnitAbilityByIndex() return nil end
function GetUnitState(u, which) return u[which] end
function SetUnitState(u, which, value) u[which] = value end
function GetWidgetLife(u) return u.life end
function GetUnitDefaultMoveSpeed(u) return u.default or 300 end
function SetUnitMoveSpeed(u, s) u.speed = s end
function OnUnitDeindex() end
function BlzGetUnitMaxHP(u) return u.maxLife end

local scratchUnits = nil
function CreateGroup() return {} end
function GroupClear(g) for i = #g, 1, -1 do g[i] = nil end end
function GroupEnumUnitsInRange(g, x, y, r)
	for _, u in ipairs(units) do
		if not u.removed and (u.x - x) ^ 2 + (u.y - y) ^ 2 <= r * r then
			g[#g + 1] = u
		end
	end
end
function GroupEnumUnitsOfPlayer(g, p)
	for _, u in ipairs(units) do
		if not u.removed and u.owner == p then
			g[#g + 1] = u
		end
	end
end
local enumUnit = nil
function ForGroup(g, fn)
	for _, u in ipairs({table.unpack(g)}) do
		enumUnit = u
		fn()
	end
	enumUnit = nil
end
function GetEnumUnit() return enumUnit end
function GetRectCenterX(r) return (r.minX + r.maxX) / 2 end
function GetRectCenterY(r) return (r.minY + r.maxY) / 2 end

local randomCalls = 0
function GetRandomInt(lo, hi) randomCalls = randomCalls + 1 return lo end

local effects = {}
function AddSpecialEffect(model, x, y)
	local e = {model = model, x = x, y = y}
	effects[#effects + 1] = e
	return e
end
function BlzSetSpecialEffectScale(e, s) e.scale = s end
function BlzSetSpecialEffectAlpha(e, a) e.alpha = a end
function DestroyEffect(e) e.destroyed = (e.destroyed or 0) + 1 end
function BlzSetSpecialEffectPosition(e, x, y, z) e.x, e.y, e.moved = x, y, (e.moved or 0) + 1 end

local images = {}
function CreateImage(file, sx, sy, sz, x, y, z, ox, oy, oz, kind)
	local img = {file = file, size = sx, x = x, y = y, kind = kind}
	images[#images + 1] = img
	return img
end
function SetImageRenderAlways(img, flag) img.always = flag end
function SetImageConstantHeight() end
function SetImageColor(img, r, g, b, a) img.color = {r, g, b, a} end
function ShowImage(img, flag) img.shown = flag end
function DestroyImage(img) img.destroyed = (img.destroyed or 0) + 1 end

local bolts = {}
function AddLightningEx(code, check, x1, y1, z1, x2, y2, z2)
	local b = {code = code, x1 = x1, y1 = y1, x2 = x2, y2 = y2, moves = 0}
	bolts[#bolts + 1] = b
	return b
end
function MoveLightningEx(b, check, x1, y1, z1, x2, y2, z2)
	b.x1, b.y1, b.x2, b.y2, b.moves = x1, y1, x2, y2, b.moves + 1
	return true
end
function DestroyLightning(b) b.destroyed = (b.destroyed or 0) + 1 return true end
function Location(x, y) return {x = x, y = y} end
function MoveLocation(l, x, y) l.x, l.y = x, y end
function GetLocationZ() return 0 end

local tags = {}
function CreateTextTag() local t = {} tags[#tags + 1] = t return t end
function SetTextTagText(t, s, size) t.text = s end
function SetTextTagPosUnit(t, u, z) t.unit = u end
function SetTextTagPermanent() end
function SetTextTagVisibility() end
function DestroyTextTag(t) t.destroyed = (t.destroyed or 0) + 1 end

local bars = {}
CastBar = {overhead = function(unit, label, seconds, height)
	local b = {unit = unit, label = label, seconds = seconds, height = height, cancelled = 0}
	function b:cancel() self.cancelled = self.cancelled + 1 end
	bars[#bars + 1] = b
	return b
end}

local pauseCalls = {}
function BlzPauseUnitEx(u, flag)
	pauseCalls[#pauseCalls + 1] = flag
	u.paused = flag
end

local errors = {}
dofile(arg[1] .. "/src/core/safe_callbacks.lua")
LuaErrorHook = function(message) errors[#errors + 1] = message end

local deathHandlers, attackHandlers = {}, {}
Events = {onUnit = function(event, fn)
	local list = event == EVENT_PLAYER_UNIT_DEATH and deathHandlers or attackHandlers
	list[#list + 1] = fn
end}
local beforeHandlers, afterHandlers, dealt = {}, {}, {}
Damage = {ELEMENTAL = "elemental", PHYSICAL = "physical"}
function Damage.onBefore(fn) beforeHandlers[#beforeHandlers + 1] = fn end
function Damage.onAfter(fn) afterHandlers[#afterHandlers + 1] = fn end
local function hit(source, target, amount)
	local event = {source = source, target = target, amount = amount}
	for _, fn in ipairs(beforeHandlers) do fn(event) end
	for _, fn in ipairs(afterHandlers) do fn(event) end
	target.life = target.life - event.amount
	return event.amount
end
function Damage.deal(source, target, amount, kind)
	dealt[#dealt + 1] = {source = source, target = target, amount = amount, kind = kind}
end

dofile(arg[1] .. "/src/core/difficulty.lua")
dofile(arg[1] .. "/src/core/boss.lua")
dofile(arg[1] .. "/src/core/boss_geo.lua")
dofile(arg[1] .. "/src/core/unit_deltas.lua")
dofile(arg[1] .. "/src/core/boss_fx.lua")

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local function near(a, b) return math.abs(a - b) < 1e-6 end

local AGGRO, USER = Player(PLAYER_NEUTRAL_AGGRESSIVE), Player(0)
gg_rct_OgreHome = {minX = -100, minY = -100, maxX = 100, maxY = 100}
local ogre = CreateUnit(AGGRO, "n0O1", 0, 0, 0)
local tank = CreateUnit(USER, "H001", 100, 0, 0)
tank.hero, tank.maxLife, tank.life = true, 2000, 2000
local mage = CreateUnit(Player(1), "H001", 0, 600, 0)
mage.hero, mage.maxLife, mage.life = true, 800, 800
local far = CreateUnit(Player(2), "H001", 3000, 0, 0)
far.hero = true
local pet = CreateUnit(USER, "U002", 50, 50, 0)
pet.hero = true

local events = {}
Boss.define{id = "ogre", type = "n0O1", home = "gg_rct_OgreHome", leash = {radius = 1500, after = 10}}
Boss.onEvent(function(e) events[#events + 1] = e end)
Boss.init()
local def = Boss.get("ogre")
hit(tank, ogre, 10)
local fight = def.fight
check(fight ~= nil, "fight started")

local inRange = Boss.heroesIn(0, 0, 1400)
check(#inRange == 2, "heroesIn lists living user heroes in range, pets excluded: " .. #inRange)
check(#Boss.heroesIn(0, 0, 1400, tank) == 1, "heroesIn skips the ignored unit")
for _, fn in ipairs(attackHandlers) do
	local GetAttackerSaved = GetAttacker
	GetAttacker = function() return ogre end
	fn(tank)
	GetAttacker = GetAttackerSaved
end
check(fight.target == tank, "target tracked")
local add = fight:spawn("nadd", 0, 0)
check(Boss.fightOf(ogre) == fight and Boss.fightOf(add) == fight, "fightOf: the boss and its tracked add")
check(Boss.fightOf(tank) == nil, "fightOf: other units have no fight")
local picked = Boss.pickHeroes(fight, {avoidTarget = true})
check(#picked == 1 and picked[1] == mage, "pickHeroes avoids the target")
picked = Boss.pickHeroes(fight, {count = 2, avoidTarget = true})
check(#picked == 2 and picked[2] == tank, "pickHeroes fills up with the target")
picked = Boss.pickHeroes(fight, {count = 1, farthest = true})
check(picked[1] == mage, "pickHeroes farthest")
check(#Boss.pickHeroes(fight, {count = 3, range = 5000}) == 3, "range option")

Boss.LANDED = 0.80
local struck = Boss.hit(fight, {tank, mage}, 0.45, "blast")
check(#struck == 2 and #dealt == 2, "hit deals to every living hero")
check(near(dealt[1].amount, 0.45 * 2000 / 0.80) and dealt[1].kind == Damage.ELEMENTAL and dealt[1].source == ogre, "hit is a share of max HP over the landed ratio, elemental, from the boss")
check(near(dealt[2].amount, 0.45 * 800 / 0.80), "share follows each hero's own max HP")
check(events[#events].what == "blast_hit" and events[#events].data.count == 2, "hit emits <what>_hit with the count")
local shooter = CreateUnit(AGGRO, "nass", 500, 500, 0)
mage.dead = true
Boss.hitFlat(fight, {tank, mage}, 333, nil, shooter)
check(#dealt == 3 and near(dealt[3].amount, 333 / 0.80) and dealt[3].source == shooter, "hitFlat skips dead heroes and takes a source")
check(events[#events].what == "blast_hit", "what = nil emits nothing")
mage.dead = false
Boss.LANDED = 1.00

local holdA = fight:pause(ogre, 2)
local holdB = fight:pause(ogre, 5)
check(#pauseCalls == 1 and pauseCalls[1] == true and BossFx.paused(ogre), "two holds pause once")
advance(2)
check(#pauseCalls == 1 and BossFx.paused(ogre), "still held after the first release")
advance(3)
check(#pauseCalls == 2 and pauseCalls[2] == false and not BossFx.paused(ogre), "released after the last hold")
holdA:remove()
check(#pauseCalls == 2, "a released hold is not released twice")

local m1 = fight:modifier{unit = ogre, taken = 1.25, seconds = 6}
fight:modifier{unit = ogre, taken = 1.20}
check(near(hit(tank, ogre, 100), 150) and near(BossFx.taken(ogre), 1.5), "modifiers multiply damage taken")
check(near(hit(tank, tank, 100), 100), "other units are not modified")
advance(6)
check(near(hit(tank, ogre, 100), 120) and m1.gone, "a timed modifier expires")

local broke = 0
local shield = fight:shield{unit = mage, amount = 800, onBreak = function() broke = broke + 1 end}
check(hit(ogre, mage, 300) == 0 and shield.left == 500 and BossFx.shieldLeft(mage) == 500, "a shield absorbs the hit")
check(hit(ogre, mage, 600) == 100 and shield.gone, "a broken shield lets the rest through and is gone")
check(broke == 0, "onBreak waits for the 0 s timer")
advance(0)
check(broke == 1, "onBreak ran once")
check(hit(ogre, mage, 50) == 50, "no shield left")
mage.life = 800

local beam = fight:lightning("SPLK", tank, BossFx.point(300, 400))
check(BossFx.live("lightning") == 1 and bolts[1].x1 == 100 and bolts[1].x2 == 300, "lightning between a unit and a point")
tank.x = 150
advance(0.1)
check(bolts[1].x1 == 150 and bolts[1].moves >= 1, "the beam follows its unit")
beam:remove()
beam:remove()
check(bolts[1].destroyed == 1 and BossFx.live("lightning") == 0, "a removed beam is destroyed once")
local moves = bolts[1].moves
advance(0.3)
check(bolts[1].moves == moves, "a removed beam is not moved")
tank.x = 100

check(BossFx.USE_IMAGES == true, "circles are images by default")
BossFx.USE_IMAGES = false
local ring = BossFx.circle(fight, 0, 0, 300, 2, "red")
check(#ring.effects == 32 and BossFx.live("mark") == 1, "effect ring of radius 300")
advance(2)
check(ring.gone and ring.effects[1].destroyed == 1 and ring.effects[1].alpha == 0, "a timed ring is removed silently")
BossFx.USE_IMAGES = true
local disc = BossFx.circle(fight, 50, 60, 280, nil, "white")
check(disc.image ~= nil and math.abs(disc.image.size - 560 * BossFx.IMAGE_SCALE) < 0.01 and math.abs(disc.image.x - (50 - 280 * BossFx.IMAGE_SCALE)) < 0.01 and disc.image.shown and disc.image.always and disc.image.kind == 2 and #disc.effects == 0, "image circle sized so its ring meets the radius")
BossFx.USE_IMAGES = false
local line = BossFx.line(fight, 0, 0, 600, 0, nil, "red")
check(#line.effects == 11, "line every 60: " .. #line.effects)
local cone = BossFx.cone(fight, 0, 0, 0, 90, 450, nil, "white")
check(#cone.effects == 15, "cone 5 rays x 3")

local trail = BossFx.line(fight, 0, 0, 700, 0, nil, "white", 8)
BossFx.moveLine(trail, 0, 0, 0, 350)
check(#trail.effects == 8 and near(trail.effects[8].y, 350) and near(trail.effects[8].x, 0) and near(trail.effects[1].y, 0) and near(trail.effects[5].y, 200), "moveLine spreads the same effects over the new segment")
trail:remove()
BossFx.moveLine(trail, 0, 0, 0, 999)
check(near(trail.effects[8].y, 350), "a removed line is not moved")

tank.default = 320
local slowA = fight:slow{unit = tank, by = 0.40, seconds = 3}
check(near(tank.speed, 192) and BossFx.slowed(tank) and BossFx.live("slow") == 1, "a slow cuts move speed by its share")
local slowB = fight:slow{unit = tank, by = 0.50}
check(near(tank.speed, 96), "two slows multiply")
advance(3)
check(slowA.gone and near(tank.speed, 160), "an expired slow leaves the other")
slowB:remove()
check(near(tank.speed, 320) and not BossFx.slowed(tank) and BossFx.live("slow") == 0, "the default speed comes back")

local count = 0
local tag = fight:textTag(ogre, function()
	count = count + 1
	return "ICE " .. count
end, 0.2, 1)
check(tags[1].text == "ICE 1" and tags[1].unit == ogre, "text tag shows over the unit")
advance(0.4)
check(tags[1].text == "ICE 3", "text tag refreshes: " .. tostring(tags[1].text))
advance(0.6)
check(tag.gone and tags[1].destroyed == 1, "timed text tag destroyed")
local frozen = tags[1].text
advance(0.4)
check(tags[1].text == frozen, "a destroyed tag stops refreshing")

local timed = fight:castBar("Shockwave", 2)
check(bars[1].unit == ogre and bars[1].label == "Shockwave" and bars[1].seconds == 2 and bars[1].height == Boss.LINE_HEIGHT, "cast bar over the boss at its line height")
check(BossFx.live("castbar") == 1, "cast bar counted")
advance(2)
check(timed.gone and bars[1].cancelled == 1 and BossFx.live("castbar") == 0, "cast bar released after its seconds")
local early = fight:castBar("Wail", 5)
early:remove()
early:remove()
check(bars[2].cancelled == 1, "cast bar removed early, once")
local held = fight:castBar("Glacial Shatter", 30)

local lastHold = fight:pause(mage, nil)
fight:pause(ogre, nil)
fight:modifier{unit = ogre, taken = 2}
fight:shield{unit = ogre, amount = 100}
local beam2 = fight:lightning("SPLK", tank, mage)
fight:slow{unit = mage, by = 0.40, seconds = 30}
local tag2 = fight:textTag(ogre, "x")
check(BossFx.paused(mage) and BossFx.live("hold") == 2, "holds before reset")
Boss.reset("ogre")
check(Boss.fightOf(ogre) == nil and Boss.fightOf(add) == nil, "fightOf is nil after a reset")
check(not BossFx.paused(mage) and not BossFx.paused(ogre) and lastHold.gone, "reset releases every hold")
check(BossFx.taken(ogre) == 1 and BossFx.shieldLeft(ogre) == 0, "reset drops modifiers and shields")
check(beam2.gone and bolts[2].destroyed == 1 and tag2.gone and disc.image.destroyed == 1 and line.gone and cone.gone, "reset removes beams, tags and marks")
check(near(mage.speed, 300), "reset restores move speed")
check(held.gone and bars[3].cancelled == 1, "reset removes the cast bar")
for _, kind in ipairs({"mark", "lightning", "tag", "hold", "modifier", "shield", "slow", "castbar"}) do
	check(BossFx.live(kind) == 0, kind .. " left after reset: " .. BossFx.live(kind))
end
check(near(hit(tank, ogre, 100), 100), "no modifier after reset")

hit(tank, ogre, 10)
local fight2 = def.fight
check(fight2 ~= fight, "second fight")
fight2:pause(tank, 30)
fight2:lightning("SPLK", tank, mage)
fight2:castBar("Avalanche", 3)
ogre.life = 0
ogre.dead = true
for _, fn in ipairs(deathHandlers) do fn(ogre) end
check(def.state == Boss.DEAD and not BossFx.paused(tank) and BossFx.live("lightning") == 0, "death releases holds and beams")
check(bars[4].cancelled == 1 and BossFx.live("castbar") == 0, "death removes the cast bar")
check(#errors == 0, "no Lua errors: " .. tostring(errors[1]))

print("BOSS_FX_OK")

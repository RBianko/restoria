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
UNIT_TYPE_HERO, UNIT_TYPE_DEAD = "hero", "dead"
UNIT_STATE_LIFE, UNIT_STATE_MAX_LIFE, UNIT_STATE_MANA, UNIT_STATE_MAX_MANA = "life", "maxLife", "mana", "maxMana"
EVENT_PLAYER_UNIT_DEATH = "death"
EVENT_GAME_ENTER_REGION, EVENT_GAME_LEAVE_REGION = "enter", "leave"
bj_UNIT_FACING = 270

local players = {}
function Player(i)
	players[i] = players[i] or {id = i, controller = i < 12 and MAP_CONTROL_USER or MAP_CONTROL_COMPUTER}
	return players[i]
end
function GetPlayerController(p) return p.controller end
function FourCC(s) return s end

local shown = {}
function GetLocalPlayer() return Player(0) end
function DisplayTimedTextToPlayer(p, x, y, d, msg) shown[#shown + 1] = msg end
function GetPlayersAll() return "all" end
function DisplayTimedTextToForce(f, d, msg) shown[#shown + 1] = msg end

local units = {}
function CreateUnit(owner, typeId, x, y, facing)
	local u = {owner = owner, typeId = typeId, x = x, y = y, facing = facing, life = 1000, maxLife = 1000, mana = 100, maxMana = 100, orders = {}, abilities = {}, buffsRemoved = 0}
	units[#units + 1] = u
	return u
end
function RemoveUnit(u) u.removed = true end
function GetUnitTypeId(u) return u.removed and 0 or u.typeId end
function UnitAlive(u) return u ~= nil and not u.removed and not u.dead end
function IsUnitType(u, t)
	if t == UNIT_TYPE_HERO then return u.hero == true end
	if t == UNIT_TYPE_DEAD then return u.dead == true end
	return false
end
function GetOwningPlayer(u) return u.owner end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function SetUnitPosition(u, x, y) u.x, u.y = x, y end
function SetUnitFacing(u, f) u.facing = f end
function IssueImmediateOrder(u, order) u.orders[#u.orders + 1] = order return true end
function SetUnitInvulnerable(u, flag) u.invulnerable = flag end
function UnitRemoveBuffs(u, positive, negative) u.buffsRemoved = u.buffsRemoved + 1 end
function UnitAddAbility(u, id) u.abilities[id] = true return true end
function UnitRemoveAbility(u, id) u.abilities[id] = nil return true end
function GetUnitState(u, which) return u[which] end
function SetUnitState(u, which, value) u[which] = value end
function GetWidgetLife(u) return u.life end
function UnitApplyTimedLife(u, buff, seconds) u.timedLife = seconds end
function IsUnitHidden(u) return u.hidden == true end
function UnitAddItemToSlotById(u, id, slot) u.items = u.items or {} u.items[slot + 1] = id return true end
function DestroyEffect(e) e.destroyed = (e.destroyed or 0) + 1 end
ABILITY_IF_LEVELS = "alev"
local tags = {}
function CreateTextTag() local t = {} tags[#tags + 1] = t return t end
function SetTextTagText(t, s, size) t.text, t.size = s, size end
function SetTextTagPos(t, x, y, z) t.x, t.y, t.z = x, y, z end
function GetUnitFlyHeight(u) return u.fly or 0 end
function SetTextTagColor(t, r, g, b, a) t.color = {r, g, b, a} end
function SetTextTagVelocity(t, x, y) t.vx, t.vy = x, y end
function SetTextTagPermanent(t, flag) t.permanent = flag end
function SetTextTagLifespan(t, s) t.lifespan = s end
function SetTextTagFadepoint(t, s) t.fadepoint = s end
function SetTextTagVisibility(t, flag) t.visible = flag end
function SetTextTagAge(t, s) t.age = s end
function BlzGetUnitAbilityByIndex(u, i)
	u.scanned = true
	local ids = {}
	for id in pairs(u.abilities) do ids[#ids + 1] = id end
	table.sort(ids)
	return ids[i + 1] and {id = ids[i + 1], unit = u} or nil
end
function BlzGetAbilityId(a) return a.id end
function BlzGetAbilityIntegerField(a, field) return (a.unit.levels or {})[a.id] or 1 end
function BlzSetUnitAbilityManaCost(u, id, level, cost)
	u.costs = u.costs or {}
	u.costs[id .. ":" .. level] = cost
end

local enumUnit = nil
function CreateGroup() return {} end
function DestroyGroup(g) end
function GroupClear(g) for i = #g, 1, -1 do g[i] = nil end end
local function enum(g, keep)
	for _, u in ipairs(units) do
		if not u.removed and keep(u) then
			g[#g + 1] = u
		end
	end
end
function GroupEnumUnitsInRange(g, x, y, r, filter)
	enum(g, function(u) return (u.x - x) ^ 2 + (u.y - y) ^ 2 <= r * r end)
end
function GroupEnumUnitsInRect(g, rect, filter)
	enum(g, function(u) return u.x >= rect.minX and u.x <= rect.maxX and u.y >= rect.minY and u.y <= rect.maxY end)
end
function GroupEnumUnitsOfPlayer(g, p, filter)
	enum(g, function(u) return u.owner == p end)
end
function ForGroup(g, fn)
	local copy = {table.unpack(g)}
	for _, u in ipairs(copy) do
		enumUnit = u
		fn()
	end
	enumUnit = nil
end
function GetEnumUnit() return enumUnit end

local function rect(minX, minY, maxX, maxY) return {minX = minX, minY = minY, maxX = maxX, maxY = maxY} end
function GetRectCenterX(r) return (r.minX + r.maxX) / 2 end
function GetRectCenterY(r) return (r.minY + r.maxY) / 2 end

local triggers = {}
local triggerContext = {}
function CreateTrigger() local t = {events = {}, actions = {}} triggers[#triggers + 1] = t return t end
function CreateRegion() return {rects = {}} end
function RegionAddRect(region, r) region.rects[#region.rects + 1] = r end
function TriggerRegisterEnterRegion(t, region, filter) t.events[#t.events + 1] = {kind = EVENT_GAME_ENTER_REGION, region = region} end
function TriggerRegisterLeaveRegion(t, region, filter) t.events[#t.events + 1] = {kind = EVENT_GAME_LEAVE_REGION, region = region} end
function TriggerAddAction(t, fn) t.actions[#t.actions + 1] = fn end
function GetTriggerUnit() return triggerContext.unit end
function GetTriggerEventId() return triggerContext.event end

local errors = {}
dofile(arg[1] .. "/src/core/safe_callbacks.lua")
LuaErrorHook = function(message) errors[#errors + 1] = message end

local deathHandlers, damageHandlers, attackHandlers = {}, {}, {}
EVENT_PLAYER_UNIT_ATTACKED = "attacked"
Events = {onUnit = function(event, fn)
	assert(event == EVENT_PLAYER_UNIT_DEATH or event == EVENT_PLAYER_UNIT_ATTACKED, "only DEATH and ATTACKED are used")
	local list = event == EVENT_PLAYER_UNIT_DEATH and deathHandlers or attackHandlers
	list[#list + 1] = fn
end}
local attacker = nil
function GetAttacker() return attacker end
local function attack(source, target)
	attacker = source
	for _, fn in ipairs(attackHandlers) do fn(target) end
	attacker = nil
end
Damage = {onAfter = function(fn) damageHandlers[#damageHandlers + 1] = fn end}

dofile(arg[1] .. "/src/core/difficulty.lua")
dofile(arg[1] .. "/src/core/boss.lua")

local function kill(u)
	u.life, u.dead = 0, true
	for _, fn in ipairs(deathHandlers) do fn(u) end
end

local function hit(source, target, amount)
	local event = {source = source, target = target, amount = amount}
	for _, fn in ipairs(damageHandlers) do fn(event) end
	target.life = target.life - amount
	if target.life <= 0.405 then
		kill(target)
	end
end

local function regionEvent(region, kind, u)
	for _, t in ipairs(triggers) do
		for _, e in ipairs(t.events) do
			if e.region == region and e.kind == kind then
				triggerContext = {unit = u, event = kind}
				for _, action in ipairs(t.actions) do action() end
				triggerContext = {}
			end
		end
	end
end

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local AGGRO, USER = Player(PLAYER_NEUTRAL_AGGRESSIVE), Player(0)
gg_rct_WolfHome = rect(-100, -100, 100, 100)
gg_rct_SpiderHome = rect(9900, -100, 10100, 100)
gg_rct_SpiderArena = rect(9000, -1000, 11000, 1000)

local wolf = CreateUnit(AGGRO, "n004", 0, 0, 90)
local spider = CreateUnit(AGGRO, "n00E", 10000, 0, 0)
local hero = CreateUnit(USER, "H001", 500, 0, 0)
hero.hero = true
local mate = CreateUnit(Player(1), "H001", 9500, 0, 0)
mate.hero = true
local neutral = CreateUnit(AGGRO, "nfoo", 300, 0, 0)

local log, events = {}, {}
local function record(label) return function() log[#log + 1] = label end end
local function phase(id) return function(fight) log[#log + 1] = id .. "@" .. fight.gen end end
local hooks = {}

Boss.define{
	id = "wolf", type = "n004", name = "Wolf", home = "gg_rct_WolfHome", facing = 90, respawn = 240,
	lines = {intro = "Who goes there?", death = "Farewell.", phases = {p90 = "Ninety!", p20 = "Twenty!"}, howl = "Awoo!"},
	leash = {radius = 1500, after = 10},
	sweep = {"add1"},
	tempAbilities = {"A03Q"},
	carry = {"I013", "I007"},
	phases = {
		{id = "p90", atLife = 0.90, run = phase("p90")},
		{id = "p50", atLife = 0.50, run = phase("p50")},
		{id = "p20", atHP = 200, run = phase("p20")},
	},
	onStart = function(fight) hooks.start = fight end,
	onReset = function(fight) hooks.reset = fight end,
	onDeath = function(fight) hooks.death = fight or "none" end,
	onRespawn = function(def, unit) hooks.respawn = unit end,
}
Boss.define{id = "spider", type = "n00E", home = "gg_rct_SpiderHome", arena = {rect = "gg_rct_SpiderArena"}}
Boss.onEvent(function(e) events[#events + 1] = e.id .. ":" .. e.what .. ":" .. e.gen end)
local said = {}
Boss.onLine(function(l) said[#said + 1] = l.id .. ":" .. l.key end)
check(not pcall(Boss.define, {id = "badline", type = "n001", home = "x", lines = {phases = {nope = "?"}}}), "a line for an unknown phase is rejected")

check(not pcall(Boss.define, {id = "wolf", type = "n004", home = "gg_rct_WolfHome"}), "duplicate id rejected")
check(not pcall(Boss.define, {id = "bad", type = "n001", home = "x", phases = {{id = "p"}}}), "phase without threshold rejected")
check(not pcall(Boss.define, {id = "bad", type = "n001", home = "x", loot = {{"I029", 50}}}), "loot outside Drops rejected")

gg_rct_TreeHome = rect(20000, -100, 20100, 100)
Boss.define{id = "norect", type = "n5G0", home = "gg_rct_NoSuchRect", optional = true}
Boss.define{id = "nounit", type = "n5G0", home = "gg_rct_TreeHome", optional = true}

wolf.abilities.A02S, wolf.abilities.ACct, wolf.levels = true, true, {A02S = 3}
Boss.init()
local def = Boss.get("wolf")
check(Boss.unit("wolf") == wolf and def.state == Boss.IDLE, "boss bound and idle")
check(wolf.costs["A02S:0"] == 0 and wolf.costs["A02S:2"] == 0 and wolf.costs["ACct:0"] == 0 and wolf.costs["A02S:3"] == nil, "every level of every ability on the bound boss costs no mana")
for _, id in ipairs({"norect", "nounit"}) do
	check(Boss.get(id).state == Boss.ABSENT and Boss.unit(id) == nil, id .. ": an optional boss missing from the map stays absent")
	Boss.reset(id)
	check(Boss.respawn(id) == nil and Boss.get(id).state == Boss.ABSENT, id .. ": reset and respawn leave an absent boss alone")
end
local lateTree = CreateUnit(AGGRO, "n5G1", 20050, 0, 0)
Boss.define{id = "late", type = "n5G1", home = "gg_rct_TreeHome", optional = true}
check(Boss.unit("late") == lateTree and Boss.get("late").state == Boss.IDLE, "an optional boss defined after init binds when it is on the map")
check(Boss.countHeroes(gg_rct_SpiderArena) == 1, "count heroes in arena")

hit(neutral, wolf, 10)
check(def.state == Boss.IDLE, "damage from a non-user source does not start the fight")
check(#said == 0, "no line before the first approach tick")
advance(Boss.LINE_TICK)
check(said[1] == "wolf:intro" and #said == 1, "intro when a hero is within the line range: " .. table.concat(said, ","))
local introTag = tags[#tags]
local introWidth = Boss.lineWidth("Who goes there?")
check(introTag.text == "Who goes there?" and introTag.x == wolf.x - introWidth / 2 and introTag.y == wolf.y and introTag.z == Boss.LINE_HEIGHT and introTag.lifespan == Boss.LINE_TIME and introTag.permanent == false and introTag.vy > 0 and introTag.visible, "intro text tag over the boss")
check(introWidth > 250 and introWidth < 350 and Boss.lineWidth("|cffff0000Who|r goes there?") == introWidth and Boss.lineWidth("Добро") == 5 * 23, "line width counts visible glyphs, not colour codes or UTF-8 bytes")
check(Boss.lineWidth("ii") < Boss.lineWidth("MM") and Boss.lineWidth("The pack smells your fear.") <= Boss.LINE_WRAP, "proportional glyphs; a line that fits stays one line")
check(Boss.lineWidth("Who walks upon my rotting roots?") == Boss.lineWidth("Who walks upon my"), "a wrapped line is centred on its widest wrapped line")
advance(Boss.LINE_TICK)
check(#said == 1, "the intro is said once")
hit(hero, wolf, 40)
check(#said == 1, "a fight start after the intro says nothing")
check(def.state == Boss.ACTIVE and def.gen == 1 and hooks.start == def.fight, "user damage starts fight 1")
check(events[1] == "wolf:start:1", events[1])

hit(hero, wolf, 800)
check(#log == 0, "phases wait for the 0 s timer")
advance(0)
check(table.concat(log, ",") == "p90@1,p50@1,p20@1", "one hit crossing three thresholds runs them in order: " .. table.concat(log, ","))
check(events[2] == "wolf:phase:p90:1" and events[4] == "wolf:phase:p20:1", "phase events")
check(table.concat(said, ",") == "wolf:intro,wolf:phase:p90,wolf:phase:p20", "phase lines, none for a phase without one: " .. table.concat(said, ","))
check(tags[#tags - 1].age == Boss.LINE_TIME and tags[#tags].text == "Twenty!", "a new line cuts the previous one short")
check(def.fight:say("howl") ~= nil and said[#said] == "wolf:howl" and def.fight:say("nothing") == nil, "fight:say speaks mechanic lines")
log = {}
hit(hero, wolf, 50)
advance(0)
check(#log == 0, "phases fire once per fight")

local fight = def.fight
attack(hero, wolf)
check(fight.target == nil, "an attack on the boss is not its target")
attack(wolf, hero)
check(fight.target == hero, "the core tracks the unit the boss attacks")
local ended = {}
fight:onEnd(function() ended[#ended + 1] = "a" end)
fight:onEnd(function() error("cleanup boom") end)
fight:onEnd(function() ended[#ended + 1] = "c:" .. tostring(fight:alive()) end)
local cancelled = 0
local cancelMe = fight:every(1, function() cancelled = cancelled + 1 end)
advance(1)
fight:cancel(cancelMe)
advance(3)
check(cancelled == 1, "a cancelled timer stops: " .. cancelled)
local add = fight:spawn("add1", 10, 10)
local dummy = fight:dummy("h01T", 20, 20, 3)
check(dummy.timedLife == 3 and dummy.owner == AGGRO, "dummy has timed life")
local untracked = CreateUnit(AGGRO, "add1", 50, 50, 0)
local farAdd = CreateUnit(AGGRO, "add1", 5000, 5000, 0)
local effect = fight:effect({})
local afterRan, everyRuns, resumed = false, 0, false
fight:after(30, function() afterRan = true end)
fight:every(2, function() everyRuns = everyRuns + 1 end)
fight:run(function(wait)
	wait(20)
	resumed = true
end)
wolf.abilities["A03Q"] = true
wolf.invulnerable = true
wolf.x, wolf.y = 400, 0

hero.x = 3000
advance(9)
check(def.state == Boss.ACTIVE, "leash waits 10 s")
check(everyRuns == 4, "every runs while the fight lives: " .. everyRuns)
advance(1)
check(def.state == Boss.IDLE and def.fight == nil, "leash resets after 10 s without a hero in range")
check(events[#events] == "wolf:reset:1" and hooks.reset == fight, "reset event and hook")
check(table.concat(ended, ",") == "a,c:false", "onEnd runs once per fight in order, after the fight died: " .. table.concat(ended, ","))
check(#errors == 1 and errors[1]:find("cleanup boom", 1, true), "an onEnd error is reported and the rest still run")
errors = {}
LuaErrorHook = function(message) errors[#errors + 1] = message end
check(wolf.x == 0 and wolf.y == 0 and wolf.facing == 90, "boss moved home")
check(wolf.life == 1000 and wolf.mana == 100, "life and mana refilled")
check(wolf.orders[#wolf.orders] == "stop" and not wolf.invulnerable and wolf.buffsRemoved == 1, "stopped, vulnerable, buffs removed")
check(wolf.abilities["A03Q"] == nil, "temp ability removed")
check(add.removed and dummy.removed, "tracked units removed")
check(untracked.removed and not farAdd.removed and not hero.removed, "sweep removes listed types near home only")
check(effect.destroyed == 1, "effect destroyed once")
for _, t in ipairs(timers) do
	check(not t.running or t.interval == 1000000 or t.interval == Boss.LINE_TICK, "no fight timer keeps running")
end
local runs = everyRuns
advance(60)
check(not afterRan and everyRuns == runs, "fight timers never fire after reset")
check(not resumed, "a stale wait never resumes after reset")
check(not fight:alive(), "old fight is dead")

local introsBefore = 0
for _, l in ipairs(said) do if l == "wolf:intro" then introsBefore = introsBefore + 1 end end
hero.x = 500
hit(hero, wolf, 150)
check(def.state == Boss.ACTIVE and def.gen == 2, "second fight starts")
check(said[#said] == "wolf:intro" and introsBefore == 1, "a reset re-arms the intro and a fight start says it: " .. table.concat(said, ","))
advance(0)
check(table.concat(log, ",") == "p90@2", "phases are armed again in the next fight: " .. table.concat(log, ","))
check(not resumed, "wait of fight 1 does not resume in fight 2")
log = {}

hero.x = 3000
advance(5)
hero.x = 500
advance(1)
hero.x = 3000
advance(9)
check(def.state == Boss.ACTIVE, "a hero coming back restarts the leash count")
advance(1)
check(def.state == Boss.IDLE, "leash resets 10 s after the hero left again")

hero.x = 500
hit(hero, wolf, 50)
local fight3 = def.fight
local add3 = fight3:spawn("add1", 10, 10)
local endedOnDeath = 0
fight3:onEnd(function() endedOnDeath = endedOnDeath + 1 end)
local waitedThrough = false
fight3:run(function(wait)
	wait(1)
	waitedThrough = true
end)
advance(1)
check(waitedThrough, "wait resumes while the fight lives")
hit(hero, wolf, 1000)
check(def.state == Boss.DEAD and wolf.dead, "lethal hit kills")
check(said[#said] == "wolf:death" and tags[#tags].y == wolf.y and tags[#tags].x < wolf.x, "death line centred over the corpse")
advance(0)
check(#log == 0, "a lethal hit fires no phases")
check(hooks.death == fight3 and add3.removed, "death cleans up and passes the fight")
check(endedOnDeath == 1, "onEnd runs on death")
check(events[#events] == "wolf:death:3", events[#events])

hit(hero, wolf, 10)
check(def.state == Boss.DEAD, "damage to the dead boss does nothing")
advance(239)
check(def.state == Boss.DEAD, "no respawn before 240 s")
advance(1)
local reborn = Boss.unit("wolf")
check(def.state == Boss.IDLE and reborn ~= wolf and UnitAlive(reborn), "respawned after 240 s")
check(reborn.x == 0 and reborn.y == 0 and reborn.facing == 90 and reborn.typeId == "n004", "respawned at home")
check(reborn.items and reborn.items[1] == "I013" and reborn.items[2] == "I007", "respawned boss carries the preplaced items in their slots")
check(hooks.respawn == reborn and events[#events] == "wolf:respawn:3", "respawn hook and event")
check(shown[#shown]:find("BOSS Respawned: Wolf", 1, true), "respawn message")
hit(hero, wolf, 10)
check(def.state == Boss.IDLE, "the old corpse is no longer the boss")
hit(hero, reborn, 10)
check(def.state == Boss.ACTIVE and def.gen == 4, "respawned boss starts fight 4")
check(Boss.respawn("wolf") == nil, "respawn of a living boss does nothing")

reborn.life = 850
Boss.check("wolf")
advance(0)
check(table.concat(log, ",") == "p90@4", "Boss.check fires phases after a scripted life change: " .. table.concat(log, ","))
log = {}

kill(reborn)
check(def.state == Boss.DEAD, "killed")
local manual = Boss.respawn("wolf")
check(manual.scanned, "a respawned boss gets its costs zeroed")
check(manual ~= nil and Boss.unit("wolf") == manual and def.state == Boss.IDLE, "Boss.respawn rebinds at once")
advance(300)
local wolves = 0
for _, u in ipairs(units) do
	if u.typeId == "n004" and UnitAlive(u) then wolves = wolves + 1 end
end
check(wolves == 1, "the paused respawn timer does not spawn a second boss: " .. wolves)

kill(manual)
check(def.state == Boss.DEAD and hooks.death == "none", "death while idle passes no fight")
Boss.respawn("wolf")

local spiderDef = Boss.get("spider")
hit(hero, spider, 10)
check(spiderDef.state == Boss.IDLE, "damage does not start an arena boss")
hero.x = 9800
regionEvent(nil, EVENT_GAME_ENTER_REGION, hero)
check(spiderDef.state == Boss.IDLE, "other regions are ignored")
local spiderRegion = triggers[#triggers].events[1].region
regionEvent(spiderRegion, EVENT_GAME_ENTER_REGION, neutral)
check(spiderDef.state == Boss.IDLE, "a non-hero entering does not start")
regionEvent(spiderRegion, EVENT_GAME_ENTER_REGION, hero)
check(spiderDef.state == Boss.ACTIVE and spiderDef.gen == 1, "first hero in the arena starts the fight")
regionEvent(spiderRegion, EVENT_GAME_ENTER_REGION, mate)
check(spiderDef.gen == 1, "a second hero does not restart it")
regionEvent(spiderRegion, EVENT_GAME_LEAVE_REGION, hero)
check(spiderDef.state == Boss.ACTIVE, "one hero still inside")
hero.x = 500
kill(mate)
check(spiderDef.state == Boss.IDLE and spider.x == 10000, "last hero dying inside resets the arena boss")

regionEvent(spiderRegion, EVENT_GAME_ENTER_REGION, CreateUnit(USER, "H001", 9800, 0, 0))
check(spiderDef.state == Boss.IDLE, "a dead or non-hero unit does not start")
check(#errors == 0, "no Lua errors so far: " .. tostring(errors[1]))
local heroB = CreateUnit(USER, "H001", 9800, 0, 0)
heroB.hero = true
regionEvent(spiderRegion, EVENT_GAME_ENTER_REGION, heroB)
spiderDef.fight:run(function(wait)
	wait(1)
	error("boom")
end)
advance(1)
check(#errors == 1 and errors[1]:find("boom", 1, true), "errors inside run are reported: " .. tostring(errors[1]))

gg_rct_TrollHome = rect(19900, -100, 20100, 100)
local troll = CreateUnit(AGGRO, "n00N", 20000, 0, 0)
local trollDef = Boss.define{id = "troll", type = "n00N", home = "gg_rct_TrollHome", keepAddsOnDeath = true, leash = {radius = 1500, after = 10}}
check(Boss.unit("troll") == troll, "a boss defined after init is bound at once")
hero.x = 20300
hit(hero, troll, 10)
local resetAdd = trollDef.fight:spawn("add1", 20010, 0)
Boss.reset("troll")
check(resetAdd.removed, "reset removes adds even when death keeps them")
hit(hero, troll, 10)
local keptAdd = trollDef.fight:spawn("add1", 20010, 0)
kill(troll)
check(not keptAdd.removed and trollDef.leftovers ~= nil, "death keeps the adds")
local trollReborn = Boss.respawn("troll")
check(keptAdd.removed and trollDef.leftovers == nil, "respawn removes the adds the dead boss left")
hit(hero, trollReborn, 10)
check(trollDef.state == Boss.ACTIVE and #trollDef.fight.units == 0, "the next fight starts without adds")

local panned = 0
function PanCameraToTimed(x, y, d) panned = panned + 1 end
local function regionOf(r)
	for _, t in ipairs(triggers) do
		for _, e in ipairs(t.events) do
			if e.region and e.region.rects[1] == r then return e.region end
		end
	end
end
gg_rct_CaveDoor = rect(-5100, -5100, -4900, -4900)
gg_rct_CaveInside = rect(30900, -100, 31100, 100)
gg_rct_CaveArena = rect(30000, -1000, 32000, 1000)
gg_rct_CaveHome = rect(31400, -100, 31600, 100)
local cave = CreateUnit(AGGRO, "n00X", 31500, 0, 0)
local caveDef = Boss.define{id = "cave", type = "n00X", home = "gg_rct_CaveHome", arena = {rect = "gg_rct_CaveArena", portals = {{from = "gg_rct_CaveDoor", to = "gg_rct_CaveInside"}}}}
local door, caveArena = regionOf(gg_rct_CaveDoor), regionOf(gg_rct_CaveArena)
check(door ~= nil and caveArena ~= nil, "portal and arena regions created")
local walker = CreateUnit(USER, "H001", -5000, -5000, 0)
walker.hero = true
local pet = CreateUnit(USER, "U002", -5000, -5000, 0)
pet.hero = true
regionEvent(door, EVENT_GAME_ENTER_REGION, pet)
check(pet.x == -5000, "the pet is not teleported")
regionEvent(door, EVENT_GAME_ENTER_REGION, neutral)
check(neutral.x == 300, "a non-hero is not teleported")
regionEvent(door, EVENT_GAME_ENTER_REGION, walker)
check(walker.x == 31000 and walker.y == 0 and panned == 1, "a hero entering the portal lands at its target")
regionEvent(caveArena, EVENT_GAME_ENTER_REGION, walker)
check(caveDef.state == Boss.ACTIVE, "the teleported hero starts the fight")

local caveFight = caveDef.fight
local kept, dropped = caveFight:effect({}), caveFight:effect({})
caveFight:destroy(dropped)
caveFight:destroy(dropped)
check(dropped.destroyed == 1 and #caveFight.effects == 1, "destroy frees a tracked effect once and forgets it")
local emitted = #events
caveFight:emit("egg")
check(#events == emitted + 1 and events[#events] == "cave:egg:1", "fight:emit sends a custom event with the fight generation")

walker.x = -5000
kill(cave)
check(caveDef.state == Boss.DEAD and kept.destroyed == 1 and dropped.destroyed == 1, "death destroys the remaining effects only")
regionEvent(door, EVENT_GAME_ENTER_REGION, walker)
check(walker.x == -5000, "the portal is closed while the boss is dead")
Boss.respawn("cave")
regionEvent(door, EVENT_GAME_ENTER_REGION, walker)
check(walker.x == 31000, "the portal opens again after the respawn")
regionEvent(caveArena, EVENT_GAME_ENTER_REGION, walker)
check(caveDef.state == Boss.ACTIVE and caveDef.gen == 2, "the respawned boss starts fight 2")
caveFight:emit("late")
check(events[#events] == "cave:late:1", "an ended fight still tags its own generation")

local pans = {}
function PanCameraToTimed(x, y, d) pans[#pans + 1] = d end
gg_rct_OwlDoor = rect(-7100, -7100, -6900, -6900)
gg_rct_OwlHall = rect(40900, -100, 41100, 100)
gg_rct_OwlExit = rect(39000, -100, 39100, 100)
gg_rct_OwlVillage = rect(-8100, -8100, -7900, -7900)
gg_rct_OwlArena = rect(40000, -1000, 42000, 1000)
gg_rct_OwlHome = rect(41400, -100, 41600, 100)
CreateUnit(AGGRO, "n008", 41500, 0, 0)
local owlDef = Boss.define{id = "owl", type = "n008", home = "gg_rct_OwlHome", arena = {rect = "gg_rct_OwlArena", portals = {
	{from = "gg_rct_OwlDoor", to = "gg_rct_OwlHall", pan = 0.2},
	{from = "gg_rct_OwlExit", to = "gg_rct_OwlVillage", always = true},
}}}
local owlDoor, owlExit = regionOf(gg_rct_OwlDoor), regionOf(gg_rct_OwlExit)
local traveller = CreateUnit(USER, "H001", -7000, -7000, 0)
traveller.hero = true
regionEvent(owlDoor, EVENT_GAME_ENTER_REGION, traveller)
check(traveller.x == 41000 and pans[#pans] == 0.2, "a portal pans the camera over its own duration")
kill(Boss.unit("owl"))
traveller.x, traveller.y = -7000, -7000
regionEvent(owlDoor, EVENT_GAME_ENTER_REGION, traveller)
check(traveller.x == -7000, "the entry portal is closed while the boss is dead")
traveller.x, traveller.y = 39050, 0
regionEvent(owlExit, EVENT_GAME_ENTER_REGION, traveller)
check(traveller.x == -8000 and pans[#pans] == 0 and owlDef.state == Boss.DEAD, "an always-open portal works while the boss is dead")

check(Boss.baseHp(5) == 3200 and Boss.baseHp(12) == 6000 and Boss.baseHp(45) == 19200, "base HP is 20 creeps of the boss level")
check(Boss.maxHp(12, 1) == 6000 and Boss.maxHp(12, 3) == 12000 and Boss.maxHp(12, 5) == 18000, "HP x (n + 1) / 2")
check(Boss.maxHp(12, 0) == 6000 and Boss.maxHp(27, 2) == 18000, "no players counts as one; 2 players x 1.5")
dofile(arg[1] .. "/src/bosses/shares.lua")
local SHARE_LEVELS = {noaru = 27, amatista = 20, cronk = 41, cospar = 35}
local SHARE_EXPECTED = {
	noaru = {birdLife = {600, 1200}, birdHeal = {1387, 2775}, birdKill = {416, 832}},
	amatista = {eggLife = {550, 1100}, markHeal = {438, 876}},
	cronk = {wolfLife = {1800, 3600}},
	cospar = {assassinLife = {600, 1200}, chargeBoss = {456, 912}},
}
for id, keys in pairs(SHARE_EXPECTED) do
	for key, values in pairs(keys) do
		local fraction = BossShares[id][key]
		check(BossShares.amount(fraction, Boss.maxHp(SHARE_LEVELS[id], 1)) == values[1], id .. "." .. key .. " for 1 player: " .. BossShares.amount(fraction, Boss.maxHp(SHARE_LEVELS[id], 1)))
		check(BossShares.amount(fraction, Boss.maxHp(SHARE_LEVELS[id], 3)) == values[2], id .. "." .. key .. " for 3 players: " .. BossShares.amount(fraction, Boss.maxHp(SHARE_LEVELS[id], 3)))
	end
end
check(BossShares.amount(BossShares.noaru.birdHeal, BossShares.OLD_MAX_HP.noaru) == 500 and BossShares.amount(BossShares.amatista.markHeal, 3150) == 150, "old max HP gives the old boss-pool numbers")
for id, level in pairs(SHARE_LEVELS) do
	check(BossShares.BASE_MAX_HP[id] == Boss.baseHp(level), id .. ": add HP is taken against the one-player boss HP")
end

check(not pcall(Boss.define, {id = "bad", type = "n001", home = "x", level = 2.5}), "fractional level rejected")
check(not pcall(Boss.define, {id = "bad", type = "n001", home = "x", level = 0}), "level 0 rejected")

local playing = {[0] = true}
PLAYER_SLOT_STATE_PLAYING, PLAYER_SLOT_STATE_EMPTY = "playing", "empty"
bj_MAX_PLAYERS = 24
function GetPlayerSlotState(p) return playing[p.id] and PLAYER_SLOT_STATE_PLAYING or PLAYER_SLOT_STATE_EMPTY end
function BlzSetUnitMaxHP(u, hp) u.maxLife = hp end
gg_rct_GolemHome = rect(49900, -100, 50100, 100)
local golem = CreateUnit(AGGRO, "n0G1", 50000, 0, 0)
local golemDef = Boss.define{id = "golem", type = "n0G1", level = 12, home = "gg_rct_GolemHome", respawn = 240,
	phases = {{id = "late", atLife = 850 / 2515, run = phase("late")}}}
check(golem.maxLife == 6000 and golem.life == 6000 and golemDef.hp == 6000, "one player: base HP at bind")
playing[1], playing[2], playing[13] = true, true, true
hit(hero, golem, 100)
check(golemDef.state == Boss.ACTIVE and golem.maxLife == 6000, "the fight start keeps the HP it was armed with")
Boss.reset("golem")
check(golem.maxLife == 12000 and golem.life == 12000, "three users (a computer slot does not count): x2 after a reset")
log = {}
hit(hero, golem, 12000 - 12000 * 850 / 2515 + 1)
advance(0)
check(table.concat(log, ",") == "late@2", "a fraction threshold scales with the new max HP: " .. table.concat(log, ","))
playing[3], playing[4] = true, true
kill(golem)
local reborn = Boss.respawn("golem")
check(reborn.maxLife == 18000 and reborn.life == 18000, "five users: x3 on respawn")
check(Boss.unit("wolf") and Boss.get("wolf").hp == nil, "bosses without a level keep their object data HP")

print("BOSS_OK")


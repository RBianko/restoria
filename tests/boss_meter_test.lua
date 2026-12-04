local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b) return math.abs(a - b) < 1e-6 end

local now = 0
local timers = {}
function CreateTimer() local t = {} timers[#timers + 1] = t return t end
function TimerStart(t, timeout, periodic, fn) t.at, t.fn, t.live = now + timeout, fn, true end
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
		next.live = false
		next.fn()
	end
	now = stop
end

MAP_CONTROL_USER, MAP_CONTROL_COMPUTER = "user", "computer"
PLAYER_SLOT_STATE_PLAYING, PLAYER_SLOT_STATE_EMPTY = "playing", "empty"
bj_MAX_PLAYERS = 24
local players = {}
function Player(i)
	players[i] = players[i] or {id = i, controller = i < 12 and MAP_CONTROL_USER or MAP_CONTROL_COMPUTER, slot = i < 3 and PLAYER_SLOT_STATE_PLAYING or PLAYER_SLOT_STATE_EMPTY}
	return players[i]
end
function GetPlayerId(p) return p.id end
function GetPlayerController(p) return p.controller end
function GetPlayerSlotState(p) return p.slot end
function GetPlayerName(p) return p.name or ("Player " .. (p.id + 1)) end
function GetOwningPlayer(u) return u.owner end
function GetWidgetLife(u) return u.life end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function RectContainsCoords(r, x, y) return x >= r.minX and x <= r.maxX and y >= r.minY and y <= r.maxY end
local said = {}
function DisplayTimedTextToPlayer(p, x, y, t, text) said[#said + 1] = {p = p, text = text} end
udg_PlayerColor = {"|CFFFF0303", "|CFF0042FF", "|CFF1CB619"}

local handlers = {}
Damage = {onAfter = function(fn) handlers.damage = fn end}
Heal = {onApplied = function(fn) handlers.heal = fn end}
Events = {onPlayerChat = function(text, exact, fn) handlers.chat = {text = text, exact = exact, fn = fn} end}
local defs, fightOf = {}, {}
Boss = {
	onEvent = function(fn) handlers.boss = fn end,
	get = function(id) return defs[id] end,
	fightOf = function(u) return fightOf[u] end,
}
local panel = {}
BossMeterPanel = {
	init = function() panel.inited = true end,
	render = function(p, summary) panel[p.id] = summary end,
	hide = function(p) panel[p.id] = false end,
}

dofile(arg[1] .. "/src/systems/boss_meter.lua")

-- Pure rules
local rec = BossMeter.new("ogre", 1, "Ogre", 10)
check(near(BossMeter.addDamage(rec, 0, 400, 1000), 400), "a hit inside the remaining life counts in full")
check(near(BossMeter.addDamage(rec, 0, 500, 120), 120), "overkill is clipped to the remaining life")
check(BossMeter.addDamage(rec, 1, 50, 0) == 0 and rec.rows[1] == nil, "a hit on a dead target adds nothing and no row")
check(BossMeter.addHeal(rec, 2, 0) == 0 and rec.rows[2] == nil, "a zero heal adds no row")
BossMeter.addHeal(rec, 2, 250)
BossMeter.addDamage(rec, 3, 420, 10000)
BossMeter.addDamage(rec, 4, 420, 10000)
BossMeter.addHeal(rec, 4, 30)
BossMeter.addDamage(rec, 5, 420, 10000)
local s = BossMeter.finish(rec, 50, function(id) return "P" .. id, "|cff00ff00" end)
check(near(s.seconds, 40) and near(s.total, 1780) and near(s.heal, 280), "summary totals and fight time")
local ids = {}
for i, r in ipairs(s.rows) do ids[i] = r.id end
check(table.concat(ids, ",") == "0,4,3,5,2", "sorted by damage, then heal, then player id: " .. table.concat(ids, ","))
check(near(s.rows[1].share, 520 / 1780) and near(s.rows[1].dps, 520 / 40), "share and DPS")
check(s.rows[5].share == 0 and s.rows[5].dps == 0 and near(s.rows[5].heal, 250), "a pure healer has a row with 0 damage")
check(s.rows[1].name == "P0" and s.rows[1].color == "|cff00ff00", "names come from nameOf")

local quick = BossMeter.new("ogre", 2, "Ogre", 5)
BossMeter.addDamage(quick, 0, 900, 900)
local qs = BossMeter.finish(quick, 5)
check(qs.seconds == 0 and near(qs.rows[1].dps, 900) and near(qs.rows[1].share, 1), "zero-length fight: DPS over one second, no division by zero")
local empty = BossMeter.finish(BossMeter.new("ogre", 3, "Ogre", 0), 10)
check(#empty.rows == 0 and empty.total == 0, "an empty fight has no rows")
check(BossMeter.dps(100, 0.4) == 100 and near(BossMeter.dps(100, 8), 12.5), "dps guard")

check(BossMeter.short(0) == "0" and BossMeter.short(999.4) == "999" and BossMeter.short(999.5) == "1.0k", "short below 1000")
check(BossMeter.short(12449) == "12.4k" and BossMeter.short(12450.5) == "12.5k" and BossMeter.short(999949) == "999.9k", "short in thousands")
check(BossMeter.short(999950) == "1.0M" and BossMeter.short(2345678) == "2.3M", "short in millions")
check(BossMeter.clock(0) == "0:00" and BossMeter.clock(59.9) == "0:59" and BossMeter.clock(83.4) == "1:23" and BossMeter.clock(600) == "10:00", "m:ss")
check(BossMeter.clock(-3) == "0:00", "negative time clamps")
check(BossMeter.percent(0.254) == "25%" and BossMeter.percent(1) == "100%" and BossMeter.percent(0) == "0%", "percent")
check(BossMeter.plain("|cFF5A788CAskara|r") == "Askara" and BossMeter.plain("Grif") == "Grif", "plain strips colour codes")
check(BossMeter.clip("Shortname", 12) == "Shortname" and BossMeter.clip("Averyverylongname", 12) == "Averyverylon", "clip to 12 characters")
check(BossMeter.clip("Name#1234", 12) == "Name", "clip drops the battle tag")
check(BossMeter.clip("Пётрпётрпётрпётр", 12) == "Пётрпётрпётр", "clip counts UTF-8 characters")
local function tint(code, er, eg, eb)
	local tr, tg, tb = BossMeter.tint(code)
	check(tr == er and tg == eg and tb == eb, "tint " .. tostring(code) .. ": " .. tr .. "," .. tg .. "," .. tb)
end
tint("|CFFFF0303", 150, 2, 2)
tint("|cfffffc00", 150, 148, 0)
tint("|CFF540081", 98, 0, 150)
tint("|cff000000", 110, 110, 110)
tint(nil, 110, 110, 110)

-- Engine wiring
BossMeter.init()
check(panel.inited and handlers.damage and handlers.heal and handlers.boss and handlers.chat.text == "-dps" and handlers.chat.exact, "init registers every hook")

local AGGRO = Player(12)
local boss = {owner = AGGRO, life = 3000, x = 0, y = 0}
local add = {owner = AGGRO, life = 400, x = 100, y = 0}
local stray = {owner = AGGRO, life = 400, x = 200, y = 0}
local hero0 = {owner = Player(0), life = 500, x = 300, y = 0}
local hero1 = {owner = Player(1), life = 500, x = 300, y = 100}
local pet0 = {owner = Player(0), life = 200, x = 300, y = 0}
local summon1 = {owner = Player(1), life = 200, x = 300, y = 0}
local creep = {owner = Player(12), life = 200, x = 0, y = 0}
local farHero = {owner = Player(2), life = 500, x = 5000, y = 0}
Player(0).name = "Alice#1111"
defs.ogre = {id = "ogre", name = "|cff573d13Big Ogre|r", unit = boss, leash = {radius = 1500}}
local fight = {def = defs.ogre, gen = 1}

local function hit(source, target, amount)
	handlers.damage({source = source, target = target, amount = amount})
	if target.life ~= nil then
		target.life = math.max(0, target.life - amount)
	end
end

hit(hero0, boss, 100)
check(BossMeter.active("ogre") == nil, "no record before the fight starts")
handlers.boss({id = "ogre", gen = 1, what = "start", t = 100})
fightOf[boss], fightOf[add] = fight, fight
local active = BossMeter.active("ogre")
check(active ~= nil and active.name == "Big Ogre" and active.started == 100, "start opens a record named after the boss without colour codes")
hit(hero0, boss, 300)
hit(pet0, boss, 200)
hit(summon1, add, 150)
hit(hero1, stray, 100)
hit(creep, boss, 999)
hit(hero1, hero0, 50)
hit(nil, boss, 10)
check(near(active.rows[0].damage, 500), "the hero's and its pet's damage land on player 0: " .. tostring(active.rows[0].damage))
check(near(active.rows[1].damage, 150), "damage to a fight add is counted for the summon's owner")
check(active.rows[12] == nil, "non-user damage is not counted")
handlers.damage({source = hero1, target = boss, amount = 0})
handlers.heal(hero1, hero0, 80)
handlers.heal(farHero, farHero, 40)
handlers.heal(creep, boss, 500)
check(near(active.rows[1].heal, 80), "a heal inside the fight area is credited to the healer's owner")
check(active.rows[2] == nil, "a heal outside the leash radius is not counted")
add.life = 50
hit(hero1, add, 120)
check(near(active.rows[1].damage, 200), "overkill on an add is clipped: " .. active.rows[1].damage)

handlers.boss({id = "ogre", gen = 1, what = "reset", t = 120})
check(BossMeter.active("ogre") == nil and BossMeter.last() == nil, "reset drops the numbers and shows nothing")
check(panel[0] == nil and panel[1] == nil, "nothing rendered after a reset")
fightOf[boss], fightOf[add] = nil, nil
hit(hero0, boss, 100)
check(BossMeter.active("ogre") == nil, "damage after a reset is not counted")

boss.life = 3000
fight = {def = defs.ogre, gen = 2}
handlers.boss({id = "ogre", gen = 2, what = "start", t = 200})
fightOf[boss] = fight
hit(hero1, boss, 1000)
hit(hero0, boss, 1000)
hit(hero0, boss, 5000)
handlers.boss({id = "ogre", gen = 2, what = "death", t = 280})
local last = BossMeter.last()
check(last ~= nil and last.name == "Big Ogre" and near(last.seconds, 80), "death publishes the summary")
check(near(last.total, 3000) and last.rows[1].id == 0 and near(last.rows[1].damage, 2000), "kill total equals the boss life, overkill clipped")
check(last.rows[1].name == "Alice" and last.rows[1].color == "|CFFFF0303" and last.rows[2].name == "Player 2", "row names and colours")
check(panel[0] == last and panel[1] == last and panel[2] == last and panel[3] == nil, "shown to every playing user")
check(BossMeter.isOpen(Player(0)) and BossMeter.isOpen(Player(1)), "open after the kill")
check(BossMeter.active("ogre") == nil, "the record is gone after death")

advance(29)
check(BossMeter.isOpen(Player(0)), "still open before 30 s")
handlers.chat.fn(Player(1), "-dps")
check(not BossMeter.isOpen(Player(1)) and panel[1] == false, "-dps closes an open panel")
advance(1.5)
check(not BossMeter.isOpen(Player(0)) and panel[0] == false, "closes itself after 30 s")
handlers.chat.fn(Player(0), "-dps")
check(BossMeter.isOpen(Player(0)) and panel[0] == last, "-dps shows the last fight again")
advance(20)
handlers.chat.fn(Player(0), "-dps")
handlers.chat.fn(Player(0), "-dps")
advance(15)
check(BossMeter.isOpen(Player(0)), "a stale close timer does not close a re-opened panel")
advance(20)
check(not BossMeter.isOpen(Player(0)), "the re-opened panel closes 30 s after it opened")

BossMeter.tuning.close = 2.00
BossMeter.show(Player(0))
advance(2.1)
check(not BossMeter.isOpen(Player(0)), "tuning.close shortens the timeout")
BossMeter.tuning.close = 30.00

handlers.boss({id = "ogre", gen = 3, what = "start", t = 400})
handlers.boss({id = "ogre", gen = 3, what = "death", t = 401})
check(BossMeter.last() == last, "a kill nobody damaged leaves the last summary in place")
handlers.boss({id = "ogre", gen = 4, what = "death", t = 500})
check(BossMeter.last() == last, "a death without a fight shows nothing")

handlers.boss({id = "ogre", gen = 5, what = "start", t = 600})
fightOf[boss] = {def = defs.ogre, gen = 5}
boss.life = 100
hit(hero1, boss, 100)
handlers.boss({id = "ogre", gen = 5, what = "death", t = 610})
check(BossMeter.last() ~= last and BossMeter.last().rows[1].id == 1 and #BossMeter.last().rows == 1, "a second kill replaces the content")

said = {}
dofile(arg[1] .. "/src/systems/boss_meter.lua")
BossMeter.toggle(Player(0))
check(#said == 1 and said[1].p == Player(0) and not BossMeter.isOpen(Player(0)), "-dps before any kill says so in chat")

print("BOSS_METER_OK")

MAP_CONTROL_USER, MAP_CONTROL_COMPUTER, MAP_CONTROL_NEUTRAL = "user", "computer", "neutral"
PLAYER_SLOT_STATE_PLAYING, PLAYER_SLOT_STATE_EMPTY = "playing", "empty"
bj_MAX_PLAYERS = 24

local players = {}
for i = 0, 27 do
	players[i] = {id = i, controller = i < 7 and MAP_CONTROL_USER or MAP_CONTROL_NEUTRAL, playing = false}
end
local aggressive, ally = players[24], players[25]
ally.allied = true
function Player(i) return players[i] end
function GetPlayerSlotState(p) return p.playing and PLAYER_SLOT_STATE_PLAYING or PLAYER_SLOT_STATE_EMPTY end
function GetPlayerController(p) return p.controller end
function IsPlayerEnemy(a, b) return not (a.allied or b.allied) and a ~= b and (a.controller ~= MAP_CONTROL_USER or b.controller ~= MAP_CONTROL_USER) end
function GetOwningPlayer(u) return u.owner end
function UnitAlive(u) return u.life > 0.405 end
function GetWidgetLife(u) return u.life end
function SetWidgetLife(u, v) u.life = v end
function BlzGetUnitMaxHP(u) return u.max end
function BlzSetUnitMaxHP(u, v) u.max = v end

dofile(arg[1] .. "/src/core/difficulty.lua")

local function near(a, b) return math.abs(a - b) < 1e-9 end

for n = 1, 7 do
	assert(near(Difficulty.factor("bossHp", n), (n + 1) / 2), "boss factor is (n + 1) / 2 at " .. n)
end
assert(Difficulty.factor("hostileDamage", 1) == 0.70 and Difficulty.factor("hostileDamage", 7) == 1.20, "hostile damage ends")
assert(Difficulty.factor("creepHp", 0) == 1.00 and Difficulty.factor("creepHp", 9) == 1.50, "counts clamp to 1..7")

players[0].playing, players[3].playing, players[8].playing = true, true, true
assert(Difficulty.players() == 2, "only playing user slots count")
Difficulty.update()
assert(Difficulty.current() == 2 and udg_PlayersCount == 2, "update stores the count")

local user = players[0]
assert(Difficulty.hostileScale(aggressive, user, 1) == 0.70, "hostile to user at n = 1")
assert(Difficulty.hostileScale(aggressive, user, 5) == 1.10, "hostile to user at n = 5")
assert(Difficulty.hostileScale(user, aggressive, 1) == 1.00, "user damage is never scaled")
assert(Difficulty.hostileScale(players[1], user, 1) == 1.00, "user vs user is not scaled")
assert(Difficulty.hostileScale(ally, user, 1) == 1.00, "allied non-user is not scaled")
assert(Difficulty.hostileScale(aggressive, ally, 1) == 1.00, "damage to non-user units is not scaled")

Difficulty.update(1)
local event = {source = {owner = aggressive}, target = {owner = user}, amount = 100}
Difficulty.onBeforeDamage(event)
assert(near(event.amount, 70), "onBefore scales once: " .. event.amount)

local creep = {owner = aggressive, life = 180, max = 360}
Difficulty.addCreep(creep)
assert(creep.max == 360 and creep.life == 180, "creep HP unchanged at n = 1")
Difficulty.update(3)
assert(creep.max == 396 and near(creep.life, 198), "n = 3 rescales living creeps x1.1 keeping the proportion")
Difficulty.update(7)
assert(creep.max == 540 and near(creep.life, 270), "n = 7 rescales from the base, not compounding")
local fresh = {owner = aggressive, life = 360, max = 360}
Difficulty.addCreep(fresh)
assert(fresh.max == 540 and fresh.life == 540, "a new spawn takes the current factor at full life")
local dead = {owner = aggressive, life = 0, max = 360}
Difficulty.addCreep(dead)
Difficulty.update(1)
assert(dead.max == 360, "dead creeps are left alone")
assert(creep.max == 360 and near(creep.life, 180) and Difficulty.creepBase(creep) == 360, "back to n = 1")
Difficulty.removeCreep(creep)
Difficulty.update(4)
assert(creep.max == 360, "removed creeps are not rescaled")

print("DIFFICULTY_OK")

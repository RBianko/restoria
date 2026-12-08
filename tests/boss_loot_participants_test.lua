local root = arg[1]

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local init = io.open(root .. "/src/main/trigger_init.lua"):read("a")
local bossAt, meterAt, dropsAt = init:find("SafeCall(Boss.init)", 1, true), init:find("SafeCall(BossMeter.init)", 1, true), init:find("SafeCall(Drops.init)", 1, true)
check(bossAt and meterAt and dropsAt and bossAt < meterAt and meterAt < dropsAt,
	"Boss.init, then BossMeter.init, then Drops.init: the boss death handler (death event, meter finish) runs before the loot handler")

function FourCC(s) return s end
udg_Quest_Index = {[3] = 3, [4] = 4, [6] = 6, [7] = 7, [9] = 9}
udg_Quest_Part = {[3] = 1, [4] = 1, [6] = 1, [7] = 1, [9] = 1}
QuestKit = {IDLE = "idle", get = function() return {state = "active"} end}
MAP_CONTROL_USER, MAP_CONTROL_COMPUTER = "user", "computer"
PLAYER_SLOT_STATE_PLAYING = "playing"
bj_MAX_PLAYERS, bj_UNIT_FACING, PLAYER_NEUTRAL_PASSIVE = 24, 270, 15
EVENT_PLAYER_UNIT_DEATH = "death"
local players = {}
function Player(i)
	players[i] = players[i] or {id = i, controller = i < 12 and MAP_CONTROL_USER or MAP_CONTROL_COMPUTER}
	return players[i]
end
function GetPlayerId(p) return p.id end
function GetPlayerController(p) return p.controller end
function GetPlayerSlotState(p) return "empty" end
function GetPlayerName(p) return "P" .. p.id end
function GetOwningPlayer(u) return u.owner end
function GetWidgetLife(u) return u.life end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function IsUnitHidden(u) return false end
function GetUnitTypeId(u) return u.typeId end
function GetUnitName(u) return "boss" end
function CreateTimer() return {} end
function TimerStart() end
function DestroyTimer() end
function DisplayTimedTextToPlayer() end
function DisplayTimedTextToForce() end
function GetPlayersAll() return "all" end
function GetRectCenterX() return 0 end
function GetRectCenterY() return 0 end
gg_rct________________110 = {}
local created = {}
function CreateItem(id, x, y)
	local it = {code = id, charges = (id:match("^I01") or id == "I029") and 1 or 0}
	created[#created + 1] = it
	return it
end
function RemoveItem() end
function CreateUnit(owner, id) return {typeId = id} end
function RemoveUnit() end
function GetItemCharges(it) return it.charges end
function IsItemPowerup(it) return it.code == "I029" end
function SetItemCharges(it, n) it.charges = n end
function GetItemTypeId(it) return it.code end
function GetItemName(it) return it.code end
function s__ItemStack__staticgetindex(id) return id == "I020" and 5 or 25 end
function AddSpecialEffect() return {} end
function DestroyEffect() end

local handlers, hooks = {}, {}
Events = {
	onUnit = function(event, fn) handlers[#handlers + 1] = fn end,
	onPlayerChat = function() end,
}
Damage = {onAfter = function(fn) hooks.damage = fn end}
Heal = {onApplied = function(fn) hooks.heal = fn end}
BossMeterPanel = {init = function() end, render = function() end, hide = function() end}

local AGGRO = Player(12)
local defs, listeners, fights = {}, {}, {}
for _, id in ipairs({"vulfern", "bernaoz", "taro", "amatista", "noaru", "cospar", "askara", "cronk", "balar", "grif"}) do
	defs[id] = {id = id, name = id, gen = 0, unit = {typeId = "boss", owner = AGGRO, life = 1000, x = 0, y = 0}}
end
local function emit(def, what)
	for _, fn in ipairs(listeners) do
		fn({id = def.id, gen = def.gen, what = what, t = 0})
	end
end
Boss = {
	get = function(id) return defs[id] end,
	onEvent = function(fn) listeners[#listeners + 1] = fn end,
	fightOf = function(u) return fights[u] end,
}
local function bossInit()
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		for _, def in pairs(defs) do
			if def.unit == u then
				emit(def, "death")
			end
		end
	end)
end

dofile(root .. "/src/quests/chain.lua")
dofile(root .. "/src/systems/boss_meter.lua")
dofile(root .. "/src/systems/drops.lua")

local def = defs.vulfern
local function start()
	def.gen = def.gen + 1
	local fight = {def = def, gen = def.gen}
	fights[def.unit] = fight
	emit(def, "start")
	return fight
end
local function hit(owner, target, amount)
	hooks.damage({source = {owner = owner}, target = target, amount = amount})
end
local function kill()
	created = {}
	for _, fn in ipairs(handlers) do
		fn(def.unit)
	end
	local out = {}
	for _, it in ipairs(created) do
		out[#out + 1] = it.charges > 1 and (it.code .. "x" .. it.charges) or it.code
	end
	return table.concat(out, ",")
end
Drops.random = function() return 0 end

local AT_5 = "I029,I029,I029,I01Fx5,I02A,I00K,I01B,I01Z,I001,I002,I01Hx3,I598"
local AT_1 = "I029,I01F,I02A,I01B,I001,I01H,I598"
local AT_2 = "I029,I01Fx2,I02A,I01B,I001,I01H,I598"

for _, order in ipairs({"production", "loot first"}) do
	handlers, listeners = {}, {}
	if order == "production" then
		bossInit()
		BossMeter.init()
		Drops.init()
	else
		Drops.init()
		BossMeter.init()
		bossInit()
	end
	local fight = start()
	local add = {owner = AGGRO, life = 300, x = 100, y = 0}
	fights[add] = fight
	hit(Player(0), def.unit, 100)
	hit(Player(1), def.unit, 100)
	hit(Player(2), add, 50)
	hooks.heal({owner = Player(3)}, {owner = Player(0), x = 200, y = 0}, 40)
	hit(AGGRO, def.unit, 100)
	hooks.heal({owner = Player(5)}, {owner = Player(5), x = 9000, y = 0}, 40)
	hit(Player(4), def.unit, 2000)
	check(BossMeter.participants("vulfern", def.gen) == 5, order .. ": damage to the boss or an add, or a heal in the fight area, makes a participant")
	local got = kill()
	check(got == AT_5, order .. ": five participants give 2 items per slot and counts for 5: " .. got)
	emit(def, "respawn")
	check(kill() == AT_1, order .. ": a death with no fight since the respawn rolls for 1, not for the last kill")
	emit(def, "respawn")
	start()
	hit(Player(6), def.unit, 10)
	emit(def, "reset")
	check(kill() == AT_1, order .. ": a death after a reset rolls for 1")
	start()
	hit(Player(0), def.unit, 10)
	hit(Player(6), def.unit, 10)
	got = kill()
	check(got == AT_2, order .. ": two participants: " .. got)
end

print("BOSS_LOOT_PARTICIPANTS_OK")

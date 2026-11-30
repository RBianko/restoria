local shown = {}
function GetLocalPlayer() return "local" end
function DisplayTimedTextToPlayer(p, x, y, d, msg) shown[#shown + 1] = msg end

bj_MAX_PLAYER_SLOTS = 28
bj_MAX_PLAYERS = 24
EVENT_PLAYER_UNIT_DAMAGED = {name = "damaged"}
ATTACK_TYPE_MELEE, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS = "melee", "normal", "whoknows"
DAMAGE_TYPE_NORMAL, DAMAGE_TYPE_MAGIC = "dnormal", "dmagic"

local triggers = {}
function CreateTrigger()
	local t = {events = {}, actions = {}}
	triggers[#triggers + 1] = t
	return t
end
function Player(i) return "p" .. i end
function TriggerRegisterPlayerUnitEvent(t, p, event, filter) t.events[#t.events + 1] = event end
function TriggerAddAction(t, f) t.actions[#t.actions + 1] = f end

local contexts = {}
local function ctx() return contexts[#contexts] end
function GetTriggerUnit() return ctx().target end
function GetEventDamageSource() return ctx().source end
function BlzGetEventDamageTarget() return ctx().target end
function GetEventDamage() return ctx().amount end
function BlzGetEventIsAttack() return ctx().isAttack end
function BlzSetEventDamage(amount) ctx().amount = amount end

local damagedTrigger = nil
local applied = {}
local calls = {}

local function fireDamage(source, target, amount, isAttack)
	contexts[#contexts + 1] = {source = source, target = target, amount = amount, isAttack = isAttack}
	for _, action in ipairs(damagedTrigger.actions) do
		action()
	end
	local done = table.remove(contexts)
	applied[#applied + 1] = done.target .. "=" .. done.amount
end

function UnitDamageTarget(source, target, amount, attack, ranged, attackType, damageType, weaponType)
	calls[#calls + 1] = table.concat({source, target, amount, tostring(attack), tostring(ranged), attackType, damageType, weaponType}, " ")
	fireDamage(source, target, amount, attack)
	return true
end

dofile(arg[1] .. "/src/core/safe_callbacks.lua")
dofile(arg[1] .. "/src/core/events.lua")
dofile(arg[1] .. "/src/core/damage.lua")

Events.init()
assert(#triggers == 0, "no damage trigger before Damage.init")
Damage.init()
damagedTrigger = triggers[1]
assert(damagedTrigger ~= nil and damagedTrigger.events[1] == EVENT_PLAYER_UNIT_DAMAGED, "Damage.init listens on DAMAGED")

local log = {}
local function reset()
	log, applied, calls = {}, {}, {}
end

local rule = nil
Damage.onBefore(function(e)
	log[#log + 1] = "before1:" .. e.target .. ":" .. e.amount .. ":" .. e.kind
	if rule then rule(e) end
end)
Damage.onBefore(function(e)
	log[#log + 1] = "before2:" .. e.target .. ":" .. e.amount
end)
Damage.onAfter(function(e)
	log[#log + 1] = "after:" .. e.target .. ":" .. e.amount .. ":" .. e.kind .. ":" .. tostring(e.isAttack) .. ":" .. tostring(e.isSpell)
end)

Damage.deal("a", "b", 30, Damage.PHYSICAL)
Damage.deal("a", "b", 40, Damage.ELEMENTAL)
Damage.deal("a", "b", 50)
assert(calls[1] == "a b 30 false false melee dnormal whoknows", calls[1])
assert(calls[2] == "a b 40 false false normal dmagic whoknows", calls[2])
assert(calls[3] == "a b 50 false false melee dnormal whoknows", calls[3])
assert(table.concat(log, ",") == "before1:b:30:physical,before2:b:30,after:b:30:physical:false:true,"
	.. "before1:b:40:elemental,before2:b:40,after:b:40:elemental:false:true,"
	.. "before1:b:50:physical,before2:b:50,after:b:50:physical:false:true", table.concat(log, ","))

reset()
fireDamage("a", "b", 12, true)
assert(table.concat(log, ",") == "before1:b:12:physical,before2:b:12,after:b:12:physical:true:false", "engine attack: " .. table.concat(log, ","))

reset()
rule = function(e) e.amount = e.amount * 2 end
Damage.deal("a", "b", 10, Damage.ELEMENTAL)
assert(table.concat(log, ",") == "before1:b:10:elemental,before2:b:20,after:b:20:elemental:false:true", "modified amount: " .. table.concat(log, ","))
assert(applied[1] == "b=20", applied[1])

reset()
local okDeal, landed = Damage.deal("a", "b", 10, Damage.ELEMENTAL)
assert(okDeal == true and landed == 20, "Damage.deal returns the landed amount: " .. tostring(landed))

reset()
rule = function(e) e.amount = -5 end
Damage.deal("a", "b", 10)
assert(applied[1] == "b=0", "negative amount clamped: " .. applied[1])

reset()
local outerSeen = nil
rule = function(e)
	if e.target == "b" then
		Damage.deal("a", "c", 7, Damage.ELEMENTAL)
		e.amount = 33
		outerSeen = e.source .. ">" .. e.target .. ":" .. e.kind
	end
end
Damage.deal("a", "b", 100, Damage.PHYSICAL)
assert(outerSeen == "a>b:physical", "outer event after nested damage: " .. tostring(outerSeen))
assert(table.concat(applied, ",") == "c=7,b=33", "nested applied first, outer keeps its amount: " .. table.concat(applied, ","))
assert(table.concat(log, ",") == "before1:b:100:physical,before1:c:7:elemental,before2:c:7,after:c:7:elemental:false:true,before2:b:33,after:b:33:physical:false:true", table.concat(log, ","))

reset()
local engineKind = nil
rule = function(e)
	if e.target == "b" then
		UnitDamageTarget("x", "y", 3, true, false, "hero", "dnormal", "whoknows")
	elseif e.target == "y" then
		engineKind = e.kind .. ":" .. tostring(e.isAttack)
	end
end
Damage.deal("a", "b", 10, Damage.ELEMENTAL)
assert(engineKind == "physical:true", "other damage during Damage.deal does not take its kind: " .. tostring(engineKind))

reset()
local depthReached = 0
rule = function(e)
	depthReached = depthReached + 1
	Damage.deal(e.target, e.source, 1)
end
shown = {}
Damage.deal("a", "b", 1)
assert(depthReached == Damage.MAX_DEPTH, "depth guard stops endless recursion at " .. depthReached)
assert(#applied == Damage.MAX_DEPTH, "every nested hit still applies: " .. #applied)
assert(#shown == 1 and shown[1]:find("nested deeper"), "guard reports once: " .. tostring(shown[1]))

reset()
rule = nil
Damage.deal("a", "b", 5)
assert(#log == 3, "engine usable after the guard tripped")

print("CORE_DAMAGE_OK")

local shown = {}
function GetLocalPlayer() return "local" end
function DisplayTimedTextToPlayer(p, x, y, d, msg) shown[#shown + 1] = msg end

bj_MAX_PLAYER_SLOTS = 28
bj_MAX_PLAYERS = 24
EVENT_PLAYER_UNIT_DEATH = {name = "death"}
EVENT_PLAYER_UNIT_SPELL_EFFECT = {name = "spell effect"}
EVENT_PLAYER_UNIT_PICKUP_ITEM = {name = "pickup"}
ATTACK_TYPE_MELEE, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS = "melee", "normal", "whoknows"

local triggers = {}
function CreateTrigger()
	local t = {events = {}, chats = {}, actions = {}}
	triggers[#triggers + 1] = t
	return t
end
function Player(i) return "p" .. i end
function TriggerRegisterPlayerUnitEvent(t, p, event, filter) t.events[#t.events + 1] = {player = p, event = event} end
function TriggerRegisterPlayerChatEvent(t, p, text, exact) t.chats[#t.chats + 1] = {player = p, text = text, exact = exact} end
function TriggerAddAction(t, f) t.actions[#t.actions + 1] = f end
function FourCC(s) return string.unpack(">I4", s) end

local fake = {}
function GetTriggerUnit() return fake.unit end
function GetTriggerPlayer() return fake.player end
function GetEventPlayerChatString() return fake.chat end
function GetSpellAbilityId() return fake.ability end
function GetSpellTargetUnit() return fake.target end
function GetSpellTargetX() return fake.x end
function GetSpellTargetY() return fake.y end
function GetUnitAbilityLevel(u, id) return fake.levels[id] or 0 end

dofile(arg[1] .. "/src/core/safe_callbacks.lua")
dofile(arg[1] .. "/src/core/events.lua")
dofile(arg[1] .. "/src/core/spells.lua")
dofile(arg[1] .. "/src/core/damage.lua")

local function fire(t)
	for _, action in ipairs(t.actions) do
		action()
	end
end

local function triggerFor(event)
	local found = nil
	for _, t in ipairs(triggers) do
		if t.events[1] and t.events[1].event == event then
			assert(found == nil, "one trigger per event type: " .. event.name)
			found = t
		end
	end
	return found
end

local calls = {}
Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u) calls[#calls + 1] = "a:" .. u end)
Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u) local s = nil; return s .. u end)
Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u) calls[#calls + 1] = "c:" .. u end)
assert(#triggers == 0, "no handles before Events.init")

Events.init()
local death = triggerFor(EVENT_PLAYER_UNIT_DEATH)
assert(death ~= nil and #death.events == 28, "registered for every player slot")
assert(death.events[1].player == "p0" and death.events[28].player == "p27")

fake.unit = "u1"
fire(death)
assert(table.concat(calls, ",") == "a:u1,c:u1", "registration order, later handlers survive an error: " .. table.concat(calls, ","))
assert(#shown == 1 and shown[1]:find("concatenate"), "error reported: " .. tostring(shown[1]))

Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u) calls[#calls + 1] = "d:" .. u end)
assert(#triggers == 1, "existing event type reuses its trigger")
calls = {}
fire(death)
assert(table.concat(calls, ",") == "a:u1,c:u1,d:u1", table.concat(calls, ","))

local picked = nil
Events.onUnit(EVENT_PLAYER_UNIT_PICKUP_ITEM, function(u) picked = u end)
assert(#triggers == 2, "new event type after init creates its trigger at once")
fake.unit = "u2"
fire(triggerFor(EVENT_PLAYER_UNIT_PICKUP_ITEM))
assert(picked == "u2")

local chats = {}
Events.onPlayerChat("-save", true, function(p, msg) chats[#chats + 1] = "exact:" .. p .. ":" .. msg end)
Events.onPlayerChat("-load ", false, function(p, msg) chats[#chats + 1] = "prefix:" .. p .. ":" .. msg end)
local chatTrigger = triggers[3]
assert(chatTrigger ~= nil and #chatTrigger.chats == 24, "one chat trigger for every user slot")
assert(chatTrigger.chats[1].text == "" and chatTrigger.chats[1].exact == false)
local function say(p, msg)
	fake.player, fake.chat = p, msg
	fire(chatTrigger)
end
say("p0", "-save")
say("p0", "-save now")
say("p1", "-load abc")
say("p1", "x -load abc")
assert(table.concat(chats, ",") == "exact:p0:-save,prefix:p1:-load abc", table.concat(chats, ","))
Events.onPlayerChat("-x", true, function() end)
assert(#triggers == 3, "chat handlers share one trigger")

local cast = nil
Spells.register("A005", function(caster, target, level, x, y)
	cast = {caster, target, level, x, y}
end)
local spell = triggerFor(EVENT_PLAYER_UNIT_SPELL_EFFECT)
assert(spell ~= nil, "Spells listens on SPELL_EFFECT")
fake.unit, fake.ability, fake.target, fake.x, fake.y = "hero", FourCC("A005"), "foe", 10, 20
fake.levels = {[FourCC("A005")] = 3}
fire(spell)
assert(cast and cast[1] == "hero" and cast[2] == "foe" and cast[3] == 3 and cast[4] == 10 and cast[5] == 20, "spell args")
cast = nil
fake.ability = FourCC("A0ZZ")
fire(spell)
assert(cast == nil, "unregistered ability ignored")

Spells.register(FourCC("A006"), function() cast = "numeric id" end)
assert(#triggers == 4, "one SPELL_EFFECT trigger for all spells")
fake.ability = FourCC("A006")
fire(spell)
assert(cast == "numeric id")
assert(not pcall(Spells.register, "A005", function() end), "duplicate registration rejected")

local dealt = {}
function PK_DE_DamageTarget(s, t, amount, kind, attackType, weaponType, anti)
	dealt[#dealt + 1] = table.concat({s, t, amount, kind, attackType, weaponType, tostring(anti)}, " ")
end
Damage.deal("a", "b", 30, Damage.PHYSICAL)
Damage.deal("a", "b", 40, Damage.ELEMENTAL)
Damage.deal("a", "b", 50)
assert(dealt[1] == "a b 30 physical melee whoknows false", dealt[1])
assert(dealt[2] == "a b 40 elemental normal whoknows false", dealt[2])
assert(dealt[3] == "a b 50 physical melee whoknows false", dealt[3])

print("CORE_EVENTS_OK")

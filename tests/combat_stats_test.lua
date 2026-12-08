local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b, tolerance) return math.abs(a - b) < (tolerance or 1e-9) end

function GetLocalPlayer() return "local" end
function DisplayTimedTextToPlayer(p, x, y, d, msg) error("Lua error in a handler: " .. msg) end
bj_MAX_PLAYER_SLOTS = 28
bj_MAX_PLAYERS = 24
EVENT_PLAYER_UNIT_DAMAGED = {name = "damaged"}
ATTACK_TYPE_MELEE, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS = "melee", "normal", "whoknows"
DAMAGE_TYPE_NORMAL, DAMAGE_TYPE_MAGIC = "dnormal", "dmagic"
UNIT_STATE_LIFE = "life"

local triggers = {}
function CreateTrigger()
	local t = {actions = {}}
	triggers[#triggers + 1] = t
	return t
end
function Player(i) return "p" .. i end
function TriggerRegisterPlayerUnitEvent() end
function TriggerAddAction(t, f) t.actions[#t.actions + 1] = f end

local contexts = {}
local function ctx() return contexts[#contexts] end
function GetTriggerUnit() return ctx().target end
function GetEventDamageSource() return ctx().source end
function BlzGetEventDamageTarget() return ctx().target end
function GetEventDamage() return ctx().amount end
function BlzGetEventIsAttack() return ctx().isAttack end
function BlzSetEventDamage(amount) ctx().amount = amount end

local landed = {}
local function fire(source, target, amount, isAttack)
	contexts[#contexts + 1] = {source = source, target = target, amount = amount, isAttack = isAttack}
	for _, action in ipairs(triggers[1].actions) do
		action()
	end
	local done = table.remove(contexts)
	landed[#landed + 1] = done.amount
	return done.amount
end
function UnitDamageTarget(source, target, amount, attack)
	fire(source, target, amount, attack)
	return true
end

local tags = {}
function CreateTextTagUnitBJ(text, u, z, size, r, g, b) tags[#tags + 1] = {text = text, size = size, color = {r, g, b}}; return tags[#tags] end
function SetTextTagPos() end
function SetTextTagVelocityBJ(tag, speed, angle) tag.speed, tag.angle = speed, angle end
function SetTextTagText() end
function SetTextTagVelocity() end
function TextTagSize2Height(size) return size * 0.023 / 10 end
function CreateTimer() return {} end
function TimerStart() end
function PauseTimer() end
Clock = {now = function() return 0 end, fine = function() return 0 end}
function SetTextTagPermanent() end
function SetTextTagLifespan() end
function SetTextTagFadepoint() end
function GetUnitX() return 0 end
function GetUnitY() return 0 end
function GetRandomReal(a) return a end
function I2S(i) return tostring(i) end
function R2I(r) return math.floor(r) end
function UnitAlive(u) return u.life > 0.405 end
function GetUnitState(u) return u.life end
function SetUnitState(u, _, value) u.life = math.max(0, math.min(value, u.max)) end

local stats = {}
Stats = {get = function(u, stat) return (stats[u] or {})[stat] or 0 end}

dofile(root .. "/src/core/safe_callbacks.lua")
dofile(root .. "/src/core/events.lua")
dofile(root .. "/src/core/damage.lua")
dofile(root .. "/src/core/crit_pop.lua")
dofile(root .. "/src/core/heal.lua")
dofile(root .. "/src/core/combat_stats.lua")
Events.init()
Damage.init()
CombatStats.install()

-- Pure rules.
local queue, used = {}, 0
local function random()
	used = used + 1
	return table.remove(queue, 1)
end
local function rolls(...)
	queue, used = {...}, 0
end
check(CombatStats.CRIT_BASE == 1.5, "base crit multiplier x1.5")
check(select(1, CombatStats.critPair(Damage.PHYSICAL)) == "critChance" and select(2, CombatStats.critPair(Damage.PHYSICAL)) == "critDamage", "physical rolls the crit pair")
check(select(1, CombatStats.critPair(Damage.ELEMENTAL)) == "spellCritChance" and select(2, CombatStats.critPair("heal")) == "spellCritDamage", "magic and heals roll the spell pair")
rolls()
check(CombatStats.critFactor(0, 0.5, false, random) == nil and used == 0, "no chance: no crit and no roll")
rolls(0.19)
check(CombatStats.critFactor(0.2, 0, false, random) == 1.5, "a roll under the chance crits x1.5")
rolls(0.2)
check(CombatStats.critFactor(0.2, 0, false, random) == nil, "a roll at the chance does not crit")
rolls(0.1)
check(near(CombatStats.critFactor(0.2, 0.75, false, random), 2.25), "crit damage adds to the base")
rolls()
check(near(CombatStats.critFactor(0, 0.25, true, random), 1.75) and used == 0, "a forced crit needs no roll")

-- The engine.
CombatStats.random = random
local hero, priest, creep = "hero", "priest", "creep"
stats[hero] = {critChance = 0.2, critDamage = 0.5, spellCritChance = 0.1, spellCritDamage = 0.25}
stats[priest] = {spellCritChance = 0.1, spellCritDamage = 0.25, healPower = 0.2}
local after, seenBefore = {}, {}
Damage.onBefore(function(e) seenBefore[#seenBefore + 1] = e.amount end)
Damage.onAfter(function(e) after[#after + 1] = e end)
local function last() return after[#after] end

rolls(0.1)
check(fire(hero, "t1", 100, true) == 200 and last().crit == true, "an attack crit lands x(1.5 + 0.5)")
check(seenBefore[#seenBefore] == 200, "onBefore handlers see the crit amount")
rolls(0.5)
check(fire(hero, "t1", 100, true) == 100 and last().crit == false, "a missed roll is a plain attack")
rolls(0.1)
Damage.deal(hero, "t1", 100, Damage.PHYSICAL)
check(landed[#landed] == 200 and last().crit, "a physical skill rolls the crit pair")
rolls(0.05)
Damage.deal(hero, "t1", 100, Damage.ELEMENTAL)
check(near(landed[#landed], 175) and last().crit, "a magic skill rolls the spell pair: x(1.5 + 0.25)")
rolls(0.15)
Damage.deal(hero, "t1", 100, Damage.ELEMENTAL)
check(landed[#landed] == 100 and not last().crit, "spell crit chance 0.1 misses at 0.15 although crit chance is 0.2")
rolls(0)
Damage.deal(hero, "t1", 100, Damage.PHYSICAL, Damage.NO_CRIT)
check(landed[#landed] == 100 and used == 0 and not last().crit, "NO_CRIT never rolls")
rolls(0)
check(fire(hero, "t1", 100, false) == 100 and used == 0, "engine damage that is neither an attack nor Damage.deal never crits")
rolls(0)
check(fire(creep, "t1", 100, true) == 100 and used == 0, "a unit without the stats never crits and never rolls")
rolls(0.1, 0.5, 0.1)
for _, t in ipairs({"a1", "a2", "a3"}) do
	Damage.deal(hero, t, 100, Damage.PHYSICAL)
end
check(landed[#landed - 2] == 200 and landed[#landed - 1] == 100 and landed[#landed] == 200 and used == 3, "each target of an area hit rolls on its own")

local exposed = "exposed"
Damage.critIf(function(e) return e.isAttack and e.target == exposed end)
rolls(0.99)
check(fire(hero, exposed, 100, true) == 200 and used == 0, "a forced crit uses the stat multiplier without a roll")
rolls(0.99)
check(fire(creep, exposed, 100, true) == 150, "a forced crit of a unit without stats is x1.5")
rolls(0.99)
Damage.deal(hero, exposed, 100, Damage.PHYSICAL, Damage.NO_CRIT)
check(landed[#landed] == 100, "NO_CRIT wins over a forced crit")

-- Heals.
local ally = {life = 100, max = 10000}
rolls(0.05)
tags = {}
local healed, crit = Heal.apply(priest, ally, 100)
check(near(healed, 100 * 1.2 * 1.75) and crit == true, "a heal crit: x(1 + heal power) x(1.5 + spell crit damage), got " .. healed)
local function colored(tag, source, crit) local r, g, b = CritPop.color(source, crit) return tag.color[1] == r and tag.color[2] == g and tag.color[3] == b end
check(#tags == 1 and colored(tags[1], "heal", true) and near(tags[1].size, 15 * CritPop.CURVE.start), "a heal crit pops in the accented green from 0.6 of size 15")
rolls(0.5)
tags = {}
healed, crit = Heal.apply(priest, ally, 100)
check(near(healed, 120) and crit == false and colored(tags[1], "heal", false) and tags[1].size == 11, "a plain heal stays green")
rolls(0)
healed = Heal.apply(priest, ally, 100, Heal.NO_CRIT)
check(near(healed, 120) and used == 0, "Heal.NO_CRIT never rolls")
rolls(0)
healed = Heal.apply(nil, ally, 100)
check(near(healed, 100) and used == 0, "a heal without a source never crits")
rolls(0)
stats[hero].critChance = 1.0
healed = Heal.apply(hero, ally, 100)
check(near(healed, 100 * 1.75), "a heal rolls the spell pair, never crit chance")

-- Dodge and parry.
check(CombatStats.AVOID_CAP == 0.5, "avoidance cap 50 %")
local function combined(d, p) return 1 - (1 - d) * (1 - p) end
local d, p = CombatStats.avoidChances(0.10, 0.20)
check(near(d, 0.10) and near(p, 0.20), "under the cap nothing changes")
d, p = CombatStats.avoidChances(0.40, 0.40)
check(near(combined(d, p), 0.5) and near(d, p) and d < 0.40, "over the cap both scale to a combined 50 %: " .. d .. " " .. p)
d, p = CombatStats.avoidChances(0.60, 0.30)
check(near(combined(d, p), 0.5) and near(d / p, 2.0), "scaled in proportion: " .. d .. " " .. p)
d, p = CombatStats.avoidChances(0.80, 0)
check(near(d, 0.5) and p == 0, "one stat alone is capped at 50 %")
d, p = CombatStats.avoidChances(1.5, 1.5)
check(near(combined(d, p), 0.5), "far over the cap")
d, p = CombatStats.avoidChances(0.3, 0.3, 0.6)
check(near(d, 0.3) and near(p, 0.3), "another cap")

rolls()
check(CombatStats.avoid(0, 0, random) == nil and used == 0, "no stats: no roll")
rolls(0.09)
check(CombatStats.avoid(0.10, 0.20, random) == "dodge" and used == 1, "dodge rolls first")
rolls(0.5, 0.19)
check(CombatStats.avoid(0.10, 0.20, random) == "parry" and used == 2, "parry rolls when dodge failed")
rolls(0.5, 0.5)
check(CombatStats.avoid(0.10, 0.20, random) == nil, "both fail")
rolls(0.0)
check(CombatStats.avoid(0, 0.20, random) == "parry" and used == 1, "no dodge: parry alone rolls once")
rolls(0.30, 0.30)
check(CombatStats.avoid(0.60, 0.60, random) == nil, "capped chances: a roll of 0.30 avoids nothing (each is about 0.29)")

local tank = "tank"
stats[tank] = {dodge = 0.10, parry = 0.20}
local avoided, beforeCount, afterCount = {}, #seenBefore, #after
Damage.onAvoided(function(e) avoided[#avoided + 1] = e end)
rolls(0.0)
check(fire(creep, tank, 100, true) == 0 and avoided[#avoided].avoided == "dodge", "a dodged attack lands 0")
check(#seenBefore == beforeCount and #after == afterCount, "an avoided attack runs no onBefore and no onAfter handler")
rolls(0.5, 0.0)
check(fire(creep, tank, 100, true) == 0 and avoided[#avoided].avoided == "parry" and avoided[#avoided].amount == 0, "a parried attack lands 0")
rolls(0.5, 0.5)
check(fire(creep, tank, 100, true) == 100 and #after == afterCount + 1, "a hit that is not avoided goes on")
rolls(0.0)
local count = #avoided
Damage.deal(creep, tank, 100, Damage.PHYSICAL)
check(landed[#landed] == 100 and #avoided == count and used == 0, "a skill is never avoided")
rolls(0.0)
check(fire(creep, tank, 100, false) == 100 and used == 0, "engine spell damage is never avoided")
rolls(0.0)
check(fire(creep, "t1", 100, true) == 100 and used == 0, "a unit without the stats never avoids and never rolls")

-- Block.
check(CombatStats.BLOCK_MINIMUM == 3, "block floor 3")
check(near(CombatStats.blocked(100, 13.5), 86.5), "block subtracts")
check(near(CombatStats.blocked(10, 13.5), 3), "never below the minimum")
check(near(CombatStats.blocked(2, 13.5), 2) and near(CombatStats.blocked(3, 13.5), 3), "hits of the minimum or less stay")
check(near(CombatStats.blocked(100, 13.5, 5), 86.5) and near(CombatStats.blocked(10, 13.5, 5), 5), "another minimum")
rolls()
check(CombatStats.block(100, 0, 10, random) == 100 and used == 0, "no block chance: no roll")
rolls()
check(CombatStats.block(100, 0.25, 0, random) == 100 and used == 0, "no block amount: no roll")
rolls()
check(CombatStats.block(0, 0.25, 10, random) == 0 and used == 0, "nothing to block: no roll")
rolls(0.24)
check(CombatStats.block(100, 0.25, 10, random) == 90 and used == 1, "a roll under the chance blocks the amount")
rolls(0.25)
check(CombatStats.block(100, 0.25, 10, random) == 100, "a roll at the chance does not block")
rolls(0.0)
check(CombatStats.block(11, 0.25, 10, random) == 3, "a blocked hit keeps the floor")
check(CombatStats.blockChance(1.4) == 1 and CombatStats.blockChance(-0.1) == 0 and CombatStats.blockChance(0.3) == 0.3, "block chance capped at 100 %")
rolls(0.999)
check(CombatStats.block(100, 1.4, 10, random) == 90 and used == 0, "a chance over 100 % always blocks without a roll")
rolls(0.0)
check(near(CombatStats.block(100, 0.80, 10, random), 90), "block is not part of the 50 % avoidance cap")

local guard, druid = "guard", "druid"
stats[guard] = {blockChance = 0.25, blockAmount = 10}
stats[druid] = {dodge = 0.10, blockChance = 0.25, blockAmount = 10}
rolls(0.1)
check(fire(creep, guard, 100, true) == 90 and last().blocked == 10, "a blocked attack lands the amount less the block")
rolls(0.5)
check(fire(creep, guard, 100, true) == 100 and last().blocked == nil, "a failed block roll")
rolls(0.0)
check(fire(creep, guard, 2, true) == 2 and last().blocked == nil, "a hit under the floor is not marked blocked")
rolls(0.0)
Damage.deal(creep, guard, 100, Damage.PHYSICAL)
check(landed[#landed] == 100 and used == 0, "a skill is never blocked")
rolls(0.0)
check(fire(creep, guard, 100, false) == 100 and used == 0, "engine spell damage is never blocked")
rolls(0.0)
check(fire(creep, druid, 100, true) == 0 and used == 1 and avoided[#avoided].avoided == "dodge", "a dodged attack is never blocked: the block does not roll")
rolls(0.5, 0.0)
check(fire(creep, druid, 100, true) == 90 and used == 2, "dodge rolls first, the block after it failed")
rolls(0.1, 0.1)
check(fire(hero, guard, 100, true) == 190 and used == 2 and last().crit, "the block comes off the crit amount")
local halved = "halved"
stats[halved] = {blockChance = 0.25, blockAmount = 10}
Damage.onBefore(function(e) if e.target == halved then e.amount = e.amount / 2 end end)
local finals = {}
Damage.onFinal(function(e) if e.target == halved then finals[#finals + 1] = e.amount end end)
rolls(0.0)
check(fire(creep, halved, 100, true) == 40 and finals[#finals] == 40, "the block runs after every onBefore handler and before the onFinal ones")

udg_TextSize_dmg, udg_Text_Duration, PLAYER_NEUTRAL_AGGRESSIVE = 7.5, 2.0, 12
function GetOwningPlayer() return "p0" end
dofile(root .. "/src/systems/damage_printer.lua")
tags = {}
rolls(0.0)
fire(creep, guard, 100, true)
check(#tags == 2 and tags[1].text == "Block" and tags[2].text == "90", "a blocked hit floats Block and its number")
tags = {}
rolls(0.0)
fire(creep, druid, 100, true)
check(#tags == 1 and tags[1].text == "Dodge", "a dodged hit floats Dodge")
tags = {}
rolls(0.9)
fire(creep, guard, 100, true)
check(#tags == 1 and tags[1].text == "100", "an unblocked hit floats only its number")
check(colored(tags[1], "unit", false) and tags[1].angle == 90, "a plain hit on a player's unit floats up in grey")
tags = {}
rolls(0.0, 0.9)
fire(hero, guard, 100, true)
check(#tags == 1 and tags[1].text == "200" and colored(tags[1], "unit", true) and near(tags[1].size, 7.5 * 1.6 * CritPop.CURVE.start), "a crit pops in white from 0.6 of x1.6")
check(tags[1].angle == 0 or tags[1].angle == 180, "a crit moves only sideways")
function GetOwningPlayer() return "p12" end
tags = {}
rolls(0.0)
fire(hero, "t1", 100, true)
check(#tags == 1 and colored(tags[1], "creep", true), "a crit on a creep pops in the accented red")
tags = {}
rolls()
fire(creep, "t1", 100, true)
check(#tags == 1 and colored(tags[1], "creep", false) and tags[1].size == 7.5 and tags[1].angle == 90, "a plain hit on a creep floats up in red")
tags = {}
rolls(0.0)
Damage.deal(hero, "t1", 100, Damage.ELEMENTAL)
check(#tags == 1 and colored(tags[1], "magic", true) and near(tags[1].size, 15 * CritPop.CURVE.start), "a magic crit pops in the accented blue")
tags = {}
rolls(0.9)
Damage.deal(hero, "t1", 100, Damage.ELEMENTAL)
check(#tags == 1 and colored(tags[1], "magic", false) and tags[1].size == 11, "a plain magic hit stays blue")

print("COMBAT_STATS_OK")

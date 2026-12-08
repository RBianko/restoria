local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
bj_MAX_INVENTORY = 6

local deindex = nil
local indexed = nil
function OnUnitDeindex(f) deindex = f end
function GetIndexedUnit() return indexed end

local players = {{id = 1}, {id = 2}}
udg_HeroPlayer = {}
function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id end
function UnitItemInSlot(u, slot) return u.slots[slot + 1] end
function GetItemTypeId(it) return FourCC(it.code) end

dofile(root .. "/src/core/stats.lua")
dofile(root .. "/src/systems/item_stats.lua")
Stats.init()

local function unit(owner, ...)
	local u = {owner = owner, slots = {}}
	local codes = {...}
	for i = 1, #codes do
		u.slots[i] = {code = codes[i]}
	end
	return u
end
local function near(a, b) return math.abs(a - b) < 1e-9 end
local function check(u, sp, hp, label)
	local gotSp, gotHp = Stats.get(u, "spellPower"), Stats.get(u, "healPower")
	assert(near(gotSp, sp) and near(gotHp, hp), label .. ": expected " .. sp .. "/" .. hp .. ", got " .. gotSp .. "/" .. gotHp)
end

local hero = unit(players[1], "I00H", "I000", "I02G", "I001")
udg_HeroPlayer[1] = hero
check(hero, 0.06, 0.03, "sum over slots, unknown item ignored")

local twins = unit(players[2], "I000", "I000")
udg_HeroPlayer[2] = twins
check(twins, 0.06, 0, "duplicates stack")

local pet = unit(players[1], "I02M", "I00B")
check(pet, 0, 0, "a unit that is not the player's hero reads 0")
Stats.refresh(pet)
check(hero, 0.06, 0.03, "pet items never reach the hero")

local leaving = hero.slots[2]
Stats.refresh(hero, leaving)
check(hero, 0.03, 0.03, "item being dropped is skipped while still in its slot")
hero.slots[2] = nil
hero.slots[5] = {code = "I02M"}
check(hero, 0.03, 0.03, "cached until the dispatcher refreshes")
Stats.refresh(hero)
check(hero, 0.05, 0.03, "refresh recomputes from the slots")

local swapped = unit(players[1], "I031", "I00B")
Stats.refresh(swapped)
check(swapped, 0, 0, "items picked up before the unit becomes the hero do not count yet")
udg_HeroPlayer[1] = swapped
check(swapped, 0.05, 0.04, "new hero reads its items as soon as it is assigned")
check(hero, 0, 0, "replaced hero reads 0")

local fresh = unit(players[2], "I00H")
udg_HeroPlayer[2] = fresh
check(fresh, 0.01, 0.01, "first read without a cache computes")

indexed = swapped
deindex()
swapped.slots[1] = nil
check(swapped, 0, 0.04, "deindex drops the cache")

local bonus = 0
Stats.addSource(function(u, totals)
	if u == swapped then
		totals.spellPower = totals.spellPower + bonus
	end
end)
bonus = 0.5
Stats.refresh(swapped)
check(swapped, 0.5, 0.04, "extra sources add to the item totals")

assert(not pcall(Stats.get, swapped, "power"), "unknown stat read accepted")
assert(not pcall(Stats.define, "I000", {spellPower = 1}), "item defined twice accepted")
assert(not pcall(Stats.define, "I0ZZ", {power = 1}), "unknown stat defined")

local NEW_STATS = {"critChance", "critDamage", "spellCritChance", "spellCritDamage", "castingSpeed", "dodge", "parry"}
for _, stat in ipairs(NEW_STATS) do
	assert(Stats.isStat(stat), stat .. " is a stat")
	assert(Stats.get(swapped, stat) == 0, stat .. " starts at 0")
	assert(Stats.get(pet, stat) == 0, stat .. " of a unit that is not a hero")
end
assert(not Stats.isStat("power") and Stats.isStat("spellPower"), "isStat")

Stats.define("I0Z1", {critChance = 0.05, dodge = 0.04, castingSpeed = 0.10})
Stats.define("I0Z2", {parry = 0.10, spellCritDamage = 0.25})
local fighter = unit(players[2], "I0Z1", "I0Z1", "I0Z2")
udg_HeroPlayer[2] = fighter
assert(near(Stats.get(fighter, "critChance"), 0.10) and near(Stats.get(fighter, "dodge"), 0.08), "new stats stack over slots")
assert(near(Stats.get(fighter, "parry"), 0.10) and near(Stats.get(fighter, "spellCritDamage"), 0.25), "parry and spell crit damage rows")
assert(near(Stats.get(fighter, "castingSpeed"), 0.20), "casting speed row")

local level = 0
Stats.addSource(function(u, totals)
	if u == fighter then
		totals.critChance = totals.critChance + 0.20 * level
	end
end, {live = true})
assert(near(Stats.get(fighter, "critChance"), 0.10), "a live source at level 0 adds nothing")
level = 1
assert(near(Stats.get(fighter, "critChance"), 0.30), "a live source is read on every get, without a refresh")
assert(near(Stats.get(fighter, "dodge"), 0.08), "a live source leaves other stats alone")
level = 0
assert(near(Stats.get(fighter, "critChance"), 0.10), "a live source is never cached")
assert(Stats.get(pet, "critChance") == 0, "a live source never reaches a unit that is not a hero")

print("STATS_OK")

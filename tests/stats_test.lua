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
check(hero, 0.15, 0.15, "sum over slots, unknown item ignored")

local twins = unit(players[2], "I000", "I000")
udg_HeroPlayer[2] = twins
check(twins, 0.20, 0, "duplicates stack")

local pet = unit(players[1], "I02M", "I00B")
check(pet, 0, 0, "a unit that is not the player's hero reads 0")
Stats.refresh(pet)
check(hero, 0.15, 0.15, "pet items never reach the hero")

local leaving = hero.slots[2]
Stats.refresh(hero, leaving)
check(hero, 0.05, 0.15, "item being dropped is skipped while still in its slot")
hero.slots[2] = nil
hero.slots[5] = {code = "I02M"}
check(hero, 0.05, 0.15, "cached until the dispatcher refreshes")
Stats.refresh(hero)
check(hero, 0.25, 0.15, "refresh recomputes from the slots")

local swapped = unit(players[1], "I031", "I00B")
Stats.refresh(swapped)
check(swapped, 0, 0, "items picked up before the unit becomes the hero do not count yet")
udg_HeroPlayer[1] = swapped
check(swapped, 0.15, 0.10, "new hero reads its items as soon as it is assigned")
check(hero, 0, 0, "replaced hero reads 0")

local fresh = unit(players[2], "I00H")
udg_HeroPlayer[2] = fresh
check(fresh, 0.05, 0.05, "first read without a cache computes")

indexed = swapped
deindex()
swapped.slots[1] = nil
check(swapped, 0, 0.10, "deindex drops the cache")

local bonus = 0
Stats.addSource(function(u, totals)
	if u == swapped then
		totals.spellPower = totals.spellPower + bonus
	end
end)
bonus = 0.5
Stats.refresh(swapped)
check(swapped, 0.5, 0.10, "extra sources add to the item totals")

assert(not pcall(Stats.get, swapped, "power"), "unknown stat read accepted")
assert(not pcall(Stats.define, "I000", {spellPower = 1}), "item defined twice accepted")
assert(not pcall(Stats.define, "I0ZZ", {power = 1}), "unknown stat defined")

print("STATS_OK")

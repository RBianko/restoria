local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
local function code(id) return string.pack(">I4", id) end
bj_MAX_INVENTORY = 6
bj_MAX_PLAYER_SLOTS = 2

local deindex = nil
local indexed = nil
function OnUnitDeindex(f) deindex = f end
function GetIndexedUnit() return indexed end

local players = {{id = 1}, {id = 2}}
function Player(i) return players[i + 1] end
udg_HeroPlayer = {}
function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id end
function UnitItemInSlot(u, slot) return u.slots[slot + 1] end
function GetItemTypeId(it) return FourCC(it.code) end

local disabled = {}
function SetPlayerAbilityAvailable(p, id, available) disabled[#disabled + 1] = code(id) end

local removedBuffs = {}
function GetUnitAbilityLevel(u, id) return u.abilities[code(id)] or 0 end
function UnitAddAbility(u, id)
	if u.abilities[code(id)] then return false end
	u.abilities[code(id)] = 1
	return true
end
function UnitRemoveAbility(u, id)
	local c = code(id)
	if c:sub(1, 1) == "B" then
		removedBuffs[#removedBuffs + 1] = c
	end
	if not u.abilities[c] then return false end
	u.abilities[c] = nil
	return true
end
function SetUnitAbilityLevel(u, id, level) u.abilities[code(id)] = level end

local statsSource = nil
local STAT_NAMES = {spellPower = true, healPower = true, critChance = true, critDamage = true, spellCritChance = true,
	spellCritDamage = true, castingSpeed = true, dodge = true, parry = true}
Stats = {addSource = function(f) statsSource = f end, isStat = function(stat) return STAT_NAMES[stat] == true end}

dofile(root .. "/src/systems/item_sets.lua")
ItemSets.init()
assert(#disabled == 26, "tooltips disabled for every player: " .. #disabled)
assert(statsSource == ItemSets.addStats, "set stats registered as a Stats source")

local function unit(owner, ...)
	local u = {owner = owner, slots = {}, abilities = {}}
	local codes = {...}
	for i = 1, #codes do
		u.slots[i] = {code = codes[i]}
	end
	return u
end
local function abilities(u)
	local list = {}
	for c, level in pairs(u.abilities) do
		list[#list + 1] = c .. (level > 1 and (":" .. level) or "")
	end
	table.sort(list)
	return table.concat(list, ",")
end
local function check(u, expected, label)
	local got = abilities(u)
	assert(got == expected, label .. "\n  expected: " .. expected .. "\n  got:      " .. got)
end

local hero = unit(players[1])
udg_HeroPlayer[1] = hero

ItemSets.refresh(hero)
check(hero, "", "no pieces, nothing")

hero.slots[1] = {code = "I027"}
ItemSets.refresh(hero)
check(hero, "A04Z", "one Bandit piece: tooltip level 1 only")

hero.slots[2] = {code = "I027"}
ItemSets.refresh(hero)
check(hero, "A04Z", "a duplicate piece does not count")

hero.slots[3] = {code = "I028"}
ItemSets.refresh(hero)
check(hero, "A03K,A04Z:2", "two distinct pieces: 2-piece bonus")

hero.slots[4] = {code = "I026"}
ItemSets.refresh(hero)
check(hero, "A03K,A03L,A04Z:3", "three pieces: both bonuses (cumulative)")
assert(ItemSets.pieces(hero).Bandit == 3, "Bandit pieces")

ItemSets.refresh(hero, hero.slots[4])
check(hero, "A03K,A04Z:2", "leaving item is not counted while still in its slot")
assert(removedBuffs[#removedBuffs] == "B01J", "old tooltip level buff removed: " .. tostring(removedBuffs[#removedBuffs]))
hero.slots[4] = nil

hero.slots[5] = {code = "I01Q"}
hero.slots[6] = {code = "I024"}
ItemSets.refresh(hero)
check(hero, "A03J,A03K,A04Z:2,A058:2", "Bandit and Huntress at 2 each grant their own bonus")

hero.slots[3] = nil
ItemSets.refresh(hero)
check(hero, "A03J,A04Z,A058:2", "Bandit down to 1: its bonus removed, Huntress keeps its own")

hero.slots[5] = nil
ItemSets.refresh(hero)
check(hero, "A04Z,A058", "no set at 2 pieces: bonuses removed")

hero.slots[1], hero.slots[2], hero.slots[6] = nil, nil, nil
ItemSets.refresh(hero)
check(hero, "", "unequipped: everything removed")

local pet = unit(players[1], "I02M", "I02N", "I02O")
ItemSets.refresh(pet)
check(pet, "", "a unit that is not the hero gets nothing")

local foreign = unit(players[1], "I01E", "I02B")
foreign.abilities["A03T"] = 1
udg_HeroPlayer[1] = foreign
ItemSets.refresh(foreign)
foreign.slots[2] = nil
ItemSets.refresh(foreign)
check(foreign, "A03T,A054", "an ability the unit already had is never removed by sets")

local old = unit(players[2], "I02M", "I02N", "I02O")
udg_HeroPlayer[2] = old
ItemSets.refresh(old)
check(old, "A02G:3,A044,A045", "full Sage set")
local swapped = unit(players[2], "I02M", "I02N", "I02O")
ItemSets.refresh(swapped)
check(swapped, "", "items picked up before the unit becomes the hero do not count")
udg_HeroPlayer[2] = swapped
ItemSets.refresh(swapped)
check(swapped, "A02G:3,A044,A045", "refresh after the swap grants the set")
ItemSets.refresh(old)
check(old, "", "the replaced hero loses its set on refresh")

local timers = {}
function CreateTimer() return {} end
function DestroyTimer() end
function TimerStart(t, timeout, periodic, f) timers[#timers + 1] = f end

local hunter = unit(players[1], "I01Q", "I024", "I01R")
hunter.abilities["A03J"] = 1
udg_HeroPlayer[1] = hunter
ItemSets.refresh(hunter)
check(hunter, "A03J,A058:3,A05C", "an ability the unit already has from an item is not added again")
assert(#timers == 0, "no retry without a leaving item")
ItemSets.refresh(hunter, hunter.slots[1])
check(hunter, "A03J,A058:2", "the item leaving: its copy is still there during the drop event")
assert(#timers == 1, "retry scheduled after the drop event")
hunter.slots[1] = nil
hunter.abilities["A03J"] = nil
timers[1]()
check(hunter, "A03J,A058:2", "retry grants the set's copy once the item's is gone")
hunter.slots[2] = nil
ItemSets.refresh(hunter)
check(hunter, "A058", "below 2 pieces: the set's copy removed")

local frost = unit(players[1], "I03N", "I03O")
udg_HeroPlayer[1] = frost
ItemSets.refresh(frost)
check(frost, "A06M,A06N,A06V:2", "Frostbound 2 pieces: both 2-piece abilities")
frost.slots[3] = {code = "I03P"}
ItemSets.refresh(frost)
check(frost, "A06M,A06N,A06O,A06P,A06V:3", "Frostbound 3 pieces: all four abilities")
ItemSets.refresh(frost, frost.slots[3])
check(frost, "A06M,A06N,A06V:2", "Frostbound 3-piece abilities leave with the third piece")

local function power(u, leaving)
	local totals = {spellPower = 0.0, healPower = 0.0}
	ItemSets.addStats(u, totals, leaving)
	return totals
end
local caster = unit(players[1], "I03Q")
udg_HeroPlayer[1] = caster
assert(power(caster).spellPower == 0, "one Askara piece: no set power")
caster.slots[2] = {code = "I03R"}
ItemSets.refresh(caster)
check(caster, "A06Q,A06W:2", "Askara's 2 pieces: MP ability")
assert(math.abs(power(caster).spellPower - 0.05) < 1e-9 and power(caster).healPower == 0, "Askara's 2 pieces: +5 % spell power")
caster.slots[3] = {code = "I03S"}
local full = power(caster)
assert(math.abs(full.spellPower - 0.09) < 1e-9 and math.abs(full.healPower - 0.04) < 1e-9, "Askara's 3 pieces: cumulative power")
assert(math.abs(power(caster, caster.slots[3]).spellPower - 0.05) < 1e-9, "leaving piece not counted for power")
assert(power(unit(players[2], "I03Q", "I03R", "I03S")).spellPower == 0, "power only for the player's hero")

local function near(a, b) return math.abs(a - b) < 1e-9 end
local bandit = {
	{items = {"I588", "I58D", "I590"}, tooltip = "A599", two = "A590,A591", three = "A590,A591,A592,A593"},
	{items = {"I58A", "I58B", "I591"}, tooltip = "A59A", two = "A594", three = "A594",
		power = {[1] = {0, 0}, [2] = {0, 0.04}, [3] = {0.03, 0.07}}},
	{items = {"I589", "I58C", "I592"}, tooltip = "A59B", two = "A595,A596", three = "A595,A596,A597,A598"},
}
for _, case in ipairs(bandit) do
	local u = unit(players[1], case.items[1])
	udg_HeroPlayer[1] = u
	ItemSets.refresh(u)
	check(u, case.tooltip, case.items[1] .. ": one piece shows the tooltip only")
	for pieces = 2, 3 do
		u.slots[pieces] = {code = case.items[pieces]}
		ItemSets.refresh(u)
		local want = (pieces == 2 and case.two or case.three) .. "," .. case.tooltip .. ":" .. pieces
		local sorted = {}
		for c in want:gmatch("[^,]+") do sorted[#sorted + 1] = c end
		table.sort(sorted)
		check(u, table.concat(sorted, ","), case.tooltip .. " at " .. pieces .. " pieces")
	end
	for pieces, values in pairs(case.power or {}) do
		local probe = unit(players[1], table.unpack(case.items, 1, pieces))
		udg_HeroPlayer[1] = probe
		local p = power(probe)
		assert(near(p.spellPower, values[1]) and near(p.healPower, values[2]), case.tooltip .. " power at " .. pieces .. " pieces")
	end
	udg_HeroPlayer[1] = u
	ItemSets.refresh(u, u.slots[3])
	local sorted = {}
	for c in (case.two .. "," .. case.tooltip .. ":2"):gmatch("[^,]+") do sorted[#sorted + 1] = c end
	table.sort(sorted)
	check(u, table.concat(sorted, ","), case.tooltip .. " steps down to 2 pieces")
end

indexed = swapped
deindex()
swapped.abilities = {}
ItemSets.refresh(swapped)
check(swapped, "A02G:3,A044,A045", "deindex forgets the unit's state")

print("ITEM_SETS_OK")

local root = arg[1]

function FourCC(s) return s end
dofile(root .. "/src/systems/unique_items.lua")

local state = {}
local hero, other = {}, {}
assert(not UniqueItems.hushRoll(state, hero, 10.01), "a roll above 10 misses")
assert(state[hero] == nil, "a miss starts no cooldown")
assert(UniqueItems.hushRoll(state, hero, 10), "a roll of 10 hits")
assert(not UniqueItems.hushRoll(state, hero, 0), "on cooldown: no second silence")
assert(UniqueItems.hushRoll(state, other, 0), "another holder has its own cooldown")
UniqueItems.hushReady(state, hero)
assert(UniqueItems.hushRoll(state, hero, 5), "ready again after the cooldown")

local hush = UniqueItems.HUSH
assert(hush.chance == 10 and hush.seconds == 2 and hush.cooldown == 8, "Hush numbers from the item list")
assert(UniqueItems.PACK.life == 1000 and UniqueItems.PACK.damage == 45, "Call of the Pack wolf stats")

assert(math.abs(UniqueItems.sapTick(400) - 20) < 1e-9, "Living Sap: 25 % of 400 over 5 ticks is 20 per tick")
local sap = UniqueItems.SAP
assert(sap.share == 0.25 and sap.seconds == 5 and sap.ticks == 5, "Living Sap numbers from the item list")

local bark, holder = {}, {}
assert(not UniqueItems.barkskinReady(bark, holder, 400, 1000, 0), "40 % life: no Barkskin")
assert(not UniqueItems.barkskinReady(bark, holder, 350, 1000, 0), "exactly 35 %: no Barkskin")
assert(not UniqueItems.barkskinReady(bark, holder, 0, 1000, 0), "a lethal hit: no Barkskin")
assert(UniqueItems.barkskinReady(bark, holder, 349, 1000, 10), "below 35 %: Barkskin")
assert(not UniqueItems.barkskinReady(bark, holder, 100, 1000, 69.9), "inside the 60 s cooldown")
assert(UniqueItems.barkskinReady(bark, holder, 100, 1000, 70), "ready after 60 s")
assert(UniqueItems.barkskinReady(bark, other, 100, 1000, 70), "each holder has its own cooldown")
local b = UniqueItems.BARKSKIN
assert(b.armor == 8 and b.seconds == 6 and b.healShare == 0.15 and b.below == 0.35, "Barkskin numbers from the item list")

local swings = {}
for i = 1, 4 do
	assert(not UniqueItems.splinterStep(swings, hero), "attack " .. i .. " is no Splinter")
end
assert(UniqueItems.splinterStep(swings, hero), "the 5th attack splinters")
assert(not UniqueItems.splinterStep(swings, hero), "the count starts over")
assert(not UniqueItems.splinterStep(swings, other), "another holder counts on its own")
assert(UniqueItems.splinterDamage(150) == 210, "Splinter: 60 + 1.0 x STR")
assert(UniqueItems.SPLINTER.radius == 250 and UniqueItems.SPLINTER.root == 1, "Splinter area and root")

local ready = {}
assert(UniqueItems.useActive(ready, hero, 0, 30), "an item active is ready at first")
assert(not UniqueItems.useActive(ready, hero, 29.9, 30), "the script cooldown holds")
assert(UniqueItems.useActive(ready, other, 10, 30), "each holder has its own cooldown")
assert(UniqueItems.useActive(ready, hero, 30, 30), "ready again when the cooldown ends")

local duel = UniqueItems.DUEL
assert(duel.ability == "A3U0" and duel.range == 600 and duel.seconds == 8 and duel.dealt == 0.20 and duel.taken == 0.20
	and duel.cooldown == 30, "Duel numbers from the design")
local duels, foe, third = {}, {}, {}
assert(UniqueItems.duelStart(duels, hero, foe, 100), "a duel starts")
assert(duels[hero].opponent == foe and duels[hero].untilT == 108 and duels[hero].readyAt == 130, "duel window and cooldown")
assert(not UniqueItems.duelStart(duels, hero, third, 129.9), "no second duel inside the 30 s cooldown")
assert(duels[hero].opponent == foe, "a refused duel keeps the opponent")
assert(math.abs(UniqueItems.duelFactor(duels, hero, foe, 101) - 1.2) < 1e-9, "the holder deals 20 % more to the opponent")
assert(math.abs(UniqueItems.duelFactor(duels, foe, hero, 101) - 0.8) < 1e-9, "the holder takes 20 % less from the opponent")
assert(UniqueItems.duelFactor(duels, hero, third, 101) == 1, "a third unit takes normal damage")
assert(UniqueItems.duelFactor(duels, third, hero, 101) == 1, "a third unit deals normal damage")
assert(UniqueItems.duelFactor(duels, other, foe, 101) == 1, "another hero gets nothing from the duel")
assert(UniqueItems.duelFactor(duels, hero, foe, 108) == 1, "the duel ends after 8 s")
assert(UniqueItems.duelBroken(duels, hero, third, 101), "attacking another enemy breaks the duel")
assert(not UniqueItems.duelBroken(duels, hero, foe, 101), "attacking the opponent keeps it")
assert(not UniqueItems.duelBroken(duels, hero, third, 108), "nothing to break after the window")
assert(not UniqueItems.duelBroken(duels, other, third, 101), "no duel, nothing to break")
assert(UniqueItems.duelStart(duels, hero, third, 130), "ready again after 30 s")

print("UNIQUE_ITEMS_OK")

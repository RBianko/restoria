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

print("UNIQUE_ITEMS_OK")

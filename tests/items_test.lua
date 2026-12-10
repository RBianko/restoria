local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
function R2I(r) return math.floor(r) end
function I2S(i) return tostring(i) end
bj_MAX_INVENTORY = 6
ITEM_TYPE_PERMANENT, ITEM_TYPE_CHARGED, ITEM_TYPE_POWERUP, ITEM_TYPE_MISCELLANEOUS = "permanent", "charged", "powerup", "misc"
EVENT_PLAYER_UNIT_PICKUP_ITEM, EVENT_PLAYER_UNIT_DROP_ITEM, EVENT_PLAYER_UNIT_SELL_ITEM = "pickup", "drop", "sell"

function SafeCall(f, ...) return f(...) end
local handlers = {}
Events = {onUnit = function(event, handler) handlers[event] = handler end}

local log = {}
local function record(text) log[#log + 1] = text end

local players = {}
MAP_CONTROL_USER, MAP_CONTROL_COMPUTER = "user", "computer"
for i = 1, 2 do players[i] = {id = i, name = "Player" .. i, controller = MAP_CONTROL_USER} end
local aggressive = {id = 13, name = "Neutral Hostile", controller = MAP_CONTROL_COMPUTER}
function GetPlayerController(p) return p.controller end
udg_HeroPlayer = {}
udg_PlayerColor = {"|cR", "|cB"}
function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id end
function GetPlayerName(p) return p.name end
function GetUnitTypeId(u) return FourCC(u.type) end
function GetHeroLevel(u) return u.level end

local current = nil
function GetManipulatedItem() return current end
function GetItemTypeId(it) return it.removed and 0 or FourCC(it.code) end
function GetItemType(it) return it.itemType end
function GetItemLevel(it) return it.level or 0 end
function GetWidgetLife(it) return it.life or 1 end
function UnitItemInSlot(u, slot) return u.slots[slot + 1] end
function UnitHasItem(u, it)
	for i = 1, 6 do
		if u.slots[i] == it then return true end
	end
	return false
end

local function fire(event, unit, item)
	local previous = current
	current = item
	handlers[event](unit)
	current = previous
end

local function take(u, it)
	for i = 1, 6 do
		if u.slots[i] == it then
			u.slots[i] = nil
			return true
		end
	end
	return false
end

function UnitRemoveItem(u, it)
	if take(u, it) then
		fire("drop", u, it)
	end
end

local function pickup(u, it)
	for i = 1, 6 do
		if u.slots[i] == nil then
			u.slots[i] = it
			break
		end
	end
	fire("pickup", u, it)
end

function CreateTextTagUnitBJ(text) record("text:" .. text); return {} end
function SetTextTagVelocityBJ() end
function SetTextTagPermanent() end
function SetTextTagLifespan() end
function SetTextTagFadepoint() end
function GetRandomDirectionDeg() return 0 end
function DisplayTimedTextToPlayer(p, x, y, d, text) record("msg:" .. text) end
function DisplayTextToPlayer(p, x, y, text) record("msg:" .. text) end

local recipe = nil
Craft = {run = function(u) record("craft"); if recipe then recipe(u) end end}
function GoldCoin_OnPickup(u, it) record("gold") end
Stats = {refresh = function(u, leaving) record("stats" .. (leaving and "-" .. leaving.code or "")) end}
ItemSets = {refresh = function(u, leaving) record("sets" .. (leaving and "-" .. leaving.code or "")) end}

dofile(root .. "/src/systems/items.lua")
Items.onChanged(function(u) record("changed:" .. u.type) end)

local function unit(code, owner, level)
	return {type = code, owner = owner, level = level or 10, slots = {}}
end
local function item(code, itemType, level, life)
	return {code = code, itemType = itemType or ITEM_TYPE_MISCELLANEOUS, level = level, life = life}
end
local function expect(expected, label)
	local got = table.concat(log, ",")
	assert(got == expected, label .. "\n  expected: " .. expected .. "\n  got:      " .. got)
	log = {}
end

local hero = unit("H001", players[1], 10)
udg_HeroPlayer[1] = hero
local pet = unit("U002", players[1], 15)

local ring = item("I00A", ITEM_TYPE_POWERUP, 1, 5)
pickup(hero, ring)
expect("craft,gold,stats,sets,changed:H001", "accepted pickup runs craft, then derived stats and sets, then notifies")

local boss = unit("n008", aggressive, 0)
local bossAmulet = item("I013", ITEM_TYPE_POWERUP, 2, 15)
pickup(boss, bossAmulet)
assert(UnitHasItem(boss, bossAmulet), "a non-player unit keeps an item that fails the level and class rules")
expect("craft,gold,stats,sets,changed:n008", "a non-player pickup skips the validators only")
UnitRemoveItem(hero, ring)
expect("stats-I00A,sets-I00A,changed:H001", "drop recomputes stats and sets without the leaving item")

local foreign = item("I00G", ITEM_TYPE_CHARGED, 1, 50)
Items.bind(foreign, players[2])
pickup(hero, foreign)
expect("text:|cffffcc00This item *bound* to: |cBPlayer2|r", "bound check runs first and stops the chain")
assert(not UnitHasItem(hero, foreign), "bound item dropped")
Items.bind(foreign, players[1])
pickup(hero, foreign)
expect("text:|cffffcc00Required Level: |cFFD70000" .. "50", "own bound item passes, level check rejects")

local rings = {item("I00A", ITEM_TYPE_POWERUP, 1, 5), item("I00C", ITEM_TYPE_POWERUP, 1, 5), item("I00D", ITEM_TYPE_POWERUP, 1, 5)}
pickup(hero, rings[1])
pickup(hero, rings[2])
log = {}
pickup(hero, rings[3])
expect("msg:|cffffcc00Both ring slots are taken.|r", "third ring rejected by the slot table")
pickup(pet, rings[3])
expect("craft,gold,stats,sets,changed:U002", "pet ignores slot rules")
UnitRemoveItem(pet, rings[3])
UnitRemoveItem(hero, rings[1])
UnitRemoveItem(hero, rings[2])
log = {}

local function mainHand() return item("I00H", ITEM_TYPE_CHARGED, 4) end
local function oneHand() return item("I006", ITEM_TYPE_CHARGED, 1) end
local function shield() return item("I009", ITEM_TYPE_CHARGED, 2) end
local function twoHand() return item("I0TH", ITEM_TYPE_CHARGED, 3) end
local function gold(text) return "msg:|cffffcc00" .. text .. "|r" end
local TWO_HANDED, HANDS_FULL = gold("Two-handed weapon equipped."), gold("Both hands are full.")
local MAIN_TAKEN, OFF_TAKEN = gold("Main hand is taken."), gold("Off hand is taken.")
local NEEDS_BOTH = gold("A two-handed weapon needs both hands free.")
local function handCase(holding, picked, expected, label)
	local h = unit("H001", players[1], 99)
	udg_HeroPlayer[1] = h
	for i = 1, #holding do
		h.slots[i] = holding[i]
	end
	pickup(h, picked)
	local got = log[1]
	log = {}
	local refused = not UnitHasItem(h, picked)
	if expected == "craft" then
		assert(got == "craft" and not refused, label .. ": expected the item kept, got " .. tostring(got))
	else
		assert(refused and got == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(got))
	end
end
handCase({}, mainHand(), "craft", "main hand alone")
handCase({mainHand()}, oneHand(), "craft", "main hand + one-hand")
handCase({oneHand()}, mainHand(), "craft", "one-hand + main hand")
handCase({mainHand()}, shield(), "craft", "main hand + off hand")
handCase({shield()}, mainHand(), "craft", "off hand + main hand")
handCase({oneHand()}, oneHand(), "craft", "one-hand x2")
handCase({oneHand()}, shield(), "craft", "one-hand + off hand")
handCase({shield()}, oneHand(), "craft", "off hand + one-hand")
handCase({}, twoHand(), "craft", "two-hand alone")
handCase({mainHand()}, mainHand(), MAIN_TAKEN, "main hand x2")
handCase({mainHand(), oneHand()}, mainHand(), MAIN_TAKEN, "main hand with main hand + one-hand")
handCase({twoHand()}, mainHand(), TWO_HANDED, "main hand with two-hand")
handCase({oneHand(), oneHand()}, mainHand(), HANDS_FULL, "main hand with one-hand x2")
handCase({oneHand(), shield()}, mainHand(), HANDS_FULL, "main hand with one-hand + off hand")
handCase({twoHand()}, oneHand(), TWO_HANDED, "one-hand with two-hand")
handCase({oneHand(), oneHand()}, oneHand(), HANDS_FULL, "three one-hand")
handCase({oneHand(), shield()}, oneHand(), HANDS_FULL, "one-hand with one-hand + off hand")
handCase({mainHand(), shield()}, oneHand(), HANDS_FULL, "one-hand with main hand + off hand")
handCase({mainHand(), oneHand()}, oneHand(), HANDS_FULL, "one-hand with main hand + one-hand")
handCase({twoHand()}, shield(), TWO_HANDED, "off hand with two-hand")
handCase({shield()}, shield(), OFF_TAKEN, "off hand x2")
handCase({oneHand(), oneHand()}, shield(), HANDS_FULL, "off hand with one-hand x2")
handCase({mainHand(), oneHand()}, shield(), HANDS_FULL, "off hand with main hand + one-hand")
handCase({twoHand()}, twoHand(), TWO_HANDED, "two-hand x2")
handCase({mainHand()}, twoHand(), NEEDS_BOTH, "two-hand with main hand")
handCase({oneHand()}, twoHand(), NEEDS_BOTH, "two-hand with one-hand")
handCase({shield()}, twoHand(), NEEDS_BOTH, "two-hand with off hand")
for _, case in ipairs({
	{ITEM_TYPE_PERMANENT, 0, "Head slot is taken."}, {ITEM_TYPE_PERMANENT, 1, "Chest slot is taken."},
	{ITEM_TYPE_PERMANENT, 2, "Boots slot is taken."}, {ITEM_TYPE_CHARGED, 0, "Cloak slot is taken."},
	{ITEM_TYPE_POWERUP, 0, "Gloves slot is taken."}, {ITEM_TYPE_POWERUP, 2, "Neck slot is taken."},
	{ITEM_TYPE_POWERUP, 3, "Belt slot is taken."},
}) do
	handCase({}, item("I0S1", case[1], case[2]), "craft", case[3] .. " (first)")
	handCase({item("I0S1", case[1], case[2])}, item("I0S2", case[1], case[2]), gold(case[3]), case[3])
end
handCase({item("I00A", ITEM_TYPE_POWERUP, 1)}, item("I00C", ITEM_TYPE_POWERUP, 1), "craft", "two rings")
handCase({item("I00A", ITEM_TYPE_POWERUP, 1), item("I00C", ITEM_TYPE_POWERUP, 1)}, item("I00D", ITEM_TYPE_POWERUP, 1), gold("Both ring slots are taken."), "third ring")
udg_HeroPlayer[1] = hero

local amulet = item("I013", ITEM_TYPE_POWERUP, 2, 5)
pickup(hero, amulet)
expect("msg:This item can only be equipped by |cffffcc00Druid", "hero-only item rejected for another hero")
local druid = unit("H00G", players[2], 20)
pickup(druid, amulet)
expect("craft,gold,stats,sets,changed:H00G", "hero-only item accepted by its hero")
UnitRemoveItem(druid, amulet)
log = {}

local ingredient = item("I01K")
recipe = function(u)
	UnitRemoveItem(u, ingredient)
end
pickup(hero, ingredient)
recipe = nil
expect("craft,stats-I01K,sets-I01K,changed:H001,gold,stats,sets,changed:H001", "item consumed by craft: its drop recomputes without it, then the pickup recomputes")

local merged = item("I018")
current = merged
handlers.pickup(hero)
current = nil
expect("craft,gold,stats,sets,changed:H001", "stack-merged item skips validation but still crafts")

local carried = item("I02M", ITEM_TYPE_PERMANENT, 1, 1)
local stored = item("I02N", ITEM_TYPE_PERMANENT, 2, 99)
pickup(pet, carried)
log = {}
Items.whileSwitchingBags(pet, function()
	UnitRemoveItem(pet, carried)
	pickup(pet, stored)
end)
expect("stats,sets,changed:U002", "bag switch: no validation or craft, one recompute and notification after the switch")
Items.refresh(hero)
expect("stats,sets,changed:H001", "refresh after a hero swap recomputes and notifies")
local ok = pcall(Items.whileSwitchingBags, pet, function() error("boom") end)
assert(not ok, "error inside a switch propagates")
pickup(pet, item("I00A", ITEM_TYPE_POWERUP, 1, 5))
assert(log[1] == "craft", "suppression ends after an error: " .. tostring(log[1]))
log = {}

local gone = item("I001")
Items.bind(gone, players[1])
local kept = Items.forgetRemoved()
gone.removed = true
assert(Items.forgetRemoved() == kept - 1, "removed item forgotten")
assert(Items.ownerOf(gone) == nil, "binding cleared on removal")
assert(Items.ownerOf(foreign) == players[1], "live binding kept")

local shopItem = item("I00F")
function GetSoldItem() return shopItem end
function GetBuyingUnit() return druid end
handlers.sell({type = "n000"})
assert(Items.ownerOf(shopItem) == players[2], "shop purchase binds to the buyer")

local wearer = unit("H001", players[1], 99)
udg_HeroPlayer[1] = wearer
local seal = item("I03W", ITEM_TYPE_POWERUP, 1, 37)
pickup(wearer, seal)
assert(UnitHasItem(wearer, seal), "first unique item accepted")
log = {}
local axe = item("I03Y", ITEM_TYPE_CHARGED, 1, 45)
pickup(wearer, axe)
assert(not UnitHasItem(wearer, axe), "a second unique item is refused")
expect("msg:|cffffcc00You can equip only one |cffff8000Unique|r|cffffcc00 item.|r", "unique message")
local seal2 = item("I03W", ITEM_TYPE_POWERUP, 1, 37)
pickup(wearer, seal2)
assert(not UnitHasItem(wearer, seal2), "a second copy of the same unique item is refused")
log = {}
local bigPet = unit("U002", players[1], 99)
pickup(bigPet, axe)
assert(UnitHasItem(bigPet, axe), "the pet carries a unique item regardless")
UnitRemoveItem(wearer, seal)
log = {}
UnitRemoveItem(bigPet, axe)
pickup(wearer, axe)
assert(UnitHasItem(wearer, axe), "unique item accepted once the other one is gone")
log = {}
local sabre = item("I597", ITEM_TYPE_CHARGED, 1, 35)
pickup(wearer, sabre)
assert(not UnitHasItem(wearer, sabre), "Cospar's Gilded Sabre is refused next to another unique item")
expect("msg:|cffffcc00You can equip only one |cffff8000Unique|r|cffffcc00 item.|r", "unique message for the Sabre")
UnitRemoveItem(wearer, axe)
log = {}
pickup(wearer, sabre)
assert(UnitHasItem(wearer, sabre), "the Sabre is accepted alone")
UnitRemoveItem(wearer, sabre)
pickup(wearer, axe)
assert(Items.isUnique(FourCC("I03X")) and not Items.isUnique(FourCC("I00A")), "unique list")
assert(Items.isUnique(FourCC("I597")), "Cospar's Gilded Sabre")
assert(Items.isUnique(FourCC("I520")) and Items.isUnique(FourCC("I521")) and Items.isUnique(FourCC("I522")), "Grif's uniques")
for _, code in ipairs({"I598", "I599", "I59A", "I59B", "I02P"}) do
	assert(Items.isUnique(FourCC(code)), code .. " is a boss unique")
end
UnitRemoveItem(wearer, axe)
log = {}
local sting = item("I02P", ITEM_TYPE_POWERUP, 2, 20)
pickup(wearer, sting)
assert(UnitHasItem(wearer, sting), "Sting of Amatista is accepted alone")
log = {}
local fetish = item("I59A", ITEM_TYPE_CHARGED, 2, 12)
pickup(wearer, fetish)
assert(not UnitHasItem(wearer, fetish), "Taro'zulag's Voodoo Fetish is refused next to the Sting")
expect("msg:|cffffcc00You can equip only one |cffff8000Unique|r|cffffcc00 item.|r", "unique message for the Fetish")
UnitRemoveItem(wearer, sting)
pickup(wearer, axe)

local lowHero = unit("H001", players[1], 1)
udg_HeroPlayer[1] = lowHero
local carrier = unit("U002", players[1], 6)
log = {}
local five, six = item("I00G", ITEM_TYPE_CHARGED, 1, 5), item("I00G", ITEM_TYPE_CHARGED, 1, 6)
pickup(carrier, five)
pickup(carrier, six)
assert(UnitHasItem(carrier, five) and UnitHasItem(carrier, six), "a level 6 pet of a level 1 hero takes items up to its own level")
log = {}
local sword = item("I00G", ITEM_TYPE_CHARGED, 1, 7)
pickup(carrier, sword)
assert(not UnitHasItem(carrier, sword), "a level 6 pet refuses a level 7 item")
expect("text:|cffffcc00Required Level: |cFFD700007", "pet level rejection text")
assert(not Items.admitsToBag(carrier, sword), "a closed bag refuses an item above the pet's level")
expect("text:|cffffcc00Required Level: |cFFD700007", "bag level rejection text")
assert(Items.admitsToBag(carrier, item("I00G", ITEM_TYPE_CHARGED, 1, 6)), "a closed bag takes an item within the pet's level")
local stone = item("I00B", ITEM_TYPE_MISCELLANEOUS, 0, 3)
assert(Items.admitsToBag(carrier, stone), "a closed bag takes a low item")
Items.bind(stone, players[2])
assert(not Items.admitsToBag(carrier, stone), "a closed bag refuses an item bound to another player")
expect("text:|cffffcc00This item *bound* to: |cBPlayer2|r", "bag bound rejection text")
UnitRemoveItem(carrier, six)
log = {}
pickup(lowHero, six)
assert(not UnitHasItem(lowHero, six), "the level 1 hero cannot take the level 6 item the pet carried")
expect("text:|cffffcc00Required Level: |cFFD700006", "hero level rejection text")
carrier.level = 7
pickup(carrier, sword)
assert(UnitHasItem(carrier, sword), "the pet takes it once it reaches the level")
udg_HeroPlayer[1] = nil
assert(Items.admitsToBag(unit("n008", aggressive, 0), item("I00G", ITEM_TYPE_CHARGED, 1, 50)), "non-player units are not checked")
log = {}

-- Stacking never moves a bound item's charges into an item another player could keep.
local mine, theirs = players[1], players[2]
local loose, ownStack, otherStack = item("I03I"), item("I03I"), item("I03I")
Items.bind(ownStack, mine)
Items.bind(otherStack, theirs)
assert(Items.mayStack(mine, ownStack, loose), "a loose stack joins a bound one")
assert(Items.mayStack(mine, ownStack, item("I03I")) and Items.ownerOf(ownStack) == mine, "a loose stack leaves the binding")
assert(not Items.mayStack(mine, ownStack, otherStack), "another player's stack never joins mine")
assert(not Items.mayStack(theirs, ownStack, otherStack), "nor theirs into my bound stack in their bag")
assert(not Items.mayStack(theirs, loose, ownStack), "my bound stack never joins another player's loose stack")
assert(Items.mayStack(mine, loose, ownStack), "my bound stack joins my own loose stack")
Items.stacked(loose, ownStack)
assert(Items.ownerOf(loose) == mine, "the loose stack takes the binding of the charges it received")
local alsoLoose = item("I03I")
Items.stacked(ownStack, alsoLoose)
assert(Items.ownerOf(ownStack) == mine and Items.ownerOf(alsoLoose) == nil, "loose charges into a bound stack change nothing")
local listed = {}
for _, it in ipairs(Items.boundTo(mine)) do listed[it] = true end
assert(listed[ownStack] and listed[loose] and not listed[otherStack], "items bound to a player")
loose.removed = true
for _, it in ipairs(Items.boundTo(mine)) do assert(it ~= loose, "removed items are not listed") end

print("ITEMS_OK")

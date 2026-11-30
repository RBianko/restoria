local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end

local scaled = {}
Difficulty = {
	addCreep = function(u) scaled[u] = true end,
	removeCreep = function(u) scaled[u] = nil end,
}
ExpGold = {excluded = {}, exclude = function(code) ExpGold.excluded[code] = true end}
Drops = {creeps = {{unit = "n019"}}}

udg_Respmob_baza_timer_life = {}
udg_Respmob_baza_timelife = {}
udg_Respmob_baza_unit = {}
udg_Respmob_baza_type = {}
udg_Respmob_baza_pleer = {}
udg_Respmob_baza_location = {}
udg_Respmob_baza_angle = {}
udg_Respmob_gametime = 100

local alive = {}
local lastCreated
function CreateNUnitsAtLoc(_, typeId, owner)
	lastCreated = {typeId = typeId, owner = owner}
	alive[lastCreated] = true
end
function GetLastCreatedUnit() return lastCreated end
function RemoveUnit(u) alive[u] = nil; u.removed = true end
local dying
function GetDyingUnit() return dying end

dofile(root .. "/src/systems/creep_respawn.lua")

local function count(typeId)
	local n = 0
	for u in pairs(alive) do
		if u.typeId == typeId and not u.dead then
			n = n + 1
		end
	end
	return n
end
local function die(u)
	u.dead = true
	dying = u
	if Trig_Respmob_deadConditions() then
		Trig_Respmob_deadActions()
	end
end
local function respawn(slot)
	udg_Respmob_A = slot
	Trig_Respmob_lifeActions()
	return udg_Respmob_baza_unit[slot]
end

local WALKER, PILE, RISEN = FourCC("DW01"), FourCC("DW06"), FourCC("DW07")
local walker = {typeId = WALKER}
alive[walker] = true
CreepRespawnSlot[walker] = 1
udg_Respmob_baza_unit[1] = walker
udg_Respmob_baza_type[1] = WALKER
udg_Respmob_baza_timelife[1] = 30
udg_Respmob_baza_timer_life[1] = 0

-- creep dies, pile appears, pile is killed: one timer, from the pile's death
dying = walker
local pile = {typeId = PILE}
alive[pile] = true
assert(CreepRespawn.handOff(walker, pile) == 1, "slot moves to the pile")
die(walker)
assert(udg_Respmob_baza_timer_life[1] == 0, "the dead creep no longer owns the slot, no timer")
assert(CreepRespawn.slotOf(walker) == nil and CreepRespawn.slotOf(pile) == 1 and udg_Respmob_baza_unit[1] == pile, "pile holds the slot")
assert(scaled[pile] and not scaled[walker], "difficulty scaling follows the slot")
udg_Respmob_gametime = 110
die(pile)
assert(udg_Respmob_baza_timer_life[1] == 140, "timer starts when the pile dies")
local fresh = respawn(1)
assert(fresh.typeId == WALKER and pile.removed and count(WALKER) == 1, "respawns the original type once, the last link removed")
assert(CreepRespawn.slotOf(fresh) == 1 and udg_Respmob_baza_timer_life[1] == 0, "fresh creep owns the slot")

-- death registered first, then the hand-off: the timer is cancelled
local pile2, risen = {typeId = PILE}, {typeId = RISEN}
alive[pile2] = true
die(fresh)
assert(udg_Respmob_baza_timer_life[1] > 0, "plain death starts the timer")
CreepRespawn.handOff(fresh, pile2)
assert(udg_Respmob_baza_timer_life[1] == 0, "a hand-off after the death event cancels the timer")
alive[risen] = true
RemoveUnit(pile2)
assert(CreepRespawn.handOff(pile2, risen) == 1 and CreepRespawn.slotOf(risen) == 1, "pile replaced by the risen unit")
assert(count(WALKER) == 0 and count(RISEN) == 1, "never two living links")
udg_Respmob_gametime = 200
die(risen)
assert(udg_Respmob_baza_timer_life[1] == 230, "timer starts when the risen unit dies")
local again = respawn(1)
assert(again.typeId == WALKER and risen.removed and count(WALKER) == 1 and count(RISEN) == 0, "one creep back")

assert(CreepRespawn.handOff({typeId = PILE}, {typeId = RISEN}) == nil, "a unit without a slot hands off nothing")
assert(CreepRespawn.handOff(again, nil) == nil and CreepRespawn.slotOf(again) == 1, "no target, slot kept")
local other = {typeId = WALKER}
CreepRespawnSlot[other] = 2
assert(CreepRespawn.handOff(again, other) == nil and CreepRespawn.slotOf(again) == 1, "a target with its own slot is refused")
CreepRespawnSlot[other] = nil

for _, code in ipairs({"n004", "n000", "nfov", "ndqp", "nsw3", "n015"}) do
	assert(CreepRespawn.excluded(FourCC(code)), code .. " has no slot")
end
assert(not CreepRespawn.excluded(FourCC("n019")), "creeps get slots")
CreepRespawn.helper("DW06")
assert(CreepRespawn.excluded(PILE) and ExpGold.excluded["DW06"], "helper: no slot, no XP or gold")
local ok, err = pcall(CreepRespawn.helper, "n019")
assert(not ok and tostring(err):find("has a Drops row", 1, true), "a helper with a drop row is rejected")
print("CREEP_RESPAWN_OK")

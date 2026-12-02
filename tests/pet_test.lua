local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
function GetConvertedPlayerId(p) return p.id end
function GetOwningPlayer(u) return u.owner end
function GetHeroLevel(u) return u.level end

-- Engine model: a hero with suspended XP ignores SetHeroLevel.
function SuspendHeroXP(u, flag) u.suspended = flag end
function SetHeroLevel(u, level)
	if not u.suspended and level > u.level then
		u.level = level
	end
end
function UnitStripHeroLevel(u, n)
	u.level = u.level - n
	return true
end

udg_Pet = {}
dofile(root .. "/src/heroes/pet.lua")

local owner = {id = 1}
local hero = {owner = owner, level = 1}
local pet = {owner = owner, level = 1, suspended = false}

PetSyncLevel(pet, hero)
assert(pet.level == 6, "pick: pet at hero level + 5, got " .. pet.level)
assert(pet.suspended, "pet XP stays suspended")

udg_Pet[1] = pet
function GetLevelingUnit() return hero end
for level = 2, 30 do
	hero.level = level
	Trig_PetLevelActions()
	assert(pet.level == level + 5, "level-up " .. level .. ": pet " .. pet.level)
	assert(pet.suspended, "pet XP suspended after level-up " .. level)
end

hero.level = 10
PetSyncLevel(pet, hero)
assert(pet.level == 15, "a pet above hero level + 5 is stripped down, got " .. pet.level)

local loaded = {owner = owner, level = 40, suspended = true}
PetSyncLevel(loaded, {owner = owner, level = 36})
assert(loaded.level == 41, "a suspended pet still levels, got " .. loaded.level)

PetSyncLevel(nil, hero)
PetSyncLevel(pet, nil)

print("PET_OK")

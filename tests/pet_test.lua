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

udg_HeroPlayer = {}
local paused, cooldownReset, teleported, texts = 0, 0, {}, {}
local timers = {}
function GetTriggerUnit() return pet end
function UnitAlive(u) return u.life > 0 end
function GetWidgetLife(u) return u.life end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function BlzPauseUnitEx(u, flag) paused = paused + (flag and 1 or -1) end
function BlzEndUnitAbilityCooldown(u, id) assert(id == FourCC("A04X")); cooldownReset = cooldownReset + 1 end
function AddSpecialEffectTarget() return {} end
function DestroyEffect() end
function CreateTimer() return {} end
function TimerStart(t, period, periodic, fn) t.fn = fn; timers[#timers + 1] = t end
function PauseTimer(t) t.stopped = true end
function DestroyTimer(t) t.stopped = true end
function DisplayTextToPlayer(p, x, y, text) texts[#texts + 1] = text end
function TeleportPlayerHeroes(p, r) teleported[#teleported + 1] = r end
Respawn = {spawnRect = function(x, y) return x > 1000 and "gravewatch" or "village" end}

local function run(t, ticks)
	for _ = 1, ticks do
		if t.stopped then return end
		t.fn()
	end
end

local walker = {owner = owner, life = 100, x = 2000, y = 0}
udg_HeroPlayer[1] = walker
Trig_PetTPTownActions()
assert(paused == 1, "hero held during the channel")
local t = timers[#timers]
run(t, 49)
assert(#teleported == 0 and paused == 1, "no teleport before 5 s")
Trig_PetTPTownActions()
assert(#timers == 1 and paused == 1, "a second cast while channeling does nothing")
run(t, 1)
assert(t.stopped and paused == 0, "hero released after 5 s")
assert(teleported[1] == "gravewatch", "teleport to the respawn point of the hero's position")
assert(cooldownReset == 0, "cooldown kept after a teleport")

walker.x = 0
Trig_PetTPTownActions()
t = timers[#timers]
run(t, 10)
walker.life = 80
run(t, 1)
assert(t.stopped and paused == 0 and #teleported == 1, "lost life interrupts the teleport")
assert(cooldownReset == 1 and texts[#texts] == "|cffffcc00Teleport interrupted|r", "interrupt gives the cooldown back")

walker.life = 100
Trig_PetTPTownActions()
t = timers[#timers]
run(t, 20)
walker.life = 120
run(t, 30)
assert(teleported[2] == "village", "regeneration does not interrupt")

Trig_PetTPTownActions()
t = timers[#timers]
udg_HeroPlayer[1] = {owner = owner, life = 100, x = 0, y = 0}
run(t, 1)
assert(t.stopped and paused == 0 and #teleported == 2 and cooldownReset == 2, "a replaced hero cancels")

udg_HeroPlayer[1] = {owner = owner, life = 0, x = 0, y = 0}
local count = #timers
Trig_PetTPTownActions()
assert(#timers == count and cooldownReset == 3 and paused == 0, "no channel for a dead hero")

print("PET_OK")

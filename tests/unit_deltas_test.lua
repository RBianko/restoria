local root = arg[1]

local function near(a, b) return math.abs(a - b) < 1e-6 end

local timers = {}
function CreateTimer() return {} end
function TimerStart(t, timeout, periodic, fn) t.fn = fn; timers[#timers + 1] = t end
function DestroyTimer(t) t.destroyed = true end
function OnUnitDeindex(fn) end
function GetUnitTypeId(u) return u.removed and 0 or 1 end

function BlzGetUnitAttackCooldown(u, i) assert(i == 0); return u.cooldown end
function BlzSetUnitAttackCooldown(u, v, i) assert(i == 0); u.cooldown = v end
function BlzGetUnitBaseDamage(u, i) assert(i == 0); return u.damage end
function BlzSetUnitBaseDamage(u, v, i) assert(i == 0 and math.type(v) == "integer", "integer base damage"); u.damage = v end
-- The engine: SetUnitMoveSpeed sets the base; the live read adds items, takes slows and reads 0 while a dash holds the unit.
function GetUnitDefaultMoveSpeed(u) return u.default end
function GetUnitMoveSpeed(u)
	if u.held then
		return 0
	end
	return (u.base + (u.items or 0)) * (u.slow or 1)
end
function SetUnitMoveSpeed(u, v) u.base = math.max(0, v) end

dofile(root .. "/src/core/unit_deltas.lua")

local ghoul = {cooldown = 1.0, damage = 70, speed = 320}

UnitDeltas.set(ghoul, "frenzy", "attackCooldown", 1 / 1.2 - 1)
assert(near(ghoul.cooldown, 1 / 1.2), "faster attacks")
assert(near(UnitDeltas.base(ghoul, "attackCooldown"), 1.0), "base without the frenzy")
-- another source changes the same field meanwhile; only the frenzy's own part is taken back
ghoul.cooldown = ghoul.cooldown + 0.5
UnitDeltas.set(ghoul, "frenzy", "attackCooldown", 0)
assert(near(ghoul.cooldown, 1.5), "frenzy part removed, the other change kept")
ghoul.cooldown = 1.0

UnitDeltas.set(ghoul, "frenzy", "baseDamage", 10.5)
assert(ghoul.damage == 81 and UnitDeltas.get(ghoul, "frenzy", "baseDamage") == 11, "base damage is an integer field")
UnitDeltas.set(ghoul, "frenzy", "baseDamage", 21)
assert(ghoul.damage == 91, "stack up: only the difference is added")
assert(UnitDeltas.base(ghoul, "baseDamage") == 70, "base damage without deltas")
UnitDeltas.set(ghoul, "frenzy", "baseDamage", 0)
assert(ghoul.damage == 70 and UnitDeltas.total(ghoul, "baseDamage") == 0, "restored exactly")

local hero = {default = 300, base = 300}
UnitDeltas.set(hero, "bile", "moveSpeed", -0.3 * UnitDeltas.base(hero, "moveSpeed"))
assert(near(hero.base, 210), "30 % slow")
UnitDeltas.set(hero, "bile", "moveSpeed", -0.3 * UnitDeltas.base(hero, "moveSpeed"))
assert(near(hero.base, 210), "refreshing the same source does not stack")
UnitDeltas.set(hero, "bile", "moveSpeed", 0)
assert(near(hero.base, 300), "slow taken back")

-- The Wrath's Wolf Spirit Form refresh (1 s tick) through leaps, a native slow and boots must not ratchet the speed.
local wolf = {default = 300, base = 300, items = 5}
local function refresh(form)
	UnitDeltas.set(wolf, "A2U4", "moveSpeed", UnitDeltas.base(wolf, "moveSpeed") * (form and 0.15 or 0))
end
refresh(true)
assert(near(GetUnitMoveSpeed(wolf), 350), "form: 300 x 1.15 + 5")
for _ = 1, 3 do
	wolf.held = true
	refresh(true)
	wolf.held = false
	refresh(true)
end
assert(near(GetUnitMoveSpeed(wolf), 350), "a tick during a leap reads 0 and changes nothing: " .. GetUnitMoveSpeed(wolf))
wolf.slow = 0.7
for _ = 1, 5 do
	refresh(true)
end
assert(near(GetUnitMoveSpeed(wolf), 350 * 0.7), "ticks under a slow do not compound it: " .. GetUnitMoveSpeed(wolf))
UnitDeltas.set(wolf, "boss slow", "moveSpeed", -0.4 * UnitDeltas.base(wolf, "moveSpeed"))
refresh(true)
assert(near(wolf.base, 300 + 45 - 120), "a second source adds to the same base")
UnitDeltas.set(wolf, "boss slow", "moveSpeed", 0)
wolf.slow = nil
refresh(true)
assert(near(GetUnitMoveSpeed(wolf), 350), "slows over: back to the form speed")
refresh(false)
assert(near(GetUnitMoveSpeed(wolf), 305) and near(wolf.base, 300), "form over: the default speed, boots on top")

local ok, err = pcall(UnitDeltas.base, hero, "mana")
assert(not ok and tostring(err):find("unknown field mana", 1, true), "unknown field rejected")
print("UNIT_DELTAS_OK")

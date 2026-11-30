local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b, tolerance) return math.abs(a - b) < (tolerance or 1e-6) end

-- A small world: units are tables, players are numbers, every player but 0 and 1 is an enemy of the others.
local now = 0.0
local units = {}
local dealt, healed = {}, {}
local function unit(owner, x, y, opts)
	opts = opts or {}
	local u = {owner = owner, x = x, y = y, alive = true, life = opts.life or 1000, max = opts.max or opts.life or 1000,
		str = opts.str or 100, agi = opts.agi or 100, int = opts.int or 100, abilities = {}, scale = 1.0, hero = opts.hero}
	units[#units + 1] = u
	return u
end
function FourCC(s) return s end
function GetOwningPlayer(u) return u.owner end
function IsUnitEnemy(u, p) return (u.owner <= 1) ~= (p <= 1) end
function IsUnitAlly(u, p) return not IsUnitEnemy(u, p) end
function UnitAlive(u) return u ~= nil and u.alive end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetUnitTypeId(u) return u.removed and 0 or 1 end
function GetHeroStr(u) return u.str end
function GetHeroAgi(u) return u.agi end
function GetHeroInt(u) return u.int end
function GetWidgetLife(u) return u.life end
function GetUnitState(u) return u.max end
function GetUnitAbilityLevel(u, id) return u.abilities[id] or 0 end
function IsUnitType(u, t) return t == "hero" and u.hero == true end
UNIT_TYPE_HERO = "hero"
function BlzGetUnitAbility(u, id) return {unit = u, id = id} end
function BlzGetAbilityRealLevelField() return 0 end
function BlzGetUnitRealField(u) return u.scale end
function SetUnitScale(u, s) u.scale = s end
function DestroyEffect() end
function AddSpecialEffect() return {} end
function AddSpecialEffectTarget() return {} end
local timers = {}
function CreateTimer() local t = {}; timers[#timers + 1] = t; return t end
function TimerStart(t, timeout, periodic, fn) t.at, t.timeout, t.periodic, t.fn = now + timeout, timeout, periodic, fn end
function PauseTimer(t) t.fn = nil end
function DestroyTimer(t) t.fn = nil end
function OnUnitDeindex() end
function GetIndexedUnit() end
function SafeCall(fn, ...) return fn(...) end
ABILITY_RLF_AREA_OF_EFFECT = "aare"
UNIT_RF_SCALING_VALUE = "scale"
udg_HeroPlayer = {}

-- Runs due timers in time order up to t.
local function advance(t)
	while true do
		local next = nil
		for _, timer in ipairs(timers) do
			if timer.fn ~= nil and timer.at <= t and (next == nil or timer.at < next.at) then
				next = timer
			end
		end
		if next == nil then
			break
		end
		now = next.at
		local fn = next.fn
		if next.periodic then
			next.at = next.at + next.timeout
		else
			next.fn = nil
		end
		fn()
	end
	now = t
end

Clock = {now = function() return now end}
Stats = {get = function(u, what) return u[what] or 0 end}
local registered, before, after = {}, {}, {}
Spells = {register = function(code, fn) registered[code] = fn end}
Damage = {
	PHYSICAL = "physical", ELEMENTAL = "elemental",
	onBefore = function(fn) before[#before + 1] = fn end,
	onAfter = function(fn) after[#after + 1] = fn end,
}
-- Damage.deal runs the handlers like the engine: before, apply, after.
function Damage.deal(source, target, amount, kind)
	local event = {source = source, target = target, amount = amount, kind = kind, isAttack = false, isSpell = true}
	for _, fn in ipairs(before) do fn(event) end
	dealt[#dealt + 1] = event
	target.life = target.life - event.amount
	if target.life <= 0 then
		target.life, target.alive = 0, false
	end
	for _, fn in ipairs(after) do fn(event) end
	return true
end
local function attack(source, target, amount)
	local event = {source = source, target = target, amount = amount, kind = Damage.PHYSICAL, isAttack = true, isSpell = false}
	for _, fn in ipairs(before) do fn(event) end
	dealt[#dealt + 1] = event
	for _, fn in ipairs(after) do fn(event) end
	return event.amount
end
Heal = {apply = function(source, target, amount)
	healed[#healed + 1] = {source = source, target = target, amount = amount}
	target.life = math.min(target.max, target.life + amount)
	return amount
end}
Events = {onUnit = function() end}
HeroPassives = {BLOCK_CHANCE = 25}

local dashes = {}
Dash = {move = function(u, x, y, opts)
	dashes[#dashes + 1] = {unit = u, x = x, y = y, opts = opts}
	u.x, u.y = x, y
	if opts and opts.onLand then opts.onLand(u, x, y, false) end
end}

dofile(root .. "/src/core/targets.lua")
function GroupEnumUnitsInRange() end
-- Plain enumeration over the world for Targets.near / line.
function Targets.near(x, y, radius, keep)
	local list = {}
	for _, u in ipairs(units) do
		local dx, dy = u.x - x, u.y - y
		if dx * dx + dy * dy <= radius * radius and keep(u) then
			list[#list + 1] = {unit = u, d = dx * dx + dy * dy, n = #list}
		end
	end
	return Targets.sort(list)
end
function IsUnitHidden() return false end
UNIT_TYPE_STRUCTURE, UNIT_TYPE_MAGIC_IMMUNE = "structure", "immune"

dofile(root .. "/src/core/marks.lua")
dofile(root .. "/src/heroes/skill_scaling.lua")
for _, row in ipairs(SkillScaling.ROWS) do row.id = row.code end

local function reset()
	units, dealt, healed, timers = {}, {}, {}, {}
	udg_HeroPlayer = {}
end

-- Soul Warden
dofile(root .. "/src/heroes/spells/soul_warden.lua")
check(registered.A2U1 and registered.A2U2 and registered.A2U3, "Soul Warden skills registered")
check(SoulWarden.boundFactor(0.20, false) == 0.80 and SoulWarden.boundFactor(0.20, true) == 1.00 and SoulWarden.boundFactor(nil, false) == 1.00, "bound factor")

reset()
do
	local warden = unit(0, 0, 0, {str = 120, hero = true})
	local ally = unit(1, 50, 0, {hero = true})
	local e1 = unit(5, 400, 0, {life = 100000})
	local e2 = unit(5, 450, 100, {life = 100000})
	local far = unit(5, 900, 0, {life = 100000})
	registered.A2U1(warden, nil, 1, 400, 50)
	local leap = SkillScaling.amount(warden, SkillScaling.row("A2U1"), 1)
	check(near(leap, 130 + 1.1 * 120), "leap amount")
	check(#dealt == 2 and near(dealt[1].amount, leap) and dealt[1].kind == Damage.PHYSICAL, "leap hits the two enemies near the landing: " .. #dealt)
	check(SkillMarks.get(e1, "spirit_bound", warden) ~= nil and SkillMarks.get(far, "spirit_bound") == nil, "landing enemies bound, far one not")
	check(near(attack(e1, ally, 100), 80), "bound enemy hits an ally for 80")
	check(near(attack(e1, warden, 100), 100), "bound enemy hits the Warden for 100")
	check(near(attack(far, ally, 100), 100), "unbound enemy unchanged")
	advance(6.1)
	check(near(attack(e1, ally, 100), 100), "bond over after 6 s")

	dealt = {}
	registered.A2U1(warden, nil, 2, 420, 0)
	local maul = SkillScaling.amount(warden, SkillScaling.row("A2U2"), 1)
	dealt = {}
	registered.A2U2(warden, e1, 1)
	check(#dealt == 1 and near(dealt[1].amount, maul), "Maul out of form hits only the target")
	registered.A2U3(warden, nil, 1)
	check(SoulWarden.inForm(warden) and near(warden.scale, 1.3), "Spirit Form on, model grows")
	check(SoulWarden.blockChance(warden) == 40 and SoulWarden.blockChance(ally) == 25, "block chance 40 in form")
	check(near(attack(far, warden, 100), 80), "form: 100 -> 80")
	dealt = {}
	registered.A2U2(warden, e1, 1)
	check(#dealt == 2 and near(dealt[2].amount, maul * 0.6) and dealt[2].target == e2, "Maul in form also hits the other bound enemy for 60 %")
	advance(now + 15.1)
	check(not SoulWarden.inForm(warden) and near(warden.scale, 1.0), "form over after 15 s, scale back")
	check(near(attack(far, warden, 100), 100), "no reduction after the form")
end

print("TIER2_SKILLS_B_OK")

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
function BlzSetUnitRealField(u, _, v) u.scale = v end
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

Clock = {now = function() return now end, fine = function() return now end}
Stats = {get = function(u, what) return u[what] or 0 end}
local registered, before, after, forcers = {}, {}, {}, {}
Spells = {register = function(code, fn) registered[code] = fn end, onCast = function() end}
Cast = {on = function() end}
Damage = {
	PHYSICAL = "physical", ELEMENTAL = "elemental", NO_CRIT = {noCrit = true},
	onBefore = function(fn) before[#before + 1] = fn end,
	onAfter = function(fn) after[#after + 1] = fn end,
	critIf = function(fn) forcers[#forcers + 1] = fn end,
}
-- Damage.deal runs the handlers like the engine: before, apply, after.
function Damage.deal(source, target, amount, kind)
	local event = {source = source, target = target, amount = amount, kind = kind, isAttack = false, isSpell = true}
	for _, fn in ipairs(before) do fn(event) end
	dealt[#dealt + 1] = event
	for _, fn in ipairs(after) do fn(event) end
	target.life = target.life - event.amount
	if target.life <= 0 then
		target.life, target.alive = 0, false
	end
	return true, event.amount
end
-- Dodge, parry and block roll 0.0 (pass) while defenseRolls is true, else 0.99 (fail).
local defenseRolls = false
local function defenseRandom() return defenseRolls and 0.0 or 0.99 end
-- An attack runs like the engine: avoided by dodge or parry, then crit (forced by a critIf predicate, else by the source's
-- crit chance), the onBefore handlers and the block.
local function attack(source, target, amount)
	local event = {source = source, target = target, amount = amount, kind = Damage.PHYSICAL, isAttack = true, isSpell = false}
	if CombatStats.avoid(Stats.get(target, "dodge"), Stats.get(target, "parry"), defenseRandom) ~= nil then
		return 0
	end
	local forced = false
	for _, fn in ipairs(forcers) do forced = forced or fn(event) end
	local factor = CombatStats.critFactor(Stats.get(source, "critChance"), Stats.get(source, "critDamage"), forced, function() return GetRandomReal(0, 1) end)
	if factor ~= nil then
		event.amount, event.crit = event.amount * factor, true
	end
	for _, fn in ipairs(before) do fn(event) end
	event.amount = CombatStats.block(event.amount, Stats.get(target, "blockChance"), Stats.get(target, "blockAmount"), defenseRandom)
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
HeroPassives = {}
dofile(root .. "/src/core/combat_stats.lua")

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
local wardenDeltas, stuns, summoned = {}, {}, {}
UnitDeltas = {
	set = function(u, key, field, amount) wardenDeltas[u] = wardenDeltas[u] or {}; wardenDeltas[u][key .. field] = amount end,
	get = function(u, key, field) return (wardenDeltas[u] or {})[key .. field] or 0 end,
	base = function(u, field) return field == "attackCooldown" and 2.0 or 250 end,
}
local statsGet = Stats.get
dofile(root .. "/src/core/stats.lua")
local wardenSources = {}
Stats.addSource = function(fn, opts)
	check(opts ~= nil and opts.live, "Primal Balance is a live source")
	wardenSources[#wardenSources + 1] = fn
end
Stats.get = function(u, stat)
	local totals = {dodge = 0, parry = 0, blockChance = 0, blockAmount = 0}
	for _, fn in ipairs(wardenSources) do fn(u, totals) end
	return statsGet(u, stat) + (totals[stat] or 0)
end
UNIT_IF_PRIMARY_ATTRIBUTE = "primary"
function BlzGetUnitIntegerField(u, field) return field == "primary" and (u.primary or 1) or 0 end
DummyCast = {target = function(source, code, level, order, target) stuns[#stuns + 1] = {code = code, order = order, target = target}; return true end}
Boss = {isBoss = function(u) return u.boss == true end}
Zones = {summon = function(owner, code, x, y, duration, stats)
	local u = unit(owner, x, y, {life = stats.life})
	u.code, u.damage, u.duration = code, stats.damage, duration
	summoned[#summoned + 1] = u
	return u
end}
function UnitAddAbility(u, id) if u.abilities[id] then return false end u.abilities[id] = 1; return true end
function UnitRemoveAbility(u, id) u.abilities[id] = nil end
function KillUnit(u) u.alive = false end
function CreateTextTag() return {} end
function SetTextTagText() end
function SetTextTagPosUnit() end
function SetTextTagColor() end
function SetTextTagVelocity() end
function SetTextTagPermanent() end
function SetTextTagLifespan() end
function SetTextTagFadepoint() end
function GetUnitFacing() return 0 end
function Cos(a) return math.cos(a) end
function Sin(a) return math.sin(a) end
bj_DEGTORAD = math.pi / 180
function IssueTargetOrderById(u, order, target) u.ordered = target end
function IssuePointOrder() return true end
dofile(root .. "/src/heroes/spells/soul_warden.lua")
local beforeCount = #before
SoulWarden.init()
check(#wardenSources == 1, "Primal Balance feeds Stats")
check(registered.A2U1 and registered.A2U2 and registered.A2U3 and registered.A2U5, "Soul Warden skills registered")
check(SoulWarden.boundFactor(0.20, false) == 0.80 and SoulWarden.boundFactor(0.20, true) == 1.00 and SoulWarden.boundFactor(nil, false) == 1.00, "bound factor")
check(SoulWarden.PRIMAL_SHARE == 0.25 and SoulWarden.primalDelta(79, 49, 32, 39) == 40 - 39 and SoulWarden.primalDelta(30, 30, 31, 15) == 22 - 15, "Primal Balance: 0.25 per stat point minus the engine's primary bonus")
check(SoulWarden.modeOf(30, 30) == "bear" and SoulWarden.modeOf(30, 31) == "wolf", "STR >= AGI is Bear, else Wolf")
check(near(SoulWarden.speedDelta(2.0, 0.25), 1.6 - 2.0), "attack speed +25 % shortens the cooldown to 1 / 1.25")
check(near(SoulWarden.block(100), 45) and near(SoulWarden.dodgeChance(1), 0.08) and near(SoulWarden.dodgeChance(5), 0.12) and near(SoulWarden.wolfSpeed(5), 0.18), "Primal Balance numbers")
for level = 1, 5 do
	local dodge, chance, amount = SoulWarden.primalStats(level, "wolf", false, 100)
	check(near(dodge, 0.07 + 0.01 * level) and chance == 0 and amount == 0, "Wolf level " .. level .. ": dodge only")
	dodge, chance, amount = SoulWarden.primalStats(level, "bear", false, 100)
	check(dodge == 0 and near(chance, 0.23 + 0.02 * level) and near(amount, 45), "Bear level " .. level .. ": block only")
	dodge, chance = SoulWarden.primalStats(level, "bear", true, 100)
	check(near(chance, 0.38 + 0.02 * level), "Bear level " .. level .. " in Spirit Form: +15 points")
	check(near(select(1, SoulWarden.primalStats(level, "wolf", true, 100)), 0.07 + 0.01 * level), "a Bear form does not add to the Wolf's dodge")
end
check(select(1, SoulWarden.primalStats(0, "wolf", false, 100)) == 0 and select(2, SoulWarden.primalStats(0, "bear", true, 100)) == 0, "no Primal Balance, no stats")
check(near(SoulWarden.rendBonus(1), 0.15) and near(SoulWarden.rendBonus(5), 0.23) and near(SoulWarden.formLifesteal(2), 0.17), "Rend and Wolf form lifesteal grow 2 % per level")
local bearStats, bears = SoulWarden.beastStats("bear", 100, 40)
local wolfStats, wolves = SoulWarden.beastStats("wolf", 40, 100)
check(bears == 1 and bearStats.life == 3000 and wolves == 2 and near(wolfStats.damage, 80), "Spirit Beast: one bear 1500 + 15 x STR HP, two wolves 40 + 0.4 x AGI")

reset()
do
	local bear = unit(0, 0, 0, {str = 120, agi = 60, int = 50, hero = true})
	bear.abilities.A2U4 = 1
	local ally = unit(1, 50, 0, {hero = true})
	local e1 = unit(5, 400, 0, {life = 100000})
	local e2 = unit(5, 450, 100, {life = 100000})
	local far = unit(5, 900, 0, {life = 100000})
	SoulWarden.refresh(bear)
	check(bear.abilities.A2U6 == 1 and bear.abilities.A2U7 == nil and UnitDeltas.get(bear, "A2U4", "baseDamage") == 57 - 60, "Bear mode shown, attack delta")
	registered.A2U1(bear, nil, 1, 400, 50)
	local leap = SkillScaling.amount(bear, SkillScaling.row("A2U1"), 1)
	check(near(leap, 130 + 1.1 * 120), "leap amount from S = STR")
	check(#dealt == 2 and near(dealt[1].amount, leap) and dealt[1].kind == Damage.PHYSICAL, "leap hits the two enemies near the landing: " .. #dealt)
	check(SkillMarks.get(e1, "spirit_bound", bear) ~= nil and SkillMarks.get(e1, "spirit_rend") == nil and SkillMarks.get(far, "spirit_bound") == nil, "Bear: landing enemies bound, far one not")
	check(near(attack(e1, ally, 100), 80), "bound enemy hits an ally for 80")
	defenseRolls = false
	check(near(attack(e1, bear, 100), 100), "bound enemy hits the Warden for 100")
	defenseRolls = true
	check(near(attack(far, bear, 100), 100 - SoulWarden.block(120)), "Bear block: 20 + 0.25 x STR")
	check(near(Stats.get(bear, "blockChance"), 0.25) and near(Stats.get(bear, "blockAmount"), 50) and Stats.get(bear, "dodge") == 0, "Bear: 25 % to block 20 + 0.25 x STR, no dodge")
	advance(6.1)
	defenseRolls = false
	check(near(attack(e1, ally, 100), 100), "bond over after 6 s")

	dealt = {}
	local maul = SkillScaling.amount(bear, SkillScaling.row("A2U2"), 1)
	registered.A2U2(bear, e1, 1)
	check(#dealt == 1 and near(dealt[1].amount, maul) and #stuns == 1 and stuns[1].code == "A2U8" and stuns[1].target == e1, "Bear Maul: hit and stun")
	registered.A2U1(bear, nil, 2, 420, 0)
	registered.A2U3(bear, nil, 1)
	check(SoulWarden.inForm(bear) and near(bear.scale, 1.3) and near(Stats.get(bear, "blockChance"), 0.40), "Bear form: model grows, block chance 40 %")
	check(near(attack(far, bear, 100), 80), "Bear form: 100 -> 80")
	dealt = {}
	registered.A2U2(bear, e1, 1)
	check(#dealt == 2 and near(dealt[2].amount, maul * 0.6) and dealt[2].target == e2, "Bear Maul in form also hits the other bound enemy for 60 %")
	advance(now + 15.1)
	check(not SoulWarden.inForm(bear) and near(bear.scale, 1.0) and near(attack(far, bear, 100), 100), "form over after 15 s")

	registered.A2U5(bear, nil, 1)
	check(#summoned == 1 and summoned[1].code == SoulWarden.BEAR and summoned[1].life == 1500 + 15 * 120 and summoned[1].duration == 20, "Spirit Beast in Bear mode: one bear")
	check(e1.ordered == summoned[1] and e2.ordered == summoned[1] and far.ordered == nil, "the bear taunts enemies within 300 at once")
	e1.ordered = nil
	advance(now + 2.05)
	check(e1.ordered == nil, "no taunt before 3 s")
	advance(now + 1.0)
	check(e1.ordered == summoned[1], "taunt repeats every 3 s")
end

-- The engine adds floor(0.5 x primary) and Primal Balance takes exactly that off, so the Wrath's INT primary (1 STR, 2 INT, 3 AGI) keeps his attack.
reset()
do
	local function attackAt40(primary)
		local w = unit(0, 0, 0, {str = 79, agi = 49, int = 32, hero = true})
		w.abilities.A2U4 = 1
		w.primary = primary
		SoulWarden.refresh(w)
		return math.floor(Stats.primaryAttributeDamage(w)) + UnitDeltas.get(w, "A2U4", "baseDamage")
	end
	check(attackAt40(1) == 40 and attackAt40(2) == 40 and attackAt40(3) == 40, "level-40 Wrath attack 0.25 x (79 + 49 + 32) with any primary")
end
reset()
summoned = {}
do
	local wolf = unit(0, 0, 0, {str = 60, agi = 120, int = 50, hero = true})
	wolf.abilities.A2U4 = 2
	local e1 = unit(5, 400, 0, {life = 100000})
	local e2 = unit(5, 450, 100, {life = 100000})
	SoulWarden.refresh(wolf)
	check(wolf.abilities.A2U7 == 1 and wolf.abilities.A2U6 == nil, "Wolf mode shown")
	check(near(Stats.get(wolf, "dodge"), 0.09) and Stats.get(wolf, "blockChance") == 0 and Stats.get(wolf, "blockAmount") == 0, "Wolf L2: 9 % dodge, no block")
	check(SoulWarden.roll == nil and #before == beforeCount, "no private dodge roll and no Primal Balance damage handler")
	check(near(UnitDeltas.get(wolf, "A2U4", "attackCooldown"), 2.0 / 1.12 - 2.0), "Wolf L2: +12 % attack speed")
	defenseRolls = true
	check(attack(e1, wolf, 100) == 0, "Wolf dodges an attack")
	defenseRolls = false
	check(near(attack(e1, wolf, 100), 100), "no dodge on a failed roll")
	registered.A2U1(wolf, nil, 1, 400, 50)
	check(SkillMarks.get(e1, "spirit_rend", wolf) ~= nil and SkillMarks.get(e1, "spirit_bound") == nil, "Wolf leap rends instead of binding")
	check(near(attack(wolf, e1, 100), 115), "a rent enemy takes 15 % more from the Warden")
	dealt = {}
	local maul = SkillScaling.amount(wolf, SkillScaling.row("A2U2"), 1)
	registered.A2U2(wolf, e1, 1)
	check(#stuns == 0 or stuns[#stuns].target ~= e1, "Wolf Maul does not stun")
	advance(now + 4.05)
	local bled = 0
	for i = 2, #dealt do bled = bled + dealt[i].amount end
	check(#dealt == 5 and near(bled, maul * 0.4 * 1.5 * 1.15), "bleed: 4 ticks of 40 % x 1.5 on a rent target (rend applies): " .. bled)
	registered.A2U3(wolf, nil, 1)
	check(SoulWarden.inForm(wolf) and near(wolf.scale, 1.0) and Stats.get(wolf, "blockChance") == 0, "Wolf form keeps the scale, no block in Wolf mode")
	check(near(UnitDeltas.get(wolf, "A2U4", "attackCooldown"), 2.0 / (1 + 0.12 + 0.25) - 2.0) and near(UnitDeltas.get(wolf, "A2U4", "moveSpeed"), 250 * 0.15), "Wolf form: +25 % attack speed, +15 % move speed")
	healed = {}
	attack(wolf, e2, 200)
	check(#healed == 1 and near(healed[1].amount, 200 * 1.15 * 0.15), "Wolf form lifesteal 15 % of the landed hit")
	defenseRolls = false
	check(near(attack(e2, wolf, 100), 100), "Wolf form takes full damage")
	advance(now + 15.1)
	check(near(UnitDeltas.get(wolf, "A2U4", "attackCooldown"), 2.0 / 1.12 - 2.0) and UnitDeltas.get(wolf, "A2U4", "moveSpeed") == 0, "speeds back after the form")
	registered.A2U5(wolf, nil, 2)
	check(#summoned == 2 and summoned[1].code == SoulWarden.WOLF and near(summoned[1].damage, 40 + 0.4 * 120 - 1) and summoned[1].duration == 25, "Spirit Beast in Wolf mode: two wolves")
	wolf.agi = 50
	SoulWarden.refresh(wolf)
	check(wolf.abilities.A2U6 == 1 and wolf.abilities.A2U7 == nil and UnitDeltas.get(wolf, "A2U4", "attackCooldown") == 0, "AGI drops below STR: back to Bear")
	wolf.abilities.A2U4 = nil
	SoulWarden.refresh(wolf)
	check(wolf.abilities.A2U6 == nil and UnitDeltas.get(wolf, "A2U4", "baseDamage") == 0, "without Primal Balance nothing stays")
end

-- Keeper
function UnitRemoveAbility(u, id) u.abilities[id] = nil end
function KillUnit(u) u.alive = false end
local summons, zones = {}, {}
Zones = {
	summon = function(owner, code, x, y, duration, stats)
		stats = stats or {}
		local u = unit(owner, x, y, {life = stats.life})
		u.code, u.damage, u.duration = code, stats.damage, duration
		summons[#summons + 1] = u
		return u
	end,
	start = function(opts) zones[#zones + 1] = opts; return opts end,
	units = function(zone, keep) return Targets.near(zone.follow.x, zone.follow.y, zone.radius, keep) end,
}
dofile(root .. "/src/core/cast.lua")
dofile(root .. "/src/heroes/spells/keeper.lua")
check(registered.A2K1 and registered.A2K2 and registered.A2K3 and registered.A2K4 and registered.A2K5, "Keeper skills registered")
local stackState = {}
for i = 1, 4 do Keeper.addStack(stackState, i, 10, 20) end
check(stackState.stacks == 3 and stackState.ends == 4 + 8, "stacks cap at 3, each cast restarts 8 s")
check(Keeper.dropsLow(1000, 700, 1000) and not Keeper.dropsLow(1000, 600, 1000), "35 % threshold after the hit")
local tl, ta = Keeper.treantStats(1, 100)
check(tl == 1400 and near(ta, 49), "treant 600 + 8 x INT HP, 24 + 0.25 x INT attack")
tl = Keeper.treantStats(3, 100)
check(tl == 1600 and Keeper.groveTime(1) == 30 and Keeper.groveTime(3) == 40, "treant +100 HP per ult level, 30 / 35 / 40 s")

reset()
now = 0.0
do
	local keeper = unit(0, 0, 0, {int = 100, hero = true})
	local ally = unit(1, 200, 0, {life = 400, max = 2000, hero = true})
	local enemy = unit(5, 300, 0, {life = 100000})
	udg_HeroPlayer[1], udg_HeroPlayer[2] = keeper, ally
	local row = SkillScaling.row("A2K1")
	local perStack = SkillScaling.amount(keeper, row, 1) / 8
	local bloomStack = SkillScaling.amount(keeper, row, 1, "second")
	check(near(perStack * 8, 105 + 0.85 * 100) and near(bloomStack, 50 + 0.4 * 100), "Lifebloom numbers")
	registered.A2K1(keeper, ally, 1)
	advance(1.0)
	check(#healed == 1 and near(healed[1].amount, perStack), "one stack ticks once a second")
	registered.A2K1(keeper, ally, 1)
	registered.A2K1(keeper, ally, 1)
	registered.A2K1(keeper, ally, 1)
	healed = {}
	advance(2.0)
	check(#healed == 1 and near(healed[1].amount, 3 * perStack), "three stacks tick x 3: " .. tostring(healed[1] and healed[1].amount))
	healed = {}
	advance(9.5)
	local ticks, bloomed = 0, 0
	for _, h in ipairs(healed) do
		if near(h.amount, 3 * perStack) then ticks = ticks + 1 elseif near(h.amount, 3 * bloomStack) then bloomed = bloomed + 1 end
	end
	check(ticks == 7 and bloomed == 1 and Keeper.bloomOf(ally) == nil, "ticks to the end, then one bloom of 3 stacks: " .. ticks .. "/" .. bloomed)

	ally.life = 2000
	registered.A2K1(keeper, ally, 1)
	healed = {}
	Damage.deal(enemy, ally, 1000, Damage.ELEMENTAL)
	check(#healed == 0 and Keeper.bloomOf(ally) ~= nil, "a hit leaving 50 % does not bloom")
	Damage.deal(enemy, ally, 400, Damage.ELEMENTAL)
	check(#healed == 1 and near(healed[1].amount, bloomStack) and Keeper.bloomOf(ally) == nil, "dropping under 35 % blooms once")
	Damage.deal(enemy, ally, 100, Damage.ELEMENTAL)
	check(#healed == 1, "no second bloom")

	registered.A2K4(keeper, ally, 1)
	check(Keeper.barked(ally) and near(attack(enemy, ally, 100), 85), "Barkskin: 100 -> 85")
	registered.A2K1(keeper, ally, 1)
	healed = {}
	advance(now + 1.0)
	check(near(healed[1].amount, perStack * Keeper.BARK_HEAL), "Lifebloom on a barked ally heals x 1.25")
	advance(now + 10.0)
	check(not Keeper.barked(ally) and near(attack(enemy, ally, 100), 100), "Barkskin over after 10 s")

	ally.life, keeper.life = 1000, 900
	healed = {}
	registered.A2K3(keeper, enemy, 1)
	local thorn = SkillScaling.amount(keeper, SkillScaling.row("A2K3"), 1)
	check(near(dealt[#dealt].amount, thorn) and dealt[#dealt].kind == Damage.ELEMENTAL, "Thornbind damage")
	check(#healed == 1 and healed[1].target == ally and near(healed[1].amount, thorn * 0.4), "40 % of it heals the most injured hero")
	check(stuns[#stuns].code == Keeper.THORN_ROOT and stuns[#stuns].order == "entanglingroots" and stuns[#stuns].target == enemy, "Thornbind roots through a dummy")

	healed = {}
	registered.A2K2(keeper, nil, 1, 250, 0)
	local treant = summons[1]
	check(treant.code == "n2K1" and treant.life == 1400 and near(treant.damage, 49) and treant.duration == 30, "treant summoned with INT stats")
	local landing = SkillScaling.amount(keeper, SkillScaling.row("A2K2"), 1, "second")
	check(near(landing, 150 + 1.5 * 100) and #healed == 2 and near(healed[1].amount, landing) and near(healed[2].amount, landing),
		"the landing heals the two injured allies within 400 (not the enemy, not the treant): " .. #healed)
	ally.life = 1000
	healed = {}
	zones[1].onTick(zones[1])
	local regen = SkillScaling.amount(keeper, SkillScaling.row("A2K2"), 1)
	local onAlly = 0
	for _, h in ipairs(healed) do if h.target == ally then onAlly = onAlly + 1; check(near(h.amount, regen), "grove tick") end end
	check(onAlly == 1 and near(regen, 10 + 0.1 * 100), "the injured ally in range heals once per tick")
	check(near(SkillScaling.amount(keeper, SkillScaling.row("A2K2"), 3), 14 + 0.14 * 100), "grove regen at ult level 3")
	registered.A2K2(keeper, nil, 1, 250, 0)
	check(not treant.alive and Keeper.treantOf(keeper) == summons[2], "a second grove replaces the first treant")

	local roots = #stuns
	advance(now + 2.0)
	registered.A2K3(keeper, enemy, 1)
	check(#stuns == roots and near(dealt[#dealt].amount, thorn), "a second Thornbind within 10 s hits without a root")
	advance(now + 8.5)
	registered.A2K3(keeper, enemy, 1)
	check(#stuns == roots + 1 and stuns[#stuns].code == Keeper.THORN_ROOT, "the root comes back after 10 s")
	advance(now + 10.5)
end

-- Herald
local unitEvents = {}
Events.onUnit = function(event, fn) unitEvents[event] = fn end
EVENT_PLAYER_UNIT_ATTACKED = "attacked"
EVENT_PLAYER_UNIT_SPELL_ENDCAST = "endcast"
local attacker, roll = nil, 0.99
function GetAttacker() return attacker end
function GetRandomReal() return roll end
function CreateTextTag() return {} end
function SetTextTagText() end
function SetTextTagPosUnit() end
function SetTextTagColor() end
function SetTextTagVelocity() end
function SetTextTagPermanent() end
function SetTextTagLifespan() end
function SetTextTagFadepoint() end
function I2S(n) return tostring(n) end
function R2I(x) return math.floor(x) end
function UnitAddAbility(u, id) if u.abilities[id] then return false end u.abilities[id] = 1; return true end
function SetUnitAbilityLevel(u, id, level) u.abilities[id] = level end
local cleansed = {}
function UnitRemoveBuffs(u, positive, negative) cleansed[#cleansed + 1] = {unit = u, positive = positive, negative = negative} end
Stats.attackDamage = function(u) return u.atk or 0 end
local liveSources = {}
local plainStatsGet = Stats.get
Stats.addSource = function(fn, opts)
	check(opts ~= nil and opts.live, "the Herald's crit is a live source")
	liveSources[#liveSources + 1] = fn
end
Stats.get = function(u, stat)
	local totals = {critChance = 0, critDamage = 0}
	for _, fn in ipairs(liveSources) do fn(u, totals) end
	return plainStatsGet(u, stat) + (totals[stat] or 0)
end
dofile(root .. "/src/heroes/spells/herald.lua")
Herald.init()
check(registered.A2H4 and unitEvents.attacked and #forcers == 1, "Herald: Rallying Verse, the attack hook and the crit rule registered")
local c1, d1 = Herald.critStats(1, 100)
local c5, d5 = Herald.critStats(5, 200)
check(near(c1, 0.15) and near(d1, 0.40) and near(c5, 0.27) and near(d5, 0.70), "Lethal Precision: 15-27 %, crit damage 0.10 + 0.003 x AGI")
check(select(1, Herald.critStats(0, 100)) == 0 and select(2, Herald.critStats(0, 100)) == 0, "no stats without the skill")
check(near(CombatStats.CRIT_BASE + d1, 1.9), "the multiplier stays 1.6 + 0.003 x AGI")

reset()
now = 0.0
do
	local herald = unit(0, 0, 0, {agi = 100, hero = true})
	herald.atk = 80
	local friend = unit(1, 100, 0, {hero = true})
	local target = unit(5, 80, 0, {life = 100000})
	herald.abilities.A2H1, herald.abilities.A2H2, herald.abilities.A2H3, herald.abilities.BOwk = 1, 1, 1, 1
	attacker = herald
	unitEvents.attacked(target)
	herald.abilities.BOwk = nil
	dealt = {}
	check(near(attack(herald, target, 50), 50), "the Ambush attack itself is plain")
	local bonus = SkillScaling.amount(herald, SkillScaling.row("A2H1"), 1)
	check(near(bonus, 170 + 1.0 * 100 + 0.5 * 80), "Ambush bonus 170 + AGI + 0.5 x ATK")
	check(#dealt == 2 and near(dealt[2].amount, bonus) and dealt[2].kind == Damage.PHYSICAL, "Ambush bonus dealt after the attack")
	check(SkillMarks.get(target, "exposed", herald) ~= nil, "target Exposed")
	check(herald.abilities.A2H5 == 1 and Herald.crescendoOn(herald), "Crescendo aura added")
	check(near(attack(herald, target, 50), 50 * 1.9), "the Herald always crits his Exposed target")
	check(near(attack(friend, target, 50), 55), "an ally hits it 10 % harder")
	attacker = herald
	unitEvents.attacked(target)
	check(near(attack(herald, target, 50), 50 * 1.9) and #dealt == 5, "no second Ambush bonus without Wind Walk")
	advance(4.1)
	check(herald.abilities.A2H5 == nil and not Herald.crescendoOn(herald), "Crescendo removed after 4 s")
	advance(6.1)
	check(near(attack(herald, target, 50), 50), "Exposed over after 6 s")
	herald.abilities.A2H3 = 2
	roll = 0.17
	check(near(attack(herald, target, 50), 95), "Lethal Precision level 2 crits at 18 %")
	roll = 0.19
	check(near(attack(herald, target, 50), 50), "a roll over 18 % does not crit")

	friend.abilities.A2H2 = 1
	friend.abilities.A2H5 = 1
	attacker = friend
	friend.abilities.A2H1, friend.abilities.BOwk = 1, 1
	unitEvents.attacked(target)
	friend.abilities.BOwk = nil
	attack(friend, target, 10)
	check(friend.abilities.A2H5 == 1 and Herald.crescendoOn(friend), "a Herald who already had the hidden aura keeps it")
	advance(now + 4.1)
	check(friend.abilities.A2H5 == 1, "only an aura added by Crescendo is removed")
	advance(now + 2.1)

	local far = unit(1, 900, 0, {hero = true})
	registered.A2H4(herald, nil, 1)
	check(#cleansed == 2 and cleansed[1].negative == true and cleansed[1].positive == false, "negative buffs removed from the two allies within 400")
	check(near(attack(friend, target, 100), 115) and near(attack(far, target, 100), 100), "rallied ally +15 %, the far one not")
	advance(now + 4.1)
	check(near(attack(friend, target, 100), 100), "rally over after 4 s")
end

-- Sniper
bj_DEGTORAD = math.pi / 180
function GetUnitFacing(u) return u.facing or 0 end
function GetHandleId(u) for i, v in ipairs(units) do if v == u then return i end end return 0 end
function OrderId(s) return s end
function GetUnitCurrentOrder(u) return u.order end
local orders = {}
function IssueTargetOrder(u, order, target) u.order = order; orders[#orders + 1] = {unit = u, order = order, target = target}; return true end
function Targets.line(x1, y1, x2, y2, halfWidth, keep)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	local list = {}
	for _, u in ipairs(units) do
		local d2, t = Targets.segmentDistance2(u.x, u.y, x1, y1, x2, y2)
		if d2 <= halfWidth * halfWidth and keep(u) then
			list[#list + 1] = {unit = u, d = t * length, n = #list}
		end
	end
	return Targets.sort(list)
end
local casts = {}
DummyCast = {target = function(source, code, level, order, target) casts[#casts + 1] = {code = code, order = order, target = target}; return true end}
local deltas = {}
UnitDeltas = {set = function(u, key, field, amount) deltas[#deltas + 1] = {unit = u, key = key, field = field, amount = amount}; u.armorDelta = amount end}
EVENT_PLAYER_UNIT_DEATH = "death"
dofile(root .. "/src/heroes/spells/sniper.lua")
check(registered.A2N1 and registered.A2N2 and registered.A2N3, "Sniper skills registered")
check(Sniper.falloff(1) == 1 and near(Sniper.falloff(2), 0.8) and near(Sniper.falloff(3), 0.64), "falloff 20 % per enemy")
local sx, sy = Sniper.shotEnd(0, 0, 100, 0, 0)
check(near(sx, 1000) and near(sy, 0), "the shot runs 1000 toward the point")

reset()
now = 0.0
do
	local sniper = unit(0, 0, 0, {agi = 100, hero = true})
	local a = unit(5, 200, 0, {life = 100000})
	local b = unit(5, 400, 50, {life = 100000})
	local c = unit(5, 900, -50, {life = 100000})
	local off = unit(5, 400, 300, {life = 100000})
	local behind = unit(5, -200, 0, {life = 100000})
	registered.A2N1(sniper, nil, 1, 300, 0)
	local shot = SkillScaling.amount(sniper, SkillScaling.row("A2N1"), 1)
	check(near(shot, 250 + 2.05 * 100), "Piercing Shot amount")
	check(#dealt == 3 and dealt[1].target == a and dealt[2].target == b and dealt[3].target == c, "three enemies on the line in order")
	check(near(dealt[1].amount, shot) and near(dealt[2].amount, shot * 0.8) and near(dealt[3].amount, shot * 0.64) and dealt[1].kind == Damage.PHYSICAL, "100 %, 80 %, 64 %")

	dealt = {}
	registered.A2N2(sniper, nil, 1, -300, 0)
	check(#casts == 2 and casts[1].code == "A2N4" and casts[1].order == "slow", "two enemies within 250 of the start slowed: " .. #casts)
	check(sniper.x == -300 and Sniper.empowered(sniper), "leaps back, next attack empowered")
	attack(sniper, a, 30)
	local fb = SkillScaling.amount(sniper, SkillScaling.row("A2N2"), 1)
	check(#dealt == 2 and near(dealt[2].amount, fb) and not Sniper.empowered(sniper), "the next attack adds the Fall Back bonus once")
	attack(sniper, a, 30)
	check(#dealt == 3, "only one empowered attack")
	registered.A2N2(sniper, nil, 1, -350, 0)
	advance(4.1)
	dealt = {}
	attack(sniper, a, 30)
	check(#dealt == 1, "the empowerment expires after 4 s")

	registered.A2N3(sniper, nil, 1)
	local hawk = Sniper.hawkOf(sniper)
	check(hawk ~= nil and hawk.code == "n2N1" and hawk.duration == 45, "hawk summoned for 45 s")
	attacker = sniper
	unitEvents.attacked(a)
	advance(now + 0.5)
	check(orders[#orders].unit == hawk and orders[#orders].order == "attack" and orders[#orders].target == a, "hawk attacks the Sniper's target")
	dealt = {}
	local per = SkillScaling.amount(sniper, SkillScaling.row("A2N3"), 1)
	check(attack(hawk, a, 12) == 0, "the hawk's own hit is zeroed")
	check(#dealt == 2 and dealt[2].source == sniper and near(dealt[2].amount, per), "the Sniper deals the hawk hit")
	check(a.armorDelta == -1, "one armor shred")
	for _ = 1, 3 do attack(hawk, a, 12) end
	check(a.armorDelta == -3, "shred capped at 3 on level 1: " .. a.armorDelta)
	advance(now + 6.1)
	check(a.armorDelta == 0, "armor back 6 s after the last hit")
	registered.A2N3(sniper, nil, 1)
	check(not hawk.alive and Sniper.hawkOf(sniper) ~= hawk, "a new hawk replaces the old one")

	hawk = Sniper.hawkOf(sniper)
	unitEvents.attacked(a)
	registered.A2N3(sniper, nil, 1)
	local recast = Sniper.hawkOf(sniper)
	check(not hawk.alive and orders[#orders].unit == recast and orders[#orders].target == a, "a recast hawk keeps the Sniper's target")
	registered.A2N2(sniper, nil, 1, -300, 0)
	sniper.alive = false
	unitEvents.death(sniper)
	check(not recast.alive and Sniper.hawkOf(sniper) == nil, "the Sniper's death dismisses the hawk at once")
	check(not Sniper.empowered(sniper), "death ends the Fall Back empowerment")
	sniper.alive = true
	local sent = #orders
	registered.A2N3(sniper, nil, 1)
	local revived = Sniper.hawkOf(sniper)
	advance(now + 2.0)
	check(revived.alive and #orders == sent, "a hawk summoned after a revive has no remembered target: " .. #orders - sent)
	unitEvents.attacked(a)
	advance(now + 0.5)
	check(orders[#orders].unit == revived and orders[#orders].target == a, "the next attack sends it again")

	unitEvents.attacked(b)
	advance(now + 0.5)
	revived.alive = false
	advance(now + 0.5)
	registered.A2N3(sniper, nil, 1)
	sent = #orders
	advance(now + 2.0)
	check(#orders == sent, "an expired hawk takes its target with it")
end

-- Damned
function GetConvertedPlayerId(p) return p + 1 end
function AddLightningEx() return {} end
function MoveLightningEx() return true end
function DestroyLightning() end
function BlzGetUnitZ() return 0 end
function IssuePointOrder(u, order, x, y) u.order = order; u.moveTo = {x, y}; return true end
function IssueImmediateOrder(u, order) u.order = order; return true end
Boss = {isBoss = function(u) return u.boss == true end}
dofile(root .. "/src/heroes/spells/damned.lua")
check(registered.A2M1 and registered.A2M2 and registered.A2M3, "Damned skills registered")
local brandData = {seen = {}, count = 0, max = 2}
check(Damned.brandHit(brandData, "a") and not Damned.brandHit(brandData, "a") and Damned.brandHit(brandData, "b") and not Damned.brandHit(brandData, "c"), "one bonus per hero, up to the cap")
local fx, fy = Damned.fleePoint(0, 0, 100, 0, 300)
check(near(fx, 400) and near(fy, 0), "flee away from the Damned")

reset()
now = 0.0
do
	local damned = unit(0, 0, 0, {int = 100, hero = true})
	local friend = unit(1, 100, 0, {hero = true, life = 500, max = 1000})
	local creep = unit(5, 200, 0, {life = 100000})
	local boss = unit(5, 250, 50, {life = 100000})
	boss.boss = true
	local pet = unit(0, 50, 50)
	udg_HeroPlayer[1], udg_HeroPlayer[2] = damned, friend
	local brand = SkillScaling.amount(damned, SkillScaling.row("A2M1"), 1)
	check(near(brand, 50 + 0.45 * 100), "Doom Brand bonus")
	registered.A2M1(damned, creep, 1)
	dealt = {}
	attack(friend, creep, 10)
	check(#dealt == 2 and dealt[2].source == damned and near(dealt[2].amount, brand) and dealt[2].kind == Damage.ELEMENTAL, "the first hero hit adds the bonus from the Damned")
	attack(friend, creep, 10)
	check(#dealt == 3, "the same hero twice: one bonus")
	attack(pet, creep, 10)
	check(#dealt == 4, "a non-hero unit earns no bonus")
	Damage.deal(damned, creep, 10, Damage.ELEMENTAL)
	check(#dealt == 6 and near(dealt[6].amount, brand), "the Damned's own spell counts as his hit")
	advance(10.1)
	dealt = {}
	local other = unit(3, 0, 300, {hero = true})
	udg_HeroPlayer[4] = other
	attack(other, creep, 10)
	check(#dealt == 1, "brand over after 10 s")

	local total = SkillScaling.amount(damned, SkillScaling.row("A2M2"), 1)
	check(near(total, 275 + 2.3 * 100), "Drain Spirit total")
	healed, dealt = {}, {}
	registered.A2M2(damned, creep, 1)
	advance(now + 5.05)
	check(#dealt == 5 and near(dealt[1].amount, total / 5), "five ticks of a fifth: " .. #dealt)
	check(#healed == 5 and healed[1].target == friend and near(healed[1].amount, total / 5), "each tick heals the most injured hero by the damage")
	check(Damned.drainOf(damned) == nil, "drain over after 5 ticks")
	dealt = {}
	registered.A2M2(damned, creep, 1)
	advance(now + 1.05)
	creep.x = 900
	advance(now + 2.0)
	check(#dealt == 1 and Damned.drainOf(damned) == nil, "moving beyond 750 breaks the drain")
	creep.x = 200

	registered.A2M3(damned, nil, 1)
	check(Damned.feared(creep) and creep.order == "move" and creep.moveTo[1] > 200, "the creep flees")
	check(not Damned.feared(boss), "a boss does not flee")
	check(attack(creep, friend, 100) == 0, "a fleeing creep deals no attack damage")
	check(near(attack(friend, boss, 100), 112), "a wailed boss takes 12 % more")
	advance(now + 1.6)
	check(not Damned.feared(creep) and creep.order == "stop" and near(attack(creep, friend, 100), 100), "fear over after 1.5 s")
	check(near(attack(friend, creep, 100), 112), "still takes more damage")
	advance(now + 3.5)
	check(near(attack(friend, creep, 100), 100), "damage bonus over after 5 s")
end

-- Healers, revision 2: Insect Swarm, Holy Nova, Divine Aegis
local areas = {A2K5 = 250, A2P4 = 450}
function BlzGetAbilityRealLevelField(ability) return areas[ability.id] or 0 end
DummyCast.point = function(source, code, level, order, x, y) casts[#casts + 1] = {code = code, order = order, x = x, y = y}; return true end
EVENT_PLAYER_UNIT_SPELL_EFFECT, EVENT_PLAYER_UNIT_SPELL_ENDCAST = "effect", "endcast"
Zones.covering = function() return nil end

local function hitsOn(target)
	local list = {}
	for _, e in ipairs(dealt) do
		if e.target == target then list[#list + 1] = e end
	end
	return list
end

reset()
now = 0.0
do
	local keeper = unit(0, 0, 0, {int = 100, hero = true})
	local e1 = unit(5, 500, 0, {life = 100000})
	local e2 = unit(5, 650, 100, {life = 100000})
	local far = unit(5, 900, 0, {life = 100000})
	local friend = unit(1, 520, 0, {life = 100000})
	casts = {}
	registered.A2K5(keeper, nil, 1, 500, 0)
	local total = SkillScaling.amount(keeper, SkillScaling.row("A2K5"), 1)
	check(near(total, 180 + 1.5 * 100), "Insect Swarm total 180 + 1.5 x INT")
	check(#casts == 1 and casts[1].code == Keeper.SWARM_SILENCE and casts[1].order == "silence" and casts[1].x == 500, "one silence cast on the point")
	check(#dealt == 0, "nothing lands at the cast")
	advance(6.05)
	local onE1, onE2 = hitsOn(e1), hitsOn(e2)
	check(#onE1 == 6 and #onE2 == 6 and near(onE1[1].amount, total / 6) and onE1[1].kind == Damage.ELEMENTAL, "six ticks of a sixth on both enemies inside")
	check(#hitsOn(far) == 0 and #hitsOn(friend) == 0, "the enemy at 400 and the ally are untouched")
	check(Keeper.swarmOf(e1) == nil, "swarm over after 6 s")
	dealt = {}
	registered.A2K5(keeper, nil, 1, 500, 0)
	advance(now + 2.05)
	registered.A2K5(keeper, nil, 1, 500, 0)
	advance(now + 6.05)
	check(#hitsOn(e1) == 8, "a recast replaces the swarm: 2 + 6 ticks, got " .. #hitsOn(e1))
end

dofile(root .. "/src/heroes/spells/prophet.lua")
check(registered.A2P4, "Holy Nova registered")
reset()
now = 0.0
do
	local prophet = unit(0, 0, 0, {int = 100, hero = true, life = 500, max = 1000})
	local friend = unit(1, 300, 0, {life = 400, max = 1000})
	local full = unit(1, -300, 0, {life = 1000})
	local outside = unit(1, 600, 0, {life = 400, max = 1000})
	local enemy = unit(5, 0, 400, {life = 100000})
	local enemyFar = unit(5, 0, 500, {life = 100000})
	registered.A2P4(prophet, nil, 1)
	local row = SkillScaling.row("A2P4")
	local heal, damage = SkillScaling.amount(prophet, row, 1, "second"), SkillScaling.amount(prophet, row, 1)
	check(near(heal, 120 + 1.0 * 100) and near(damage, 80 + 0.7 * 100), "Holy Nova numbers")
	check(#healed == 2 and near(healed[1].amount, heal) and near(healed[2].amount, heal), "the Prophet and the injured ally within 450 heal: " .. #healed)
	check(#hitsOn(enemy) == 1 and near(hitsOn(enemy)[1].amount, damage) and hitsOn(enemy)[1].kind == Damage.ELEMENTAL, "the enemy within 450 takes the damage")
	check(#hitsOn(enemyFar) == 0 and full.life == 1000 and outside.life == 400, "nothing beyond 450")
end

dofile(root .. "/src/heroes/spells/paladin.lua")
check(registered.A2L4, "Divine Aegis registered")
reset()
now = 0.0
do
	local paladin = unit(0, 0, 0, {int = 100, hero = true})
	local friend = unit(1, 200, 0, {hero = true, life = 500, max = 5000})
	local creep = unit(1, 100, 0, {life = 100})
	local enemy = unit(5, 300, 0, {life = 100000})
	registered.A2L4(paladin, creep, 1)
	registered.A2L4(paladin, enemy, 1)
	check(Paladin.aegisLeft(creep) == 0 and Paladin.aegisLeft(enemy) == 0, "only an allied hero gets the aegis")
	registered.A2L4(paladin, friend, 1)
	check(near(Paladin.aegisLeft(friend), 3.0), "3 s at level 1")
	check(attack(enemy, friend, 300) == 0, "an attack lands 0")
	Damage.deal(enemy, friend, 300, Damage.ELEMENTAL)
	check(friend.life == 500, "a spell lands 0")
	healed = {}
	advance(2.9)
	check(#healed == 0, "no heal before the end")
	advance(3.05)
	check(Paladin.aegisLeft(friend) == 0 and #healed == 1 and healed[1].target == friend and near(healed[1].amount, 300 + 3.0 * 100), "healed 300 + 3 x INT at the end")
	check(near(attack(enemy, friend, 100), 100), "damage lands again")
	healed = {}
	registered.A2L4(paladin, paladin, 3)
	advance(now + 3.9)
	check(attack(enemy, paladin, 100) == 0 and #healed == 0, "level 3 still on at 3.9 s")
	advance(now + 0.2)
	check(#healed == 1 and near(healed[1].amount, 400 + 3.2 * 100), "level 3: 4 s, then 400 + 3.2 x INT")
end

print("TIER2_SKILLS_B_OK")

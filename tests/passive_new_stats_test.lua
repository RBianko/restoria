local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b) return math.abs(a - b) < 1e-9 end

function FourCC(s) return s end
function ConvertAbilityIntegerLevelField(f) return f end
function ConvertAbilityRealLevelField(f) return f end
function CreateTimer() return {} end
function TimerStart() end
function OnUnitDeindex() end
function GetUnitAbilityLevel(u, id) return u.abilities[id] or 0 end
function GetHeroStr(u) return u.str or 0 end
EVENT_PLAYER_HERO_LEVEL = "hero_level"
Items = {onChanged = function() end}
Events = {onUnit = function() end}
Spells = {register = function() end, onCast = function() end}
Damage = {PHYSICAL = "physical", ELEMENTAL = "elemental", onBefore = function() end, onAfter = function() end}

local live = {}
Stats = {addSource = function(fn, opts)
	if opts ~= nil and opts.live then
		live[#live + 1] = fn
	end
end}

dofile(root .. "/src/heroes/passives.lua")
dofile(root .. "/src/heroes/spells/defender.lua")
HeroPassives.init()

local STATS = {"critChance", "critDamage", "spellCritChance", "spellCritDamage", "castingSpeed", "dodge", "parry", "spellPower", "healPower",
	"blockChance", "blockAmount"}
local function statsOf(abilities)
	local u = {abilities = abilities, str = 50}
	local totals = {}
	for _, stat in ipairs(STATS) do
		totals[stat] = 0
	end
	for _, source in ipairs(live) do
		source(u, totals)
	end
	return totals
end

-- Steel Armor A008: 1 % Parry per rank.
check(HeroPassives.steelArmorParry(0) == 0, "no Steel Armor, no Parry")
for level = 1, 5 do
	check(near(HeroPassives.steelArmorParry(level), 0.01 * level), "Steel Armor rank " .. level .. ": " .. level .. " % Parry")
	check(near(statsOf({A008 = level}).parry, 0.01 * level), "Steel Armor rank " .. level .. " as a live source")
end

-- Bulwark A2D1: 5 % on rank 1 (Steel Armor's top), 8 % on rank 5, steps of 0.7-0.8 at one decimal.
local BULWARK = {0.050, 0.058, 0.065, 0.073, 0.080}
check(Defender.bulwarkParry(0) == 0, "no Bulwark, no Parry")
for level = 1, 5 do
	check(near(Defender.bulwarkParry(level), BULWARK[level]), "Bulwark rank " .. level .. ": " .. BULWARK[level] * 100 .. " % Parry")
	check(near(statsOf({A2D1 = level}).parry, BULWARK[level]), "Bulwark rank " .. level .. " as a live source")
	if level > 1 then
		local step = Defender.bulwarkParry(level) - Defender.bulwarkParry(level - 1)
		check(step >= 0.007 - 1e-9 and step <= 0.008 + 1e-9, "Bulwark step " .. level .. ": " .. step)
	end
	local tenths = Defender.bulwarkParry(level) * 1000
	check(math.abs(tenths - math.floor(tenths + 0.5)) < 1e-6, "Bulwark rank " .. level .. " has one decimal in percent")
end
check(near(Defender.bulwarkParry(1), HeroPassives.steelArmorParry(5)), "a promotion never lowers Parry: Bulwark 1 = Steel Armor 5")

-- Never both: Bulwark replaces Steel Armor, so a hero holding both counts Bulwark alone.
check(near(HeroPassives.armorParry(5, 0), 0.05) and near(HeroPassives.armorParry(0, 2), 0.058), "one source each")
check(near(HeroPassives.armorParry(5, 2), 0.058), "Steel Armor 5 and Bulwark 2: 5.8 %, not the sum")
check(near(statsOf({A008 = 5, A2D1 = 1}).parry, 0.05), "both held: Bulwark's 5 %, not 10 %")
check(statsOf({}).parry == 0, "no skill, no Parry")

-- Regeneration of Magic A018: +3 % Casting Speed per rank, and a 1.5 s cast at rank 5 takes 1.5 / 1.15 s.
check(HeroPassives.magicCastingSpeed(0) == 0 and statsOf({}).castingSpeed == 0, "no Regeneration of Magic, no Casting Speed")
for level = 1, 5 do
	check(near(HeroPassives.magicCastingSpeed(level), 0.03 * level), "Regeneration of Magic rank " .. level .. ": " .. 3 * level .. " %")
	check(near(statsOf({A018 = level}).castingSpeed, 0.03 * level), "Regeneration of Magic rank " .. level .. " as a live source")
	check(statsOf({A018 = level}).parry == 0, "Regeneration of Magic gives no Parry")
end
dofile(root .. "/src/core/cast.lua")
check(near(Cast.timeFor({castTime = 1.5}, 1, {castingSpeed = HeroPassives.magicCastingSpeed(5)}), 1.5 / 1.15), "Ice Magic at rank 5: 1.30 s")

print("passive new stats: Steel Armor and Bulwark Parry, Regeneration of Magic Casting Speed")

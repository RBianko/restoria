function FourCC(s) return s end

local heroes = {}
function GetHeroStr(u, bonus) return bonus and u.str + (u.strBonus or 0) or u.str end
function GetHeroAgi(u) return u.agi end
function GetHeroInt(u) return u.int end
Stats = {get = function(u, stat)
	assert(stat == "spellPower", "only spell power is read here: " .. stat)
	return u.spellPower or 0
end}

dofile(arg[1] .. "/src/heroes/skill_scaling.lua")
dofile(arg[1] .. "/src/heroes/passives.lua")

local function near(a, b) return math.abs(a - b) < 1e-9 end
local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

check(#SkillScaling.ROWS == 18, "18 scripted damage and heal skills")
local A00T = SkillScaling.row("A00T")
check(near(SkillScaling.compute(A00T, 1, 47, 0), 55 + 1.15 * 47), "A00T level 1: 55 + 1.15 x INT")
check(near(SkillScaling.compute(A00T, 5, 93, 0), 135 + 1.5 * 93), "A00T level 5: 135 + 1.5 x INT")
check(near(SkillScaling.compute(A00T, 3, 70, 0.30), (100 + 1.35 * 70) * 1.30), "spell power multiplies damage")
check(near(SkillScaling.compute(A00T, 3, 70, 0.10 + 0.20), SkillScaling.compute(A00T, 3, 70, 0.30)), "item spell powers add up before multiplying")

local A016 = SkillScaling.row("A016")
check(near(SkillScaling.compute(A016, 2, 57, 0.50), 60 + 1.1 * 57), "heals ignore spell power: Heal.apply adds heal power")

local mage = {str = 20, agi = 30, int = 60, spellPower = 0.15}
check(near(SkillScaling.amount(mage, SkillScaling.row("A01G"), 4), (200 + 2.4 * 60) * 1.15), "amount reads INT and the caster's spell power")
local archer = {str = 20, agi = 75, int = 30, spellPower = 0}
check(near(SkillScaling.amount(archer, SkillScaling.row("A01N"), 5), 75 + 1.0 * 75), "Arrow Fan scales with AGI")
local knight = {str = 82, strBonus = 10, agi = 1, int = 1}
check(near(SkillScaling.amount(knight, SkillScaling.row("A009"), 5), 120 + 1.45 * 92), "Shield Strike reads STR with bonuses")
check(near(SkillScaling.amount({str = 1, agi = 1, int = 91, spellPower = 1}, A016, 5), 110 + 1.25 * 91), "heal amount has no spell power")

local expected = {
	A009 = {99, 172, 240}, A01J = {81, 146, 204}, A01K = {91, 167, 240}, A01I = {71, 133, 194}, A00T = {72, 134, 195},
	A01H = {60, 110, 163}, A00W = {110, 204, 302}, A01M = {94, 176, 256}, A01G = {84, 154, 225}, A01F = {91, 169, 244},
	A01N = {38, 70, 99}, A01D = {72, 136, 196}, A01C = {52, 100, 144}, A05T = {83, 155, 224}, A016 = {90, 166, 239},
	A01O = {178, 331, 478}, A00R = {182, 328, 480}, A01R = {134, 248, 362},
}
local stats = {
	A009 = {42, 62, 82}, A01J = {46, 69, 92}, A01K = {46, 69, 92}, A01I = {46, 69, 92}, A00T = {47, 70, 93},
	A01H = {46, 69, 92}, A00W = {46, 69, 92}, A01M = {46, 69, 92}, A01G = {46, 69, 92}, A01F = {40, 58, 75},
	A01N = {40, 58, 75}, A01D = {52, 78, 112}, A01C = {47, 70, 93}, A05T = {43, 64, 84}, A016 = {45, 68, 91},
	A01O = {45, 68, 91}, A00R = {46, 69, 92}, A01R = {47, 70, 93},
}
-- The proposal's reference heroes carry these spell/heal powers at levels 1/3/5; some roles carry none.
local powers = {0.025, 0.045, 0.065}
local noPower = {A009 = true, A01H = true, A00W = true, A01F = true, A01N = true, A01D = true, A01R = true}
-- Caster and Archer damage rows are the proposal x 1.5, the Mage's two x 2.2 (2026-11-30 bench), rounded to 5 and 0.05.
local retuned = {A01J = 1.5, A01K = 1.5, A01I = 1.5, A00T = 1.5, A01H = 1.5, A00W = 1.5, A01M = 2.2, A01G = 2.2, A01F = 1.5, A01N = 1.5, A01C = 1.5, A05T = 1.5}
for _, row in ipairs(SkillScaling.ROWS) do
	for i, level in ipairs({1, 3, 5}) do
		local power = noPower[row.code] and 0 or powers[i]
		local value = SkillScaling.compute(row, level, stats[row.code][i], power)
		if row.kind == "heal" then
			value = value * (1 + power)
		end
		local target = expected[row.code][i] * (retuned[row.code] or 1)
		local tolerance = retuned[row.code] and 0.07 * target or 1.5
		check(math.abs(value - target) <= tolerance, row.code .. " level " .. level .. ": " .. value .. " vs target " .. target)
	end
end

local shares = SkillScaling.chainShares(364, 3, 1.2)
check(near(shares[1], 100) and near(shares[2], 120) and near(shares[3], 144), "chain shares grow 20 % per target and sum to the total")
check(near(SkillScaling.chainShares(90, 1, 1.2)[1], 90), "one target takes all")

for _, row in ipairs(SkillScaling.ROWS) do
	if row.shape == "dot" or row.shape == "hot" then
		check(row.duration > 0 and row.ticks >= 3, row.code .. " ticks")
	end
end

check(HeroPassives.spiritBonus(1, 50) == 4 and HeroPassives.spiritBonus(5, 50) == 8, "Spirit of Struggle 8..16 % of base STR, rounded")
check(HeroPassives.spiritBonus(3, 37) == 4, "12 % of 37 = 4.44 -> 4")
check(near(HeroPassives.steelArmor(1, 50), 3) and near(HeroPassives.steelArmor(5, 100), 9), "Steel Armor 1..5 + 0.04 x STR")
check(HeroPassives.courage(1, 50) == 3 and HeroPassives.courage(5, 75) == 8, "Call of Courage 2..6 + 0.02 x STR, rounded")
check(near(HeroPassives.druidBlock(2, 60), 13.5) and near(HeroPassives.druidBlock(5, 100), 25), "Druid Armour 5..15 + 0.1 x STR")
check(near(HeroPassives.blocked(100, 13.5, 3), 86.5), "block subtracts")
check(near(HeroPassives.blocked(10, 13.5, 3), 3), "never below the minimum")
check(near(HeroPassives.blocked(2, 13.5, 3), 2), "hits under the minimum stay")

print("SKILL_SCALING_OK")

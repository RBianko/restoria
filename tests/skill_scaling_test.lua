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

local tier1Rows = 0
for _, row in ipairs(SkillScaling.ROWS) do
	if row.tier == nil then tier1Rows = tier1Rows + 1 end
end
check(tier1Rows == 18, "18 scripted tier-1 damage and heal skills")
local A00T = SkillScaling.row("A00T")
check(near(SkillScaling.compute(A00T, 1, 47, 0), 25 + 0.5 * 47), "A00T level 1: 25 + 0.5 x INT")
check(near(SkillScaling.compute(A00T, 5, 93, 0), 60 + 0.7 * 93), "A00T level 5: 60 + 0.7 x INT")
check(near(SkillScaling.compute(A00T, 3, 70, 0.30), (45 + 0.6 * 70) * 1.30), "spell power multiplies damage")
check(near(SkillScaling.compute(A00T, 3, 70, 0.10 + 0.20), SkillScaling.compute(A00T, 3, 70, 0.30)), "item spell powers add up before multiplying")

local A016 = SkillScaling.row("A016")
check(near(SkillScaling.compute(A016, 2, 57, 0.50), 25 + 0.5 * 57), "heals ignore spell power: Heal.apply adds heal power")

local mage = {str = 20, agi = 30, int = 60, spellPower = 0.15}
check(near(SkillScaling.amount(mage, SkillScaling.row("A01M"), 4), (235 + 2.8 * 60) * 1.15), "amount reads INT and the caster's spell power")
local archer = {str = 20, agi = 75, int = 30, spellPower = 0}
check(near(SkillScaling.amount(archer, SkillScaling.row("A01N"), 5), 75 + 1.0 * 75), "Arrow Fan scales with AGI")
local knight = {str = 82, strBonus = 10, agi = 1, int = 1}
check(near(SkillScaling.amount(knight, SkillScaling.row("A009"), 5), 120 + 1.45 * 92), "Shield Strike reads STR with bonuses")
check(near(SkillScaling.amount({str = 1, agi = 1, int = 91, spellPower = 1}, A016, 5), 50 + 0.55 * 91), "heal amount has no spell power")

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
-- Caster fillers are the retuned row times one factor per skill, so they leave the proposal comparison and are pinned as built.
local FILLERS = {
	A01G = {flat = {35, 50, 70, 80, 95}, k = {0.80, 0.90, 0.95, 0.95, 1.00}},
	A01J = {flat = {20, 30, 35, 45, 50}, k = {0.45, 0.50, 0.50, 0.55, 0.55}},
	A00T = {flat = {25, 35, 45, 55, 60}, k = {0.50, 0.60, 0.60, 0.65, 0.70}},
	A01H = {flat = {20, 30, 40, 45, 55}, k = {0.45, 0.50, 0.55, 0.60, 0.60}},
	A016 = {flat = {20, 25, 35, 45, 50}, k = {0.45, 0.50, 0.50, 0.55, 0.55}},
}
for code, want in pairs(FILLERS) do
	local row = SkillScaling.row(code)
	check(row.filler == true, code .. " is a filler")
	for n = 1, 5 do
		check(row.flat[n] == want.flat[n] and near(row.k[n], want.k[n]), code .. " level " .. n .. ": " .. row.flat[n] .. " + " .. row.k[n])
	end
end
for _, row in ipairs(SkillScaling.ROWS) do
	for i, level in ipairs((row.tier == nil and FILLERS[row.code] == nil) and {1, 3, 5} or {}) do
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

-- Tier-2 rows: levels 1 and 2 exactly as the design tables, the later ones (3 for an ultimate) never below the level before.
local TIER2 = {
	A2R1 = {40, 45, 0.40, 0.45}, A2R2 = {95, 105, 0.80, 0.85},
	A2S1 = {140, 155, 1.20, 1.25}, A2S2 = {200, 225, 1.65, 1.70}, A2S3 = {130, 145, 1.05, 1.10},
	A2P1 = {20, 22, 0.20, 0.22}, A2P4 = {80, 90, 0.70, 0.75}, A2D3 = {160, 180, 3.5, 3.5}, A2D4 = {15, 17, 0.10, 0.12}, A2D5 = {120, 135, 3.0, 3.0},
	A2F1 = {145, 165, 0.95, 0.95}, A2L1 = {95, 105, 0.80, 0.85}, A2L2 = {125, 140, 1.05, 1.10}, A2L3 = {30, 35, 0.50, 0.55}, A2L4 = {300, 350, 3.0, 3.1},
	A2O1 = {285, 320, 2.35, 2.40}, A2O2 = {275, 310, 2.30, 2.35}, A2O3 = {10, 11, 0.08, 0.09},
	A2W2 = {20, 25, 0.20, 0.25}, A2E1 = {220, 245, 1.85, 1.90}, A2E2 = {170, 190, 1.40, 1.45}, A2E3 = {10, 11, 0.08, 0.09},
	A2E4 = {20, 22, 0.15, 0.17},
	A2U1 = {130, 145, 1.10, 1.15}, A2U2 = {130, 145, 1.05, 1.10},
	A2K1 = {105, 120, 0.85, 0.90}, A2K2 = {10, 12, 0.10, 0.12}, A2K5 = {180, 200, 1.50, 1.55}, A2K3 = {195, 220, 1.65, 1.70},
	A2H1 = {170, 190, 1.00, 1.05},
	A2N1 = {250, 280, 2.05, 2.10}, A2N2 = {190, 215, 1.55, 1.60}, A2N3 = {15, 17, 0.25, 0.27},
	A2M1 = {50, 55, 0.45, 0.50}, A2M2 = {275, 310, 2.30, 2.35},
	A2O4 = {400, 460, 3.0, 3.1}, A2E5 = {45, 50, 0.40, 0.45}, A2R4 = {50, 56, 0.45, 0.50}, A2S5 = {450, 510, 3.6, 3.7},
	A2N5 = {500, 575, 4.0, 4.1},
}
for _, row in ipairs(SkillScaling.ROWS) do
	if row.tier == 2 then
		local d = TIER2[row.code]
		check(d ~= nil, row.code .. " has no design numbers in this test")
		check(row.flat[1] == d[1] and row.flat[2] == d[2] and near(row.k[1], d[3]) and near(row.k[2], d[4]),
			row.code .. " L1/L2: " .. row.flat[1] .. "+" .. row.k[1] .. ", " .. row.flat[2] .. "+" .. row.k[2])
		for n = 3, #row.flat do
			check(row.flat[n] >= row.flat[n - 1] and row.k[n] >= row.k[n - 1] - 1e-9, row.code .. " level " .. n .. " grows")
		end
	end
end
check(table.concat(SkillScaling.row("A2R2").armor, ",") == "-4,-5,-6,-7,-8", "Trample armor shred")
local burnSet = SkillScaling.row("A2S1").second
local ambushAtk = SkillScaling.row("A2H1").terms[1]
check(ambushAtk.stat == "ATK" and near(ambushAtk.k[1], 0.5) and near(ambushAtk.k[5], 0.5), "Ambush 0.5 x ATK on every level")
local bloomSet = SkillScaling.row("A2K1").second
check(bloomSet.flat[1] == 50 and bloomSet.flat[2] == 55 and near(bloomSet.k[1], 0.40) and near(bloomSet.k[2], 0.45), "Lifebloom bloom 50 + 0.4 / 55 + 0.45 x INT")
check(burnSet.flat[1] == 80 and burnSet.flat[2] == 90 and near(burnSet.k[1], 0.65) and near(burnSet.k[2], 0.70), "Flamestrike burn 80 + 0.65 / 90 + 0.7 x INT")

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
for level = 1, 5 do
	local chance, amount = HeroPassives.druidArmour(level, 80)
	check(near(chance, 0.25) and near(amount, 2.5 + 2.5 * level + 8), "Druid Armour level " .. level .. ": 25 % to block " .. (2.5 + 2.5 * level) .. " + 0.1 x STR")
end
check(select(1, HeroPassives.druidArmour(0, 80)) == 0 and select(2, HeroPassives.druidArmour(0, 80)) == 0, "no Druid Armour, no block")
check(HeroPassives.blocked == nil and HeroPassives.BLOCK_CHANCE == nil, "the private block roll is gone")
local rageMultipliers = {1.5, 1.75, 2.0, 2.25, 2.5}
for level = 1, 5 do
	local chance, damage = HeroPassives.rageStrike(level)
	check(near(chance, 0.20) and near(1.5 + damage, rageMultipliers[level]), "Rage Strike level " .. level .. ": 20 % for x" .. rageMultipliers[level])
end
check(select(1, HeroPassives.rageStrike(0)) == 0 and select(2, HeroPassives.rageStrike(0)) == 0, "no Rage Strike, no stats")

local function list(t) return table.concat(t, ",") end
check(list(SkillScaling.curveFlat(95)) == "95,105,120,130,140", "flat +12 % of L1 per level, round 5: " .. list(SkillScaling.curveFlat(95)))
check(list(SkillScaling.curveFlat(125)) == "125,140,155,170,185", "Holy Shock heal flat: " .. list(SkillScaling.curveFlat(125)))
check(list(SkillScaling.curveK(1.75, "INT")) == "1.75,1.8,1.85,1.9,1.95", "k >= 0.5: +0.05 per level")
check(list(SkillScaling.curveK(0.08, "INT")) == "0.08,0.09,0.1,0.11,0.12", "k < 0.5: +0.01 per level")
check(list(SkillScaling.curveK(3.5, "ARMOR")) == "3.5,3.5,3.5,3.5,3.5", "armor k stays flat")
check(list(SkillScaling.curveK(0.95, "ATK")) == "0.95,0.95,0.95,0.95,0.95", "ATK k stays flat")
check(list(SkillScaling.linear(20, 25)) == "20,25,30,35,40", "percentages keep the L1 -> L2 step")

local fixtures = {
	{code = "A0D1", kind = "damage", stat = "ATK", damage = "physical", flat = 145, k = 0.95,
		second = {kind = "heal", stat = "STR", flat = 40, k = 0.4}},
	{code = "A0D2", kind = "damage", stat = "ARMOR", damage = "physical", flat = 160, k = 3.5},
	{code = "A0D3", kind = "damage", stat = "AGI", damage = "physical", flat = 170, k = 1.0, terms = {{stat = "ATK", k = 0.5}}},
	{code = "A0D4", kind = "damage", stat = "STR", flat = 95, k = 0.8, second = {kind = "heal", stat = "INT", flat = 125, k = 1.75}},
}
local compiled = SkillScaling.compile(fixtures)
check(list(compiled.A0D1.flat) == "145,160,180,195,215" and list(compiled.A0D1.k) == "0.95,0.95,0.95,0.95,0.95", "ATK row expanded")
check(list(compiled.A0D1.second.flat) == "40,45,50,55,60" and list(compiled.A0D1.second.k) == "0.4,0.41,0.42,0.43,0.44", "second set expanded")
check(compiled.A0D4.flat[2] == 105 and near(compiled.A0D4.k[2], 0.85) and compiled.A0D4.second.flat[2] == 140 and near(compiled.A0D4.second.k[2], 1.8), "Holy Shock L2 as in the design table")
check(compiled.A0D2.flat[2] == 180 and compiled.A0D2.k[2] == 3.5, "Shield Charge L2 as in the design table")
function Stats.attackDamage(u) return u.atk end
function BlzGetUnitArmor(u) return u.armor end
local fallen = {str = 100, agi = 10, int = 20, atk = 150, armor = 45, spellPower = 0.10}
check(near(SkillScaling.amount(fallen, compiled.A0D1, 1), (145 + 0.95 * 150) * 1.10), "ATK stat source with spell power")
check(near(SkillScaling.amount(fallen, compiled.A0D1, 1, "second"), 40 + 0.4 * 100), "second set: heal from STR, no spell power")
check(near(SkillScaling.amount(fallen, compiled.A0D2, 2), (180 + 3.5 * 45) * 1.10), "ARMOR stat source")
check(near(SkillScaling.amount(fallen, compiled.A0D3, 1), (170 + 1.0 * 10 + 0.5 * 150) * 1.10), "extra stat term")
local function compileError(rows)
	local ok, err = pcall(SkillScaling.compile, rows)
	check(not ok, "compile should fail")
	return err
end
check(compileError({{code = "A0E1", kind = "damage", stat = "LUCK", flat = 1, k = 1}}):find("unknown stat"), "unknown stat")
check(compileError({{code = "A0E1", kind = "damage", stat = "INT", flat = {1, 2}, k = 1}}):find("5 levels"), "short level list")
check(compileError({{code = "A0E1", kind = "damage", stat = "INT", flat = 1, k = 1, second = {kind = "mana", stat = "INT", flat = 1, k = 1}}}):find("kind"), "second set kind")
check(compileError({{code = "A0E1", kind = "damage", stat = "INT", flat = 1, k = 1, terms = {{stat = "HP", k = 1}}}}):find("unknown stat"), "term stat")
check(compileError({{code = "A0E1", kind = "damage", stat = "INT", flat = 1, k = 1}, {code = "A0E1", kind = "damage", stat = "INT", flat = 1, k = 1}}):find("twice"), "duplicate")

print("SKILL_SCALING_OK")

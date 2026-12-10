local root = arg[1]
function FourCC(s) return s end
local registered, before, after, final, unitEvents = {}, {}, {}, {}, 0
Spells = {register = function(code, fn) registered[code] = fn end}
Damage = {
	PHYSICAL = "physical", ELEMENTAL = "elemental",
	onBefore = function(fn) before[#before + 1] = fn end,
	onAfter = function(fn) after[#after + 1] = fn end,
	onFinal = function(fn) final[#final + 1] = fn end,
}
Events = {onUnit = function() unitEvents = unitEvents + 1 end}

dofile(root .. "/src/heroes/skill_scaling.lua")

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b) return math.abs(a - b) < 1e-9 end

-- Fallen: Wrath +30 % damage, Ward heal x 2, +15 % per soul to both; Blood Pact costs 15 % of life, never below 1.
dofile(root .. "/src/heroes/spells/fallen.lua")
local d, h = Fallen.strike(100, 40, true, 0)
check(near(d, 130) and near(h, 40), "Wrath: damage x 1.3, plain heal")
d, h = Fallen.strike(100, 40, false, 0)
check(near(d, 100) and near(h, 80), "Ward: plain damage, heal x 2")
d, h = Fallen.strike(100, 40, true, 2)
check(near(d, 130 * 1.3) and near(h, 40 * 1.3), "two souls: +30 % to both")
d, h = Fallen.strike(100, 40, false, 3)
check(near(d, 145) and near(h, 80 * 1.45), "three souls in Ward")
check(near(Fallen.pactLife(1000), 850) and near(Fallen.pactLife(1.1), 1), "Blood Pact: 15 % of current life, never below 1")
check(Fallen.soulFrom({at = 10.0}, 13.0) and not Fallen.soulFrom({at = 10.0}, 14.0) and not Fallen.soulFrom(nil, 1.0), "a soul needs a hit within 3 s")
check(near(Fallen.wrathBonus(1), 0.15) and near(Fallen.wrathBonus(2), 0.18) and near(Fallen.wardReduction(1), 0.12)
	and near(Fallen.wardReduction(2), 0.15), "stance +15 / 18 % attack, -12 / 15 % taken")
check(near(Fallen.lifesteal(1), 0.20) and near(Fallen.lifesteal(2), 0.25) and Fallen.maxSouls(1) == 3 and Fallen.maxSouls(2) == 4, "lifesteal and soul cap")
local strike = SkillScaling.row("A2F1")
check(strike.stat == "ATK" and near(strike.k[5], 0.95) and strike.second.kind == "heal" and strike.second.stat == "STR", "Dark Strike: ATK damage, STR heal")
check(strike.second.flat[1] == 40 and strike.second.flat[2] == 45 and near(strike.second.k[2], 0.45), "Dark Strike heal 40 + 0.4 / 45 + 0.45 x STR")
check(near(Fallen.selfHitLife(500, 100, 0.10), 490) and near(Fallen.selfHitLife(5, 100, 0.10), 1), "Wrath self-hit: share of the damage dealt, never below 1 HP")
local as, ms = Fallen.speeds(1, true, 0)
check(near(as, 0.15) and near(ms, 0.10), "Wrath L1: +15 % attack speed, +10 % move speed")
as, ms = Fallen.speeds(2, true, 3)
check(near(as, 0.17 + 0.03) and near(ms, 0.12 + 0.03), "Wrath L2 plus three souls")
as, ms = Fallen.speeds(5, false, 2)
check(near(as, 0.02) and near(ms, 0.02), "Ward: only the souls")
check(near(Fallen.wrathSpeed(5), 0.23) and near(Fallen.wrathMove(5), 0.18) and near(Fallen.selfHit(5), 0.18) and near(Fallen.wardLeech(5), 0.18), "L5 shares +2 % per level")
check(near(Fallen.WRATH_TAKEN, 0.12) and Fallen.SOUL_LIFE == 60 and Fallen.maxSouls(5) == 7, "Wrath +12 % taken, souls last 60 s, max 7")
check(near(Fallen.rageFloor(300, 200), 199) and near(Fallen.rageFloor(50, 200), 50) and near(Fallen.rageFloor(50, 0.5), 0), "Deathless Rage keeps 1 HP")
check(Fallen.RAGE_DURATION[3] == 10 and near(Fallen.RAGE_HEAL[1], 0.30), "rage 8-10 s, heal 30-50 %")
check(registered.A2F1 and registered.A2F3 and registered.A2F5, "Fallen spells registered")
check(#before == 1 and #after == 1 and #final == 1 and unitEvents == 2, "Fallen: stance before, rage floor final, leech and soul hits after, death and order listeners")

-- Paladin: Holy Shock and Seal carry an enemy set (STR damage) and an ally set (INT heal); Brand of Light adds base stats.
dofile(root .. "/src/heroes/spells/paladin.lua")
local shock, sealRow, brand = SkillScaling.row("A2L1"), SkillScaling.row("A2L2"), SkillScaling.row("A2L3")
check(shock.stat == "STR" and shock.second.kind == "heal" and shock.second.stat == "INT", "Holy Shock: STR damage, INT heal")
check(shock.second.flat[1] == 125 and shock.second.flat[2] == 140 and near(shock.second.k[2], 1.80), "Holy Shock heal 125 + 1.75 / 140 + 1.8 x INT")
check(sealRow.duration == 6 and sealRow.ticks == 6 and sealRow.second.flat[2] == 215 and near(sealRow.second.k[2], 2.65), "Seal HoT 190 / 215, 6 ticks")
check(brand.kind == "heal" and brand.flat[2] == 35, "Brand heal 30 / 35 + INT")
check(Paladin.chance(1) == 20 and Paladin.chance(2) == 22, "brand chance 20 / 22 %")
dofile(root .. "/src/heroes/passives.lua")
check(HeroPassives.brandBonus(1, 50) == 2 and HeroPassives.brandBonus(2, 50) == 3 and HeroPassives.brandBonus(5, 100) == 8, "Brand of Light +4..8 % base stats, rounded")
check(registered.A2L1 and registered.A2L2 and registered.A2L4, "Paladin spells and the Divine Aegis ultimate registered")
check(#after == 2, "Brand of Light listens after damage")

-- Overlord: Soul Siphon in 8 ticks, Hex of Decay in 12, Dread Radiance range grows by 25.
unitEvents = 0
dofile(root .. "/src/heroes/spells/overlord.lua")
check(near(Overlord.siphonTick(800), 100), "Soul Siphon: total / 8 per tick")
check(near(Overlord.siphonStep(0), 0.5) and near(Overlord.siphonStep(0.25), 0.4) and near(Overlord.siphonStep(0.5), 0.5 / 1.5), "Soul Siphon pulse 0.5 s / (1 + Casting Speed)")
check(near(Overlord.siphonStep(1.0), 0.25) and near(Overlord.siphonStep(3.0), 0.125) and near(Overlord.siphonStep(-0.5), 0.5) and near(Overlord.siphonStep(nil), 0.5), "Soul Siphon pulse without a cap; a negative speed never slows it")
check(near(Overlord.siphonStep(100), Overlord.SIPHON_STEP_MIN) and Overlord.SIPHON_STEP_MIN > 0, "Soul Siphon pulse never below its minimum step")
check(SkillScaling.row("A2O1").filler == true and Overlord.SIPHON_TICKS * Overlord.SIPHON_STEP == 4, "Soul Siphon is the Overlord's filler, 8 pulses over 4 s")
check(SkillScaling.row("A2O2").ticks == 12 and SkillScaling.row("A2O2").duration == 12, "Hex of Decay: 12 ticks over 12 s")
check(Overlord.radianceRange(1) == 300 and Overlord.radianceRange(2) == 325, "Dread Radiance range 300 / 325")
check(registered.A2O1 and registered.A2O2 and registered.A2O4 and unitEvents == 1, "Overlord spells registered, one death listener for the hex jump")

-- Warcrafter: Spirit Link splits evenly and never takes a member below 1 HP; the banner and link numbers grow per level.
before = {}
dofile(root .. "/src/heroes/spells/warcrafter.lua")
local kept, taken = Warcrafter.split(300, {1000, 1000})
check(near(kept, 100) and near(taken[1], 100) and near(taken[2], 100), "300 among three: 100 each")
kept, taken = Warcrafter.split(300, {50, 1000})
check(near(kept, 150) and near(taken[1], 50) and near(taken[2], 100), "a member with 51 HP gives 50, the rest stays on the target")
kept, taken = Warcrafter.split(90, {})
check(near(kept, 90) and #taken == 0, "alone: nothing moves")
check(near(Warcrafter.bannerBonus(1), 0.10) and near(Warcrafter.bannerBonus(2), 0.12), "banner +10 / 12 %")
check(Warcrafter.linkTime(1) == 6 and Warcrafter.linkTime(2) == 8 and Warcrafter.linkReduction(1) == 0 and near(Warcrafter.linkReduction(2), 0.10), "link 6 / 8 s, -0 / 10 %")
check(registered.A2W1 and registered.A2W2 and registered.A2W3, "Warcrafter spells registered")
check(registered.A2W6 ~= nil and near(Warcrafter.drumsDamage(1), 0.10) and near(Warcrafter.drumsDamage(3), 0.14), "War Drums ultimate registered, +10 / 14 % damage")
check(#before == 2, "the banner and War Drums register at load; the link registers in init, after Difficulty")

-- The Seer: each bounce 25 % weaker, Earthsplitter +20 % per Static, the line runs 800 from the caster.
dofile(root .. "/src/heroes/spells/seer.lua")
local shares = Seer.chainShares(2)
check(#shares == 3 and near(shares[1], 1) and near(shares[2], 0.7) and near(shares[3], 0.49), "chain 100 / 70 / 49 %")
check(Seer.bounces(1) == 2 and Seer.bounces(2) == 3, "2 / 3 bounces")
check(near(Seer.splitMultiplier(0), 1) and near(Seer.splitMultiplier(2), 1.4) and near(Seer.splitMultiplier(3), 1.6), "Static x 1.2 each")
function GetUnitX() return 100 end
function GetUnitY() return 50 end
function GetUnitFacing() return 90 end
bj_DEGTORAD = math.pi / 180
Cos, Sin = math.cos, math.sin
local x1, y1, x2, y2 = Seer.splitLine({}, 500, 50)
check(near(x1, 100) and near(y1, 50) and near(x2, 900) and near(y2, 50), "the line runs 800 toward the target point")
x1, y1, x2, y2 = Seer.splitLine({}, 100, 50)
check(math.abs(x2 - 100) < 1e-6 and math.abs(y2 - 850) < 1e-6, "a point under the caster uses his facing")
check(registered.A2E1 and registered.A2E2 and registered.A2E3 and registered.A2E4, "Seer spells registered")

print("TIER2_SKILLS_A_OK")

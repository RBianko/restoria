local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
local function near(a, b) return math.abs(a - b) < 1e-9 end

dofile(root .. "/src/world/deadly_way_creeps.lua")
local DW = DeadlyWayCreeps
local T = DW.TUNING

local function rejects(types, text)
	local ok, err = pcall(DW.compile, types)
	assert(not ok, "accepted: " .. text)
	assert(tostring(err):find(text, 1, true), "wrong error for " .. text .. ": " .. tostring(err))
end

-- the type table
local prod = DW.compile(DW.TYPES)
assert(prod.roles[FourCC("n5C1")] == "bonewalker" and prod.roles[FourCC("n5C7")] == "abomination", "production roles")
assert(prod.mendSpell == FourCC("A5C1") and prod.mendOrder == "unholyfrenzy", "production mend ability and order")
local empty = DW.compile({})
assert(next(empty.roles) == nil and empty.mendSpell == FourCC("ANcl") and empty.mendOrder == "channel", "empty table: no roles, stock channel defaults")
local full = DW.compile({bonewalker = "n0A1", bonePile = "n0A6", risen = "n0A7", ghoul = "n0A2", acolyte = "n0A3",
	mendSpell = "A0M1", mendOrder = "darkportal", banshee = "n0A4", abomination = "n0A5"})
assert(full.roles[FourCC("n0A1")] == "bonewalker" and full.roles[FourCC("n0A6")] == "bonePile" and full.roles[FourCC("n0A5")] == "abomination", "roles by type id")
assert(full.mendSpell == FourCC("A0M1") and full.mendOrder == "darkportal", "own mend ability and order")
local ghoulsOnly = DW.compile({ghoul = "ugho"})
assert(ghoulsOnly.roles[FourCC("ugho")] == "ghoul", "one behaviour alone")
rejects({goul = "ugho"}, "unknown key goul")
rejects({ghoul = "ugh"}, "ghoul must be a 4-character unit code")
rejects({ghoul = 1}, "ghoul must be a 4-character unit code")
rejects({ghoul = "ugho", banshee = "ugho"}, "ugho is both ghoul and banshee")
rejects({bonewalker = "n0A1", bonePile = "n0A6"}, "bonewalker, bonePile and risen go together")
rejects({risen = "n0A7"}, "bonewalker, bonePile and risen go together")
rejects({mendSpell = "A0M1"}, "mendSpell and mendOrder need an acolyte")
rejects({acolyte = "unec", mendSpell = "A0M"}, "mendSpell must be a 4-character ability code")
rejects({acolyte = "unec", mendOrder = ""}, "mendOrder must be an order string")
rejects("ugho", "types must be a table")

-- chain state
assert(DW.chainStep("bonewalker", "died") == "pile", "a bonewalker leaves a pile")
assert(DW.chainStep("bonePile", "timer") == "rise" and DW.chainStep("bonePile", "mended") == "rise", "a pile rises on its timer or a mend")
assert(DW.chainStep("bonePile", "died") == "end", "a destroyed pile ends the chain")
assert(DW.chainStep("risen", "died") == "end", "a risen bonewalker dies for good")
assert(DW.chainStep("risen", "timer") == nil and DW.chainStep("bonewalker", "timer") == nil, "no other transitions")
assert(DW.chainStep("ghoul", "died") == nil, "other roles have no chain")

-- frenzy stacks: +20 % attack speed and +15 % base damage per stack
local cd, dmg = DW.frenzyDeltas(1.0, 70, 0)
assert(cd == 0 and dmg == 0, "no stacks, no change")
cd, dmg = DW.frenzyDeltas(1.0, 70, 1)
assert(near(1.0 + cd, 1 / 1.2) and dmg == 11, "one stack: cooldown / 1.2, 70 * 0.15 = 10.5 rounds to 11")
cd, dmg = DW.frenzyDeltas(1.0, 70, 2)
assert(near(1.0 + cd, 1 / 1.4) and dmg == 21, "two stacks")
cd, dmg = DW.frenzyDeltas(1.5, 100, 3)
assert(near(1.5 + cd, 1.5 / 1.6) and dmg == 45, "three stacks")
assert(T.frenzyMax == 3 and T.frenzyDuration == 12 and T.frenzyRadius == 600, "frenzy tuning from the design")

-- mend: interrupt threshold and target choice
assert(not DW.mendBroken(119.9, 1000) and DW.mendBroken(120, 1000), "12 % of max life breaks the channel")
local a = {unit = "a", kind = "ally", share = 0.55, d = 100, n = 0}
local b = {unit = "b", kind = "ally", share = 0.30, d = 400, n = 1}
local c = {unit = "c", kind = "ally", share = 0.90, d = 10, n = 2}
local pileFar = {unit = "pf", kind = "pile", d = 500, n = 3}
local pileNear = {unit = "pn", kind = "pile", d = 200, n = 4}
assert(DW.pickMend({a, b, c, pileNear}).unit == "b", "the most wounded ally first")
assert(DW.pickMend({c, pileFar, pileNear}).unit == "pn", "no wounded ally: the nearest pile")
assert(DW.pickMend({c}) == nil, "nothing under 60 %")
assert(DW.pickMend({{unit = "edge", kind = "ally", share = 0.60, d = 1, n = 0}}) == nil, "exactly 60 % is not wounded")
local tie1 = {unit = "t1", kind = "ally", share = 0.40, d = 300, n = 0}
local tie2 = {unit = "t2", kind = "ally", share = 0.40, d = 100, n = 1}
assert(DW.pickMend({tie1, tie2}).unit == "t2", "same share: the nearer one")
assert(DW.pickMend({}) == nil, "no candidates")

-- wail: 8 % x heroes hit
assert(near(DW.wailDamage(1000, 1), 80) and near(DW.wailDamage(1000, 2), 160) and near(DW.wailDamage(1000, 3), 240), "8 / 16 / 24 %")
assert(DW.wailDamage(1000, 0) == 0, "nobody hit")
local heroes = {{unit = "h1"}, {unit = "h2"}, {unit = "h3"}}
local function fixed(n) return function(lo, hi) assert(lo == 1 and hi == #heroes); return n end end
assert(DW.pickWailTarget("h2", heroes, fixed(3)) == "h2", "the hero it attacks")
assert(DW.pickWailTarget("gone", heroes, fixed(3)) == "h3", "else a random hero in range")
assert(DW.pickWailTarget(nil, heroes, fixed(1)) == "h1", "no attacked hero")
assert(DW.pickWailTarget("h1", {}, fixed(1)) == nil, "no hero in range")

-- bile burst
assert(near(DW.burstDamage(2000), 600) and T.burstSlow == 0.30 and T.burstSlowTime == 3 and T.burstDelay == 2, "30 % of max life, 30 % slow for 3 s after 2 s")

print("DEADLY_WAY_CREEPS_OK")

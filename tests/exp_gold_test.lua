local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end

dofile(root .. "/src/systems/exp_gold.lua")

local function low(lo) return lo end
local function high(_, hi) return hi end
local function near(a, b) return math.abs(a - b) < 1e-9 end

local edges = {
	{0, 0, 0}, {-1, 0, 0},
	{1, 1 + 1 / 2, 2 + 1 / 2}, {10, 1 + 10 / 2, 2 + 10 / 2},
	{11, 4 + 11 / 1.8, 5 + 11 / 1.8}, {20, 4 + 20 / 1.8, 5 + 20 / 1.8},
	{21, 7 + 21 / 1.6, 9 + 21 / 1.6}, {30, 7 + 30 / 1.6, 9 + 30 / 1.6},
	{31, 12 + 31 / 1.4, 15 + 31 / 1.4}, {40, 12 + 40 / 1.4, 15 + 40 / 1.4},
	{41, 16 + 41 / 1.3, 20 + 41 / 1.3}, {60, 16 + 60 / 1.3, 20 + 60 / 1.3},
	{61, 0, 0}, {125, 0, 0},
}
for _, e in ipairs(edges) do
	local level, lo, hi = e[1], e[2], e[3]
	assert(near(ExpGold.bounty(level, low), lo), "level " .. level .. " low bounty " .. ExpGold.bounty(level, low))
	assert(near(ExpGold.bounty(level, high), hi), "level " .. level .. " high bounty " .. ExpGold.bounty(level, high))
end

local calls = 0
ExpGold.bounty(61, function() calls = calls + 1 return 0 end)
ExpGold.bounty(0, function() calls = calls + 1 return 0 end)
assert(calls == 0, "no random draw outside the brackets")
assert(math.floor(ExpGold.bounty(45, low)) == 50 and math.floor(ExpGold.bounty(52, high)) == 60, "design: about 52-60 gold at 45-52")

for _, code in ipairs({"n00X", "n011", "n015", "e002", "h024", "h025", "uplg", "n00L"}) do
	assert(ExpGold.excluded(FourCC(code)), code .. " excluded")
end
assert(not ExpGold.excluded(FourCC("n019")), "ordinary creep counts")
ExpGold.exclude("nsog")
assert(ExpGold.excluded(FourCC("nsog")), "helper type excluded")
assert(ExpGold.formerMana(FourCC("n001")) == 15 and ExpGold.formerMana(FourCC("n5C6")) == 200, "former mana of a creep that lost it")
assert(ExpGold.formerMana(FourCC("n019")) == 0, "a creep that kept its mana adds nothing")
print("EXP_GOLD_OK")

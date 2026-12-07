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
local eyeCandy, effects, tags = {}, {}, {}
function GetHeroLevel(u) return u.level end
function AddHeroXP(u, xp, show)
	eyeCandy[#eyeCandy + 1] = show
	u.xp = u.xp + xp
	u.level = 1 + u.xp // 100
end
function AddSpecialEffectTarget(model, u, point) local e = {model = model, unit = u, point = point}; effects[#effects + 1] = e; return e end
function DestroyEffect(e) e.destroyed = true end
function I2S(i) return tostring(i) end
local me, other = {}, {}
function GetLocalPlayer() return me end
function GetOwningPlayer(u) return u.owner end
function CreateTextTagUnitBJ(text, u) local t = {text = text, unit = u}; tags[#tags + 1] = t; return t end
function SetTextTagVelocityBJ(t) t.moving = true end
function SetTextTagPermanent(t, v) t.permanent = v end
function SetTextTagLifespan(t, v) t.lifespan = v end
function SetTextTagFadepoint() end

local hero = {owner = me, xp = 0, level = 1}
ExpGold.grant(hero, 40)
assert(hero.xp == 40 and #effects == 0, "no level-up effect without a level")
ExpGold.grant(hero, 250)
assert(hero.level == 3 and #effects == 1 and effects[1].unit == hero and effects[1].destroyed, "one level-up effect for a grant that levels")
assert(effects[1].model:find("LevelupCaster", 1, true), "stock level-up model")
for _, show in ipairs(eyeCandy) do
	assert(show == false, "XP granted without engine eye candy (its own XP text)")
end
assert(#tags == 0, "grant alone creates no text")

ExpGold.reward(hero, 25)
assert(hero.xp == 315 and #tags == 1 and tags[1].text == "|cFF660C6A+25 Exp" and tags[1].unit == hero, "a quest reward floats one +N Exp tag over the hero")
assert(tags[1].moving and tags[1].permanent == false and tags[1].lifespan == 3.00, "the reward tag floats and expires")
ExpGold.reward({owner = other, xp = 0, level = 1}, 25)
assert(#tags == 1, "the reward tag is shown to the hero's owner only")
assert(ExpGold.formerMana(FourCC("n001")) == 15 and ExpGold.formerMana(FourCC("n5C6")) == 200, "former mana of a creep that lost it")
assert(ExpGold.formerMana(FourCC("n019")) == 0, "a creep that kept its mana adds nothing")
print("EXP_GOLD_OK")

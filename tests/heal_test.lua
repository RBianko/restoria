UNIT_STATE_LIFE = "life"

local tags = {}
function CreateTextTagUnitBJ(text, u, zOffset, size, r, g, b, transparency)
	tags[#tags + 1] = {text = text, unit = u, green = g > r and g > b}
	return tags[#tags]
end
function SetTextTagPos() end
function SetTextTagVelocityBJ() end
function SetTextTagPermanent() end
function SetTextTagLifespan() end
function SetTextTagFadepoint() end
function GetUnitX() return 0 end
function GetUnitY() return 0 end
function GetRandomReal(a) return a end
function I2S(i) return tostring(i) end
function R2I(r) return math.floor(r) end

function UnitAlive(u) return u.life > 0.405 end
function GetUnitState(u, state) return u.life end
function SetUnitState(u, state, value) u.life = math.max(0, math.min(value, u.max)) end

Stats = {}
function Stats.get(u, stat)
	assert(stat == "healPower", stat)
	return u.healPower or 0
end

dofile(arg[1] .. "/src/core/crit_pop.lua")
dofile(arg[1] .. "/src/core/heal.lua")

local function unit(life, max, healPower)
	return {life = life, max = max, healPower = healPower}
end
local function near(a, b) return math.abs(a - b) < 1e-9 end

local priest = unit(100, 100, 0.25)
local ally = unit(100, 1000)
local healed = Heal.apply(priest, ally, 200)
assert(near(healed, 250), "heal power multiplies the amount: " .. healed)
assert(near(ally.life, 350), "life " .. ally.life)
assert(#tags == 1 and tags[1].text == "+250" and tags[1].unit == ally and tags[1].green, "green +250 over the target")

tags = {}
ally.life = 900
healed = Heal.apply(priest, ally, 200)
assert(near(healed, 100) and near(ally.life, 1000), "overheal capped at max life: " .. healed)
assert(tags[1].text == "+100", "number shows the healed amount: " .. tags[1].text)

tags = {}
healed = Heal.apply(priest, ally, 200)
assert(healed == 0 and #tags == 0, "full life: nothing healed, nothing printed")

tags = {}
local boss = unit(10, 5000)
healed = Heal.apply(boss, boss, 500)
assert(near(healed, 500) and tags[1].text == "+500", "source without heal power heals the base amount")

tags = {}
healed = Heal.apply(nil, unit(10, 100), 30)
assert(near(healed, 30) and tags[1].text == "+30", "no source heals the base amount")

tags = {}
healed = Heal.apply(priest, unit(10, 100), 0.2)
assert(near(healed, 0.25) and #tags == 0, "a heal that rounds to 0 prints nothing")

tags = {}
local corpse = unit(0, 100)
healed = Heal.apply(priest, corpse, 50)
assert(healed == 0 and corpse.life == 0 and #tags == 0, "dead units are not healed")

function SafeCall(fn, ...) return fn(...) end
local seen = {}
Heal.onApplied(function(source, target, amount) seen[#seen + 1] = {source = source, target = target, amount = amount} end)
local patient = unit(500, 1000)
Heal.apply(priest, patient, 100)
assert(#seen == 1 and seen[1].source == priest and seen[1].target == patient and near(seen[1].amount, 125), "handlers get the healed amount")
Heal.apply(priest, unit(100, 100), 100)
Heal.apply(priest, corpse, 100)
assert(#seen == 1, "no handler call when nothing was healed")

tags = {}
seen = {}
local quiet = unit(100, 1000)
healed = Heal.apply(priest, quiet, 100, Heal.QUIET)
assert(near(healed, 125) and #tags == 0 and #seen == 1, "a quiet heal heals and calls handlers but prints nothing")
Heal.apply(priest, quiet, 100, Heal.QUIET)
Heal.showNumber(quiet, 249.6)
assert(#tags == 1 and tags[1].text == "+250" and tags[1].unit == quiet and tags[1].green, "showNumber prints the summed heal once")
Heal.showNumber(quiet, 0.3)
Heal.showNumber(corpse, 50)
assert(#tags == 1, "showNumber prints nothing for a rounded 0 or a dead unit")

print("HEAL_OK")

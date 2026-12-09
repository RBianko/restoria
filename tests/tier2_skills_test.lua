local root = arg[1]
function FourCC(s) return s end
local registered, before, after = {}, {}, {}
Spells = {register = function(code, fn) registered[code] = fn end, onCast = function() end}
Cast = {on = function() end}
Damage = {
	PHYSICAL = "physical", ELEMENTAL = "elemental",
	onBefore = function(fn) before[#before + 1] = fn end,
	onAfter = function(fn) after[#after + 1] = fn end,
}
Events = {onUnit = function() end}

dofile(root .. "/src/heroes/skill_scaling.lua")
dofile(root .. "/src/heroes/spells/rider.lua")

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b) return math.abs(a - b) < 1e-9 end

-- Rider: five attacks build the stacks, the sixth is the Crushing Blow and resets them; a pause over 3 s drops them.
local state = {stacks = 0}
local crushes = {}
for i = 1, 12 do
	crushes[i] = Rider.step(state, i * 1.0) and "C" or tostring(state.stacks)
end
check(table.concat(crushes) == "12345C12345C", "momentum sequence: " .. table.concat(crushes))
Rider.step(state, 13.0)
Rider.step(state, 14.0)
check(state.stacks == 2, "two stacks")
check(not Rider.step(state, 17.5) and state.stacks == 1, "3.5 s pause resets, the attack starts a new stack")
Rider.step(state, 18.0)
check(Rider.take(state, 19.0) == 2 and state.stacks == 0, "Trample takes the live stacks")
Rider.step(state, 20.0)
check(Rider.take(state, 23.5) == 0, "expired stacks are worth nothing")
check(near(Rider.trampleMultiplier(3, 0.10), 1.3), "3 stacks: x 1.3")
check(registered.A2R2 ~= nil, "Trample registered")
check(registered.A2R4 ~= nil, "Whirlwind ultimate registered")
check(Rider.whirlPulses(5) == 10 and Rider.whirlPulses(6) == 12 and Rider.whirlPulses(7) == 14, "Whirlwind: 2 pulses per second")

-- Sorcerer: Thermal Shock only for the opposite element; the burst spends the attunement by its kind.
dofile(root .. "/src/heroes/spells/sorcerer.lua")
check(Sorcerer.shock(Sorcerer.FIRE, false, true) == 1.30 and Sorcerer.shock(Sorcerer.FROST, true, false) == 1.30, "thermal shock")
check(Sorcerer.shock(Sorcerer.FIRE, true, false) == 1.00 and Sorcerer.shock(Sorcerer.FROST, false, true) == 1.00, "same element: no shock")
local m, burn = Sorcerer.burst(Sorcerer.FIRE)
check(m == 1.00 and near(burn, 0.30), "fire burst: plain damage plus a 30 % burn")
m, burn = Sorcerer.burst(Sorcerer.FROST)
check(m == 1.00 and burn == 0, "frost burst: plain damage, the stun comes from a dummy")
m, burn = Sorcerer.burst(nil)
check(near(m, 1.25) and burn == 0, "no attunement: +25 %")
check(near(Sorcerer.auraCrit(1, 2), 0.06) and near(Sorcerer.auraCrit(2, 6), 0.16), "Arcane Aura 3 / 4 % Spell Critical Chance per ally, at most 4")
check(registered.A2S1 and registered.A2S2 and registered.A2S3 and registered.A2S5, "Sorcerer spells and the Meteor ultimate registered")
check(near(Sorcerer.NOVA_MAIN, 1.50) and near(Sorcerer.NOVA_SPLASH, 0.70), "Frost Nova: x1.5 on the target, x0.7 on the enemies near it")

-- Prophet: Wellspring gives back the cost up to the cap; Sanctuary's reduction grows by the L1 -> L2 step.
dofile(root .. "/src/heroes/spells/prophet.lua")
check(Prophet.refund(70, 150) == 70 and Prophet.refund(260, 200) == 200 and Prophet.refund(0, 150) == 0, "refund capped")
local spring = {left = 150}
check(Prophet.spend(spring, 16) == 16 and Prophet.spend(spring, 70) == 70 and spring.left == 64, "every spell refunded from the budget")
check(Prophet.spend(spring, 90) == 64 and spring.left == 0 and Prophet.spend(spring, 10) == 0, "the budget runs out at 150")
check(near(Prophet.reduction(1), 0.10) and near(Prophet.reduction(2), 0.12), "Sanctuary -10 / -12 %")
check(registered.A2P1 and registered.A2P2 and registered.A2P3 and registered.A2P4, "Prophet spells and the Resurrection ultimate registered")
check(#Prophet.REVIVE_SHARE == 3 and Prophet.REVIVE_SHARE[3] == 0.50, "Resurrection ultimate: 30 / 40 / 50 %")

-- Defender: Shield Wall splits a hit, Retribution procs once per 0.5 s per attacker, Bulwark HP ignores its own bonus.
dofile(root .. "/src/heroes/spells/defender.lua")
local kept, moved = Defender.wallSplit(100, 0.15)
check(near(kept, 85) and near(moved, 15), "100 shared 15 %: 85 kept, 15 to the Defender")
local procs, last = 0, nil
for i = 0, 9 do
	local t = i * 0.3
	if Defender.retributionReady(last, t) then
		procs, last = procs + 1, t
	end
end
check(procs == 5, "10 hits 0.3 s apart: a proc every 0.6 s = 5, got " .. procs)
check(Defender.bulwarkLife(1060, 60, 1) == 60 and Defender.bulwarkLife(1080, 60, 2) == 82, "Bulwark +6 % / +8 % of the HP without its own bonus")
check(registered.A2D3 and registered.A2D5 and registered.A2D6, "Shield Charge, Shield Slam and the Shield Wall ultimate registered")
check(#Defender.WALL_DURATION == 3 and Defender.WALL_REDUCTION[3] == 0.35 and Defender.WALL_SHARE[1] == 0.20, "Shield Wall ultimate: 3 levels")
check(Defender.SLAM_WEAKEN[5] == 0.28 and Defender.SLAM_STUN[5] == 1.5, "Shield Slam weaken and stun by level")
check(#before == 2 and #after == 2, "damage handlers: Sanctuary and Shield Wall before, Momentum and Retribution after")

print("TIER2_SKILLS_OK")

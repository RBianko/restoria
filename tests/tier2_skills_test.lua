local root = arg[1]
function FourCC(s) return s end
local registered, before, after = {}, {}, {}
Spells = {register = function(code, fn) registered[code] = fn end}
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

print("TIER2_SKILLS_OK")

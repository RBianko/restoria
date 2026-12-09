local root = arg[1]
function FourCC(s) return s end
local opts = {}
Spells = {register = function(code, _, o) opts[code] = o or {} end, onCast = function() end}
Cast = {on = function() end}
Damage = {
	PHYSICAL = "physical", ELEMENTAL = "elemental",
	onBefore = function() end, onAfter = function() end, onFinal = function() end,
}
Events = {onUnit = function() end}

dofile(root .. "/src/heroes/skill_scaling.lua")
for _, file in ipairs({"seer", "sorcerer", "keeper", "overlord"}) do
	dofile(root .. "/src/heroes/spells/" .. file .. ".lua")
end

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b) return math.abs(a - b) < 1e-9 end

-- Cast times of table 4.2 with their L1 / L2 numbers; the fillers carry the caster rebalance rows.
local CAST = {
	A2S3 = {time = 1.5, flat = {45, 50}, k = {0.35, 0.35}, filler = true},
	A2E1 = {time = 1.5, flat = {60, 70}, k = {0.50, 0.55}, filler = true},
	A2S1 = {time = 1.5, flat = {140, 155}, k = {1.20, 1.25}, second = {flat = {80}, k = {0.65}}},
	A2K3 = {time = 1.5, flat = {65, 75}, k = {0.55, 0.60}, filler = true},
	A2S5 = {time = 2.0, flat = {450, 510}, k = {3.6, 3.7}},
	A2E5 = {time = 2.0, flat = {45, 50}, k = {0.40, 0.45}},
	A2O4 = {time = 2.0, flat = {400, 460}, k = {3.0, 3.1}},
	A2K2 = {time = 2.0, flat = {10, 12}, k = {0.10, 0.12}, second = {flat = {150}, k = {1.50}}},
}

for code, want in pairs(CAST) do
	local row = SkillScaling.row(code)
	check(row ~= nil, code .. " has no row")
	check(near(row.castTime, want.time), code .. " row cast time " .. tostring(row.castTime))
	check(opts[code] ~= nil and opts[code].castTime == row.castTime, code .. " is not registered with the row's cast time")
	check((opts[code].filler == true) == (want.filler == true) and (row.filler == true) == (want.filler == true), code .. " filler flag")
	check(row.flat[1] == want.flat[1] and row.flat[2] == want.flat[2], code .. " flat changed")
	check(near(row.k[1], want.k[1]) and near(row.k[2], want.k[2]), code .. " k changed")
	if want.second ~= nil then
		local s = row.second
		check(s.flat[1] == want.second.flat[1] and near(s.k[1], want.second.k[1]), code .. " second set changed")
	end
end

for _, row in ipairs(SkillScaling.ROWS) do
	if row.tier == 2 and row.castTime ~= nil then
		check(CAST[row.code] ~= nil, row.code .. " has a cast time outside the tier-2 cast list")
	end
end

-- Thermal Shock counts only a chill on the target at the landing: Flamestrike's 0.3 s cast point, cast time and landing
-- delay right after Frost Nova, with 1.5 s to spare, fit inside it.
check(Sorcerer.chilledSince == nil, "no cast-start snapshot")
check(near(Sorcerer.CHILL_TIME, 4.50), "chill mark 4.5 s")
check(Sorcerer.CHILL_TIME >= 0.3 + SkillScaling.row("A2S1").castTime + Sorcerer.FLAME_DELAY + 1.5, "chill shorter than the combo chain")
check(near(Sorcerer.BURN_TIME, 3.00), "burn mark 3 s, the burn's own length")

check(Sorcerer.METEOR_DELAY == 1.50 and Sorcerer.FLAME_DELAY == 0.80, "Meteor still falls 1.5 s, Flamestrike lands 0.8 s after the cast")

print("CAST_TIER2_OK")

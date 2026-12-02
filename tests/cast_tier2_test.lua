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
for _, file in ipairs({"seer"}) do
	dofile(root .. "/src/heroes/spells/" .. file .. ".lua")
end

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b) return math.abs(a - b) < 1e-9 end

-- Cast times of table 4.2; the owner kept every number as it was, so the L1 / L2 pins below are the pre-cast values.
local CAST = {
	A2E1 = {time = 1.5, flat = {220, 245}, k = {1.85, 1.90}},
}

for code, want in pairs(CAST) do
	local row = SkillScaling.row(code)
	check(row ~= nil, code .. " has no row")
	check(near(row.castTime, want.time), code .. " row cast time " .. tostring(row.castTime))
	check(opts[code] ~= nil and opts[code].castTime == row.castTime, code .. " is not registered with the row's cast time")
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

print("CAST_TIER2_OK")

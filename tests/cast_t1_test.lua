local root = arg[1]

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

function FourCC(s) return s end

local registered = {}
Spells = {register = function(code, fn, opts)
	check(registered[code] == nil, code .. " registered twice")
	registered[code] = {fn = fn, opts = opts}
end}

dofile(root .. "/src/heroes/spells/high_elf.lua")
dofile(root .. "/src/heroes/spells/elf.lua")

local BEGINNERS = {A000 = 1.00, A001 = 1.00, A003 = 1.00}
for code, time in pairs(BEGINNERS) do
	local entry = registered[code]
	check(entry ~= nil and entry.opts ~= nil, code .. " has no cast options")
	check(entry.opts.castTime == time, code .. " cast time " .. tostring(entry.opts.castTime))
	check(type(entry.opts.label) == "string" and entry.opts.label ~= "", code .. " has no label")
end
check(registered.A001.opts.filler == true and registered.A003.opts.filler == true, "Magic Strike and Nature Strike are fillers")
check(registered.A000.opts.filler == nil, "Weak Healing keeps its cooldown")
check(registered.A01S.opts == nil, "Mana Strike stays instant")

dofile(root .. "/src/heroes/skill_scaling.lua")
local ROWS = {A00T = 1.5, A01J = 1.75, A016 = 1.5, A01O = 2.0, A01H = 1.5, A01G = 1.5, A01M = 2.0}
local FILLERS = {A00T = true, A01J = true, A016 = true, A01H = true, A01G = true}
for _, row in ipairs(SkillScaling.ROWS) do
	if row.tier == nil then
		local time = ROWS[row.code]
		check(row.castTime == time, row.code .. " cast time " .. tostring(row.castTime) .. ", expected " .. tostring(time))
		if time ~= nil then
			check(type(row.label) == "string" and row.label ~= "", row.code .. " has no label")
		end
		check((row.filler == true) == (FILLERS[row.code] == true), row.code .. " filler flag " .. tostring(row.filler))
	end
end

print("cast t1 ok")

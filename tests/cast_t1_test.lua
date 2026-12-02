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
check(registered.A01S.opts == nil, "Mana Strike stays instant")

print("cast t1 ok")

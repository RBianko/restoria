local f = assert(io.open(arg[1] .. "/map/war3map.lua"))
local script = f:read("a")
f:close()
local n = 0
for line in script:gmatch("[^\n]+") do
	if line:find("Display%a*Text%a*%(") and line:find(',%s*""%s*%)') then
		n = n + 1
		print("empty chat text: " .. line)
	end
end
if n > 0 then
	error("an empty chat text shows as (null) in game")
end
print("chat text ok")

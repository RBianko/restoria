local root = arg[1]

dofile(root .. "/src/bosses/grif_rules.lua")

local binds = {
	[0] = {0, 0, 0},
	{1, 1, 1},
	{1, 1, 1},
	{1, 2, 2},
	{2, 3, 3},
	{2, 3, 3},
	{3, 4, 4},
	{3, 4, 4},
}
for n = 0, 7 do
	for phase = 1, 3 do
		local got = GrifRules.binds(n, phase)
		assert(got == binds[n][phase], "binds n=" .. n .. " phase " .. phase .. ": " .. got)
		if n >= 2 then
			assert(got <= n - 1, "tank never bound at n=" .. n)
		end
	end
end

for n = 0, 7 do
	assert(GrifRules.deadfallCircles(n, 1) == n and GrifRules.deadfallCircles(n, 2) == n, "one circle per hero before phase 3")
	assert(GrifRules.deadfallCircles(n, 3) == 2 * n, "phase 3 adds one circle per hero")
end
print("GRIF_RULES_OK")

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
local tuning = {bindEvery = 20, bindEveryLate = 15, fallEvery = 12, fallEveryLast = 8, snapRange = 1000, drainEvery = 1, bindFail = 8}
assert(GrifRules.bindEvery(tuning, 1) == 20 and GrifRules.bindEvery(tuning, 2) == 15 and GrifRules.bindEvery(tuning, 3) == 15, "bind cadence by phase")
assert(GrifRules.fallEvery(tuning, 1) == 12 and GrifRules.fallEvery(tuning, 2) == 12 and GrifRules.fallEvery(tuning, 3) == 8, "deadfall cadence by phase")

local bind = GrifRules.newBind()
local drains, outcome, ticks = 0, nil, 0
while outcome == nil and ticks < 200 do
	local due
	outcome, due = GrifRules.tickBind(bind, 0.1, 500, tuning)
	drains = drains + due
	ticks = ticks + 1
end
assert(outcome == "fail" and ticks == 80, "a held bind fails after 8 s of 0.1 s ticks: " .. tostring(outcome) .. " at " .. ticks)
assert(drains == 8, "one drain per second, the last on the fail tick: " .. drains)

bind = GrifRules.newBind()
drains = 0
for _ = 1, 25 do
	local o, due = GrifRules.tickBind(bind, 0.1, 900, tuning)
	assert(o == nil, "no outcome inside the snap range before bindFail")
	drains = drains + due
end
assert(drains == 2, "2.5 s held: two drains, got " .. drains)
local o, due = GrifRules.tickBind(bind, 0.1, 1001, tuning)
assert(o == "snap" and due == 0, "past the snap range the bind snaps with no drain")
assert(GrifRules.tickBind(GrifRules.newBind(), 0.1, 1000, tuning) == nil, "exactly at the snap range it holds")

local pools = {}
for i = 1, 6 do
	assert(#GrifRules.addPool(pools, i, 6) == 0, "room for six pools")
end
local removed = GrifRules.addPool(pools, 7, 6)
assert(#removed == 1 and removed[1] == 1 and #pools == 6 and pools[1] == 2 and pools[6] == 7, "the seventh pool pushes out the oldest")
print("GRIF_RULES_OK")

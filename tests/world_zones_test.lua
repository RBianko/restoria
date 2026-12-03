function GetRectMinX(r) return r[1] end
function GetRectMinY(r) return r[2] end
function GetRectMaxX(r) return r[3] end
function GetRectMaxY(r) return r[4] end

gg_rct_DeadlyWay = {-17920, -1024, -7168, 6272}
gg_rct_DeadlyWaySouth = {-10496, -3712, -6336, -992}
gg_rct_Rect_076 = {-21792, -20320, -10336, -7520}
gg_rct_AmatistaArea = {21568, 992, 24384, 3136}

dofile(arg[1] .. "/src/world/world_zones.lua")

local function zoneAt(x, y)
	local zone = WorldZones.at(x, y)
	return zone and zone.id
end

assert(WorldZones.townButton("Icy Hills") == "|cff66ccffTown: Icy Hills|r")
assert(WorldZones.label(WorldZones.get("middlestone")) == "|cff66ccffMiddlestone|r")
assert(WorldZones.label(WorldZones.get("wolf_forest")) == "Wolf Forest")

local seen = {}
for _, zone in ipairs(WorldZones.LIST) do
	assert(not seen[zone.id], "duplicate id " .. zone.id)
	seen[zone.id] = true
	assert(type(zone.name) == "string" and #zone.name > 0, zone.id)
	assert(#zone.areas > 0, zone.id)
end
for _, id in ipairs({"great_forest_town", "middlestone", "icy_hills", "deadway_camp"}) do
	assert(WorldZones.get(id).town, id .. " is a town")
end

local cases = {
	{-1184, -7344, "great_forest_town"},
	{256, -9584, "great_forest_town"},
	{-240, 2944, "middlestone"},
	{-720, 4400, "middlestone"},
	{-18880, -9408, "icy_hills"},
	{-19456, -10096, "icy_hills"},
	{-8832, 432, "deadway_camp"},
	{-7536, 288, "deadway_camp"},
	{-2016, -11344, "wolf_forest"},
	{-5040, -13280, "deep_forest"},
	{-8000, -9000, "deep_forest"},
	{-8480, -16448, "magic_grove"},
	{2352, -14016, "poisonous_lands"},
	{22944, 2016, "poisonous_lands"},
	{-17200, -5136, "bandit_camps"},
	{-9000, -5200, "bandit_camps"},
	{-14000, -12000, "frozen_valley"},
	{-13968, -17248, "frozen_fields"},
	{-14000, -15500, "frozen_fields"},
	{-18048, -15792, "frozen_valley"},
	{-15195, 2916, "the_deadly_way"},
	{-9000, -2500, "the_deadly_way"},
	{23264, 28256, nil},
}
for _, c in ipairs(cases) do
	local got = zoneAt(c[1], c[2])
	assert(got == c[3], ("(%d, %d): expected %s, got %s"):format(c[1], c[2], tostring(c[3]), tostring(got)))
end

gg_rct_SovuhArea = nil
assert(zoneAt(20000, 0) == nil, "a missing rect is skipped")

local t = WorldZones.tracker()
assert(WorldZones.step(t, "middlestone", 0) == nil, "not settled yet")
assert(WorldZones.step(t, "middlestone", 0.5) == nil, "not settled yet")
assert(WorldZones.step(t, "middlestone", 1.0) == "middlestone", "settled after 1 s")
assert(WorldZones.step(t, "middlestone", 1.5) == nil, "same zone again")
assert(WorldZones.step(t, nil, 2.0) == nil, "outside every zone")
assert(WorldZones.step(t, "middlestone", 2.5) == nil, "a gap keeps the zone")
assert(t.current == "middlestone")

for i = 0, 10 do
	local id = i % 2 == 0 and "wolf_forest" or "middlestone"
	assert(WorldZones.step(t, id, 3 + i * 0.5) == nil, "border flicker is not announced")
end
assert(t.current == "middlestone")
WorldZones.step(t, "middlestone", 9.5)

assert(WorldZones.step(t, "wolf_forest", 10) == nil)
assert(WorldZones.step(t, "wolf_forest", 11) == "wolf_forest")
assert(WorldZones.step(t, "middlestone", 12) == nil)
assert(WorldZones.step(t, "middlestone", 13) == nil, "re-entry within 20 s is quiet")
assert(t.current == "middlestone")
assert(WorldZones.step(t, "wolf_forest", 40) == nil)
assert(WorldZones.step(t, "wolf_forest", 41) == "wolf_forest", "re-entry after 20 s is announced")

print("world zones ok")

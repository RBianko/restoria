local root = arg[1]

function FourCC(s) return s end
udg_Quest_Index = {[3] = 3, [4] = 4, [6] = 6, [7] = 7, [9] = 9}
udg_Quest_Part = {[3] = 0, [4] = 0, [6] = 0, [7] = 0, [9] = 0}

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

dofile(root .. "/src/quests/chain.lua")
dofile(root .. "/src/systems/drops.lua")

local function codes(entries)
	local out = {}
	for i = 1, #entries do
		out[i] = entries[i].code or ("make:" .. entries[i].make)
	end
	return table.concat(out, ",")
end

local function row(unit)
	for _, r in ipairs(Drops.creeps) do
		if r.unit == unit then
			return r
		end
	end
end

local function bossRow(id)
	for _, r in ipairs(Drops.bosses) do
		if r.boss == id then
			return r
		end
	end
end

check(#Drops.creeps == 19, "19 creep rows, got " .. #Drops.creeps)

local function describe(r)
	local groups = {}
	for _, g in ipairs(r.groups) do
		local items = {}
		for _, e in ipairs(g.entries) do
			items[#items + 1] = e.weight == 1 and e.code or (e.code .. "*" .. string.format("%g", e.weight))
		end
		groups[#groups + 1] = g.name .. " " .. string.format("%g", g.chance) .. ": " .. table.concat(items, ",")
	end
	return table.concat(groups, "; ")
end

local TABLE = {
	n001 = "materials 10: I01F; gear 5: I00F,I00I",
	n002 = "gear 5: I00C,I008,I00G",
	n005 = "materials 10: I01F; gear 5: I00A,I015",
	n009 = "materials 10: I01F; gear 5: I00H*5,I00D*6",
	n007 = "materials 10: I01F; gear 5: I00J,I02C,I01P",
	n00H = "materials 10: I01H; gear 5: I018*10,I00B*5,I000*5",
	n00C = "recipes 5: I01M; gear 5: I02H,I00B,I000; crafted 0.1: I01L",
	n00D = "recipes 5: I01N; gear 5: I02G,I02E,I00L; crafted 0.1: I01O",
	n006 = "recipes 5: I02R,I025,I02W,I022; crafted 0.4: I02N,I024,I027,I01E",
	n003 = "recipes 5: I02T,I01T,I01A,I02Q; crafted 0.4: I02O,I01Q,I021,I026",
	ngh2 = "recipes 5: I044,I045; materials 10: I03I; gear 1: I03C",
	ndmu = "recipes 5: I045; materials 12: I03I; gear 2: I039,I03A",
	n019 = "recipes 5: I561*0.75,I562*0.75,I044*0.5; materials 14: I03I; crafted 0.2: I03R,I03U",
	n01A = "recipes 5: I560,I562; materials 16: I03I; gear 0.5: I039; crafted 0.2: I03N,I03U",
	n5C1 = "recipes 5: I555; materials 12: I540; gear 2: I502,I500",
	n5C4 = "recipes 5: I565*0.75,I555*0.5; materials 12: I540*12,I541*10; gear 1: I503; crafted 0.1: I516",
	n5C5 = "recipes 5: I554,I553*0.5; materials 14: I540; gear 1: I505",
	n5C6 = "recipes 5: I564*0.75,I554*0.5; materials 14: I540*14,I542*10; gear 0.5: I505; crafted 0.1: I513",
	n5C7 = "recipes 5: I563,I553; materials 20: I540; gear 0.5: I500; crafted 0.1: I510",
}
for unit, expected in pairs(TABLE) do
	check(row(unit) ~= nil and describe(row(unit)) == expected, unit .. " groups: " .. (row(unit) and describe(row(unit)) or "missing"))
end
local EARLY = {["Wolf Forest"] = true, ["Deep Forest"] = true, ["Poisonous Lands"] = true, ["Magic Grove"] = true}
for _, r in ipairs(Drops.creeps) do
	for _, g in ipairs(r.groups) do
		if g.name == "recipes" then
			check(g.chance == 5, r.unit .. ": recipes roll at 5 %")
		elseif g.name == "materials" then
			check(g.chance >= 10, r.unit .. ": materials roll at 10 % or more")
		elseif g.name == "gear" then
			check(not EARLY[r.zone] or g.chance == 5, r.unit .. ": gear rolls at 5 % up to Magic Grove")
		else
			check(g.name == "crafted" and g.chance <= 0.5, r.unit .. ": crafted items at 0.5 % at most")
		end
	end
end
check(row("n006").zone == "Magic Grove" and row("n001").zone == "Wolf Forest", "zones")

local bossCounts = {vulfern = 12, bernaoz = 15, taro = 16, amatista = 11, noaru = 11, askara = 9, cronk = 10, balar = 9, grif = 17, cospar = 5}
check(#Drops.bosses == 10, "10 boss rows")
for id, n in pairs(bossCounts) do
	local r = bossRow(id)
	check(r ~= nil and #r.entries == n, id .. " boss row has " .. n .. " entries")
end
check(codes(bossRow("taro").entries):find("I019", 1, true), "Taro drops the gate key")
local cospar = bossRow("cospar").entries
check(codes(cospar) == "I593,I594,I595,I596,I581", "Cospar drops the three set recipes, his seal and the chain trophy")
for i, chance in ipairs({15, 15, 15, 50}) do
	check(cospar[i].chance == chance and cospar[i].when == nil, "Cospar entry " .. i .. " rolls at " .. chance .. " %")
end
local tome = bossRow("grif").entries[17]
check(tome.code == "I2U1" and tome.chance == 25, "Grif drops an Ultimate Tome at 25 %")
check(codes(bossRow("vulfern").entries):find("I001", 1, true), "Vulfern drops the Berserk book")

local function expectError(fn, pattern, label)
	local ok, err = pcall(fn)
	check(not ok, label .. ": no error")
	check(tostring(err):find(pattern, 1, true), label .. ": unexpected error " .. tostring(err))
end
local function zones(groups, extra)
	local r = {unit = "n001", groups = groups}
	for k, v in pairs(extra or {}) do r[k] = v end
	return {{zone = "Z", creeps = {r}}}
end
local function group(items, extra)
	local g = {name = "g", chance = 5, items = items}
	for k, v in pairs(extra or {}) do g[k] = v end
	return {g}
end
local function boss(items)
	return {{boss = "b", items = items}}
end
expectError(function() Drops.compile(zones({}), {}) end, "no groups", "no groups")
expectError(function() Drops.compile(zones(group({})), {}) end, "Z n001 g: no items", "empty group")
expectError(function() Drops.compile(zones(group({"I01"})), {}) end, "I01 is not an item rawcode", "short item code")
expectError(function() Drops.compile(zones(group({5})), {}) end, "5 is not an item rawcode", "a number as an item")
expectError(function() Drops.compile(zones(group({"I01F"}, {chance = 0})), {}) end, "chance must be above 0", "zero group chance")
expectError(function() Drops.compile(zones(group({"I01F"}, {chance = 101})), {}) end, "chance must be above 0", "group chance above 100")
expectError(function() Drops.compile(zones(group({"I01F"}, {chance = false})), {}) end, "chance must be above 0", "missing group chance")
expectError(function() Drops.compile(zones(group({{"I01F", 0}})), {}) end, "weight must be above 0", "zero weight")
expectError(function() Drops.compile(zones(group({{"I01F", -1}})), {}) end, "weight must be above 0", "negative weight")
expectError(function() Drops.compile(zones(group({{"I01F"}})), {}) end, "weight must be above 0", "table item without a weight")
expectError(function() Drops.compile(zones(group({{"I01F", 1, chance = 3}})), {}) end, "unknown field chance", "chance on a group item")
expectError(function() Drops.compile(zones(group({{"I01F", 1, when = true}})), {}) end, "when must be a function", "bad when")
expectError(function() Drops.compile(zones(group({{make = "x", 1}})), {}) end, "a make entry is {make = name, weight = n}", "make with positional weight")
expectError(function() Drops.compile(zones(group({"I01F"}, {pick = "one"})), {}) end, "unknown field pick", "unknown group field")
expectError(function() Drops.compile(zones({{chance = 5, items = {"I01F"}}}), {}) end, "missing or duplicate group name", "group without a name")
expectError(function()
	Drops.compile(zones({{name = "a", chance = 5, items = {"I01F"}}, {name = "a", chance = 1, items = {"I01H"}}}), {})
end, "duplicate group name a", "duplicate group name")
expectError(function() Drops.compile({{zone = "Z", creeps = {{unit = "n001", items = {{"I01F", 5}}}}}}, {}) end, "unknown field items", "old creep row shape")
expectError(function() Drops.compile(zones(group({"I01F"}), {pick = "one"}), {}) end, "unknown field pick", "pick on a creep row")
expectError(function() Drops.compile({{zone = "Z", creeps = {{unit = "n1", groups = group({"I01F"})}}}}, {}) end, "unit is not a rawcode", "bad unit")
expectError(function()
	Drops.compile({{zone = "A", creeps = {{unit = "n001", groups = group({"I01F"})}}}, {zone = "B", creeps = {{unit = "n001", groups = group({"I01F"})}}}}, {})
end, "unit listed twice", "unit in two zones")
expectError(function() Drops.compile({{zone = "A"}, {zone = "A"}}, {}) end, "duplicate name A", "duplicate zone")
expectError(function() Drops.compile({}, boss({})) end, "no items", "boss without items")
expectError(function() Drops.compile({}, boss({{"I01F", 0}})) end, "chance must be above 0", "zero boss chance")
expectError(function() Drops.compile({}, boss({{"I01F", 101}})) end, "chance must be above 0", "boss chance above 100")
expectError(function() Drops.compile({}, boss({{"I01F"}})) end, "chance must be above 0", "missing boss chance")
expectError(function() Drops.compile({}, boss({"I01F"})) end, "I01F is not an item rawcode", "bare rawcode on a boss")
expectError(function() Drops.compile({}, boss({{"I01F", 5, chanse = 3}})) end, "unknown field chanse", "typo field")
expectError(function() Drops.compile({}, boss({{"I01F", 5, independent = true}})) end, "unknown field independent", "independent is gone")
expectError(function() Drops.compile({}, {{boss = "b", pick = "each", items = {{"I01F", 5}}}}) end, "unknown field pick", "pick on a boss row")
expectError(function() Drops.compile({}, {{boss = "b", items = {{"I01F", 5}}}, {boss = "b", items = {{"I01F", 5}}}}) end, "missing or duplicate boss id", "duplicate boss")

local function seq(values)
	local i = 0
	return function()
		i = i + 1
		return values[i] or 101
	end
end
local entries = Drops.compileItems({{"I001", 5}, {"I002", 10}, {"I003", 50}}, "t")
check(codes(Drops.roll(entries, seq({0, 50, 50}))) == "I001,I003", "boss entries roll each on their own")
check(codes(Drops.roll(entries, seq({5, 10, 50}))) == "I001,I002,I003", "a roll equal to the chance hits")
check(codes(Drops.roll(entries, seq({5.01, 10.01, 50.01}))) == "", "a roll above the chance misses")
local open = true
local gated = Drops.compileItems({{"I001", 100, when = function() return open end}, {"I002", 100}}, "t")
check(codes(Drops.roll(gated, seq({0, 0}))) == "I001,I002", "when true")
open = false
local rolls = 0
check(codes(Drops.roll(gated, function() rolls = rolls + 1 return 0 end)) == "I002" and rolls == 1, "when false skips the entry without a roll")

local weighted = Drops.compileGroups({{name = "w", chance = 10, items = {"I001", {"I002", 3}}}}, "t")
check(codes(Drops.rollGroups(weighted, seq({10, 0}))) == "I001", "a group hit at its chance drops one item")
check(codes(Drops.rollGroups(weighted, seq({10, 25}))) == "I001", "pick roll 25 of weights 1:3 is the first item")
check(codes(Drops.rollGroups(weighted, seq({10, 25.01}))) == "I002", "pick roll above 25 is the second item")
check(codes(Drops.rollGroups(weighted, seq({10, 100}))) == "I002", "pick roll 100 is the last item")
rolls = 0
check(codes(Drops.rollGroups(weighted, function() rolls = rolls + 1 return 10.01 end)) == "" and rolls == 1, "a group miss takes no pick roll")
local two = Drops.compileGroups({{name = "a", chance = 5, items = {"I001", "I002"}}, {name = "b", chance = 10, items = {"I003", "I004"}}}, "t")
check(codes(Drops.rollGroups(two, seq({0, 100, 0, 0}))) == "I002,I003", "two groups both drop on one kill, one item each")
check(codes(Drops.rollGroups(two, seq({101, 0, 75}))) == "I004", "a missed group leaves the next one rolling")
local gate = true
local gatedGroups = Drops.compileGroups({
	{name = "a", chance = 100, items = {{"I001", 1, when = function() return gate end}, {"I002", 1}}},
	{name = "b", chance = 100, items = {{"I003", 1, when = function() return gate end}}},
}, "t")
check(codes(Drops.rollGroups(gatedGroups, seq({0, 0, 0, 0}))) == "I001,I003", "open gated items are picked")
gate = false
rolls = 0
check(codes(Drops.rollGroups(gatedGroups, function() rolls = rolls + 1 return 0 end)) == "I002" and rolls == 2,
	"a gated-off item is left out of the pick, a group with nothing open does not roll")

math.randomseed(7)
local counts, trials = {}, 200000
local recipes, any = 0, 0
for _ = 1, trials do
	local hits = Drops.rollGroups(row("n006").groups, function() return math.random() * 100 end)
	for _, hit in ipairs(hits) do
		counts[hit.code] = (counts[hit.code] or 0) + 1
	end
	any = any + (#hits > 0 and 1 or 0)
end
local function near(code, expected)
	check(math.abs((counts[code] or 0) / trials - expected) < 0.002, code .. " rate " .. (counts[code] or 0) / trials .. ", expected " .. expected)
end
for _, code in ipairs({"I02R", "I025", "I02W", "I022"}) do
	near(code, 0.0125)
	recipes = recipes + counts[code]
end
check(math.abs(recipes / trials - 0.05) < 0.003, "a Sowuh drops a recipe in 5 % of kills: " .. recipes / trials)
check(math.abs(any / trials - (1 - 0.95 * 0.996)) < 0.003, "a Sowuh drops anything in about 5.4 % of kills: " .. any / trials)
math.randomseed(11)
counts = {}
for _ = 1, trials do
	for _, hit in ipairs(Drops.rollGroups(row("n5C4").groups, function() return math.random() * 100 end)) do
		counts[hit.code] = (counts[hit.code] or 0) + 1
	end
end
near("I540", 0.12 * 12 / 22)
near("I541", 0.12 * 10 / 22)

local badCreep = {zone = "Z", unit = "nbad", groups = Drops.compileGroups({{name = "a", chance = 5, items = {"I001"}}, {name = "b", chance = 5, items = {"Ibad", {make = "missing", weight = 1}}}}, "t")}
local goodCreep = {zone = "Z", unit = "ngod", groups = Drops.compileGroups({{name = "a", chance = 5, items = {"I001"}}}, "t")}
local badBoss = {boss = "ghost", entries = Drops.compileItems({{"I001", 5}}, "t")}
local problems, broken = Drops.verify({badCreep, goodCreep}, {badBoss},
	{item = function(c) return c ~= "Ibad" end, unit = function(c) return c ~= "nbad" end, boss = function(id) return id ~= "ghost" end})
local text = table.concat(problems, "; ")
check(#problems == 4, "4 problems: " .. text)
check(broken[badCreep] and broken[badBoss] and not broken[goodCreep], "only the rows with a problem are broken")
check(text:find("Ibad is not an item type", 1, true) and text:find("nbad: not a unit type", 1, true)
	and text:find("no maker missing", 1, true) and text:find("no Boss.define with this id", 1, true), text)

local created, effects, shown = {}, 0, {}
function CreateItem(id, x, y)
	local it = {code = id, x = x, y = y}
	created[#created + 1] = it
	return it
end
function RemoveItem(it) it.removed = true end
function GetItemName(it) return "name:" .. it.code end
function CreateUnit(owner, id, x, y, f) return {typeId = id} end
function RemoveUnit(u) end
function Player(i) return i end
PLAYER_NEUTRAL_PASSIVE = 15
bj_UNIT_FACING = 270
gg_rct________________110 = {}
function GetRectCenterX() return 0 end
function GetRectCenterY() return 0 end
function AddSpecialEffect() effects = effects + 1 return {} end
function DestroyEffect() end
function GetPlayersAll() return "all" end
function DisplayTimedTextToForce(f, d, msg) shown[#shown + 1] = msg end
function IsUnitHidden(u) return u.hidden == true end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetUnitTypeId(u) return u.typeId end
function GetUnitName(u) return u.typeId end
function GetRandomReal(lo, hi) return 0 end
EVENT_PLAYER_UNIT_DEATH = "death"
local onDeath
Events = {onUnit = function(event, fn) check(event == "death", "death handler") onDeath = fn end}
local bosses = {}
for id in pairs(bossCounts) do
	bosses[id] = {id = id, name = "Boss " .. id, unit = {typeId = "boss", x = 1, y = 2}}
end
Boss = {get = function(id) return bosses[id] end}

local made = {}
Drops.maker("example", function(x, y, source)
	made[#made + 1] = {x = x, y = y, source = source}
	return CreateItem("I0AF", x, y)
end)
expectError(function() Drops.maker("example", function() end) end, "registered twice", "duplicate maker")

Drops.init()

created = {}
onDeath({typeId = "n003", x = 10, y = 20})
check(#created == 2 and created[1].code == "I02T" and created[2].code == "I02O" and created[1].x == 10 and created[1].y == 20 and effects == 1,
	"a Wild Owl drops the first item of each group at the death point, with one effect")
created = {}
onDeath({typeId = "n003", x = 10, y = 20, hidden = true})
check(#created == 0, "a hidden unit drops nothing")
onDeath({typeId = "hfoo", x = 0, y = 0})
check(#created == 0, "a unit without a row drops nothing")

shown = {}
onDeath(bosses.vulfern.unit)
check(#created == 12, "a bound boss drops every entry with all rolls hitting: " .. #created)
check(shown[2] == "|cffffcc00Congratulations! You killed: Boss vulfern |cffffcc00!|r", "boss announcement: " .. tostring(shown[2]))
check(#shown == 5 + 12 and shown[5] == "name:I02A" and shown[#shown] == "|cffffcc00--------------------------------------------|r", "every dropped item is announced")
udg_Quest_Part[3] = 1
created = {}
onDeath(bosses.vulfern.unit)
check(#created == 11, "the trophy drops only while its quest is not started")
udg_Quest_Part[3], udg_Quest_Part[4] = 0, 1
created = {}
onDeath(bosses.vulfern.unit)
check(#created == 11, "no trophy once the quest it opens is taken")
udg_Quest_Part[4] = 0
created = {}
onDeath({typeId = "boss", x = 1, y = 2})
check(#created == 0, "another unit of a boss type drops nothing")

local hits = Drops.roll(Drops.compileItems({{make = "example", chance = 100}, {"I001", 100}}, "t"), Drops.random)
local items = Drops.spawn(hits, 5, 6, "killer")
check(#items == 2 and items[1].code == "I0AF" and made[1].x == 5 and made[1].source == "killer", "a make entry drops the item its maker creates")

created = {}
onDeath(bosses.grif.unit)
check(#created == 17, "Grif drops every entry with all rolls hitting")
created = {}
onDeath({typeId = "n5C7", x = 0, y = 0})
check(codes(created) == "I563,I540,I500,I510", "an Abomination drops one item of each of its four groups")

-- A zone whose objects are missing (another lane's creeps, a boss not defined yet) must not cost the other zones their loot.
bosses.grif = nil
local missingUnits = {n5C1 = true}
function CreateUnit(owner, id, x, y, f)
	if missingUnits[id] then return nil end
	return {typeId = id}
end
local okInit, initErr = pcall(Drops.init)
check(not okInit and tostring(initErr):find("rows skipped", 1, true) and tostring(initErr):find("grif", 1, true)
	and tostring(initErr):find("n5C1: not a unit type", 1, true), "init reports the skipped rows: " .. tostring(initErr))
check(not bossRow("grif").live and not row("n5C1").live and row("n5C4").live and bossRow("balar").live, "only broken rows are off")
created = {}
onDeath({typeId = "n003", x = 1, y = 1})
check(#created == 2, "other zones still drop after a skipped row")
created = {}
onDeath({typeId = "n5C1", x = 1, y = 1})
check(#created == 0, "a skipped creep row drops nothing")

print("DROPS_OK")

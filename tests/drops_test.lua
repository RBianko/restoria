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
for _, unit in ipairs({"ngh2", "ndmu", "n019", "n01A"}) do
	local first = row(unit).entries[1]
	check(row(unit).zone == "Frozen Valley" and first.code == "I03I" and first.independent, unit .. " rolls Frost Shard on its own")
end
check(codes(row("ngh2").entries) == "I03I,I044,I03C,I045", "Cold Ghost drops scrolls of the crafted items")
check(codes(row("ndmu").entries) == "I03I,I039,I03A,I045" and row("ndmu").entries[4].chance == 0.5, "Fallen Guardian drops")
check(codes(row("n019").entries) == "I03I,I561,I562,I044,I03R,I03U" and row("n019").entries[2].chance == 0.75, "Frost Wraith drops")
check(codes(row("n01A").entries) == "I03I,I560,I562,I039,I03N,I03U", "Frostbound Guardian drops")
for _, r in ipairs(Drops.creeps) do
	check(r.pick == "one", r.unit .. " creep rows drop at most one item")
end
check(codes(row("n001").entries) == "I01F,I00F,I00I" and row("n001").entries[3].chance == 5, "n001 third item rolls at 5 %")
check(codes(row("n00D").entries) == "I01N,I02G,I02E,I00L,I01O" and row("n00D").entries[3].chance == 5 and row("n00D").entries[4].chance == 5, "n00D items 3 and 4 roll at 5 %")
check(codes(row("n006").entries) == "I02R,I025,I02W,I022,I02N,I024,I027,I01E", "n006 Sowuh drops")
check(codes(row("n003").entries) == "I02T,I01T,I01A,I02Q,I02O,I01Q,I021,I026", "n003 Wild Owl drops")
check(row("n006").zone == "Magic Grove" and row("n001").zone == "Wolf Forest", "zones")

local bossCounts = {vulfern = 12, bernaoz = 15, taro = 16, amatista = 11, noaru = 11, askara = 9, cronk = 10, balar = 9, grif = 17, cospar = 5}
check(#Drops.bosses == 10, "10 boss rows")
for id, n in pairs(bossCounts) do
	local r = bossRow(id)
	check(r ~= nil and #r.entries == n and r.pick == "each", id .. " boss row has " .. n .. " independent entries")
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
local function zones(items, extra)
	local r = {unit = "n001", items = items}
	for k, v in pairs(extra or {}) do r[k] = v end
	return {{zone = "Z", creeps = {r}}}
end
expectError(function() Drops.compile(zones({}), {}) end, "no items", "empty items")
expectError(function() Drops.compile(zones({{"I01", 5}}), {}) end, "I01 is not an item rawcode", "short item code")
expectError(function() Drops.compile(zones({{"I01F", 0}}), {}) end, "chance must be above 0", "zero chance")
expectError(function() Drops.compile(zones({{"I01F", 101}}), {}) end, "chance must be above 0", "chance above 100")
expectError(function() Drops.compile(zones({{"I01F"}}), {}) end, "chance must be above 0", "missing chance")
expectError(function() Drops.compile(zones({{"I01F", 5, chanse = 3}}), {}) end, "unknown field chanse", "typo field")
expectError(function() Drops.compile(zones({{"I01F", 5, when = true}}), {}) end, "when must be a function", "bad when")
expectError(function() Drops.compile(zones({{make = "x", 5}}), {}) end, "a make entry is", "make with positional chance")
expectError(function() Drops.compile(zones({{"I01F", 5}}, {pick = "all"}), {}) end, "pick must be", "bad pick")
expectError(function() Drops.compile({{zone = "Z", creeps = {{unit = "n1", items = {{"I01F", 5}}}}}}, {}) end, "unit is not a rawcode", "bad unit")
expectError(function()
	Drops.compile({{zone = "A", creeps = {{unit = "n001", items = {{"I01F", 5}}}}}, {zone = "B", creeps = {{unit = "n001", items = {{"I01F", 5}}}}}}, {})
end, "unit listed twice", "unit in two zones")
expectError(function() Drops.compile({{zone = "A"}, {zone = "A"}}, {}) end, "duplicate name A", "duplicate zone")
expectError(function() Drops.compile({}, {{boss = "b", items = {{"I01F", 5}}}, {boss = "b", items = {{"I01F", 5}}}}) end, "missing or duplicate boss id", "duplicate boss")

local function seq(values)
	local i = 0
	return function()
		i = i + 1
		return values[i] or 101
	end
end
local entries = Drops.compileItems({{"I001", 5}, {"I002", 10}, {"I003", 50}}, "t")
check(codes(Drops.roll(entries, "one", seq({0, 0, 0}))) == "I001", "pick one stops at the first hit")
check(codes(Drops.roll(entries, "one", seq({101, 10, 0}))) == "I002", "pick one: a miss rolls the next entry")
check(codes(Drops.roll(entries, "one", seq({101, 101, 101}))) == "", "pick one: all miss")
check(codes(Drops.roll(entries, "each", seq({0, 50, 50}))) == "I001,I003", "pick each rolls every entry")
check(codes(Drops.roll(entries, "each", seq({5, 10, 50}))) == "I001,I002,I003", "a roll equal to the chance hits")
check(codes(Drops.roll(entries, "each", seq({5.01, 10.01, 50.01}))) == "", "a roll above the chance misses")
local open = true
local gated = Drops.compileItems({{"I001", 100, when = function() return open end}, {"I002", 100}}, "t")
check(codes(Drops.roll(gated, "each", seq({0, 0}))) == "I001,I002", "when true")
open = false
local rolls = 0
check(codes(Drops.roll(gated, "each", function() rolls = rolls + 1 return 0 end)) == "I002" and rolls == 1, "when false skips the entry without a roll")
local mixed = Drops.compileItems({{"I001", 10, independent = true}, {"I002", 5}, {"I003", 5}, {"I004", 10, independent = true}}, "t")
check(codes(Drops.roll(mixed, "one", seq({0, 0, 0}))) == "I001,I002,I004", "independent entries roll beside the cascade")
rolls = 0
check(codes(Drops.roll(mixed, "one", function() rolls = rolls + 1 return 101 end)) == "" and rolls == 4, "all miss rolls every entry")
check(codes(Drops.roll(mixed, "one", seq({101, 101, 0, 101}))) == "I003", "an independent miss leaves the cascade going")
expectError(function() Drops.compileItems({{"I001", 5, independent = 1}}, "t") end, "independent must be true", "bad independent")

math.randomseed(7)
local counts, trials = {}, 200000
for _ = 1, trials do
	local hit = Drops.roll(row("n001").entries, "one", function() return math.random() * 100 end)[1]
	if hit then counts[hit.code] = (counts[hit.code] or 0) + 1 end
end
local function near(code, expected)
	check(math.abs(counts[code] / trials - expected) < 0.003, code .. " rate " .. counts[code] / trials .. ", expected " .. expected)
end
near("I01F", 0.05)
near("I00F", 0.95 * 0.05)
near("I00I", 0.95 * 0.95 * 0.05)

local badCreep = {zone = "Z", unit = "nbad", entries = Drops.compileItems({{"Ibad", 5}, {make = "missing", chance = 5}}, "t")}
local goodCreep = {zone = "Z", unit = "ngod", entries = Drops.compileItems({{"I001", 5}}, "t")}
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
check(#created == 1 and created[1].code == "I02T" and created[1].x == 10 and created[1].y == 20 and effects == 1, "a Wild Owl drops its first item at the death point")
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

local hits = Drops.roll(Drops.compileItems({{make = "example", chance = 100}, {"I001", 100}}, "t"), "each", Drops.random)
local items = Drops.spawn(hits, 5, 6, "killer")
check(#items == 2 and items[1].code == "I0AF" and made[1].x == 5 and made[1].source == "killer", "a make entry drops the item its maker creates")

created = {}
onDeath(bosses.grif.unit)
check(#created == 17, "Grif drops every entry with all rolls hitting")
created = {}
onDeath({typeId = "n5C7", x = 0, y = 0})
check(#created == 3 and created[1].code == "I540" and created[2].code == "I540" and created[3].code == "I563",
	"an Abomination rolls Grave Dust twice beside the equipment cascade")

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
check(#created == 1, "other zones still drop after a skipped row")
created = {}
onDeath({typeId = "n5C1", x = 1, y = 1})
check(#created == 0, "a skipped creep row drops nothing")

print("DROPS_OK")

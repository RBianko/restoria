local root = arg[1] or "."

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local function equal(actual, expected, message)
	if actual ~= expected then
		error(message .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function FourCC(code)
	return string.unpack(">I4", code)
end

dofile(root .. "/src/game/multiboard_rules.lua")

local B = PlayerBoard
local tests = {}
local function test(name, fn)
	tests[#tests + 1] = {name = name, fn = fn}
end

local function hero(overrides)
	local h = {name = "Man", typeId = FourCC("H001"), level = 12, lives = {}}
	for k, v in pairs(overrides or {}) do
		h[k] = v
	end
	return h
end

test("slots keep user players in the game or gone, in slot order", function()
	local ids = B.slots({
		{id = 1, user = true, state = "playing"},
		{id = 2, user = true, state = "empty"},
		{id = 3, user = false, state = "playing"},
		{id = 4, user = true, state = "left"},
		{id = 5, user = true, state = "playing"},
	})
	equal(#ids, 3, "slot count")
	equal(ids[1], 1, "first slot")
	equal(ids[2], 4, "a player who left before the build keeps a row")
	equal(ids[3], 5, "third slot")
end)

test("player name drops the battle tag", function()
	equal(B.playerName("Thrallsbane#2187"), "Thrallsbane", "tag cut")
	equal(B.playerName("Mirelle"), "Mirelle", "no tag")
	equal(B.playerName("#weird"), "#weird", "a name that starts with # is kept")
	equal(B.playerName(nil), "", "nil name")
end)

test("no hero yet: dashes, name in the player colour", function()
	local row = B.row({id = 1, name = "Pip#1", color = "|CFFFF0303"})
	equal(row.cells[1].text, "|CFFFF0303Pip|r", "name cell")
	for c = 2, 4 do
		equal(row.cells[c].text, B.NO_HERO, "cell " .. c)
	end
	equal(row.gs, nil, "gear score")
end)

test("hero row: class name, level and gear score", function()
	local row = B.row({id = 2, name = "Ash", color = "|CFF0042FF", hero = hero({name = "|cffffcc00Knight|r", lives = {20.0, nil, 35.0, nil, 1.0, nil}})})
	equal(row.cells[2].text, "Knight", "class name without colour codes")
	equal(row.cells[3].text, "Lvl " .. B.GOLD .. "12|r", "level cell")
	equal(row.gs, 56, "gear score")
	equal(row.cells[4].text, "GS " .. B.GOLD .. "56|r", "gear score cell")
end)

test("gear score sums the six slots like R2I", function()
	equal(B.gearScore({}), 0, "empty")
	equal(B.gearScore(nil), 0, "nil")
	equal(B.gearScore({19.9, 0.5, nil, nil, nil, 45.0}), 64, "truncated")
	equal(B.gearScore({1, 1, 1, 1, 1, 1, 100}), 6, "a seventh entry is not a hero slot")
	equal(math.type(B.gearScore({20.0})), "integer", "integer result")
end)

test("a player who left: grey name, hero cells cleared, no gear score", function()
	local row = B.row({id = 3, name = "Kor'gath#9", color = "|CFF1CB619", left = true, hero = hero()})
	equal(row.cells[1].text, B.GREY .. "Kor'gath|r", "grey name")
	equal(row.cells[2].text, B.GREY .. B.LEFT .. "|r", "left marker")
	equal(row.cells[3].text, "", "level cleared")
	equal(row.cells[4].text, "", "gear score cleared")
	equal(row.gs, nil, "gear score")
end)

test("build keeps one row per slot with its id and the title", function()
	local model = B.build({
		{id = 1, name = "Pip", color = "|CFFFF0303", hero = hero()},
		{id = 4, name = "Ash", left = true},
		{id = 6, name = "Dusk"},
	})
	equal(model.title, "|cFF63A98DRestoria|r ORPG", "title")
	equal(#model.rows, 3, "rows")
	equal(model.rows[1].id, 1, "row 1 id")
	equal(model.rows[2].id, 4, "row 2 id")
	equal(model.rows[3].id, 6, "row 3 id")
	equal(model.rows[3].cells[2].text, B.NO_HERO, "row 3 has no hero")
end)

local failed = 0
for _, t in ipairs(tests) do
	local ok, err = pcall(t.fn)
	if not ok then
		failed = failed + 1
		print("FAIL " .. t.name .. ": " .. tostring(err))
	end
end
if failed > 0 then
	error(failed .. " of " .. #tests .. " tests failed")
end
print(#tests .. " tests passed")

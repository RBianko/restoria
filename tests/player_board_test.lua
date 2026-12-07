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
	local h = {name = "Man", typeId = FourCC("H001"), icon = "ReplaceableTextures\\CommandButtons\\BTNPeasant.blp", level = 12, lives = {}}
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

test("no hero yet: dashes, no icons, name in the player colour", function()
	local row = B.row({id = 1, name = "Pip#1", color = "|CFFFF0303"})
	equal(row.cells[1].text, "|CFFFF0303Pip|r", "name cell")
	for c = 2, 4 do
		equal(row.cells[c].text, B.NO_HERO, "cell " .. c)
		equal(row.cells[c].icon, nil, "icon " .. c)
	end
	equal(row.gs, nil, "gear score")
end)

test("hero row: class name, hero icon, level and gear score", function()
	local row = B.row({id = 2, name = "Ash", color = "|CFF0042FF", hero = hero({name = "|cffffcc00Knight|r", lives = {20.0, nil, 35.0, nil, 1.0, nil}})})
	equal(row.cells[2].text, "Knight", "class name without colour codes")
	equal(row.cells[2].icon, "ReplaceableTextures\\CommandButtons\\BTNPeasant.blp", "native icon")
	equal(row.cells[3].text, "Lvl " .. B.GOLD .. "12|r", "level cell")
	equal(row.cells[3].icon, B.LEVEL_ICON, "level icon")
	equal(row.gs, 56, "gear score")
	equal(row.cells[4].text, "GS " .. B.GOLD .. "56|r", "gear score cell")
	equal(row.cells[4].icon, B.GS_ICON, "gear score icon")
end)

test("hero icon falls back to the table when the native gives nothing", function()
	local paladin = B.ICON_DIR .. "BTNArthas.blp"
	equal(B.heroIcon(FourCC("H00P"), nil), paladin, "nil")
	equal(B.heroIcon(FourCC("H00P"), ""), paladin, "empty")
	equal(B.heroIcon(FourCC("H00P"), "ReplaceableTextures\\CommandButtons\\BTNTemp.blp"), paladin, "placeholder")
	equal(B.heroIcon(FourCC("Hxxx"), ""), B.UNKNOWN_HERO_ICON, "unknown type")
	equal(B.heroIcon(FourCC("H00P"), "war3mapImported\\x.blp"), "war3mapImported\\x.blp", "native wins")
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
	for c = 1, 4 do
		equal(row.cells[c].icon, nil, "icon " .. c)
	end
	equal(row.gs, nil, "gear score")
end)

test("visible length ignores colour codes and counts UTF-8 characters", function()
	equal(B.length("|CFFFF0303Pip|r"), 3, "colour codes")
	equal(B.length("Ворон"), 5, "Cyrillic")
	equal(B.length(""), 0, "empty")
end)

test("widths fit the longest name, class and numbers in every column", function()
	local W = B.WIDTH
	local base = B.widths({B.row({id = 1, name = "Pip", hero = hero()})})
	equal(#base, 4, "a width for every column")
	for c = 1, 4 do
		check(base[c] > 0, "width " .. c)
	end
	equal(base[1], 15 * W.CHAR + W.PAD, "names up to 15 characters fit")
	equal(base[2], 11 * W.CHAR + W.ICON + W.PAD, "classes up to 11 characters fit")
	local long = B.widths({
		B.row({id = 1, name = "Averyverylongname#1", color = "|CFFFF0303", hero = hero({name = "Ancient Protector"})}),
		B.row({id = 2, name = "Pip", hero = hero({level = 125, lives = {999, 999, 999, 999, 999, 999}})}),
	})
	equal(long[1], 17 * W.CHAR + W.PAD, "a longer name widens the column")
	equal(long[2], 17 * W.CHAR + W.ICON + W.PAD, "a longer class widens the column")
	equal(long[3], base[3], "level 125 fits the base width")
	equal(long[4], base[4], "gear score 5994 fits the base width")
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
	equal(#model.widths, 4, "widths")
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

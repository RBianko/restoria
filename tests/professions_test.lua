local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
local function code(id) return string.pack(">I4", id) end
bj_MAX_INVENTORY = 6
Events = {onUnit = function() error("professions register no unit events") end}

local log = {}
local function note(text) log[#log + 1] = text end
local function indexOf(prefix)
	for i = 1, #log do
		if log[i]:sub(1, #prefix) == prefix then return i end
	end
	return nil
end

local player = {id = 1}
local localPlayer = player
udg_HeroPlayer, udg_PetHero, udg_Pet, udg_PetShow = {}, {}, {}, {}
local messages = {}

function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id end
function GetLocalPlayer() return localPlayer end
function GetUnitTypeId(u) return FourCC(u.code) end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetUnitFacing(u) return u.facing end
function GetHeroLevel(u) return u.level end
function GetHeroXP(u) return u.xp end
function GetItemTypeId(it) return FourCC(it.code) end
function GetObjectName(id) return code(id) end
function UnitItemInSlot(u, slot) return u.slots[slot] end
function UnitHasItem(u, it)
	for slot = 0, 5 do
		if u.slots[slot] == it then return true end
	end
	return false
end
function UnitRemoveItem(u, it)
	for slot = 0, 5 do
		if u.slots[slot] == it then u.slots[slot] = nil end
	end
	note("remove item " .. it.code)
end
function RemoveItem(it)
	note("destroy item " .. it.code)
	for _, u in ipairs({udg_HeroPlayer[1]}) do
		for slot = 0, 5 do
			if u.slots[slot] == it then u.slots[slot] = nil end
		end
	end
end
function UnitAddItem(u, it)
	note("add item " .. it.code .. " at level " .. u.level)
	if (it.requires or 0) > u.level then return true end
	for slot = 0, 5 do
		if u.slots[slot] == nil then
			u.slots[slot] = it
			return true
		end
	end
	return false
end
function UnitDropItemSlot(u, it, slot)
	for s = 0, 5 do
		if u.slots[s] == it then u.slots[s] = nil end
	end
	assert(u.slots[slot] == nil, "slot " .. slot .. " taken")
	u.slots[slot] = it
	return true
end

local function newUnit(owner, unitCode, x, y, facing)
	return {owner = owner, code = unitCode, x = x, y = y, facing = facing, level = 1, xp = 0, slots = {}, abilities = {}}
end
function CreateUnit(owner, id, x, y, facing)
	note("create " .. code(id))
	return newUnit(owner, code(id), x + 32, y, facing)
end
function SetHeroLevel(u, level) note("level " .. level); u.level = level; u.xp = level * 100 end
function SetHeroXP(u, xp) note("xp " .. xp); u.xp = xp end
function RemoveUnit(u) note("remove unit " .. u.code); u.removed = true end
function SetUnitPosition(u, x, y) u.x, u.y = x, y end
function GetUnitAbilityLevel(u, id) return u.abilities[code(id)] or 0 end
function UnitAddAbility(u, id) note("ability " .. code(id)); u.abilities[code(id)] = 1; return true end
function SelectUnitForPlayerSingle(u, p) note("select " .. u.code) end
function PanCameraToTimed() note("camera") end
function IssueTargetOrderById(u, order, target) note("pet follows " .. target.code) end
function AddSpecialEffectTarget() return {} end
function DestroyEffect() end
function DisplayTimedTextToPlayer(p, x, y, d, text) messages[#messages + 1] = text end
Items = {refresh = function(u) note("refresh " .. u.code) end}

dofile(root .. "/src/heroes/professions.lua")

local list = Professions.list
assert(#list == 11, "eleven professions")
local berserk, shaman, warlock, enchantress = list[1], list[2], list[3], list[4]
assert(berserk.id == "berserk" and warlock.code == "H00J" and enchantress.book == "I00Z", "rows in table order")
local wired = {
	{"knight", "H001", "H00A", "I004", "h01L"}, {"battle_druid", "H002", "H00D", "I00X", "h01O"},
	{"druid", "H002", "H00G", "I00S", "h02F"}, {"mage", "H002", "H00H", "I00V", "h006"},
	{"archer", "H00K", "H00I", "I00U", "h02H"}, {"cursed", "H00K", "H00L", "I00Y", "h01R"},
	{"bard", "H00K", "H00C", "I00W", "h02E"},
}
for i = 1, #wired do
	local p, w = list[4 + i], wired[i]
	assert(p.id == w[1] and p.from[1] == w[2] and p.code == w[3] and p.book == w[4] and p.mentor == w[5], "row " .. (4 + i) .. " is " .. w[1])
	assert(p.tier == 1 and p.minLevel == 10 and #p.skills == 3, w[1] .. ": tier 1, level 10, three skills")
end
assert(Professions.of(FourCC("H00E")) == enchantress, "lookup by hero type")
assert(Professions.of(FourCC("H004")) == nil, "a base hero has no profession")

local function compileError(rows)
	local ok, err = pcall(Professions.compile, rows)
	assert(not ok, "compile should fail")
	return err
end
local function row(over)
	local r = {id = "x", tier = 1, from = {"H004"}, to = "H00B", book = "I001", mentor = "h01L", minLevel = 10, skills = {"A012"}}
	for k, v in pairs(over or {}) do r[k] = v end
	return r
end
assert(#Professions.compile({row()}) == 1, "a minimal row compiles")
assert(compileError({row(), row({to = "H00F"})}):find("id used twice"), "duplicate id")
assert(compileError({row(), row({id = "y"})}):find("already the hero"), "duplicate target hero")
assert(compileError({row({book = "A001"})}):find("book"), "book must be an item")
assert(compileError({row({skills = {"A012", "A012"}})}):find("listed twice"), "duplicate skill")
assert(compileError({row({skills = {}})}):find("no skills"), "no skills")
assert(compileError({row({requirements = {A012 = 12}})}):find("requirements are gone"), "per-skill unlock levels are rejected")
assert(compileError({row({mentor = "gg_unit_h01L"})}):find("mentor is not a unit rawcode"), "mentor rawcode")
assert(compileError({row({mentor = 42})}):find("mentor is not a unit rawcode"), "mentor not a string")
assert(compileError({row(), row({id = "y", to = "H00F"})}):find("already teaches x to H004 for book I001"), "same mentor, base and book")
assert(#Professions.compile({row(), row({id = "y", to = "H00F", book = "I002"})}) == 2, "same mentor and base, other book")
assert(#Professions.compile({row(), row({id = "y", to = "H00F", from = {"H001"}})}) == 2, "same mentor and book, other base")
local grouped = Professions.byMentor(Professions.compile({row(), row({id = "y", to = "H00F", mentor = "h007"}), row({id = "z", to = "H00A", from = {"H001"}})}))
assert(#grouped == 2 and grouped[1].mentor == "h01L" and grouped[2].mentor == "h007", "groups in table order")
assert(#grouped[1].candidates == 2 and grouped[1].candidates[2].id == "z", "candidates in table order")

local function allExist()
	return {
		hero = function() return true end, item = function() return true end,
		ability = function() return true end, mentors = function() return 1 end,
	}
end
local function verifyProblems(change)
	local exists = allExist()
	change(exists)
	return table.concat(Professions.verify(list, Professions.baseList, exists), "\n")
end
assert(verifyProblems(function() end) == "", "the real table verifies")
assert(verifyProblems(function(e) e.hero = function(c) return c ~= "H00J" end end):find("warlock: to H00J is not a hero type"), "missing target hero")
assert(verifyProblems(function(e) e.hero = function(c) return c ~= "H001" end end):find("warlock: from H001 is not a hero type"), "missing base hero")
assert(verifyProblems(function(e) e.item = function(c) return c ~= "I003" end end):find("warlock: book I003 is not an item type"), "missing book")
assert(verifyProblems(function(e) e.ability = function(c) return c ~= "A01K" end end):find("warlock: skill A01K is not an ability"), "missing profession skill")
assert(verifyProblems(function(e) e.ability = function(c) return c ~= "A005" end end):find("base skills of H001: skill A005"), "missing base skill")
assert(verifyProblems(function(e) e.mentors = function(c) return c == "h02G" and 0 or 1 end end):find("mentor h02G is placed 0 times"), "mentor not placed")
assert(verifyProblems(function(e) e.mentors = function(c) return c == "h02G" and 2 or 1 end end):find("mentor h02G is placed 2 times"), "mentor placed twice")
assert(compileError({row({from = {"H00B"}})}):find("same hero"), "from equals to")
assert(compileError({row({tier = 2})}):find("cannot start from"), "tier 2 from a base hero")
assert(compileError({row(), row({id = "y", from = {"H00B"}, to = "H00X"})}):find("cannot start from"), "tier 1 from a tier 1 hero")
local tiers = Professions.compile({row(), row({id = "y", tier = 2, from = {"H00B"}, to = "H00X"})})
assert(tiers[2].fromIds[1] == FourCC("H00B"), "tier 2 starts from a tier 1 profession hero")

local function has(...)
	local held = {}
	for _, c in ipairs({...}) do held[FourCC(c)] = true end
	return function(id) return held[id] == true end
end
local ORC, MAN = FourCC("H004"), FourCC("H001")
assert(Professions.check(berserk, MAN, 20, has("I001")) == "base", "wrong base hero")
assert(Professions.check(berserk, ORC, 9, has("I001")) == "level", "below the minimum level")
assert(Professions.check(berserk, ORC, 10, has("I002")) == "book", "missing book")
assert(Professions.check(berserk, ORC, 10, has("I001")) == nil, "all checks pass")

local knight = list[5]
local shared = {berserk, knight}
assert(Professions.choose(shared, MAN, 10, has("I004")) == knight, "second candidate of a shared rect")
local none, reason, closest = Professions.choose(shared, MAN, 10, has("I001"))
assert(none == nil and reason == "book" and closest == knight, "reason comes from the candidate for this base hero")
none, reason, closest = Professions.choose(shared, FourCC("H002"), 30, has("I001"))
assert(reason == "base" and closest == berserk, "no candidate for this base: first candidate")

assert(Professions.message("base", warlock):find("H001"), "base message names the base hero")
assert(Professions.message("level", warlock):find("level 10"), "level message names the level")
assert(Professions.message("book", warlock):find("I003"), "book message names the book")

local orc = newUnit(player, "H004", 100, 200, 90)
orc.level, orc.xp = 10, 1234
local book = {code = "I001"}
local potion = {code = "I00B", requires = 1, charges = 3}
local branch = {code = "I00H", requires = 5}
orc.slots[0], orc.slots[1], orc.slots[3] = potion, book, branch
udg_HeroPlayer[1], udg_PetHero[1] = orc, orc
local pet = newUnit(player, "U002", 0, 0, 0)
udg_Pet[1], udg_PetShow[1] = pet, 1

local hero = Professions.swap(orc, berserk)
assert(hero.code == "H00B" and hero.level == 10 and hero.xp == 1234, "type, level and XP kept")
assert(hero.x == 100 and hero.y == 200 and hero.facing == 90, "same position and facing")
assert(orc.removed, "old hero removed")
assert(udg_HeroPlayer[1] == hero and udg_PetHero[1] == hero, "hero globals point at the new hero")
assert(hero.slots[0] == potion and hero.slots[3] == branch and hero.slots[1] == nil, "items keep their slots, the book is gone")
assert(potion.charges == 3, "charges kept (same item object)")
local firstItem, levelSet = indexOf("add item"), indexOf("level 10")
assert(levelSet ~= nil and firstItem ~= nil and levelSet < firstItem, "level is set before any item moves")
assert(indexOf("destroy item I001") < firstItem, "book removed before the items move")
assert(indexOf("refresh H00B") > indexOf("add item I00H"), "item stats refreshed after the move")
assert(hero.abilities["A012"] == 1 and hero.abilities["A00V"] == 1 and hero.abilities["A013"] == 1, "all three skills at level 10")
assert(indexOf("pet follows H00B") ~= nil, "pet ordered to follow the new hero")
assert(indexOf("select H00B") ~= nil, "new hero selected")

hero.abilities["A012"] = 2
Professions.grantSkills(hero)
assert(hero.abilities["A012"] == 2, "granting again keeps book levels")
hero.abilities["A012"] = 1

local man = newUnit(player, "H001", 0, 0, 0)
man.level, man.xp = 20, 5000
man.slots[2] = {code = "I003"}
udg_HeroPlayer[1] = man
udg_PetShow[1] = 0
log = {}
local dark = Professions.swap(man, warlock)
assert(dark.abilities["A01I"] and dark.abilities["A01J"] and dark.abilities["A01K"], "Warlock skills granted")
assert(indexOf("pet follows") == nil, "a hidden pet stays hidden")

dark.abilities["A01J"] = 3
local levels = Professions.skillLevels(dark)
assert(#levels == 3 and levels[1] == 1 and levels[2] == 3 and levels[3] == 1, "skill levels in row order")
local stillBerserk = Professions.skillLevels(hero)
assert(stillBerserk[1] == 1 and stillBerserk[2] == 1 and stillBerserk[3] == 1, "Berserk A012/A00V/A013 levels")
assert(Professions.skillLevels(man) == nil, "a base hero has no profession skill levels")

local function codes(skills)
	local out = {}
	for i = 1, #skills do out[i] = skills[i].code end
	return table.concat(out, ",")
end
local savedOrder = {
	H00B = "A012,A00V,A013", H00F = "A00T,A01R,A017", H00J = "A01I,A01J,A01K", H00E = "A016,A01O,A01P",
	H00A = "A009,A008,A00Q", H00D = "A01B,A01D,A01E", H00G = "A00R,A01H,A00W", H00H = "A01M,A01G,A018",
	H00I = "A01N,A01L,A01F", H00L = "A01C,A019,A01A", H00C = "A015,A00S,A05T",
	H001 = "A005,A006", H004 = "A02Z,A02U", H00K = "A000,A001", H002 = "A01S,A003",
}
for heroCode, expected in pairs(savedOrder) do
	assert(codes((Professions.savedSkills(FourCC(heroCode)))) == expected, "save order of " .. heroCode .. " (append only)")
end
assert(select(2, Professions.savedSkills(FourCC("H001"))) == true, "base skills are learned with points")
assert(select(2, Professions.savedSkills(FourCC("H00J"))) == false, "profession skills are granted")
assert(#Professions.savedSkills(FourCC("H000")) == 0, "a hero without a row saves no skills")

local function baseError(rows)
	local ok, err = pcall(Professions.compileBaseSkills, rows, list)
	assert(not ok, "base skills compile should fail")
	return err
end
assert(baseError({{hero = "H001", skills = {"A005"}}, {hero = "H001", skills = {"A006"}}}):find("listed twice"), "base hero twice")
assert(baseError({{hero = "H00J", skills = {"A005"}}}):find("profession hero"), "profession hero as base")
assert(baseError({{hero = "H001", skills = {"A005", "A005"}}}):find("listed twice"), "base skill twice")
assert(baseError({{hero = "H001", skills = {}}}):find("no skills"), "no base skills")
assert(baseError({{hero = "I001", skills = {"A005"}}}):find("hero rawcode"), "base hero rawcode")

dofile(root .. "/autotest/profession_cases.lua")

local function rejectionsOf(cases)
	local out = {}
	for i = 1, #cases.rejections do
		local r = cases.rejections[i]
		out[i] = r.name .. ":" .. r.base .. "@" .. r.level .. "[" .. table.concat(r.books, ",") .. "]->" .. r.reason .. "/" .. r.closest.id
	end
	return table.concat(out, " ")
end
local berserkCases = ProfessionCases.build(berserk, list, Professions.baseList)
assert(berserkCases.swap.base == "H004" and berserkCases.swap.level == 20, "swap from the first base at level 20")
assert(rejectionsOf(berserkCases) == "wrong base:H00K@20[I001]->base/berserk low level:H004@9[I001]->level/berserk no book:H004@10[]->book/berserk", rejectionsOf(berserkCases))
assert(berserkCases.skills.base == "H004" and berserkCases.skills.level == 10, "skills case at the min level")
for i = 1, #list do
	local cases = ProfessionCases.build(list[i], list, Professions.baseList)
	assert(#cases.rejections == 3, list[i].id .. ": three rejection cases")
	assert(cases.skills.level == list[i].minLevel, list[i].id .. ": skills case")
end
local knightCases = ProfessionCases.build(knight, list, Professions.baseList)
assert(rejectionsOf(knightCases):find("no book:H001@10[]->book/knight", 1, true), "knight shares h01L with berserk: " .. rejectionsOf(knightCases))
assert(rejectionsOf(knightCases):find("wrong base:H00K@20[I004]->base/berserk", 1, true), "knight wrong base skips Orc and Man: " .. rejectionsOf(knightCases))

local sharedList = Professions.compile({
	row({id = "orcish", to = "H00B"}),
	row({id = "human", to = "H00A", from = {"H001"}, book = "I004"}),
})
local humanCases = ProfessionCases.build(sharedList[2], sharedList, Professions.baseList)
assert(rejectionsOf(humanCases):find("wrong base:H00K@20[I004]->base/orcish", 1, true), "wrong base skips heroes another row at the mentor accepts: " .. rejectionsOf(humanCases))
assert(rejectionsOf(humanCases):find("no book:H001@10[]->book/human", 1, true), "no book reported by the row for this base")

local tier2 = Professions.compile({row(), row({id = "y", tier = 2, from = {"H00B"}, to = "H00X", book = "I005", mentor = "h007", minLevel = 30})})
local tier2Cases = ProfessionCases.build(tier2[2], tier2, Professions.baseList)
assert(tier2Cases.swap.base == "H00B" and tier2Cases.swap.level == 30, "tier 2 swaps from the tier 1 hero at its min level")
assert(rejectionsOf(tier2Cases):find("wrong base:H001@30", 1, true), "tier 2 wrong base is a base hero")

print("PROFESSIONS_OK")

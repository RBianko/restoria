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
local effects = {}
function AddSpecialEffectTarget(model, u, point) effects[#effects + 1] = {model = model, unit = u}; return {} end
function AddSpecialEffect(model, x, y) effects[#effects + 1] = {model = model, x = x, y = y}; return {} end
function DestroyEffect() end
function CreateTimer() return {} end
function TimerStart() end
function DestroyTimer() end
function SetUnitAnimation(u, name) u.animation = name end
function QueueUnitAnimation(u, name) u.queued = name end
function DisplayTimedTextToPlayer(p, x, y, d, text) messages[#messages + 1] = text end
Items = {refresh = function(u) note("refresh " .. u.code) end}

dofile(root .. "/src/heroes/professions.lua")

local list = Professions.list
local TIER2 = {
	{id = "rider", from = "H00B", to = "H00N", mentor = "h2M1", skills = "A013,A2R1,A2R2,A2R3", granted = "A013,A2R1,A2R2,A2R3", kept = "A013", ult = "A2R4"},
	{id = "sorcerer", from = "H00H", to = "H00U", mentor = "h2M2", skills = "A2S1,A2S2,A2S3,A2S4", granted = "A2S1,A2S2,A2S3,A2S4", upgrade = "A2S1<A01M", ult = "A2S5"},
	{id = "prophet", from = "H00E", to = "H00V", mentor = "h2M3", skills = "A016,A2P1,A2P2,A2P4", granted = "A016,A2P1,A2P2,A2P4", kept = "A016", ult = "A2P3"},
	{id = "defender", from = "H00A", to = "H00M", mentor = "h2M4", skills = "A2D1,A2D5,A2D3,A2D4", granted = "A2D1,A2D5,A2D3,A2D4", upgrade = "A2D1<A008", ult = "A2D6"},
	{id = "fallen", from = "H00A", to = "H000", mentor = "h2M5", skills = "A2F1,A2F2,A2F3,A2F4", granted = "A2F1,A2F2,A2F3,A2F4", upgrade = "A2F1<A009", ult = "A2F5"},
	{id = "paladin", from = "H00A", to = "H00P", mentor = "h2M6", skills = "A00Q,A2L1,A2L2,A2L3", granted = "A00Q,A2L1,A2L2,A2L3", kept = "A00Q", ult = "A2L4"},
	{id = "overlord", from = "H00J", to = "H003", mentor = "h2M7", skills = "A01I,A2O1,A2O2,A2O3", granted = "A01I,A2O1,A2O2,A2O3", kept = "A01I", ult = "A2O4"},
	{id = "warcrafter", from = "H00F", to = "H2W0", mentor = "h2M8", skills = "A01R,A2W1,A2W2,A2W3", granted = "A01R,A2W1,A2W2,A2W3", kept = "A01R", ult = "A2W6"},
	{id = "seer", from = "H00F", to = "H00S", mentor = "h2M9", skills = "A2E1,A2E2,A2E3,A2E4", granted = "A2E1,A2E2,A2E3,A2E4", upgrade = "A2E1<A00T", ult = "A2E5"},
	{id = "soul_warden", from = "H00D", to = "H00X", mentor = "h2MA", skills = "A2U4,A2U1,A2U2,A2U3", granted = "A2U4,A2U1,A2U2,A2U3", upgrade = "A2U4<A01B", ult = "A2U5"},
	{id = "keeper", from = "H00G", to = "H00T", mentor = "h2MB", skills = "A2K1,A2K5,A2K3,A2K4", granted = "A2K1,A2K5,A2K3,A2K4", upgrade = "A2K1<A00R", ult = "A2K2"},
	{id = "herald", from = "H00C", to = "H00Q", mentor = "h2MC", skills = "A2H1,A2H2,A2H3,A2H4", granted = "A2H1,A2H2,A2H3,A2H4", upgrade = "A2H1<A05T", ult = "A2H6"},
	{id = "sniper", from = "H00I", to = "H00W", mentor = "h2MD", skills = "A01L,A2N1,A2N2,A2N3", granted = "A01L,A2N1,A2N2,A2N3", kept = "A01L", ult = "A2N5"},
	{id = "damned", from = "H00L", to = "H02L", mentor = "h2ME", skills = "A019,A2M1,A2M2,A2M3", granted = "A019,A2M1,A2M2,A2M3", kept = "A019", ult = "A2M4"},
}
assert(#list == 11 + #TIER2, "eleven tier-1 professions plus the live tier-2 rows")
for i = 1, #TIER2 do
	local p, w = list[11 + i], TIER2[i]
	local skills, granted, kept, upgrades = {}, {}, {}, {}
	for j = 1, #p.skills do
		local s = p.skills[j]
		skills[j] = s.code
		if s.granted then granted[#granted + 1] = s.code end
		if s.kept then kept[#kept + 1] = s.code end
		if s.parent then upgrades[#upgrades + 1] = s.code .. "<" .. s.parent end
		assert(s.kept or s.tier == 2, w.id .. ": new skill " .. s.code .. " is tier 2")
	end
	assert(p.id == w.id and p.tier == 2 and p.from[1] == w.from and p.code == w.to and p.mentor == w.mentor and p.minLevel == 40 and p.book == nil, "tier-2 row " .. w.id)
	assert(table.concat(skills, ",") == w.skills and table.concat(granted, ",") == w.granted, w.id .. " skills and granted")
	assert(table.concat(kept, ",") == (w.kept or "") and table.concat(upgrades, ",") == (w.upgrade or ""), w.id .. " kept/upgrade: " .. table.concat(kept, ",") .. " / " .. table.concat(upgrades, ","))
	assert((p.ult and p.ult.code) == w.ult, w.id .. " ult")
	assert(#p.saved == #p.skills + (w.ult and 1 or 0) and (w.ult == nil or p.saved[#p.saved] == p.ult), w.id .. ": the ult is saved after the skills")
	local isNext = false
	for _, n in ipairs(Professions.nextOf(FourCC(w.from))) do
		isNext = isNext or n == p
	end
	assert(isNext, w.id .. " is a next tier of " .. w.from)
end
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
assert(#effects == 2 and effects[1].x == 100 and effects[1].y == 200 and effects[2].unit == hero, "swap effects at the spot and on the new hero")
assert(hero.animation == "spell" and hero.queued == "stand", "new hero plays its spell animation, then stands")
assert(Professions.MENTOR_RANGE == 200, "mentor range")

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
assert(#Professions.savedSkills(FourCC("H00O")) == 0, "a hero without a row saves no skills")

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
	assert(#cases.rejections == (list[i].book ~= nil and 3 or 2), list[i].id .. ": rejection cases (no book case for a bookless row)")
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

-- Tier 2 on fixture rows.
function SetUnitAbilityLevel(u, id, level) note("set " .. code(id) .. " " .. level); u.abilities[code(id)] = level end
local questOpen = {}
local function tier2Rows(change)
	local rows = {
		{id = "knight", tier = 1, from = {"H001"}, to = "H00A", book = "I004", mentor = "h01L", minLevel = 10, skills = {"A009", "A008", "A00Q"}},
		{id = "defender", tier = 2, from = {"H00A"}, to = "H00M", mentor = "h0T1", minLevel = 40,
			skills = {"A0U1", "A0N1", "A0N2", "A0N3"}, inherits = {A0U1 = "A008"}, granted = {"A0U1", "A0N1"}},
		{id = "paladin", tier = 2, from = {"H00A"}, to = "H00P", mentor = "h0T2", minLevel = 40,
			skills = {"A00Q", "A0P1", "A0P2", "A0P3"}, granted = {"A00Q", "A0P1"},
			questDone = function(hero) return not questOpen[hero] end},
	}
	if change then change(rows) end
	return rows
end
local fixture = Professions.compile(tier2Rows())
local defender, paladin = fixture[2], fixture[3]
assert(defender.bookId == nil and defender.book == nil, "a tier-2 row needs no book")
assert(defender.skills[1].tier == 2 and defender.skills[1].parent == "A008" and defender.skills[1].granted, "upgrade: tier 2, parent, granted")
assert(not defender.skills[3].granted and defender.skills[3].tier == 2, "N2 waits for a book")
assert(paladin.skills[1].kept and paladin.skills[1].tier == 1, "kept skill keeps tier 1 (tier-1 books still raise it)")
assert(paladin.skills[2].tier == 2 and not paladin.skills[2].kept, "new skill is tier 2")
assert(fixture[1].skills[1].granted and fixture[1].skills[3].granted, "tier 1 grants every skill")

local function tier2Error(change)
	local ok, err = pcall(Professions.compile, tier2Rows(change))
	assert(not ok, "tier-2 compile should fail")
	return err
end
assert(tier2Error(function(r) r[2].inherits = {A0U1 = "A012"} end):find("H00A does not have"), "upgrade of a skill the parent lacks")
assert(tier2Error(function(r) r[2].inherits = {A0X9 = "A008"} end):find("A0X9 is not in skills"), "upgrade not in skills")
assert(tier2Error(function(r) r[2].inherits = {A0U1 = "B008"} end):find("not an ability rawcode"), "upgrade parent rawcode")
assert(tier2Error(function(r) r[2].granted = {"A0X9"} end):find("granted skill A0X9 is not in skills"), "granted not in skills")
assert(tier2Error(function(r) r[2].granted = {} end):find("granted is empty"), "nothing granted")
assert(tier2Error(function(r) r[3].granted = {"A0P1"} end):find("kept skill A00Q must be granted"), "kept skill not granted")
assert(tier2Error(function(r) r[3].inherits = {A00Q = "A008"} end):find("cannot also be an upgrade"), "kept and upgrade at once")
assert(tier2Error(function(r) r[3].questDone = true end):find("questDone must be a function"), "quest hook type")
assert(tier2Error(function(r) r[1].book = nil end):find("book is not an item rawcode"), "tier 1 still needs a book")
assert(tier2Error(function(r) r[1].inherits = {A009 = "A005"} end):find("H001 does not have"), "tier 1 cannot upgrade")
assert(#Professions.compile(tier2Rows(function(r) r[2].book = "I005" end)) == 3, "a tier-2 row may also want a book")

local function levelsOf(old)
	return function(id) return old[code(id)] or 0 end
end
local function joined(t) return table.concat(t, ",") end
assert(joined(Professions.transitionLevels(defender, levelsOf({A009 = 2, A008 = 3, A00Q = 4}))) == "2,1,0,0", "upgrade at 2 when the parent was 3")
assert(joined(Professions.transitionLevels(defender, levelsOf({A008 = 5}))) == "2,1,0,0", "upgrade at 2 when the parent was 5")
assert(joined(Professions.transitionLevels(defender, levelsOf({A008 = 2}))) == "1,1,0,0", "upgrade at 1 when the parent was 2")
assert(joined(Professions.transitionLevels(paladin, levelsOf({A00Q = 4}))) == "4,1,0,0", "kept skill keeps its level")
assert(joined(Professions.transitionLevels(paladin, levelsOf({}))) == "1,1,0,0", "kept skill never below 1")
assert(joined(Professions.transitionLevels(fixture[1], levelsOf({A009 = 3}))) == "1,1,1", "tier 1: every skill at 1")

local productionList, productionBase = Professions.list, Professions.baseList
Professions.install(fixture, Professions.baseList)
assert(Professions.of(FourCC("H00M")) == defender, "installed rows are live")
local next = Professions.nextOf(FourCC("H00A"))
assert(#next == 2 and next[1] == defender and next[2] == paladin, "next tier of the Knight in table order")
assert(#Professions.nextOf(FourCC("H00M")) == 0 and #Professions.nextOf(FourCC("H001")) == 0, "only profession heroes have a next tier")

local KNIGHT_ID = FourCC("H00A")
assert(Professions.check(defender, FourCC("H001"), 45, has()) == "base", "tier 2 needs the tier-1 hero")
assert(Professions.check(defender, KNIGHT_ID, 39, has()) == "level", "tier 2 below level 40")
assert(Professions.check(defender, KNIGHT_ID, 40, has()) == nil, "no book needed")
local questHero = {}
questOpen[questHero] = true
local function questOf(hero) return function(p) return p.questDone == nil or p.questDone(hero) end end
assert(Professions.check(paladin, KNIGHT_ID, 40, has(), questOf(questHero)) == "quest", "quest not done")
assert(Professions.check(paladin, KNIGHT_ID, 40, has(), questOf({})) == nil, "quest done")
assert(Professions.check(paladin, KNIGHT_ID, 40, has()) == nil, "no quest check without a hook")
local picked, why = Professions.choose({paladin}, KNIGHT_ID, 40, has(), questOf(questHero))
assert(picked == nil and why == "quest", "choose reports the quest")

local told = {}
assert(#Professions.newlyReady(KNIGHT_ID, 39, told) == 0, "nothing ready at 39")
local ready = Professions.newlyReady(KNIGHT_ID, 40, told)
assert(#ready == 2 and ready[1] == defender, "both tier-2 rows ready at 40")
assert(#Professions.newlyReady(KNIGHT_ID, 41, told) == 0, "told only once")
assert(Professions.message("ready", defender, FourCC("h01L")):find("Return to h01L", 1, true), "ready message names the current mentor")
assert(Professions.message("seek", defender):find("find h0T1", 1, true), "seek message names the tier-2 mentor")
assert(Professions.message("quest", paladin):find("h0T2 has a task", 1, true), "quest message names the mentor")
assert(verifyProblems(function() end) ~= nil and #Professions.verify(fixture, Professions.baseList, allExist()) == 0, "a bookless row verifies")

local knightHero = newUnit(player, "H00A", 300, 400, 0)
knightHero.level, knightHero.xp = 41, 90000
knightHero.abilities = {A009 = 2, A008 = 3, A00Q = 4}
local kept = {code = "I00B"}
knightHero.slots[2] = kept
udg_HeroPlayer[1] = knightHero
log = {}
local defenderHero = Professions.swap(knightHero, defender)
assert(defenderHero.code == "H00M" and defenderHero.level == 41 and defenderHero.xp == 90000, "tier-2 swap keeps level and XP")
assert(defenderHero.slots[2] == kept and knightHero.removed, "items move, old hero gone")
assert(defenderHero.abilities.A0U1 == 2 and defenderHero.abilities.A0N1 == 1, "upgrade at 2, signature at 1")
assert(defenderHero.abilities.A0N2 == nil and defenderHero.abilities.A0N3 == nil, "book skills not granted")
assert(defenderHero.abilities.A008 == nil and defenderHero.abilities.A009 == nil, "dropped tier-1 skills are gone")
assert(indexOf("destroy item") == nil, "no book to take")
assert(joined(Professions.skillLevels(defenderHero)) == "2,1,0,0", "skill levels with 0 for unlearned")
assert(#Professions.savedSkills(FourCC("H00M")) == 4, "save stores all four")
Professions.grantSkills(defenderHero)
assert(defenderHero.abilities.A0N2 == nil and defenderHero.abilities.A0U1 == 2, "granting again adds no book skill and keeps levels")

local knight2 = newUnit(player, "H00A", 0, 0, 0)
knight2.level, knight2.abilities = 40, {A009 = 1, A008 = 1, A00Q = 4}
udg_HeroPlayer[1] = knight2
local paladinHero = Professions.swap(knight2, paladin)
assert(paladinHero.abilities.A00Q == 4 and paladinHero.abilities.A0P1 == 1 and paladinHero.abilities.A0P2 == nil, "kept skill at its level")

-- Ultimate on a fixture row: compile rules, locked by the swap, saved last, the tome's plan.
assert(tier2Error(function(r) r[2].ult = "A0N1" end):find("also a regular skill"), "ult listed in skills")
assert(tier2Error(function(r) r[2].ult = "B0X1" end):find("not an ability rawcode"), "ult rawcode")
assert(tier2Error(function(r) r[1].ult = "A0X1" end):find("only tier 2"), "tier 1 has no ult")
local tech = {}
function GetPlayerTechCount(p) return tech[p] or 0 end
function SetPlayerTechResearched(p, _, level) tech[p] = level end
function BlzDecPlayerTechResearched(p, _, levels) tech[p] = (tech[p] or 0) - levels end
function GetAbilityName(id) return code(id) end
dofile(root .. "/src/heroes/ultimates.lua")
local ultFixture = Professions.compile(tier2Rows(function(r) r[2].ult = "A0X1" end))
local ultDefender = ultFixture[2]
assert(ultDefender.ult.code == "A0X1" and ultDefender.ult.ultimate and #ultDefender.saved == 5 and ultDefender.saved[5] == ultDefender.ult, "ult saved after the four skills")
assert(joined(Professions.transitionLevels(ultDefender, levelsOf({A008 = 3}))) == "2,1,0,0,0", "the swap leaves the ult locked")
Professions.install(ultFixture, Professions.baseList)
local knight3 = newUnit(player, "H00A", 0, 0, 0)
knight3.level, knight3.abilities = 50, {A008 = 1}
udg_HeroPlayer[1] = knight3
tech[player] = 1
local ultHero = Professions.swap(knight3, ultDefender)
assert(ultHero.abilities.A0X1 == 1 and Ultimates.level(ultHero) == 0 and Ultimates.locked(ultHero), "ult on the card at 1, locked")
assert(tech[player] == 0, "the swap takes the unlock tech back")
assert(Professions.levelOf(ultHero, ultDefender.ult) == 0 and Professions.levelOf(ultHero, ultDefender.skills[1]) == 1, "saved levels: ult 0")
Ultimates.set(ultHero, 2)
assert(ultHero.abilities.A0X1 == 2 and tech[player] == 1 and not Ultimates.locked(ultHero), "ult level 2 unlocks")
Professions.applyLevels(ultHero, {1, 1, 1, 1})
assert(Ultimates.level(ultHero) == 0 and ultHero.abilities.A0X1 == 1 and tech[player] == 0, "a code without the ult level loads it locked")
Professions.applyLevels(ultHero, {1, 1, 1, 1, 3})
assert(Ultimates.level(ultHero) == 3 and ultHero.abilities.A0X1 == 3, "a saved ult level comes back")
local function plan(profession, current, level)
	local nextLevel, reason, need = Ultimates.plan(profession, current, level)
	return tostring(nextLevel) .. "/" .. tostring(reason) .. "/" .. tostring(need)
end
assert(plan(nil, 0, 60) == "nil/profession/nil" and plan(ultFixture[1], 0, 60) == "nil/profession/nil", "tier 1 and base heroes cannot use the tome")
assert(plan(ultFixture[3], 0, 60) == "nil/none/nil", "a row without an ult")
assert(plan(ultDefender, 0, 49) == "nil/level/50" and plan(ultDefender, 0, 50) == "1/nil/nil", "learned at 50")
assert(plan(ultDefender, 1, 54) == "nil/level/55" and plan(ultDefender, 1, 55) == "2/nil/nil", "level 2 at 55")
assert(plan(ultDefender, 2, 59) == "nil/level/60" and plan(ultDefender, 2, 60) == "3/nil/nil", "level 3 at 60")
assert(plan(ultDefender, 3, 80) == "nil/max/nil", "no fourth level")
assert(Ultimates.message("level", ultDefender, 55):find("A0X1|r needs hero level 55", 1, true), "level message names the ult")
Professions.install(fixture, Professions.baseList)

local cases2 = ProfessionCases.build(defender, fixture, Professions.baseList)
assert(#cases2.rejections == 2, "bookless row: wrong base and low level only: " .. rejectionsOf(cases2))
Professions.install(productionList, productionBase)

print("PROFESSIONS_OK")

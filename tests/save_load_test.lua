local root = arg[1]
local handles = 0
local function handle(kind, fields)
	handles = handles + 1
	fields = fields or {}
	fields.kind, fields.id = kind, handles
	return fields
end
function FourCC(code) return string.unpack(">I4", code) end
local function code(id) return string.pack(">I4", id) end
local players = {}
PLAYER_NEUTRAL_PASSIVE = 15
function Player(i) players[i] = players[i] or handle("player", {index = i, name = "Tester", gold = 0}); return players[i] end
function GetConvertedPlayerId(p) return p.index + 1 end
function GetPlayerName(p) return p.name end
function GetPlayerState(p) return p.gold end
function SetPlayerState(p, _, v) p.gold = v end
PLAYER_STATE_RESOURCE_GOLD = 1
local shown = {}
function DisplayTimedTextToPlayer(p, x, y, d, text) shown[#shown + 1] = text end
function GetLocalPlayer() return Player(0) end
function PreloadGenClear() error("save/load writes no file") end

-- Level counts from object data; base skills need hero level 1 + 2 (n - 1) per level, one skill point per hero level.
local MAX_LEVELS = {
	A012 = 5, A00V = 5, A013 = 5, A00T = 5, A01R = 5, A017 = 5, A01I = 5, A01J = 5, A01K = 5, A016 = 5, A01O = 5, A01P = 5,
	A009 = 5, A008 = 5, A00Q = 5, A01B = 5, A01D = 5, A01E = 5, A00R = 5, A01H = 5, A00W = 5, A01M = 5, A01G = 5, A018 = 5,
	A01N = 5, A01L = 5, A01F = 5, A01C = 5, A019 = 5, A01A = 5, A015 = 5, A00S = 5, A05T = 5,
	A005 = 5, A006 = 5, A02Z = 5, A02U = 5, A000 = 5, A001 = 5, A01S = 5, A003 = 5,
	A2R1 = 5, A2R2 = 5, A2R3 = 5, A2S1 = 5, A2S2 = 5, A2S3 = 5, A2S4 = 5, A2P1 = 5, A2P2 = 5, A2P3 = 3, A2P4 = 5, A2D1 = 5, A2D5 = 5, A2D3 = 5, A2D4 = 5, A2D6 = 3, A2F5 = 3, A2U4 = 5, A2U5 = 3,
	A2F1 = 5, A2F2 = 5, A2F3 = 5, A2F4 = 5, A2L1 = 5, A2L2 = 5, A2L3 = 5, A2L4 = 3,
	A2O1 = 5, A2O2 = 5, A2O3 = 5, A2W1 = 5, A2W2 = 5, A2W3 = 5,
	A2E1 = 5, A2E2 = 5, A2E3 = 5, A2E4 = 5,
	A2U1 = 5, A2U2 = 5, A2U3 = 5, A2K1 = 5, A2K2 = 3, A2K3 = 5, A2K4 = 5, A2K5 = 5, A2H1 = 5, A2H2 = 5, A2H3 = 5, A2H4 = 5, A2N1 = 5, A2N2 = 5, A2N3 = 5, A2M1 = 5, A2M2 = 5, A2M3 = 5,
	A2R4 = 3, A2S5 = 3, A2O4 = 3, A2W6 = 3, A2E5 = 3, A2H6 = 3, A2N5 = 3, A2M4 = 3,
}
local units, items = {}, {}
function CreateUnit(p, id, x, y) local u = handle("unit", {owner = p, type = id, level = 1, xp = 0, slots = {}, abilities = {}}); units[#units + 1] = u; return u end
function RemoveUnit(u) u.removed = true end
function GetUnitTypeId(u) return u.type end
function GetOwningPlayer(u) return u.owner end
function GetUnitX() return 0 end
function GetUnitY() return 0 end
function GetUnitName(u) return "Hero" end
function GetHeroLevel(u) return u.level end
function SetHeroLevel(u, l) u.level = l; u.xp = math.max(u.xp, l * 100) end
function GetHeroXP(u) return u.xp end
function SetHeroXP(u, xp) u.xp = xp end
function SuspendHeroXP() end
function SelectUnitForPlayerSingle() end
function PanCameraToTimed() end
function IssueTargetOrderById(u, order, target) u.following = target end
function GetUnitAbilityLevel(u, id) return u.abilities[code(id)] or 0 end
function UnitAddAbility(u, id) u.abilities[code(id)] = 1; return true end
function UnitRemoveAbility(u, id) u.abilities[code(id)] = nil; return true end
function SetUnitAbilityLevel(u, id, level) u.abilities[code(id)] = level end
local function spentPoints(u)
	local spent = 0
	for _, list in ipairs(Professions.baseList) do
		if list.id == u.type then
			for _, skill in ipairs(list.skills) do spent = spent + (u.abilities[skill.code] or 0) end
		end
	end
	return spent
end
function GetHeroSkillPoints(u) return u.level - spentPoints(u) end
function SelectHeroSkill(u, id)
	local now = u.abilities[code(id)] or 0
	if GetHeroSkillPoints(u) > 0 and now < MAX_LEVELS[code(id)] and u.level >= 1 + 2 * now then
		u.abilities[code(id)] = now + 1
	end
end
function BlzGetUnitAbility(u, id) return u.abilities[code(id)] and code(id) or nil end
ABILITY_IF_LEVELS = "alev"
function BlzGetAbilityIntegerField(ability, field) assert(field == ABILITY_IF_LEVELS); return MAX_LEVELS[ability] end
function GetObjectName(id) return code(id) end
function UnitItemInSlot(u, slot) return u.slots[slot] end
-- Object data charges: materials and elixirs start with 1.
local DEFAULT_CHARGES = {I03I = 1, I017 = 1}
function CreateItem(id, x, y) local it = handle("item", {type = id, charges = DEFAULT_CHARGES[code(id)] or 0}); items[#items + 1] = it; return it end
function RemoveItem(it) it.removed = true end
function GetItemTypeId(it) return it.type end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, c) it.charges = c end
function GetHandleId(h) return h.id end
function SafeCall(f, ...) return f(...) end
EVENT_PLAYER_HERO_LEVEL = "hero level"
Events = {onUnit = function() end}
local refreshed = {}
Stats = {refresh = function(u) refreshed[#refreshed + 1] = u end}
ItemSets = {refresh = function() end}
function CreateGroup() return {} end
function DestroyGroup() end
function GroupEnumUnitsOfPlayer(g, p) for _, u in ipairs(units) do if u.owner == p and not u.removed then g[#g + 1] = u end end end
local enum
function ForGroup(g, f) for _, u in ipairs(g) do enum = u; f() end end
function GetEnumUnit() return enum end
function GetPlayableMapRect() return {} end
function EnumItemsInRect(r, filter, f) for _, it in ipairs(items) do if not it.removed then enum = it; f() end end end
function GetEnumItem() return enum end
function GetRectCenterX() return 0 end
function GetRectCenterY() return 0 end
bj_UNIT_FACING = 270
local bags = {}
local mirrored = {}
function s__InventoryData_isItemOwned(it) return mirrored[it] ~= nil end
function s__InventoryData_getItemVector(it) return mirrored[it] end
function s__InventoryData_removeItem(vector, it) assert(mirrored[it] == vector); mirrored[it] = nil end
local bagSwitches = 0
function s__Bag_setCurrentBag() bagSwitches = bagSwitches + 1 end
function s__Bag_getItem(pet, bag, slot) return bags[bag * 7 + slot] end
function s__Bag_setBagAmount() end
function s__Bag_getCurrentBag() return 0 end
function StringCase(s, upper) return upper and s:upper() or s:lower() end
function SubString(s, a, b) return s:sub(a + 1, b) end
function StringLength(s) return #s end
function I2S(i) return tostring(i) end
local trig = {}
function CreateTrigger() local t = {events = {}, actions = {}}; trig[#trig + 1] = t; return t end
function TriggerRegisterPlayerChatEvent(t, p, text) t.events[#t.events + 1] = text end
function TriggerAddAction(t, f) t.actions[#t.actions + 1] = f end
local triggerPlayer, chat
function GetTriggerPlayer() return triggerPlayer end
function GetEventPlayerChatString() return chat end
udg_HeroPlayer, udg_PetHero, udg_Pet, udg_PetShow = {}, {}, {}, {}
for _, name in ipairs({"LoadingAreaRed", "LoadingAreaRedPet"}) do
	_G["gg_rct_" .. name] = {}
	for i = 1, 6 do _G["gg_rct_" .. name .. "_Copy" .. (i == 1 and "" or "_" .. i)] = {} end
end

local tech = {}
function GetPlayerTechCount(pl) return tech[pl] or 0 end
function SetPlayerTechResearched(pl, _, level) tech[pl] = level end
function BlzDecPlayerTechResearched(pl, _, levels) tech[pl] = (tech[pl] or 0) - levels end
dofile(root .. "/src/heroes/professions.lua")
dofile(root .. "/src/heroes/ultimates.lua")
SkillBooks = {}
function SkillBooks.maxLevel(u, id)
	local ability = BlzGetUnitAbility(u, id)
	return ability and BlzGetAbilityIntegerField(ability, ABILITY_IF_LEVELS) or 0
end
dofile(root .. "/src/systems/items.lua")
dofile(root .. "/src/systems/save_load/codec.lua")
dofile(root .. "/src/systems/save_load/save_load.lua")
InitSaveLoad()
assert(#trig == 0, "save/load registers no chat trigger")
for _, u in ipairs(units) do
	assert(u.removed and u.owner == Player(PLAYER_NEUTRAL_PASSIVE) and next(u.abilities) == nil, "level probe cleaned up")
end

local p = Player(0)
triggerPlayer = p

local function levels(u, codes)
	local out = {}
	for i = 1, #codes do out[i] = tostring(u.abilities[codes[i]] or 0) end
	return table.concat(out)
end

local function liveItems()
	local out = {}
	for _, it in ipairs(items) do
		if not it.removed then out[#out + 1] = string.format("%s:%d", code(it.type), it.charges) end
	end
	table.sort(out)
	return table.concat(out, ",")
end

local function save()
	local count = #shown
	local saved, hero, level = SaveLoad.codeFor(p)
	assert(saved, "codeFor gave a code: " .. tostring(hero))
	assert(hero == udg_HeroPlayer[1] and level == hero.level and #shown == count, "codeFor returns the hero and level and prints nothing")
	return saved
end

local function load(text)
	local ok, err = SaveLoad.loadCode(p, text)
	if ok then
		assert(err == nil, "no error on success")
	else
		shown[#shown + 1] = "Load failed: " .. err
	end
	return udg_HeroPlayer[1]
end

local function loadOk(text)
	local before, count = udg_HeroPlayer[1], #shown
	local hero = load(text)
	assert(hero ~= before and #shown == count, "load failed: " .. tostring(shown[#shown]))
	return hero
end

local function newHero(heroCode, level, xp)
	for _, u in ipairs(units) do if u.owner == p then u.removed = true end end
	for _, it in ipairs(items) do it.removed = true end
	for k in pairs(bags) do bags[k] = nil end
	local hero = CreateUnit(p, FourCC(heroCode), 0, 0)
	SetHeroLevel(hero, level)
	hero.xp = xp
	udg_HeroPlayer[1], udg_Pet[1] = hero, CreateUnit(p, FourCC("U002"), 0, 0)
	return hero
end

local function expectFail(label, text)
	local hero = udg_HeroPlayer[1]
	load(text)
	assert(shown[#shown]:find("Load failed"), label .. ": no 'Load failed', got " .. tostring(shown[#shown]))
	assert(udg_HeroPlayer[1] == hero and not hero.removed, label .. ": hero replaced")
	return shown[#shown]
end

-- A real v1 code from the block 8 encoder: Tester's Berserk, level 17, 1777 XP, 4321 gold, I02C, I018 x3, I00K and I031 in the bags.
local V1_BERSERK = "hwsa-aspg-i2xr-Vipf-EA6u-ZVHF-gMpx-n8AH-AJWG-dUyo-xTpD-ZUbw"
local BERSERK = {"A012", "A00V", "A013"}
local V1_ITEMS = "I00K:0,I018:3,I02C:0,I031:0"
newHero("H001", 1, 0)
local v1Hero = loadOk(V1_BERSERK)
assert(v1Hero.type == FourCC("H00B") and v1Hero.level == 17 and v1Hero.xp == 1777, "v1 hero restored")
assert(levels(v1Hero, BERSERK) == "111", "v1 profession skills at their defaults: " .. levels(v1Hero, BERSERK))
assert(p.gold == 4321, "v1 gold")
assert(liveItems() == V1_ITEMS, "v1 items: " .. liveItems())
assert(udg_Pet[1].type == FourCC("U002") and udg_Pet[1].level == 22 and udg_Pet[1].following == v1Hero, "v1 pet restored and following")
assert(refreshed[#refreshed] == v1Hero, "item stats refreshed for the loaded hero")

local berserk = newHero("H00B", 17, 1777)
p.gold = 4321
Professions.grantSkills(berserk)
berserk.abilities.A012, berserk.abilities.A00V = 3, 2
berserk.slots[0] = CreateItem(FourCC("I02C"), 0, 0)
berserk.slots[2] = CreateItem(FourCC("I018"), 0, 0)
berserk.slots[2].charges = 3
bags[0] = CreateItem(FourCC("I00K"), 0, 0)
bags[20] = CreateItem(FourCC("I031"), 0, 0)
local v2Code = save()
print("v2 code: " .. v2Code)
local values = SaveCodec.decode(v2Code, "Tester")
assert(values[1] == 2 and values[2] == 7 and values[6] == 3 and values[7] == 3 and values[8] == 2 and values[9] == 1, "v2 layout: version, hero, level, xp, gold, n, levels")
local loaded = loadOk(v2Code)
assert(loaded ~= berserk and berserk.removed, "old hero removed")
assert(loaded.type == FourCC("H00B") and loaded.level == 17 and loaded.xp == 1777, "v2 hero restored")
assert(levels(loaded, BERSERK) == "321", "v2 skill levels restored: " .. levels(loaded, BERSERK))
assert(p.gold == 4321 and liveItems() == V1_ITEMS, "v2 gold and items")

-- A v2 code of the same Berserk, kept literal so a reordered table or a format change breaks this test.
local V2_BERSERK = "iwsa-aspg-iPAt-pxmf-dAZu-ZVRF-gMpx-n8AH-AJWG-dUyQ-oT2P-WrUi-sHJ3"
assert(levels(loadOk(V2_BERSERK), BERSERK) == "321", "literal v2 code still loads")

local WARLOCK = {"A01I", "A01J", "A01K"}
local warlock = newHero("H00J", 20, 9000)
Professions.grantSkills(warlock)
warlock.abilities.A01J, warlock.abilities.A01K = 3, 5
local warlockLoaded = loadOk(save())
assert(warlockLoaded.type == FourCC("H00J") and levels(warlockLoaded, WARLOCK) == "135", "Warlock levels: " .. levels(warlockLoaded, WARLOCK))

local reader = newHero("H00J", 30, 20000)
Professions.grantSkills(reader)
reader.abilities.A01I, reader.abilities.A01J, reader.abilities.A01K = 5, 5, 4
reader.slots[0] = CreateItem(FourCC("I037"), 0, 0)
reader.slots[1] = CreateItem(FourCC("I038"), 0, 0)
reader.slots[1].charges = 2
bags[3] = CreateItem(FourCC("I02Y"), 0, 0)
bags[4] = CreateItem(FourCC("I035"), 0, 0)
local readerLoaded = loadOk(save())
assert(levels(readerLoaded, WARLOCK) == "554", "level 5 skills round-trip: " .. levels(readerLoaded, WARLOCK))
assert(liveItems() == "I02Y:0,I035:0,I037:0,I038:2", "skill books round-trip: " .. liveItems())

local stacker = newHero("H00J", 30, 20000)
local function stack(itemCode, charges)
	local it = CreateItem(FourCC(itemCode), 0, 0)
	it.charges = charges
	return it
end
stacker.slots[0] = stack("I017", 3)
stacker.slots[1] = stack("I03I", 0)
stacker.slots[2] = stack("I03I", 27)
stacker.slots[3] = stack("I03I", 28)
stacker.slots[5] = stack("I018", 5)
bags[0] = stack("I03I", 1)
bags[8] = stack("I03I", 25)
bags[13] = stack("I017", 2)
bags[20] = stack("I03I", 1000)
local stackCode = save()
assert(SaveLoad.ITEM_TYPES[177] == "I017", "Elixir of Health appended as item 177")
loadOk(stackCode)
assert(liveItems() == "I017:2,I017:3,I018:5,I03I:0,I03I:1,I03I:1000,I03I:25,I03I:27,I03I:28", "stack charges round-trip: " .. liveItems())

local stoner = newHero("H00J", 50, 20000)
stoner.slots[0] = stack("I5E2", 5)
stoner.slots[1] = stack("I5E3", 2)
bags[3] = stack("I020", 4)
local stoneCode = save()
assert(SaveLoad.ITEM_TYPES[208] == "I5E2" and SaveLoad.ITEM_TYPES[209] == "I5E3", "enhancement stones appended as items 208 and 209")
loadOk(stoneCode)
assert(liveItems() == "I020:4,I5E2:5,I5E3:2", "enhancement stones round-trip: " .. liveItems())

-- After a save every saved item is bound: a load removes it wherever it went, so a load cannot duplicate it.
local keeper = newHero("H00J", 30, 20000)
keeper.slots[0] = stack("I03I", 12)
local keeperCode = save()
local given = keeper.slots[0]
keeper.slots[0] = nil
mirrored[given] = 7
local fresh = stack("I03I", 4)
loadOk(keeperCode)
assert(given.removed and mirrored[given] == nil, "saved stack given away is removed and unlinked from the bag holding it")
assert(not fresh.removed, "an item the code does not hold stays")
assert(liveItems() == "I03I:12,I03I:4", "one saved stack back: " .. liveItems())

local KNIGHT = {"A009", "A008", "A00Q"}
local knight = newHero("H00A", 10, 2500)
Professions.grantSkills(knight)
knight.abilities.A008, knight.abilities.A00Q = 3, 2
local knightValues = SaveCodec.decode(save(), "Tester")
assert(knightValues ~= nil and knightValues[2] == 8 and knightValues[6] == 3, "Knight saves hero 8 with three skills")
local knightLoaded = loadOk(SaveCodec.encode(knightValues, "Tester"))
assert(knightLoaded.type == FourCC("H00A") and levels(knightLoaded, KNIGHT) == "132", "Knight levels: " .. levels(knightLoaded, KNIGHT))

local BARD = {"A015", "A00S", "A05T"}
local bard = newHero("H00C", 10, 2500)
Professions.grantSkills(bard)
bard.abilities.A015, bard.abilities.A05T = 4, 5
local bardValues = SaveCodec.decode(save(), "Tester")
assert(bardValues ~= nil and bardValues[2] == 6 and bardValues[6] == 3, "Bard saves hero 6 with three skills")
local bardLoaded = loadOk(SaveCodec.encode(bardValues, "Tester"))
assert(bardLoaded.type == FourCC("H00C") and levels(bardLoaded, BARD) == "415", "Bard levels: " .. levels(bardLoaded, BARD))

local ELF = {"A01S", "A003"}
local elf = newHero("H002", 9, 4000)
for _ = 1, 3 do SelectHeroSkill(elf, FourCC("A01S")) end
for _ = 1, 2 do SelectHeroSkill(elf, FourCC("A003")) end
assert(levels(elf, ELF) == "32", "test setup: elf learned skills")
local elfLoaded = loadOk(save())
assert(elfLoaded.type == FourCC("H002") and levels(elfLoaded, ELF) == "32", "base skills relearned: " .. levels(elfLoaded, ELF))
assert(GetHeroSkillPoints(elfLoaded) == 4, "unspent skill points kept")

local man = newHero("H001", 4, 500)
local manLoaded = loadOk(save())
assert(levels(manLoaded, {"A005", "A006"}) == "00" and GetHeroSkillPoints(manLoaded) == 4, "nothing learned: all points unspent")

local function encoded(list)
	local out = {}
	for i = 1, #list do out[i] = list[i] end
	for _ = 1, 27 do out[#out + 1] = 0 end
	return SaveCodec.encode(out, "Tester")
end
local function parse(list)
	local out = {}
	for i = 1, #list do out[i] = list[i] end
	for _ = 1, 27 do out[#out + 1] = 0 end
	return SaveLoad.parse(out, function(id) return MAX_LEVELS[code(id)] end)
end

assert(parse({2, 7, 17, 0, 0, 3, 5, 5, 5}) ~= nil, "every Berserk skill at its max level 5")
local short = parse({2, 7, 17, 0, 0, 2, 3, 1})
assert(short ~= nil and #short.skills == 2, "a shorter list (skills appended later) loads")
assert(parse({2, 7, 17, 0, 0, 0}) ~= nil, "an empty skill list loads")
assert(parse({2, 3, 9, 0, 0, 2, 5, 0}) ~= nil, "base level 5 at hero level 9")
assert(parse({2, 3, 8, 0, 0, 2, 5, 0}) == nil, "base level 5 needs hero level 9")
assert(parse({2, 3, 9, 0, 0, 2, 5, 4}) ~= nil, "9 learned levels at hero level 9")
assert(parse({2, 3, 9, 0, 0, 2, 5, 5}) == nil, "10 learned levels at hero level 9")
assert(parse({2, 7, 10, 0, 0, 3, 3, 3, 3}) ~= nil, "no profession skill is locked by hero level")

expectFail("level above max", encoded({2, 15, 20, 0, 0, 3, 1, 1, 6}))
expectFail("count above the hero's list", encoded({2, 7, 17, 0, 0, 4, 1, 1, 1, 1}))
expectFail("base level needs a higher hero level", encoded({2, 3, 4, 0, 0, 2, 3, 0}))
expectFail("base levels above skill points", encoded({2, 3, 5, 0, 0, 2, 3, 3}))
expectFail("base level above max", encoded({2, 3, 125, 0, 0, 2, 6, 0}))
expectFail("Wind Walk above its 5 levels", encoded({2, 6, 10, 0, 0, 3, 1, 1, 6}))
assert(expectFail("unknown version", encoded({3, 7, 17, 0, 0, 0})):find("another map version"), "version message")
assert(expectFail("bad skills", encoded({2, 15, 20, 0, 0, 3, 1, 1, 6})):find("invalid skill levels"), "skill message")
expectFail("tampered", V2_BERSERK:sub(1, -2) .. (V2_BERSERK:sub(-1) == "a" and "b" or "a"))
expectFail("empty", "")
p.name = "Thief"
expectFail("other player's v2 code", V2_BERSERK)
expectFail("other player's v1 code", V1_BERSERK)

local inspected = SaveLoad.inspect(V2_BERSERK, "Tester")
assert(inspected.hero == FourCC("H00B") and inspected.level == 17, "inspect reads hero and level")
local before = udg_HeroPlayer[1]
assert(SaveLoad.inspect(V2_BERSERK, "Thief") == nil and udg_HeroPlayer[1] == before, "inspect with another name fails and changes nothing")
p.name = "Tester"
local noHero = udg_HeroPlayer[1]
udg_HeroPlayer[1] = nil
local none, message = SaveLoad.codeFor(p)
assert(none == nil and message:find("Nothing to save"), "no hero: nothing to save")
udg_HeroPlayer[1] = noHero

local binder = newHero("H00J", 30, 20000)
local boundSword, looseDrop = stack("I02C", 0), stack("I017", 2)
local boundBag, looseBag = stack("I03I", 9), stack("I018", 3)
Items.bind(boundSword, p)
Items.bind(boundBag, p)
binder.slots[0], binder.slots[1] = boundSword, looseDrop
bags[8], bags[13] = boundBag, looseBag
local switches = bagSwitches
local onlyBoundCode = SaveLoad.codeFor(p, {onlyBound = true, keepBag = true})
assert(bagSwitches == switches, "keepBag never switches the open bag")
assert(Items.ownerOf(looseDrop) == nil and Items.ownerOf(looseBag) == nil, "onlyBound binds nothing")
local data = SaveLoad.inspect(onlyBoundCode, p.name)
assert(data.heroItems[1].id == FourCC("I02C") and data.heroItems[2] == false, "onlyBound: the bound hero item only")
assert(data.bagItems[9].id == FourCC("I03I") and data.bagItems[9].charges == 9 and data.bagItems[14] == false, "onlyBound: the bound bag item only")
loadOk(onlyBoundCode)
assert(liveItems() == "I017:2,I018:3,I02C:0,I03I:9", "no dupe: unbound items stay single, bound ones come back once: " .. liveItems())
binder = newHero("H00J", 30, 20000)
local loose = stack("I017", 1)
binder.slots[0] = loose
data = SaveLoad.inspect(SaveLoad.codeFor(p), p.name)
assert(bagSwitches == switches + 1, "-save still opens bag 0 first")
assert(Items.ownerOf(loose) == p and data.heroItems[1].id == FourCC("I017"), "default: every item saved and bound")

-- Live tier-2 rows: hero numbers 16.. in HERO_TYPES order, every skill granted at 1.
p.name = "Tester"
local LIVE_TIER2 = {
	{hero = "H00N", number = 16, skills = {"A013", "A2R1", "A2R2", "A2R3"}, ult = true},
	{hero = "H00U", number = 17, skills = {"A2S1", "A2S2", "A2S3", "A2S4"}, ult = true},
	{hero = "H00V", number = 18, skills = {"A016", "A2P1", "A2P2", "A2P4"}, ult = true},
	{hero = "H00M", number = 19, skills = {"A2D1", "A2D5", "A2D3", "A2D4"}, ult = true},
	{hero = "H000", number = 20, skills = {"A2F1", "A2F2", "A2F3", "A2F4"}, ult = true},
	{hero = "H00P", number = 21, skills = {"A00Q", "A2L1", "A2L2", "A2L3"}, ult = true},
	{hero = "H003", number = 22, skills = {"A01I", "A2O1", "A2O2", "A2O3"}, ult = true},
	{hero = "H2W0", number = 23, skills = {"A01R", "A2W1", "A2W2", "A2W3"}, ult = true},
	{hero = "H00S", number = 24, skills = {"A2E1", "A2E2", "A2E3", "A2E4"}, ult = true},
}
for _, t in ipairs(LIVE_TIER2) do
	for _, c in ipairs(t.skills) do MAX_LEVELS[c] = MAX_LEVELS[c] or 5 end
	local hero = newHero(t.hero, 45, 120000)
	Professions.grantSkills(hero)
	hero.abilities[t.skills[1]] = 3
	hero.abilities[t.skills[3]] = 2
	local values = SaveCodec.decode(save(), "Tester")
	assert(values[2] == t.number and values[6] == (t.ult and 5 or 4), t.hero .. " saves as hero " .. t.number .. " with its skills: " .. values[2])
	local loaded = loadOk(SaveCodec.encode(values, "Tester"))
	assert(loaded.type == FourCC(t.hero) and levels(loaded, t.skills) == "3121", t.hero .. " levels: " .. levels(loaded, t.skills))
end

-- Second tier-2 batch: hero numbers 25-29, after batch A's 20-24.
local BATCH_B = {
	{hero = "H00X", skills = {"A2U4", "A2U1", "A2U2", "A2U3"}, ult = true},
	{hero = "H00T", skills = {"A2K1", "A2K5", "A2K3", "A2K4"}, ult = true},
	{hero = "H00Q", skills = {"A2H1", "A2H2", "A2H3", "A2H4"}, ult = true},
	{hero = "H00W", skills = {"A01L", "A2N1", "A2N2", "A2N3"}, ult = true},
	{hero = "H02L", number = 30, skills = {"A019", "A2M1", "A2M2", "A2M3"}, ult = true},
}
local batchNumbers = {}
for i, t in ipairs(BATCH_B) do
	for _, c in ipairs(t.skills) do MAX_LEVELS[c] = MAX_LEVELS[c] or 5 end
	local hero = newHero(t.hero, 45, 120000)
	Professions.grantSkills(hero)
	hero.abilities[t.skills[1]] = 3
	hero.abilities[t.skills[3]] = 2
	local values = SaveCodec.decode(save(), "Tester")
	local number = t.number or 24 + i
	assert(values[2] == number and batchNumbers[values[2]] == nil and values[6] == (t.ult and 5 or 4), t.hero .. " saves as hero number " .. number .. " with its skills: " .. values[2])
	batchNumbers[values[2]] = t.hero
	local loaded = loadOk(SaveCodec.encode(values, "Tester"))
	assert(loaded.type == FourCC(t.hero) and levels(loaded, t.skills) == "3121", t.hero .. " levels: " .. levels(loaded, t.skills))
end

-- Defender's ultimate: saved as a fifth level (0 = locked); codes from before it load with the ult locked.
local DEFENDER = {"A2D1", "A2D5", "A2D3", "A2D4", "A2D6"}
local defenderHero = newHero("H00M", 55, 300000)
Professions.grantSkills(defenderHero)
assert(levels(defenderHero, DEFENDER) == "11111" and Ultimates.level(defenderHero) == 0 and (tech[p] or 0) == 0, "granted: ult on the card at 1, locked")
Ultimates.set(defenderHero, 2)
defenderHero.abilities.A2D5 = 3
local defenderValues = SaveCodec.decode(save(), "Tester")
assert(defenderValues[6] == 5 and defenderValues[8] == 3 and defenderValues[11] == 2, "ult level saved after the four skills")
local defenderLoaded = loadOk(SaveCodec.encode(defenderValues, "Tester"))
assert(levels(defenderLoaded, DEFENDER) == "13112" and Ultimates.level(defenderLoaded) == 2 and tech[p] == 1, "ult level 2 back: " .. levels(defenderLoaded, DEFENDER))
local oldDefender = loadOk(encoded({2, 19, 50, 0, 0, 4, 1, 3, 1, 1}))
assert(levels(oldDefender, DEFENDER) == "13111" and Ultimates.level(oldDefender) == 0 and tech[p] == 0, "a four-skill Defender code: old Shield Wall level on Shield Slam, ult locked")
expectFail("ult above its 3 levels", encoded({2, 19, 60, 0, 0, 5, 1, 1, 1, 1, 4}))
local oldWarden = loadOk(encoded({2, 25, 50, 0, 0, 4, 4, 1, 2, 1}))
assert(levels(oldWarden, {"A2U4", "A2U1", "A2U2", "A2U3", "A2U5"}) == "41211" and Ultimates.level(oldWarden) == 0, "a Soul Warden code from before: Druid Armour's level on Primal Balance, ult locked")

-- Healers' revision 2: the new regular skill took the slot of the skill that became the ult, so a four-skill code puts
-- the old level on the new skill; Paladin only gained an ult.
local HEALERS = {
	{hero = "H00T", number = 26, skills = {"A2K1", "A2K5", "A2K3", "A2K4", "A2K2"}, old = {1, 3, 1, 1}, oldLevels = "13111"},
	{hero = "H00V", number = 18, skills = {"A016", "A2P1", "A2P2", "A2P4", "A2P3"}, old = {1, 1, 1, 3}, oldLevels = "11131"},
	{hero = "H00P", number = 21, skills = {"A00Q", "A2L1", "A2L2", "A2L3", "A2L4"}, old = {2, 1, 3, 1}, oldLevels = "21311"},
}
for _, t in ipairs(HEALERS) do
	local hero = newHero(t.hero, 60, 400000)
	Professions.grantSkills(hero)
	assert(levels(hero, t.skills) == "11111" and Ultimates.locked(hero), t.hero .. ": granted, ult locked")
	Ultimates.set(hero, 3)
	hero.abilities[t.skills[2]] = 4
	local values = SaveCodec.decode(save(), "Tester")
	assert(values[2] == t.number and values[6] == 5 and values[11] == 3, t.hero .. ": ult level saved last")
	local loaded = loadOk(SaveCodec.encode(values, "Tester"))
	assert(levels(loaded, t.skills) == "14113" and Ultimates.level(loaded) == 3, t.hero .. " back: " .. levels(loaded, t.skills))
	local migrated = loadOk(encoded({2, t.number, 50, 0, 0, 4, t.old[1], t.old[2], t.old[3], t.old[4]}))
	assert(levels(migrated, t.skills) == t.oldLevels and Ultimates.locked(migrated), t.hero .. " four-skill code: " .. levels(migrated, t.skills))
	expectFail(t.hero .. " ult above its 3 levels", encoded({2, t.number, 60, 0, 0, 5, 1, 1, 1, 1, 4}))
end

-- Tier 2 on a fixture row (H00J stands in for a tier-2 hero type): unlearned skills save as level 0 and stay unlearned.
p.name = "Tester"
for _, c in ipairs({"A0U1", "A0N1", "A0N2", "A0N3"}) do MAX_LEVELS[c] = 5 end
local fixture = Professions.compile({
	{id = "knight", tier = 1, from = {"H001"}, to = "H00A", book = "I004", mentor = "h01L", minLevel = 10, skills = {"A009", "A008", "A00Q"}},
	{id = "dark", tier = 2, from = {"H00A"}, to = "H00J", mentor = "h0T1", minLevel = 40,
		skills = {"A0U1", "A0N1", "A0N2", "A0N3"}, inherits = {A0U1 = "A008"}, granted = {"A0U1", "A0N1"}},
})
Professions.install(fixture, Professions.compileBaseSkills({{hero = "H001", skills = {"A005", "A006"}}}, fixture))
InitSaveLoad()
local TIER2 = {"A0U1", "A0N1", "A0N2", "A0N3"}
local fresh = newHero("H00J", 45, 120000)
Professions.applyLevels(fresh, {2, 1, 0, 0})
assert(levels(fresh, TIER2) == "2100", "test setup: fresh tier-2 hero")
local freshValues = SaveCodec.decode(save(), "Tester")
assert(freshValues[2] == 15 and freshValues[6] == 4 and freshValues[9] == 0 and freshValues[10] == 0, "four levels saved, 0 for the unlearned")
local freshLoaded = loadOk(SaveCodec.encode(freshValues, "Tester"))
assert(levels(freshLoaded, TIER2) == "2100", "levels back: " .. levels(freshLoaded, TIER2))
assert(freshLoaded.abilities.A0N2 == nil and freshLoaded.abilities.A0N3 == nil, "unlearned skills are not added")
local reader2 = newHero("H00J", 50, 200000)
Professions.applyLevels(reader2, {2, 2, 1, 0})
assert(levels(loadOk(save()), TIER2) == "2210", "a skill learned from Book I round-trips")
assert(levels(loadOk(encoded({2, 15, 45, 0, 0, 4, 0, 0, 0, 0})), TIER2) == "1100", "granted skills saved as 0 still come back at 1")
assert(levels(loadOk(encoded({2, 15, 45, 0, 0, 2, 2, 1})), TIER2) == "2100", "a shorter list leaves the rest unlearned")
expectFail("tier-2 level above max", encoded({2, 15, 45, 0, 0, 4, 1, 1, 6, 0}))
print("SAVE_LOAD_OK")

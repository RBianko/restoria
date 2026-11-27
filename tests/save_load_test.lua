local root = arg[1]
local handles = 0
local function handle(kind, fields)
	handles = handles + 1
	fields = fields or {}
	fields.kind, fields.id = kind, handles
	return fields
end
local fourcc = {}
function FourCC(code)
	if not fourcc[code] then fourcc[code] = 0x10000 + #code + (next(fourcc) and 0 or 0) end
	local v = 0
	for i = 1, 4 do v = v * 256 + code:byte(i) end
	return v
end
local players = {}
function Player(i) players[i] = players[i] or handle("player", {index = i, name = "Tester", gold = 0}); return players[i] end
function GetConvertedPlayerId(p) return p.index + 1 end
function GetPlayerName(p) return p.name end
function GetPlayerState(p) return p.gold end
function SetPlayerState(p, _, v) p.gold = v end
PLAYER_STATE_RESOURCE_GOLD = 1
local shown = {}
function DisplayTimedTextToPlayer(p, x, y, d, text) shown[#shown + 1] = text end
function GetLocalPlayer() return Player(0) end
function PreloadGenClear() end
function PreloadGenStart() end
function Preload() end
function PreloadGenEnd(path) shown.path = path end
local units, items = {}, {}
function CreateUnit(p, id, x, y) local u = handle("unit", {owner = p, type = id, level = 1, xp = 0, slots = {}}); units[#units + 1] = u; return u end
function RemoveUnit(u) u.removed = true end
function GetUnitTypeId(u) return u.type end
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
function UnitItemInSlot(u, slot) return u.slots[slot] end
function CreateItem(id, x, y) local it = handle("item", {type = id, charges = 0}); items[#items + 1] = it; return it end
function RemoveItem(it) it.removed = true end
function GetItemTypeId(it) return it.type end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, c) it.charges = c end
function GetHandleId(h) return h.id end
local hash = {}
function InitHashtable() return {} end
function SaveBoolean(t, k, c, v) t[k .. ":" .. c] = v end
function SavePlayerHandle(t, k, c, v) t[k .. ":" .. c] = v end
function HaveSavedBoolean(t, k, c) return t[k .. ":" .. c] ~= nil end
function LoadPlayerHandle(t, k, c) return t[k .. ":" .. c] end
udg_IB_Hashtable = {}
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
function s__Bag_setCurrentBag() end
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
udg_HeroPlayer, udg_PetHero, udg_Pet, udg_PetShow, udg_SaveLoad_Abilities = {}, {}, {}, {}, {}
for _, name in ipairs({"LoadingAreaRed", "LoadingAreaRedPet"}) do
	_G["gg_rct_" .. name] = {}
	for i = 1, 6 do _G["gg_rct_" .. name .. "_Copy" .. (i == 1 and "" or "_" .. i)] = {} end
end

dofile(root .. "/src/systems/save_load/codec.lua")
dofile(root .. "/src/systems/save_load/save_load.lua")
InitSaveLoad()
local saveTrigger, loadTrigger = trig[1], trig[2]
assert(saveTrigger.events[1] == "-save" and loadTrigger.events[1] == "-load ")

local p = Player(0)
p.gold = 4321
local hero = CreateUnit(p, FourCC("H00B"), 0, 0)
SetHeroLevel(hero, 17)
hero.xp = 1777
hero.slots[0] = CreateItem(FourCC("I02C"), 0, 0)
hero.slots[2] = CreateItem(FourCC("I018"), 0, 0)
hero.slots[2].charges = 3
local pet = CreateUnit(p, FourCC("U002"), 0, 0)
udg_HeroPlayer[1], udg_Pet[1] = hero, pet
bags[0] = CreateItem(FourCC("I00K"), 0, 0)
bags[20] = CreateItem(FourCC("I031"), 0, 0)

triggerPlayer = p
saveTrigger.actions[1]()
local code = shown[#shown]:match("code:|r (.+)$")
assert(code, "save printed a code: " .. tostring(shown[#shown]))
print("code: " .. code .. "  file: " .. shown.path)

chat = "-load " .. code
loadTrigger.actions[1]()
local newHero = udg_HeroPlayer[1]
assert(newHero ~= hero and hero.removed and pet.removed, "old units removed")
assert(newHero.type == FourCC("H00B") and newHero.level == 17 and newHero.xp == 1777, "hero restored")
assert(udg_Pet[1].type == FourCC("U002") and udg_Pet[1].level == 22, "pet restored")
assert(p.gold == 4321, "gold restored")
local restored = {}
for _, it in ipairs(items) do
	if not it.removed then restored[#restored + 1] = string.format("%x:%d", it.type, it.charges) end
end
table.sort(restored)
local expected = {string.format("%x:0", FourCC("I02C")), string.format("%x:3", FourCC("I018")), string.format("%x:0", FourCC("I00K")), string.format("%x:0", FourCC("I031"))}
table.sort(expected)
assert(table.concat(restored, ",") == table.concat(expected, ","), "items restored: " .. table.concat(restored, ","))

local before = #shown
chat = "-load " .. code:sub(1, -2) .. (code:sub(-1) == "a" and "b" or "a")
loadTrigger.actions[1]()
assert(shown[#shown]:find("Load failed"), "tampered code rejected")
chat = "-load "
loadTrigger.actions[1]()
assert(shown[#shown]:find("Load failed"), "empty code rejected")
p.name = "Thief"
chat = "-load " .. code
loadTrigger.actions[1]()
assert(shown[#shown]:find("Load failed"), "other player's code rejected")
print("SAVE_LOAD_OK")

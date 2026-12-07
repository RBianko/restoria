local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end

PLAYER_SLOT_STATE_PLAYING = 1
PLAYER_STATE_RESOURCE_GOLD = 1
bj_QUESTMESSAGE_UPDATED = 1
bj_QUESTMESSAGE_DISCOVERED = 2
UNIT_TYPE_HERO = 1
EVENT_PLAYER_UNIT_DEATH = "death"
EVENT_PLAYER_UNIT_PICKUP_ITEM = "pickup"
EVENT_PLAYER_UNIT_DROP_ITEM = "drop"
bj_mapInitialPlayableArea = "map"
udg_PlayersCount = 1
udg_HeroPlayer = {}
udg_Pet = {}

local player = {id = 0, gold = 0}
function Player() return player end
function GetPlayerSlotState() return PLAYER_SLOT_STATE_PLAYING end
function GetPlayerState(p) return p.gold end
function SetPlayerState(p, _, v) p.gold = v end
function GetOwningPlayer(u) return u.owner end
function GetUnitTypeId(u) return FourCC(u.code) end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetHeroLevel(u) return u.level end
ExpGold = {reward = function() end}
function GetPlayersAll() return "all" end
function QuestMessageBJ() end
function QuestMessageAllies() end
function DisplayTextToForce() end
function QuestPlayerForce(p) return p end
function CreateQuest() return {items = {}} end
function DestroyQuest() end
function QuestSetTitle() end
function QuestSetDescription() end
function QuestSetIconPath() end
function QuestSetRequired() end
function QuestSetDiscovered() end
function QuestCreateItem(q) return {} end
function QuestItemSetDescription() end
function FlashQuestDialogButton() end
function QuestSetCompleted() end
function QuestItemSetCompleted() end
function AddSpecialEffectTarget(model, unit) return {model = model, unit = unit} end
function DestroyEffect() end
function CreateItem() return {} end
function RemoveItem() end
function GetKillingUnit() return nil end
function IsUnitHidden() return false end

local units = {
	{code = "nwzd", x = 10, y = 0},
	{code = "nwzd", x = 5000, y = 0},
	{code = "h5H0", x = -9000, y = -24000},
}
local enumerated
function CreateGroup() return {} end
function DestroyGroup() end
function GroupEnumUnitsInRange(g, x, y, r)
	enumerated = {}
	for _, u in ipairs(units) do
		if (u.x - x) ^ 2 + (u.y - y) ^ 2 <= r * r then
			enumerated[#enumerated + 1] = u
		end
	end
end
function GroupEnumUnitsInRect(g, rect)
	assert(rect == "map", "giver by type searches the playable map")
	enumerated = units
end
local current
function ForGroup(g, fn)
	for _, u in ipairs(enumerated) do
		current = u
		fn()
	end
end
function GetEnumUnit() return current end
local triggers = {}
function CreateTrigger() local t = {}; triggers[#triggers + 1] = t; return t end
function TriggerRegisterUnitInRange(t, u) t.unit = u end
function TriggerAddAction(t, fn) t.action = fn end
local deathHandler
local itemEvents = {}
Events = {onUnit = function(event, fn)
	if event == "death" then
		deathHandler = fn
	else
		itemEvents[#itemEvents + 1] = event
	end
end}

dofile(root .. "/src/quests/quest_kit.lua")

QuestKit.giver{id = "town", type = "nwzd", x = 0, y = 0}
QuestKit.giver{id = "warden", type = "h5H0"}
QuestKit.giver{id = "sister", type = "h5M0"}
local function row(fields)
	local r = {name = "X", tag = "T", objective = "", icon = "", creep = "", level = 55, minLevel = 45, gold = 1, exp = 1, startText = "", endText = ""}
	for k, v in pairs(fields) do
		r[k] = v
	end
	return QuestKit.define(r)
end
local toSister = row{id = "to_sister", giver = "town", visit = "sister"}
local toWarden = row{id = "to_warden", giver = "town", visit = "warden"}
local sisterQuest = row{id = "sister_kill", giver = "sister", kill = {"n5C4"}, count = 1}

local ok, err = pcall(QuestKit.init)
assert(not ok and tostring(err):find("sister (h5M0)", 1, true), "a missing giver is reported: " .. tostring(err))
assert(not tostring(err):find("warden", 1, true), "found givers are not reported")
assert(QuestKit.giverUnit("town") == units[1], "a giver with coordinates is the nearest unit of its type")
assert(QuestKit.giverUnit("warden") == units[3], "a giver without coordinates is found by type anywhere")
assert(QuestKit.giverUnit("sister") == nil, "missing giver has no unit")
assert(#triggers == 2 and triggers[1].unit == units[1] and triggers[2].unit == units[3], "one approach trigger per found giver")
assert(deathHandler ~= nil, "kill tracking registered despite the missing giver")
assert(#itemEvents == 2 and itemEvents[1] == "pickup" and itemEvents[2] == "drop", "collect progress follows pickups and drops")
assert(toSister.blocked and not toWarden.blocked, "a visit to a missing giver is blocked")

local hero = {code = "H001", level = 50, owner = player}
udg_HeroPlayer[1] = hero
QuestKit.approach("town", hero)
assert(toSister.state == QuestKit.IDLE and toWarden.state == QuestKit.ACTIVE, "the blocked visit is skipped, the next quest starts")
QuestKit.approach("warden", hero)
assert(toWarden.state == QuestKit.COMPLETED and player.gold == 1, "the visit is turned in at the giver found by type")
assert(QuestKit.giverMark("town") == nil, "a blocked quest does not show as available")
deathHandler({code = "n5C4"})
assert(sisterQuest.state == QuestKit.IDLE, "quests of a missing giver never start")

print("QUEST_KIT_INIT_OK")

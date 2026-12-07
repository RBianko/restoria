local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end

PLAYER_SLOT_STATE_PLAYING = 1
PLAYER_STATE_RESOURCE_GOLD = 1
bj_QUESTMESSAGE_UPDATED = 1
bj_QUESTMESSAGE_DISCOVERED = 2
UNIT_TYPE_HERO = 1
udg_PlayersCount = 2
udg_HeroPlayer = {}

local players = {}
for i = 0, 6 do
	players[i] = {id = i, gold = 0, playing = i < 2}
end
function Player(i) return players[i] end
function GetPlayerSlotState(p) return p.playing and PLAYER_SLOT_STATE_PLAYING or 0 end
function GetPlayerState(p) return p.gold end
function SetPlayerState(p, _, v) p.gold = v end
function GetOwningPlayer(u) return u.owner end
function GetUnitTypeId(u) return FourCC(u.code) end
function GetHeroLevel(u) return u.level end
ExpGold = {reward = function(u, xp) u.xp = (u.xp or 0) + xp end}
function GetPlayersAll() return "all" end

local messages = {}
function QuestMessageBJ(_, _, text) messages[#messages + 1] = text end
function QuestMessageAllies(_, _, text) messages[#messages + 1] = text end
function DisplayTextToAllies(_, text) messages[#messages + 1] = text end
function DisplayTextToForce(_, text) messages[#messages + 1] = text end
function QuestPlayerForce(p) return p end
local function said(pattern)
	for i = 1, #messages do
		if messages[i]:find(pattern, 1, true) then
			return true
		end
	end
	return false
end

local questsCreated, questsDestroyed = 0, 0
function CreateQuest() questsCreated = questsCreated + 1; return {items = {}} end
function DestroyQuest() questsDestroyed = questsDestroyed + 1 end
function QuestSetTitle(q, t) q.title = t end
function QuestSetDescription() end
function QuestSetIconPath() end
function QuestSetRequired() end
function QuestSetDiscovered() end
function QuestSetCompleted(q, v) q.completed = v end
function QuestCreateItem(q) local it = {}; q.items[#q.items + 1] = it; return it end
function QuestItemSetDescription(it, d) it.text = d end
function QuestItemSetCompleted(it, v) it.completed = v end
function FlashQuestDialogButton() end
local marks = {}
function AddSpecialEffectTarget(model) local e = {model = model}; marks[#marks + 1] = e; return e end
function DestroyEffect(e) e.destroyed = true end

dofile(root .. "/src/quests/quest_kit.lua")

local bossCompleted = 0
QuestKit.giver{id = "g", type = "nwzd", x = 0, y = 0}
QuestKit.define{id = "boss", giver = "g", name = "Boss", tag = "Raid", objective = "Kill boss", icon = "", creep = "Boss",
	kill = {"nboss"}, count = 1, level = 45, gold = 100, exp = 1000, startText = "boss start", endText = "boss end",
	onComplete = function() bossCompleted = bossCompleted + 1 end}
QuestKit.define{id = "rep", giver = "g", name = "Rep", tag = "Repeatable", objective = "Kill ghosts", icon = "", creep = "Ghosts",
	kill = {"ngh2", "n019"}, count = 3, perPlayer = true, repeatable = true, level = 45, gold = 50, exp = 500, startText = "rep start", endText = "rep end"}

local ok, err = pcall(QuestKit.define, {id = "bad", giver = "nope", kill = {}, count = 1})
assert(not ok and tostring(err):find("unknown giver", 1, true), "unknown giver rejected")

local hero = {code = "H001", level = 40, owner = players[0]}
local friend = {code = "H001", level = 30, owner = players[1]}
udg_HeroPlayer[1], udg_HeroPlayer[2] = hero, friend
local boss, rep = QuestKit.get("boss"), QuestKit.get("rep")

local low = {code = "H001", level = 10, owner = players[0]}
QuestKit.approach("g", low)
assert(boss.state == QuestKit.IDLE and said("outside this quest's range."), "level 10 is outside 25-45")

QuestKit.approach("g", hero)
assert(boss.state == QuestKit.ACTIVE and rep.state == QuestKit.IDLE, "one quest per approach, in order")
assert(boss.total == 1 and said("boss start") and said("New Quest"), "boss quest started")
assert(QuestKit.giverMark("g") == "war3mapImported\\QuestYellow0.mdx", "still has an open quest")

QuestKit.approach("g", hero)
assert(rep.state == QuestKit.ACTIVE and rep.total == 3 + udg_PlayersCount, "repeatable started with per-player count")
assert(QuestKit.giverMark("g") == "war3mapImported\\QuestYellow1_Portrait.mdx", "all quests in progress")

local killer = {code = "H001", owner = players[0]}
QuestKit.onDeath({code = "ngh2"}, killer)
QuestKit.onDeath({code = "n019"}, nil)
QuestKit.onDeath({code = "nboss"}, killer)
assert(rep.kills == 2 and said("You killed|r 1/5 Ghosts") and not said("2/5"), "both ghost types count, killer optional")
assert(boss.state == QuestKit.DONE and boss.item.text == "Come back for your reward", "boss objective done")
assert(bossCompleted == 0, "onComplete waits for the turn-in")
assert(QuestKit.giverMark("g") == "war3mapImported\\QuestYellow1.mdx", "ready mark")
for _ = 1, 5 do
	QuestKit.onDeath({code = "ngh2"}, killer)
end
assert(rep.kills == 5 and rep.state == QuestKit.DONE, "kills capped at total")

QuestKit.approach("g", hero)
assert(boss.state == QuestKit.COMPLETED and boss.handle.completed, "boss quest completed")
assert(bossCompleted == 1, "onComplete runs on the turn-in")
assert(rep.state == QuestKit.IDLE and rep.kills == 0, "repeatable reset")
assert(players[0].gold == 150 and hero.xp == 1500, "hero paid for both quests")
assert(players[1].gold == 150 and friend.xp == 1500, "party member in window paid without being near")

friend.level = 46
QuestKit.approach("g", hero)
assert(rep.state == QuestKit.ACTIVE and questsDestroyed == 1, "repeatable retaken, old log entry replaced")
for _ = 1, 5 do
	QuestKit.onDeath({code = "n019"}, killer)
end
messages = {}
QuestKit.approach("g", hero)
assert(players[0].gold == 200 and players[1].gold == 150, "out-of-window hero not paid")
assert(said("range, no reward"), "out-of-window message")

QuestKit.approach("g", hero)
assert(boss.state == QuestKit.COMPLETED and bossCompleted == 1, "one-shot quest not restarted")

local function rejects(row, pattern)
	local okDefine, message = pcall(QuestKit.define, row)
	assert(not okDefine and tostring(message):find(pattern, 1, true), "rejected (" .. pattern .. "): " .. tostring(message))
end
local function base(fields)
	local row = {giver = "g", name = "X", tag = "T", objective = "", icon = "", creep = "", level = 55, gold = 0, exp = 0, startText = "", endText = ""}
	for k, v in pairs(fields) do
		row[k] = v
	end
	return row
end
QuestKit.giver{id = "a", type = "nwzd", x = 0, y = 0}
QuestKit.giver{id = "b", type = "hcth", x = 0, y = 0}
rejects(base{id = "e1", kill = {"n001"}, count = 1, mystery = 1}, "unknown field mystery")
rejects(base{id = "e2", kill = {"n001"}, count = 1, visit = "a"}, "exactly one of kill, visit, collect")
rejects(base{id = "e3", objective = "none"}, "exactly one of kill, visit, collect")
rejects(base{id = "e4", visit = "g"}, "visit must name another giver")
rejects(base{id = "e5", visit = "nope"}, "visit must name another giver")
rejects(base{id = "e6", visit = "a", count = 2}, "count belongs to kill quests")
rejects(base{id = "e7", kill = {"n001"}, count = 1, minLevel = 56}, "minLevel must be an integer not above level")
rejects(base{id = "e8", kill = {"n001"}, count = 1, items = {{"I0XX", 0}}}, "chance must be above 0")
rejects(base{id = "e9", kill = {"n001"}, count = 1, items = {{"I01", 10}}}, "is not an item rawcode")
rejects(base{id = "e10", kill = {"n001"}, count = 1, items = {{"I001", 60}, {"I002", 50}}}, "add up to more than 100")
rejects(base{id = "e11", kill = {"n001"}, count = 1, heroItem = "I01"}, "heroItem I01 is not an item rawcode")
rejects(base{id = "e11", collect = {item = "I0SV", count = 0}}, "collect count must be a positive integer")
rejects(base{id = "e12", collect = {item = "I0SV", count = 2, from = {"n001"}}}, "collect chance must be above 0")
rejects(base{id = "e13", collect = {item = "I0SV", count = 2, chance = 35}}, "collect chance needs from")
rejects(base{id = "e14", collect = {item = "I0SV", count = 2, amount = 1}}, "unknown collect field amount")
rejects(base{id = "e15", collect = {item = "I0SV", count = 2, from = {}}, chance = 10}, "unknown field chance")
rejects(base{id = "e16", visit = "b", perPlayer = true}, "perPlayer does not apply to visit")

udg_Pet = {}
bj_MAX_INVENTORY = 6
function GetConvertedPlayerId(p) return p.id + 1 end
function GetUnitX(u) return u.x or 0 end
function GetUnitY(u) return u.y or 0 end
function IsUnitHidden(u) return u.hidden == true end
function UnitItemInSlot(u, slot) return u.slots and u.slots[slot + 1] end
function GetItemTypeId(it) return FourCC(it.code) end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, n) it.charges = n end
local function slotOf(it)
	for _, u in ipairs({udg_HeroPlayer[1], udg_Pet[1]}) do
		for s = 1, 6 do
			if u.slots[s] == it then
				return u, s
			end
		end
	end
end
function RemoveItem(it)
	local u, s = slotOf(it)
	if u then
		u.slots[s] = nil
	end
	it.removed = true
end
local created = {}
function CreateItem(typeId, x, y)
	local it = {code = string.pack(">I4", typeId), x = x, y = y}
	created[#created + 1] = it
	return it
end
local bound = {}
Items = {bind = function(it, p) bound[it] = p end}
local rolls = {}
QuestKit.random = function() return table.remove(rolls, 1) end

local road = QuestKit.define(base{id = "road", giver = "a", visit = "b", minLevel = 45, gold = 600, exp = 4000})
local sap = QuestKit.define(base{id = "sap", giver = "b", collect = {item = "I0SV", count = 3, from = {"n0G1", "n0G2"}, chance = 35},
	gold = 100, exp = 10, items = {{"I0A1", 10}, {"I0A2", 10}, {"I0A3", 10}}})
local farm = QuestKit.define(base{id = "farm", giver = "b", repeatable = true, collect = {item = "I0GD", count = 4}, gold = 10, exp = 1})
local cull = QuestKit.define(base{id = "cull", giver = "b", kill = {"n0G1"}, count = 1, gold = 1, exp = 1, heroItem = "I0HT"})
local given = {}
function UnitAddItem(u, it) given[#given + 1] = {unit = u, item = it}; return true end
assert(road.minLevel == 45 and sap.minLevel == 35 and QuestKit.get("boss").minLevel == 25, "minLevel defaults to level - 20")

local probed = {}
local unknown = QuestKit.unknownItems(function(typeId)
	probed[#probed + 1] = typeId
	return typeId ~= FourCC("I0A2")
end)
assert(#unknown == 1 and unknown[1] == "I0A2" and #probed == 6, "init check lists unknown reward, hero and collect items once each")

hero.level, hero.xp, friend.level, friend.xp = 44, 0, 50, 0
players[0].gold, players[1].gold = 0, 0
messages = {}
QuestKit.approach("a", hero)
assert(road.state == QuestKit.IDLE and said("(Level |cffffcc0045-55|r)"), "level 44 is below minLevel 45")
hero.level = 45
QuestKit.approach("a", hero)
assert(road.state == QuestKit.ACTIVE and road.total == 1, "visit quest accepted at minLevel")
assert(QuestKit.giverMark("a") == "war3mapImported\\QuestYellow1_Portrait.mdx", "giver shows the quest in progress")
QuestKit.approach("a", hero)
assert(road.state == QuestKit.ACTIVE and players[0].gold == 0, "visit quest is not turned in at its own giver")

hero.slots, friend.slots = {}, {}
local pet = {code = "U002", owner = players[0], slots = {}}
udg_Pet[1] = pet
QuestKit.approach("b", hero)
assert(road.state == QuestKit.COMPLETED and players[0].gold == 600 and hero.xp == 4000, "visit turned in at the target giver")
assert(players[1].gold == 600 and friend.xp == 4000, "party member in window paid for the visit")
assert(sap.state == QuestKit.IDLE, "a turn-in uses the approach")
assert(QuestKit.giverMark("a") == nil, "source giver mark cleared after the visit")

QuestKit.approach("b", hero)
assert(sap.state == QuestKit.ACTIVE and sap.total == 3 and farm.state == QuestKit.IDLE, "collect quest started")
QuestKit.approach("b", hero)
assert(cull.state == QuestKit.ACTIVE and farm.state == QuestKit.IDLE, "one-shot rows start before a repeatable listed earlier")
assert(said("You have|r 0/3"), "collect progress shown when short")

rolls = {35, 36, 1}
QuestKit.onDeath({code = "n0G1", x = 5, y = 6}, hero)
QuestKit.onDeath({code = "n0G2"}, hero)
QuestKit.onDeath({code = "n0G2", hidden = true}, hero)
QuestKit.onDeath({code = "n001"}, hero)
assert(#created == 1 and created[1].code == "I0SV" and created[1].x == 5, "quest item drops at the chance, not from hidden or unlisted units")
assert(cull.state == QuestKit.DONE, "kill quest of the same type still counts")

hero.slots = {{code = "I0SV", charges = 1}}
pet.slots = {{code = "I0SV", charges = 0}}
local stack = {code = "I0SV", charges = 5}
pet.slots[2] = stack
rolls = {25}
players[0].gold = 0
QuestKit.approach("b", hero)
assert(sap.state == QuestKit.COMPLETED and cull.state == QuestKit.COMPLETED, "collect and kill quests turned in together")
assert(hero.slots[1] == nil and pet.slots[1] == nil and stack.charges == 4, "hero slots first, then the pet bag, 3 charges taken")
assert(players[0].gold == 101, "gold for both quests")
local drop = nil
for _, it in ipairs(created) do
	if it.code ~= "I0HT" then drop = it end
end
assert(drop.code == "I0A3" and bound[drop] == players[0], "roll 25 gives the third item, bound to the turning-in player")
assert(#given == 2 and given[1].unit == hero and given[2].unit == friend, "heroItem goes to every paid hero")
assert(given[1].item.code == "I0HT" and bound[given[1].item] == players[0] and bound[given[2].item] == players[1], "each bound to its own player")

farm.collectRow.count = 4
QuestKit.approach("b", hero)
assert(farm.state == QuestKit.ACTIVE and farm.total == 4, "repeatable collect started")
hero.slots = {{code = "I0GD", charges = 6}}
QuestKit.approach("b", hero)
assert(farm.state == QuestKit.IDLE and hero.slots[1].charges == 2, "collect without from takes ordinary items, repeatable resets")

local tithe = QuestKit.define(base{id = "tithe", giver = "a", objective = "Collect tithes", creep = "Tithes",
	collect = {item = "I0TT", count = 3, from = {"n0T1"}, chance = 12.5}})
local hunt = QuestKit.define(base{id = "hunt", giver = "a", objective = "Hunt", creep = "Boars", kill = {"n0H1"}, count = 2})
assert(tithe.collectRow.chance == 12.5, "a fractional drop chance is accepted")
assert(QuestKit.progressText(road, 0) == road.objective, "a visit has no count")
hero.slots, pet.slots, friend.slots = {{code = "I0TT", charges = 0}}, {}, {}
QuestKit.approach("a", hero)
assert(tithe.state == QuestKit.ACTIVE and tithe.item.text == "Collect tithes 1/3" and tithe.logText == tithe.item.text, "the log names the count and what the hero already carries")
QuestKit.approach("a", hero)
assert(hunt.state == QuestKit.ACTIVE and hunt.item.text == "Hunt 0/2", "a kill quest starts at 0/2 in the log")
created = {}
rolls = {12.5, 12.51}
QuestKit.onDeath({code = "n0T1"}, hero)
QuestKit.onDeath({code = "n0T1"}, hero)
assert(#created == 1 and created[1].code == "I0TT", "a roll of 12.5 drops at 12.5 %, 12.51 does not")
messages = {}
QuestKit.onDeath({code = "n0H1"}, hero)
assert(hunt.item.text == "Hunt 1/2" and said("You killed|r 1/2 Boars"), "each kill updates the log and the chat")
local firstItem = hunt.item
QuestKit.onDeath({code = "n0H1"}, hero)
assert(firstItem.text == "Hunt 2/2" and firstItem.completed and hunt.item.text == "Come back for your reward", "the finished objective keeps its count")
pet.slots = {{code = "I0TT", charges = 2}}
QuestKit.itemsChanged(players[0], FourCC("I0TT"), true)
assert(said("Tithes 3/3") and tithe.item.text == "Collect tithes 3/3", "a pickup shows hero plus pet bag in the chat and the log")
messages = {}
friend.slots = {{code = "I0TT", charges = 5}}
QuestKit.itemsChanged(players[1], FourCC("I0TT"), false)
assert(#messages == 0 and tithe.item.text == "Collect tithes 5/3", "a drop is silent; the shared log shows the most one hero carries")
QuestKit.itemsChanged(players[0], FourCC("I0GD"), true)
assert(#messages == 0, "an item no active quest collects is ignored")
friend.slots = {}

QuestKit.giver{id = "m", type = "h02B", x = 0, y = 0}
local first = QuestKit.define(base{id = "first", giver = "m", kill = {"n0F1"}, count = 1})
local second = QuestKit.define(base{id = "second", giver = "m", kill = {"n0F2"}, count = 1})
local bounty = QuestKit.define(base{id = "bounty", giver = "m", kill = {"n0F1"}, count = 1, repeatable = true, pass = {quest = {"first", "second"}}})
rejects(base{id = "e17", kill = {"n001"}, count = 1, pass = {quest = {}}}, "pass quest must be a quest id or a list of quest ids")
rejects(base{id = "e18", kill = {"n001"}, count = 1, pass = {quest = {"first", 3}}}, "pass quest must be a quest id or a list of quest ids")
assert(#QuestKit.unknownPasses() == 0, "a pass may list several quests")
QuestKit.define(base{id = "locked", giver = "m", kill = {"n001"}, count = 1, pass = {quest = {"first", "rep", "nope"}}})
local passes = QuestKit.unknownPasses()
assert(#passes == 2 and passes[1] == "locked -> rep (repeatable)" and passes[2] == "locked -> nope", "a pass naming a repeatable or a missing quest is reported")
QuestKit.get("locked").state = QuestKit.COMPLETED
QuestKit.approach("m", hero)
QuestKit.approach("m", hero)
assert(first.state == QuestKit.ACTIVE and second.state == QuestKit.ACTIVE, "both one-shots offered")
QuestKit.approach("m", hero)
assert(bounty.state == QuestKit.IDLE and QuestKit.giverMark("m") == "war3mapImported\\QuestYellow1_Portrait.mdx", "the repeatable waits for the one-shots")
QuestKit.onDeath({code = "n0F1"}, hero)
QuestKit.approach("m", hero)
QuestKit.approach("m", hero)
assert(first.state == QuestKit.COMPLETED and bounty.state == QuestKit.IDLE, "one of two passes is not enough")
QuestKit.onDeath({code = "n0F2"}, hero)
QuestKit.approach("m", hero)
assert(second.state == QuestKit.COMPLETED and QuestKit.giverMark("m") == "war3mapImported\\QuestYellow0.mdx", "both completed: the repeatable shows as available")
QuestKit.approach("m", hero)
assert(bounty.state == QuestKit.ACTIVE, "the repeatable is offered once every listed quest is completed")

local list = sap.rewardItems
assert(QuestKit.rollItem(list, function() return 0 end) == list[1], "roll 0 hits the first item")
assert(QuestKit.rollItem(list, function() return 10 end) == list[1], "roll at the chance hits")
assert(QuestKit.rollItem(list, function() return 10.01 end) == list[2], "next band")
assert(QuestKit.rollItem(list, function() return 30.01 end) == nil, "above the summed chances nothing")
assert(QuestKit.rollItem(nil, function() error("no roll") end) == nil, "no items, no roll")
local plan, held = QuestKit.takePlan({{typeId = 1, charges = 2}, {typeId = 2, charges = 9}, {typeId = 1, charges = 0}}, 1, 4)
assert(plan == nil and held == 3, "short plan")
plan = QuestKit.takePlan({{typeId = 1, charges = 2}, {typeId = 1, charges = 5}}, 1, 4)
assert(#plan == 2 and plan[1].remove and plan[2].take == 2 and not plan[2].remove, "partial stack kept")
print("QUEST_KIT_OK")

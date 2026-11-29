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
function AddHeroXP(u, xp) u.xp = (u.xp or 0) + xp end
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
print("QUEST_KIT_OK")

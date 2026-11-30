local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end

bj_MAX_PLAYERS = 24
bj_MAX_INVENTORY = 6
udg_HeroPlayer = {}
udg_Pet = {}

local players = {}
for i = 0, 23 do
	players[i] = {id = i}
end
function Player(i) return players[i] end
function GetPlayerId(p) return p.id end
function GetConvertedPlayerId(p) return p.id + 1 end
function GetOwningPlayer(u) return u.owner end
function GetUnitTypeId(u) return FourCC(u.code) end
function GetUnitX(u) return u.x or 0 end
function GetUnitY(u) return u.y or 0 end
function IsUnitHidden(u) return u.hidden == true end
function UnitAlive(u) return not u.dead end
function GetObjectName() return "Mentor" end
function GetLocalPlayer() return players[0] end

local messages = {}
function DisplayTimedTextToPlayer(p, _, _, _, text) messages[#messages + 1] = {player = p, text = text} end
local function said(player, pattern)
	for i = 1, #messages do
		if messages[i].player == player and messages[i].text:find(pattern, 1, true) then
			return true
		end
	end
	return false
end

local logs = {}
function CreateQuest() local q = {items = {}}; logs[#logs + 1] = q; return q end
function DestroyQuest(q) q.destroyed = true end
function QuestSetTitle(q, t) q.title = t end
function QuestSetDescription() end
function QuestSetIconPath() end
function QuestSetRequired() end
function QuestSetDiscovered() end
function QuestSetEnabled(q, v) q.enabled = v end
function QuestSetCompleted(q, v) q.completed = v end
function QuestCreateItem(q) local it = {}; q.items[#q.items + 1] = it; return it end
function QuestItemSetDescription(it, d) it.text = d end
function QuestItemSetCompleted(it, v) it.completed = v end
function FlashQuestDialogButton() end
function UnitItemInSlot(u, slot) return u.slots and u.slots[slot + 1] end
function GetItemTypeId(it) return FourCC(it.code) end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, n) it.charges = n end
function RemoveItem(it)
	it.removed = true
	for _, u in ipairs({udg_HeroPlayer[1], udg_Pet[1]}) do
		for s = 1, 6 do
			if u and u.slots and u.slots[s] == it then
				u.slots[s] = nil
			end
		end
	end
end

local function row(id, tier, extra)
	local r = {id = id, tier = tier, mentorId = FourCC("h2M1")}
	for k, v in pairs(extra or {}) do
		r[k] = v
	end
	return r
end
local own = function() return "own" end
Professions = {list = {row("berserk", 1), row("rider", 2), row("sorcerer", 2), row("custom", 2, {questDone = own}), row("tier3_probe", 3)}}

dofile(root .. "/src/quests/quest_kit.lua")
dofile(root .. "/src/quests/tier2_transition.lua")

local ALL = {"fallen", "defender", "paladin", "overlord", "warcrafter", "seer", "rider", "soul_warden", "keeper", "sorcerer",
	"herald", "prophet", "sniper", "damned"}
assert(#Tier2Quests.list == #ALL, "one quest per tier-2 profession")
for _, id in ipairs(ALL) do
	local quest = Tier2Quests.get(id)
	assert(quest ~= nil, "quest for " .. id)
	assert(#quest.startText <= 280 and #quest.endText <= 280, id .. ": a line over 280 characters")
	assert(not quest.startText:find("%-") and not quest.endText:find("%-"), id .. ": no dashes in dialogue")
	for i, o in ipairs(quest.objectives) do
		assert(o.count >= 1 and o.label ~= "", id .. " objective " .. i)
	end
end

local list = Professions.list
assert(list[1].questDone == nil, "tier-1 row not gated")
assert(type(list[2].questDone) == "function" and type(list[3].questDone) == "function", "tier-2 rows gated at load")
assert(list[4].questDone == own, "a row's own questDone kept")
assert(type(list[5].questDone) == "function", "higher tiers gated too")
assert(Tier2Quests.install({row("rider", 2)}) == 1, "install counts gated rows")

local ok, err = pcall(Tier2Quests.compile, {{id = "x", name = "X", icon = "", startText = "", endText = "", objectives = {{kill = {"n001"}, count = 0, label = "L"}}}})
assert(not ok and tostring(err):find("count must be a positive integer", 1, true), "bad count rejected")
ok, err = pcall(Tier2Quests.compile, {{id = "x", name = "X", icon = "", startText = "", endText = "", objectives = {{kill = {"n001"}, collect = "I001", count = 1, label = "L"}}}})
assert(not ok and tostring(err):find("exactly one of kill, collect", 1, true), "two objective kinds rejected")
ok, err = pcall(Tier2Quests.compile, {{id = "x", name = "X", icon = "", startText = "", endText = "", objectives = {{kill = {"n001"}, count = 1, label = "L", chance = 5}}}})
assert(not ok and tostring(err):find("unknown field chance", 1, true), "unknown objective field rejected")
ok, err = pcall(Tier2Quests.compile, {{id = "x", name = "X", icon = "", startText = "", endText = "", objectives = {}}})
assert(not ok and tostring(err):find("non-empty list", 1, true), "empty objectives rejected")

local P, P2 = players[0], players[1]
local hero = {code = "H00H", owner = P, x = 0, y = 0, slots = {}}
local friend = {code = "H00B", owner = P2, x = 1000, y = 0, slots = {}}
udg_HeroPlayer[1], udg_HeroPlayer[2] = hero, friend
udg_Pet[1] = {code = "U002", owner = P, slots = {}}
local sorcerer, rider = list[3], list[2]

assert(sorcerer.questDone(hero) == false, "first visit refuses")
local record = Tier2Quests.record(P, "sorcerer")
assert(record ~= nil and not record.completed and said(P, "New Quest") and said(P, "Wild Energy"), "first visit starts the quest")
assert(logs[1].enabled == true and #logs[1].items == 1, "log entry shown to the owner with one objective")
assert(sorcerer.questDone(hero) == false and #logs == 1, "second visit does not restart")
assert(said(P, "(0/50)"), "progress line on a visit")

local sowuh = {code = "n006", x = 100, y = 0}
for _ = 1, 48 do
	Tier2Quests.onDeath(sowuh, nil)
end
Tier2Quests.onDeath({code = "n003", x = 100, y = 0}, nil)
assert(record.progress.counts[1] == 49, "Sowuh and Wild Owl deaths near the hero count without a killer")
Tier2Quests.onDeath({code = "n006", x = 5000, y = 0}, nil)
Tier2Quests.onDeath({code = "n006", x = 100, y = 0, hidden = true}, nil)
Tier2Quests.onDeath({code = "n001", x = 100, y = 0}, nil)
assert(record.progress.counts[1] == 49, "far, hidden and other types do not count")
assert(Tier2Quests.record(P2, "sorcerer") == nil, "a friend without the quest gets nothing")
Tier2Quests.onDeath({code = "n006", x = 5000, y = 0}, {owner = P})
assert(record.progress.counts[1] == 50 and logs[1].items[1].completed, "the player's own kill counts anywhere")
Tier2Quests.onDeath(sowuh, nil)
assert(record.progress.counts[1] == 50, "capped at the count")
assert(said(P, "Return to your mentor"), "return hint")
assert(sorcerer.questDone(hero) == true and record.completed and logs[1].completed, "turn-in at the mentor opens the swap")
assert(sorcerer.questDone(hero) == true, "stays open")

hero.dead = true
assert(rider.questDone(friend) == false, "friend starts the rider quest")
Tier2Quests.onDeath({code = "nsw3", x = 900, y = 0}, nil)
assert(Tier2Quests.record(P2, "rider").progress.counts[1] == 1, "party member near the boss gets the kill")
assert(rider.questDone(friend) == true, "rider done")
hero.dead = false

local keeper = row("keeper", 2)
Tier2Quests.install({keeper})
assert(keeper.questDone(hero) == false, "keeper quest started")
local stack = {code = "I03I", charges = 4}
hero.slots = {{code = "I03I", charges = 3}}
udg_Pet[1].slots = {stack}
assert(keeper.questDone(hero) == false and stack.charges == 4 and hero.slots[1].charges == 3, "short: nothing taken")
stack.charges = 8
assert(keeper.questDone(hero) == true, "collect handed in and the quest finished on the same visit")
assert(hero.slots[1] == nil and stack.charges == 1 and said(P, "Handed in"), "hero slots first, then the pet bag")

local warcrafter = row("warcrafter", 2)
Tier2Quests.install({warcrafter})
Tier2Quests.complete(P, "warcrafter")
assert(warcrafter.questDone(hero) == true, "bypass opens the gate without starting")
Tier2Quests.reset(P, "warcrafter")
assert(Tier2Quests.record(P, "warcrafter") == nil and warcrafter.questDone(hero) == false, "reset starts over")

local paladin = row("paladin", 2)
Tier2Quests.install({paladin})
assert(paladin.questDone(hero) == false, "paladin started")
local pal = Tier2Quests.record(P, "paladin")
Tier2Quests.onDeath({code = "ndmu", x = 0, y = 0}, nil)
Tier2Quests.onDeath({code = "ngh2", x = 0, y = 0}, nil)
assert(pal.progress.counts[1] == 1 and pal.progress.counts[2] == 1, "objectives tracked at once")
local damned = row("damned", 2)
Tier2Quests.install({damned})
damned.questDone(hero)
Tier2Quests.onDeath({code = "ngh2", x = 0, y = 0}, nil)
assert(pal.progress.counts[1] == 2 and Tier2Quests.record(P, "damned").progress.counts[1] == 1, "one death counts for every open quest of the player")

local unknownRow = row("not_designed", 2)
Tier2Quests.install({unknownRow})
assert(unknownRow.questDone(hero) == false, "a row without a quest is refused")

local probed = {}
local unknown = Tier2Quests.unknownItems(function(typeId)
	probed[#probed + 1] = typeId
	return typeId ~= FourCC("I032")
end)
assert(#probed == 3 and #unknown == 1 and unknown[1] == "I032", "collect items probed")

local progress = QuestKit.newProgress(QuestKit.compileObjectives({{collect = "I001", count = 2, label = "A"}, {collect = "I001", count = 2, label = "B"}}, "t"))
local plans, handed = QuestKit.handInObjectives(QuestKit.compileObjectives({{collect = "I001", count = 2, label = "A"}, {collect = "I001", count = 2, label = "B"}}, "t"), progress, {{typeId = FourCC("I001"), charges = 3}})
assert(#handed == 1 and #plans == 1 and plans[1].take == 2, "one stack does not pay two objectives")
print("TIER2_QUESTS_OK")

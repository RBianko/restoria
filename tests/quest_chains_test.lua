local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end

PLAYER_SLOT_STATE_PLAYING = 1
PLAYER_STATE_RESOURCE_GOLD = 1
bj_QUESTMESSAGE_UPDATED = 1
bj_QUESTMESSAGE_DISCOVERED = 2
bj_GATEOPERATION_CLOSE = 0
bj_GATEOPERATION_OPEN = 1
bj_MAX_INVENTORY = 6
UNIT_TYPE_HERO = 1
udg_PlayersCount = 1
udg_HeroPlayer = {}
udg_Pet = {}
udg_Quest_Index = setmetatable({}, {__index = function(_, n) return n * 100 end})
udg_Quest_Part = setmetatable({}, {__index = function() return 0 end})
udg_Quest = {}

local players = {}
for i = 0, 6 do
	players[i] = {id = i, gold = 0, playing = i < 1}
end
function Player(i) return players[i] end
function GetPlayerSlotState(p) return p.playing and PLAYER_SLOT_STATE_PLAYING or 0 end
function GetPlayerState(p) return p.gold end
function SetPlayerState(p, _, v) p.gold = v end
function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id + 1 end
function GetUnitTypeId(u) return FourCC(u.code) end
function GetHeroLevel(u) return u.level end
ExpGold = {reward = function(u, xp) u.xp = (u.xp or 0) + xp end}
function GetPlayersAll() return "all" end
function IsQuestCompleted(q) return q.completed == true end

local messages = {}
local function note(text) messages[#messages + 1] = text end
function QuestMessageBJ(_, _, text) note(text) end
function QuestMessageAllies(_, _, text) note(text) end
function DisplayTextToAllies(_, text) note(text) end
function DisplayTextToForce(_, text) note(text) end
function DisplayTimedTextToForce(_, _, text) note(text) end
function QuestPlayerForce(p) return p end
local function said(pattern)
	for i = 1, #messages do
		if messages[i]:find(pattern, 1, true) then
			return true
		end
	end
	return false
end

function CreateQuest() return {items = {}} end
function DestroyQuest() end
function QuestSetTitle() end
function QuestSetDescription() end
function QuestSetIconPath() end
function QuestSetRequired() end
function QuestSetDiscovered() end
function QuestSetCompleted(q, v) q.completed = v end
function QuestCreateItem(q) local it = {}; q.items[#q.items + 1] = it; return it end
function QuestItemSetDescription(it, d) it.text = d end
function QuestItemSetCompleted(it, v) it.completed = v end
function FlashQuestDialogButton() end
function AddSpecialEffectTarget(model) return {model = model} end
function DestroyEffect() end

function UnitItemInSlot(u, slot) local it = u.slots and u.slots[slot]; return it and not it.removed and it or nil end
function GetItemTypeId(it) return FourCC(it.code) end
function GetItemCharges(it) return it.charges or 0 end
function SetItemCharges(it, n) it.charges = n end
function RemoveItem(it) it.removed = true end
local function item(code) return {code = code, charges = 0} end
local function holds(u, code)
	for slot = 0, 5 do
		local it = u.slots and u.slots[slot]
		if it and not it.removed and it.code == code then
			return true
		end
	end
	return false
end

local destructables = {}
local gateCalls = {}
function Rect(x1, y1, x2, y2) return {x1, y1, x2, y2} end
function RemoveRect() end
local enumerated
function EnumDestructablesInRect(r, _, fn)
	for _, d in ipairs(destructables) do
		if d.x >= r[1] and d.x <= r[3] and d.y >= r[2] and d.y <= r[4] then
			enumerated = d
			fn()
		end
	end
end
function GetEnumDestructable() return enumerated end
function GetDestructableTypeId(d) return FourCC(d.code) end
function SetDestructableInvulnerable(d, v) d.invulnerable = v end
function ModifyGateBJ(op, d)
	d.open = op == bj_GATEOPERATION_OPEN
	gateCalls[#gateCalls + 1] = d.code
end

local buttons = {}
function DialogClear(d) buttons[d] = {} end
function DialogSetMessage() end
local lastButton
function DialogAddButton(d, text) lastButton = {text = text}; table.insert(buttons[d], text); return lastButton end
function DialogAddButtonBJ(d, text) DialogAddButton(d, text) end
function GetLastCreatedButtonBJ() return lastButton end
udg_TeleportDT = {"d1", "d2", "d3", "d4", "d5"}
udg_TeleportDbT1, udg_TeleportDbT2, udg_TeleportDbT3, udg_TeleportDbT4 = {}, {}, {}, {}
gg_rct_TP_deadlyWay = {}

dofile(root .. "/src/world/world_zones.lua")
dofile(root .. "/src/quests/chain.lua")
dofile(root .. "/src/quests/quest_kit.lua")
dofile(root .. "/src/systems/teleport.lua")

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function has(list, text)
	for _, t in ipairs(list) do
		if t == text then
			return true
		end
	end
	return false
end

-- Gates and teleport buttons
for _, def in ipairs(Chain.GATES) do
	check(WorldZones.get(def.zone) ~= nil, def.zone .. " is a world zone")
end
destructables = {
	{code = "LTg3", x = -9920, y = -5504},
	{code = "ITg2", x = -12832, y = -7904},
	{code = "LTg3", x = 0, y = 0},
}
local okInit, initErr = pcall(Chain.init)
check(not okInit and tostring(initErr):find("DTg3", 1, true) and not tostring(initErr):find("LTg3", 1, true), "a missing gate is reported by type: " .. tostring(initErr))
check(Chain.gate("bandit_camps") == destructables[1] and destructables[1].invulnerable and not destructables[1].open, "gate found by type and spot, invulnerable and closed")
check(not Chain.isOpen("bandit_camps") and not Chain.isOpen("frozen_valley") and not Chain.isOpen("the_deadly_way"), "every zone starts closed")

Trig_Teleport_InitActions()
check(not has(buttons.d2, "Bandit Camps (30th level)") and not has(buttons.d2, ICY_HILLS_BUTTON) and not has(buttons.d2, DEADLY_WAY_BUTTON), "Middlestone shows no zone button while the gates are shut")
check(udg_TeleportDbT2[1] == nil and udg_TeleportDbT2[3] == nil and udg_TeleportDbT2[4] == nil and udg_TeleportDbT2[2] ~= nil, "closed zone buttons are cleared, the town button stays")
check(not has(buttons.d4, DEADLY_WAY_BUTTON) and not has(buttons.d5, ICY_HILLS_BUTTON), "Icy Hills and Deadway Camp dialogs follow the gates")

check(Chain.open("bandit_camps") and destructables[1].open and not destructables[1].invulnerable, "opening the zone opens its gate")
check(said("The gate to Bandit Camps is open."), "gate message")
check(has(buttons.d2, "Bandit Camps (30th level)") and udg_TeleportDbT2[1] ~= nil and not has(buttons.d2, ICY_HILLS_BUTTON), "the Bandit Camps button appears with its gate only")
check(not Chain.open("bandit_camps"), "a zone opens once")

Chain.open("frozen_valley")
check(has(buttons.d2, ICY_HILLS_BUTTON) and has(buttons.d5, ICY_HILLS_BUTTON) and udg_TeleportDbT5[2] ~= nil, "Frozen Valley buttons in Middlestone and Deadway Camp")
Chain.open("the_deadly_way")
check(has(buttons.d2, DEADLY_WAY_BUTTON) and has(buttons.d4, DEADLY_WAY_BUTTON), "Deadly Way buttons in Middlestone and Icy Hills")
check(#gateCalls >= 3, "the missing Deadly Way gate does not stop the zone from opening")

Chain.close("bandit_camps")
check(not Chain.isOpen("bandit_camps") and not destructables[1].open and destructables[1].invulnerable and udg_TeleportDbT2[1] == nil, "close shuts the gate and drops the button")

-- Passes, zones and trophies on QuestKit rows
QuestKit.giver{id = "king", type = "h02A", x = 0, y = 0}
QuestKit.giver{id = "noah", type = "h02B", x = 0, y = 0}
local accepted = {}
QuestKit.define{id = "open", giver = "king", name = "Open", tag = "Part 1", objective = "", icon = "", creep = "", kill = {"nboz"}, count = 1,
	minLevel = 25, level = 35, acceptAbove = true, gold = 10, exp = 10, startText = "open start", endText = "open end",
	pass = {legacy = 9, trophy = "I580"}, onAccept = function(q) accepted[#accepted + 1] = q.id; Chain.open("bandit_camps") end}
QuestKit.define{id = "boss", giver = "king", name = "Boss", tag = "Raid", objective = "", icon = "", creep = "", kill = {"n000"}, count = 1,
	minLevel = 25, level = 35, acceptAbove = true, gold = 20, exp = 10, startText = "boss start", endText = "boss end", pass = {quest = "open"}}
QuestKit.define{id = "mob", giver = "noah", name = "Mob", tag = "Repeatable", objective = "", icon = "", creep = "", kill = {"n00J"}, count = 2,
	minLevel = 25, level = 35, repeatable = true, zone = "bandit_camps", gold = 5, exp = 5, startText = "mob start", endText = "mob end"}
check(#QuestKit.unknownPasses() == 0, "passes resolve")
QuestKit.define{id = "dangling", giver = "noah", name = "X", tag = "", objective = "", icon = "", creep = "", kill = {"n00J"}, count = 1, level = 35, gold = 0, exp = 0,
	startText = "", endText = "", pass = {quest = "nope"}}
check(QuestKit.unknownPasses()[1] == "dangling -> nope", "a pass naming an unknown quest is reported")
local function rejects(row, pattern)
	local ok, message = pcall(QuestKit.define, row)
	check(not ok and tostring(message):find(pattern, 1, true), "rejected (" .. pattern .. "): " .. tostring(message))
end
local function row(fields)
	local r = {giver = "noah", name = "X", tag = "", objective = "", icon = "", creep = "", kill = {"n00J"}, count = 1, level = 35, gold = 0, exp = 0, startText = "", endText = ""}
	for k, v in pairs(fields) do
		r[k] = v
	end
	return r
end
rejects(row{id = "p1", pass = {quest = "open", legacy = 9}}, "exactly one of quest, legacy")
rejects(row{id = "p2", pass = {quest = "open", stage = 3}}, "unknown pass field stage")
rejects(row{id = "p3", pass = {legacy = 9, trophy = "trophy"}}, "is not an item rawcode")
rejects(row{id = "p4", acceptAbove = 1}, "acceptAbove must be true")

local hero = {code = "H001", level = 30, owner = players[0], slots = {}}
udg_HeroPlayer[1] = hero
local open, boss, mob = QuestKit.get("open"), QuestKit.get("boss"), QuestKit.get("mob")
check(QuestKit.giverMark("king") == nil and QuestKit.giverMark("noah") == nil, "no marks before the pass and the gate")

messages = {}
QuestKit.approach("noah", hero)
check(mob.state == QuestKit.IDLE and said("The road to Bandit Camps is closed. King Alred knows the way."), "a mob quest waits for its zone")
QuestKit.approach("king", hero)
check(open.state == QuestKit.IDLE and #accepted == 0, "no pass, no quest")

hero.slots[0] = item("I580")
QuestKit.approach("king", hero)
check(open.state == QuestKit.ACTIVE and hero.slots[0].removed, "the trophy is the pass and is used up")
check(accepted[1] == "open" and Chain.isOpen("bandit_camps"), "accepting the opening quest opens the zone")
check(QuestKit.giverMark("noah") == "war3mapImported\\QuestYellow0.mdx", "opening the zone refreshes the mob giver's mark")
QuestKit.approach("noah", hero)
check(mob.state == QuestKit.ACTIVE, "the mob quest is offered once the zone is open")

QuestKit.onDeath({code = "nboz"}, hero)
QuestKit.approach("king", hero)
check(open.state == QuestKit.COMPLETED and boss.state == QuestKit.IDLE, "turn-in and start never share one approach")
hero.level = 50
QuestKit.approach("king", hero)
check(boss.state == QuestKit.ACTIVE, "a chain row accepts heroes above its window")
QuestKit.onDeath({code = "n000"}, hero)
local gold = players[0].gold
messages = {}
QuestKit.approach("king", hero)
check(boss.state == QuestKit.COMPLETED and players[0].gold == gold and said("no reward"), "above the window: accepted, not paid")

-- A trophy is kept when the pass is already met by the completed quest.
udg_Quest[900] = {completed = true}
open.state = QuestKit.IDLE
hero.level = 30
hero.slots[1] = item("I580")
QuestKit.approach("king", hero)
check(open.state == QuestKit.ACTIVE and not hero.slots[1].removed, "a trophy not needed is kept")
check(#accepted == 2, "onAccept runs on every accept")

-- A trophy in the pet's open bag counts.
open.state = QuestKit.IDLE
udg_Quest[900] = nil
hero.slots[1] = nil
local pet = {slots = {[2] = item("I580")}}
udg_Pet[1] = pet
QuestKit.approach("king", hero)
check(open.state == QuestKit.ACTIVE and pet.slots[2].removed, "the pet's trophy counts and is used up")
udg_Pet[1] = nil

-- Repeatable mob quests open by level window only.
mob.state = QuestKit.IDLE
hero.level = 24
messages = {}
QuestKit.approach("noah", hero)
check(mob.state == QuestKit.IDLE and said("outside this quest's range"), "below the window")
hero.level = 36
QuestKit.approach("noah", hero)
check(mob.state == QuestKit.IDLE, "a repeatable does not accept above its window")
hero.level = 30
QuestKit.approach("noah", hero)
check(mob.state == QuestKit.ACTIVE, "inside the window, no trophy needed")

-- Trophy drop condition: the boss quest and the quest the trophy opens are both idle.
QuestKit.define{id = "cronk", giver = "noah", name = "C", tag = "", objective = "", icon = "", creep = "", kill = {"nsw3"}, count = 1, level = 45, gold = 0, exp = 0, startText = "", endText = ""}
QuestKit.define{id = "balar", giver = "noah", name = "B", tag = "", objective = "", icon = "", creep = "", kill = {"nfov"}, count = 1, level = 45, gold = 0, exp = 0,
	startText = "", endText = "", pass = Chain.pass("cronk")}
local cronk, balar = QuestKit.get("cronk"), QuestKit.get("balar")
check(balar.pass.quest == "cronk" and balar.pass.trophy == "I583", "the Balar row's pass is the Cronk step")
check(Chain.trophyDrops("cronk"), "both idle: the trophy drops")
cronk.state = QuestKit.ACTIVE
check(not Chain.trophyDrops("cronk"), "boss quest taken: no trophy")
cronk.state = QuestKit.COMPLETED
check(not Chain.trophyDrops("cronk"), "boss quest done: no trophy")
cronk.state, balar.state = QuestKit.IDLE, QuestKit.ACTIVE
check(not Chain.trophyDrops("cronk"), "the next quest already taken: no trophy")
balar.state = QuestKit.IDLE
check(not Chain.trophyDrops("askara") and not Chain.trophyDrops("balar"), "a step whose quest rows are missing drops nothing")
check(Chain.trophyDrops("wolfern"), "legacy steps read the GUI quest parts")
udg_Quest_Part[400] = 1
check(not Chain.trophyDrops("wolfern"), "Wild Forest taken: no Wolfern trophy")
udg_Quest_Part[400] = nil
local trophies = {}
for _, step in ipairs(Chain.STEPS) do
	check(not trophies[step.trophy], step.id .. ": one trophy per step")
	trophies[step.trophy] = true
end

-- Production rows
dofile(root .. "/src/quests/quest_kit.lua")
dofile(root .. "/src/quests/frozen_valley.lua")
dofile(root .. "/src/quests/bandit_camps.lua")
dofile(root .. "/src/quests/deadly_way.lua")
dofile(root .. "/src/quests/middlestone.lua")
check(#QuestKit.unknownPasses() == 0, "every pass names a defined quest: " .. table.concat(QuestKit.unknownPasses(), ", "))

local function rowOf(id)
	local q = QuestKit.get(id)
	check(q ~= nil, id .. " is defined")
	return q
end
local function window(id, from, to)
	local q = rowOf(id)
	check(q.minLevel == from and q.level == to, id .. ": window " .. from .. "-" .. to .. ", got " .. q.minLevel .. "-" .. q.level)
end
local function plainLines(q)
	for _, text in ipairs({q.startText, q.endText}) do
		local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		check(#plain <= 280, q.id .. ": a line is " .. #plain .. " characters")
		check(not plain:find("%-%-") and not plain:find(" %- "), q.id .. ": no dashes")
	end
end

local BANDITS = {
	{id = "bc_orders", giver = "king_alred", from = 25, to = 35, chain = true},
	{id = "bc_cospar", giver = "king_alred", from = 25, to = 35, chain = true},
	{id = "fv_road", giver = "king_alred", from = 33, to = 45, chain = true},
	{id = "bc_draenei", giver = "prince_noah", from = 25, to = 35, zone = "bandit_camps"},
	{id = "bc_wanted", giver = "prince_noah", from = 25, to = 35, zone = "bandit_camps"},
	{id = "bc_road", giver = "prince_noah", from = 25, to = 35, zone = "bandit_camps", repeatable = true, after = "bc_draenei,bc_wanted"},
	{id = "bc_goods", giver = "erida", from = 25, to = 35, zone = "bandit_camps"},
	{id = "bc_burgal", giver = "erida", from = 27, to = 35, zone = "bandit_camps", repeatable = true, after = "bc_goods"},
	{id = "bc_powder", giver = "erida", from = 25, to = 35, zone = "bandit_camps", repeatable = true, after = "bc_goods"},
}
for _, spec in ipairs(BANDITS) do
	local q = rowOf(spec.id)
	window(spec.id, spec.from, spec.to)
	check(q.giverDef.id == spec.giver, spec.id .. ": given by " .. spec.giver)
	check(q.zone == spec.zone, spec.id .. ": zone")
	check((q.repeatable == true) == (spec.repeatable == true), spec.id .. ": repeatable")
	check((q.acceptAbove == true) == (spec.chain == true), spec.id .. ": only chain rows accept above the window")
	check((q.pass ~= nil) == (spec.chain == true or spec.after ~= nil), spec.id .. ": pass")
	if spec.after then
		check(table.concat(q.passQuests, ",") == spec.after and q.pass.trophy == nil, spec.id .. ": offered after " .. spec.after)
	end
	plainLines(q)
end
check(rowOf("bc_orders").pass.legacy == 9 and rowOf("bc_orders").pass.trophy == "I580", "Sealed Orders opens after Battle Plans or with the Noaru trophy")
check(rowOf("bc_cospar").pass.quest == "bc_orders" and rowOf("bc_cospar").pass.trophy == nil, "The Bandit Lord follows Sealed Orders")
check(rowOf("fv_road").pass.quest == "bc_cospar" and rowOf("fv_road").pass.trophy == "I581", "The Frozen Road opens after Cospar or with his trophy")
check(rowOf("fv_road").visit == "frozen_valley", "The Frozen Road hands the group to the Dark Wizard")
check(rowOf("bc_orders").collectRow.code == "I585" and rowOf("bc_goods").collectRow.code == "I586", "bandit quest items")
local function rolled(id, r)
	local won = QuestKit.rollItem(rowOf(id).rewardItems, function() return r end)
	return won and won.code
end
check(rolled("bc_cospar", 0) == "I588" and rolled("bc_cospar", 15) == "I589" and rolled("bc_cospar", 30) == "I58A" and rolled("bc_cospar", 30.01) == nil,
	"The Bandit Lord rolls the Bulwark, the Dirk and the Orb at 10 % each")
check(rolled("bc_draenei", 15) == "I58B" and rolled("bc_wanted", 15) == "I58C" and rolled("bc_goods", 15) == "I58D" and rolled("bc_goods", 15.01) == nil,
	"Vestments, Gloves and Hauberk at 15 %")
check(rowOf("bc_orders").rewardItems == nil and rowOf("bc_road").rewardItems == nil and rowOf("bc_powder").rewardItems == nil, "the other bandit rows roll nothing")
local powder = rowOf("bc_powder").collectRow
check(powder.code == "I587" and powder.count == 15 and powder.chance == 37.5 and powder.from[FourCC("n00J")] and powder.from[FourCC("n00K")], "Powder Run: 15 Black Powder from Bandits and Burgals at 37.5 %")
check(rowOf("bc_orders").collectRow.chance == 12.5 and rowOf("bc_goods").collectRow.chance == 17.5, "Sealed Orders drop at 12.5 %, Stolen Goods at 17.5 %")
check(not rowOf("bc_powder").perPlayer and rowOf("bc_powder").gold == 600 and rowOf("bc_powder").exp == 1800, "Powder Run reward")

local opens = {}
local realOpen = Chain.open
Chain.open = function(zone) opens[#opens + 1] = zone end
rowOf("bc_orders").onAccept(rowOf("bc_orders"))
rowOf("fv_road").onAccept(rowOf("fv_road"))
Chain.open = realOpen
check(opens[1] == "bandit_camps" and opens[2] == "frozen_valley", "the opening quests open their zones")

local FROZEN = {
	{id = "askara", giver = "frozen_valley", from = 25, to = 45, pass = "fv_road"},
	{id = "cronk", giver = "frozen_valley", from = 25, to = 45, pass = "askara", trophy = "I582"},
	{id = "balar", giver = "frozen_valley", from = 25, to = 45, pass = "cronk", trophy = "I583"},
	{id = "fv_ghosts", giver = "fv_spirits", from = 35, to = 45, zone = "frozen_valley"},
	{id = "fv_guardians", giver = "fv_watch", from = 37, to = 45, zone = "frozen_valley"},
}
for _, spec in ipairs(FROZEN) do
	local q = rowOf(spec.id)
	window(spec.id, spec.from, spec.to)
	check(q.giverDef.id == spec.giver, spec.id .. ": given by " .. spec.giver)
	check(q.zone == spec.zone, spec.id .. ": zone")
	if spec.pass then
		check(q.pass.quest == spec.pass and q.pass.trophy == spec.trophy and q.acceptAbove, spec.id .. ": chain pass")
	else
		check(q.pass == nil and q.repeatable, spec.id .. ": a repeatable needs no pass")
	end
	plainLines(q)
end

local DEADLY = {
	{id = "dw_road", pass = "balar", trophy = "I584"},
	{id = "dw_bones", pass = "dw_road"},
	{id = "dw_choir", pass = "dw_bones"},
	{id = "dw_sap", pass = "dw_choir"},
	{id = "dw_grif", pass = "dw_sap"},
	{id = "dw_skeletons", zone = "the_deadly_way"},
	{id = "dw_carrion", zone = "the_deadly_way"},
	{id = "dw_dust", zone = "the_deadly_way"},
}
for _, spec in ipairs(DEADLY) do
	local q = rowOf(spec.id)
	window(spec.id, 45, 55)
	check(q.zone == spec.zone, spec.id .. ": zone")
	if spec.pass then
		check(q.pass.quest == spec.pass and q.pass.trophy == spec.trophy and q.acceptAbove and not q.repeatable, spec.id .. ": chain pass")
	else
		check(q.pass == nil and q.repeatable, spec.id .. ": a repeatable needs no pass")
	end
end
opens = {}
Chain.open = function(zone) opens[#opens + 1] = zone end
rowOf("dw_road").onAccept(rowOf("dw_road"))
Chain.open = realOpen
check(opens[1] == "the_deadly_way", "The Deadly Way quest opens its zone")

local MIDDLESTONE = {
	{id = "spider_venom", giver = "priestess", from = 10, to = 20, kill = "n00D", count = 3, gold = 450, exp = 1200, roll = 58.35},
	{id = "sowuh_energy", giver = "rilai", from = 15, to = 27, kill = "n006", count = 5, gold = 650, exp = 2500, roll = 70.02},
	{id = "owl_rage", giver = "garr", from = 15, to = 27, kill = "n003", count = 8, gold = 650, exp = 2500, roll = 70.02},
}
for _, spec in ipairs(MIDDLESTONE) do
	local q = rowOf(spec.id)
	window(spec.id, spec.from, spec.to)
	check(q.giverDef.id == spec.giver, spec.id .. ": given by " .. spec.giver)
	check(q.pass == nil and q.zone == nil and not q.acceptAbove, spec.id .. ": no pass, no trophy, no zone")
	check(q.repeatable and q.perPlayer and q.count == spec.count and #q.kill == 1 and q.kill[1] == spec.kill, spec.id .. ": repeatable kill " .. spec.count .. " + N")
	check(q.gold == spec.gold and q.exp == spec.exp, spec.id .. ": reward")
	local sum = 0
	for _, entry in ipairs(q.rewardItems) do
		sum = sum + entry.chance
	end
	check(math.abs(sum - spec.roll) < 0.001, spec.id .. ": item roll keeps the legacy 70 % over six slots, got " .. sum)
	plainLines(q)
end

function CreateItem(typeId, x, y) return {typeId = typeId, x = x, y = y} end
local bound = {}
Items = {bind = function(it, p) bound[#bound + 1] = {item = it, owner = p} end}
function GetUnitX(u) return u.x or 0 end
function GetUnitY(u) return u.y or 0 end
QuestKit.random = function() return 101 end
local venom = rowOf("spider_venom")
local hunter = {code = "H001", level = 9, owner = players[0], slots = {}}
udg_HeroPlayer[1] = hunter
messages = {}
QuestKit.approach("priestess", hunter)
check(venom.state == QuestKit.IDLE and said("outside this quest's range"), "Spider Venom refuses a level 9 hero")
hunter.level = 21
QuestKit.approach("priestess", hunter)
check(venom.state == QuestKit.IDLE, "Spider Venom refuses a level 21 hero")
check(QuestKit.giverMark("priestess") == "war3mapImported\\QuestYellow0.mdx", "the Priestess shows an available mark with no Amatista quest taken")
hunter.level = 10
QuestKit.approach("priestess", hunter)
check(venom.state == QuestKit.ACTIVE and venom.total == 4, "Spider Venom taken at 10 with no Amatista quest, 3 + 1 spiders")
for _ = 1, 4 do
	QuestKit.onDeath({code = "n00D"}, hunter)
end
check(venom.state == QuestKit.DONE, "four spiders finish it")
gold = players[0].gold
QuestKit.random = function() return 0 end
QuestKit.approach("priestess", hunter)
check(venom.state == QuestKit.IDLE and players[0].gold == gold + 450 and hunter.xp >= 1200, "turned in, paid, back to idle")
check(#bound == 1 and bound[1].item.typeId == FourCC("I02E") and bound[1].owner == players[0], "a roll of 0 gives the first legacy reward, bound to the hero's player")
QuestKit.approach("priestess", hunter)
check(venom.state == QuestKit.ACTIVE and venom.kills == 0, "taken again on the next approach")
QuestKit.random = function() return 101 end
local energy = rowOf("sowuh_energy")
hunter.level = 28
QuestKit.approach("rilai", hunter)
check(energy.state == QuestKit.IDLE, "Mysterious Energy refuses a level 28 hero")
hunter.level = 15
QuestKit.approach("rilai", hunter)
check(energy.state == QuestKit.ACTIVE and energy.total == 6, "Mysterious Energy taken at 15 with no Battle Plans")
QuestKit.approach("garr", hunter)
check(rowOf("owl_rage").state == QuestKit.ACTIVE and rowOf("owl_rage").total == 9, "Mysterious Rage taken at 15")

Chain.open("bandit_camps")
hunter.level = 25
local road, blades, wanted = rowOf("bc_road"), rowOf("bc_draenei"), rowOf("bc_wanted")
blades.state, wanted.state = QuestKit.COMPLETED, QuestKit.ACTIVE
QuestKit.approach("prince_noah", hunter)
check(road.state == QuestKit.IDLE and QuestKit.giverMark("prince_noah") == "war3mapImported\\QuestYellow1_Portrait.mdx", "Road Bounty waits for Wanted Road Bandits")
wanted.state = QuestKit.COMPLETED
QuestKit.refreshAll()
check(QuestKit.giverMark("prince_noah") == "war3mapImported\\QuestYellow0.mdx", "Noah shows Road Bounty once both one-shots are completed")
QuestKit.approach("prince_noah", hunter)
check(road.state == QuestKit.ACTIVE, "Road Bounty offered after Hired Blades and Wanted Road Bandits")
QuestKit.approach("erida", hunter)
check(rowOf("bc_goods").state == QuestKit.ACTIVE, "Recovered Goods offered first")
QuestKit.approach("erida", hunter)
check(rowOf("bc_burgal").state == QuestKit.IDLE and rowOf("bc_powder").state == QuestKit.IDLE, "Erida's repeatables wait for Recovered Goods")

local created = {}
function CreateItem(typeId, x, y) local it = {typeId = typeId, x = x, y = y}; created[#created + 1] = it; return it end
function IsUnitHidden(u) return u.hidden == true end
Chain.open("bandit_camps")
local run = rowOf("bc_powder")
rowOf("bc_goods").state, rowOf("bc_burgal").state = QuestKit.COMPLETED, QuestKit.ACTIVE
hunter.level = 25
QuestKit.approach("erida", hunter)
check(run.state == QuestKit.ACTIVE and run.total == 15, "Powder Run taken at 25, 15 pouches whatever the player count")
QuestKit.random = function() return 37.5 end
QuestKit.onDeath({code = "n00J", x = 5, y = 6}, hunter)
QuestKit.random = function() return 37.51 end
QuestKit.onDeath({code = "n00K"}, hunter)
QuestKit.random = function() return 0 end
QuestKit.onDeath({code = "n00D"}, hunter)
check(#created == 1 and created[1].typeId == FourCC("I587") and created[1].x == 5, "Black Powder drops from a Bandit at a roll of 37.5, not 37.51, never from other creeps")
hunter.slots = {[0] = {code = "I587", charges = 14}}
QuestKit.random = function() return 101 end
QuestKit.approach("erida", hunter)
check(run.state == QuestKit.ACTIVE and not hunter.slots[0].removed and hunter.slots[0].charges == 14, "14 pouches are not enough")
hunter.slots[0].charges = 16
gold = players[0].gold
QuestKit.approach("erida", hunter)
check(run.state == QuestKit.IDLE and hunter.slots[0].charges == 1 and players[0].gold == gold + 600, "15 pouches turned in and paid, the rest kept")
QuestKit.approach("erida", hunter)
check(run.state == QuestKit.ACTIVE and run.kills == 0, "Powder Run taken again")
udg_HeroPlayer[1] = hero

-- The whole boss chain: each step's trophy and boss quest pass the quest that follows it.
for _, step in ipairs(Chain.STEPS) do
	if step.next.quest then
		local q = rowOf(step.next.quest)
		check(q.pass.trophy == step.trophy, step.next.quest .. " takes the " .. step.id .. " trophy")
		check((q.pass.quest or q.pass.legacy) == (step.quest.quest or step.quest.legacy), step.next.quest .. " follows the " .. step.id .. " quest")
	end
end

print("quest chains: gates, buttons, passes, trophies, windows")

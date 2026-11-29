local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
local function code(id) return string.pack(">I4", id) end
bj_MAX_INVENTORY = 6
EVENT_PLAYER_HERO_LEVEL = "hero level"
EVENT_PLAYER_UNIT_USE_ITEM = "use item"
ABILITY_IF_LEVELS = "alev"

local handlers = {}
Events = {onUnit = function(event, handler)
	handlers[event] = handlers[event] or {}
	table.insert(handlers[event], handler)
end}

dofile(root .. "/src/heroes/professions.lua")

local maxLevels = {A012 = 5, A00V = 5, A013 = 5, A01I = 5, A01J = 5, A01K = 5}
local messages, displayed, timers, techs = {}, {}, {}, {}
local manipulated = nil
local bound = {}

function GetManipulatedItem() return manipulated end
function GetItemTypeId(it) return it.removed and 0 or FourCC(it.code) end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, n) it.charges = n end
function CreateItem(id, x, y) return {code = code(id), charges = 1, created = true} end
function UnitAddItem(u, it) u.items[#u.items + 1] = it; return true end
function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id end
function GetUnitTypeId(u) return u.removed and 0 or FourCC(u.code) end
function GetUnitX(u) return 0 end
function GetUnitY(u) return 0 end
function GetUnitLevel(u) return u.level end
function GetUnitAbilityLevel(u, id) return u.abilities[code(id)] or 0 end
function SetUnitAbilityLevel(u, id, level) u.abilities[code(id)] = level end
function BlzGetUnitAbility(u, id) return u.abilities[code(id)] and code(id) or nil end
function BlzGetAbilityIntegerField(ability, field) assert(field == ABILITY_IF_LEVELS); return maxLevels[ability] end
function GetAbilityName(id) return code(id) end
function DialogCreate() return {buttons = {}} end
function DialogClear(d) d.buttons = {} end
function DialogSetMessage(d, text) d.message = text end
function DialogAddButton(d, text, hotkey) local b = {text = text}; d.buttons[#d.buttons + 1] = b; return b end
function DialogDisplay(p, d, show) displayed[p] = show and d or nil end
function CreateTrigger() return {} end
function TriggerRegisterDialogEvent() end
function TriggerAddAction() end
function CreateTimer() return {} end
function TimerStart(t, timeout, periodic, fn) timers[#timers + 1] = fn end
function DestroyTimer() end
function AddSpecialEffectTarget() return {} end
function DestroyEffect() end
function DisplayTimedTextToPlayer(p, x, y, d, text) messages[#messages + 1] = {player = p, text = text} end
function SetPlayerTechResearchedSwap(tech, level, p) techs[p] = level end
Items = {
	ownerOf = function(it) return bound[it] end,
	bind = function(it, p) bound[it] = p end,
}
udg_HeroPlayer = {}

dofile(root .. "/src/systems/skill_books.lua")

local function runTimers()
	local list = timers
	timers = {}
	for i = 1, #list do list[i]() end
end

local warlock = Professions.of(FourCC("H00J"))
local function levels(t) return function(id) return t[code(id)] or 0 end end
local function maxOf(id) return maxLevels[code(id)] end
local function codes(list)
	local out = {}
	for i = 1, #list do out[i] = list[i].code end
	return table.concat(out, ",")
end

assert(SkillBooks.tierOf(FourCC("I02Y")) == 2 and SkillBooks.tierOf(FourCC("I035")) == 3, "book tiers")
assert(SkillBooks.tierOf(FourCC("I037")) == 4 and SkillBooks.tierOf(FourCC("I038")) == 5, "books IV and V")
assert(SkillBooks.tierOf(FourCC("I001")) == nil, "a profession book is no skill book")

assert(codes(SkillBooks.candidates(warlock, 2, levels({A01I = 1, A01J = 2, A01K = 1}), maxOf)) == "A01I,A01K", "tier 2: level 1 skills in row order")
assert(codes(SkillBooks.candidates(warlock, 3, levels({A01I = 1, A01J = 2, A01K = 1}), maxOf)) == "A01J", "tier 3: level 2 skills")
assert(codes(SkillBooks.candidates(warlock, 4, levels({A01I = 3, A01J = 4, A01K = 3}), maxOf)) == "A01I,A01K", "tier 4: level 3 skills")
assert(codes(SkillBooks.candidates(warlock, 5, levels({A01I = 4, A01J = 5, A01K = 4}), maxOf)) == "A01I,A01K", "tier 5: level 4 skills")
local function shortMax(id) return code(id) == "A01K" and 3 or 5 end
assert(codes(SkillBooks.candidates(warlock, 4, levels({A01I = 3, A01J = 3, A01K = 3}), shortMax)) == "A01I,A01J", "tier 4 skips a 3-level skill")
assert(codes(SkillBooks.candidates(warlock, 6, levels({A01I = 5, A01J = 5, A01K = 5}), maxOf)) == "", "no tier above 5")
assert(codes(SkillBooks.candidates(warlock, 2, levels({}), maxOf)) == "", "locked or missing skills (level 0) never qualify")
local list, reason = SkillBooks.plan(nil, 2, levels({}), maxOf)
assert(list == nil and reason == "profession", "base heroes and pets: refund, profession message")
list, reason = SkillBooks.plan(warlock, 3, levels({A01I = 1, A01J = 1, A01K = 1}), maxOf)
assert(list == nil and reason == "none", "nothing qualifies: refund, none message")
assert(#SkillBooks.plan(warlock, 2, levels({A01I = 1, A01J = 1, A01K = 1}), maxOf) == 3, "all three level 1 skills")

assert(SkillBooks.refundKind(true, true) == "copy", "a book used at its last charge is copied back")
assert(SkillBooks.refundKind(false, true) == "charge", "a stack gets its charge back")
assert(SkillBooks.refundKind(false, false) == "copy", "a stack removed meanwhile is copied back")

local function use(unit, item)
	manipulated = item
	item.charges = item.charges - 1
	for _, handler in ipairs(handlers[EVENT_PLAYER_UNIT_USE_ITEM]) do handler(unit) end
	if item.charges == 0 then item.removed = true end
	manipulated = nil
end

local red, blue = {id = 1}, {id = 2}
local function hero(owner, heroCode, abilities)
	return {owner = owner, code = heroCode, level = 20, abilities = abilities, items = {}}
end
local redHero = hero(red, "H00J", {A01I = 1, A01J = 1, A01K = 1})
local redOther = hero(red, "H00J", {A01I = 1, A01J = 1, A01K = 1})
local blueHero = hero(blue, "H00B", {A012 = 1, A00V = 1, A013 = 1})
udg_HeroPlayer[1], udg_HeroPlayer[2] = redHero, blueHero

local redBook = {code = "I02Y", charges = 1}
local blueBook = {code = "I02Y", charges = 1}
bound[redBook] = red
use(redHero, redBook)
use(blueHero, blueBook)
local redState, blueState = SkillBooks.pending(red), SkillBooks.pending(blue)
assert(redState and blueState and redState.dialog ~= blueState.dialog, "one dialog per player")
assert(displayed[red] == redState.dialog and displayed[blue] == blueState.dialog, "each player sees their own dialog")
assert(#redState.dialog.buttons == 4 and redState.dialog.buttons[4].text == "TRIGSTR_5632", "3 skills plus Cancel")
assert(blueState.dialog.buttons[1].text == "A012", "blue lists Berserk skills")

assert(SkillBooks.click(blue, blueState.buttons[3]).code == "A013", "blue raises A013")
assert(blueHero.abilities.A013 == 2, "A013 now level 2")
assert(SkillBooks.pending(red) == redState and displayed[red] == redState.dialog, "red's dialog untouched by blue's click")
assert(SkillBooks.click(red, redState.buttons[2]).code == "A01J", "red raises A01J")
assert(redHero.abilities.A01J == 2 and redOther.abilities.A01J == 1, "only the hero that used the book changes")
assert(redHero.abilities.A01I == 1 and redHero.abilities.A01K == 1, "other skills unchanged")
assert(#redHero.items == 0, "no refund after a choice")
assert(SkillBooks.click(red, redState.buttons[2]) == nil and redHero.abilities.A01J == 2, "a second click does nothing")

local cancelBook = {code = "I035", charges = 1}
bound[cancelBook] = red
use(redHero, cancelBook)
local state = SkillBooks.pending(red)
assert(#state.skills == 1 and state.skills[1].code == "A01J", "tier 3 lists only the level 2 skill")
assert(SkillBooks.click(red, state.cancel) == nil, "cancel raises nothing")
assert(redHero.abilities.A01J == 2 and displayed[red] == nil, "cancel closes the dialog")
local copy = redHero.items[#redHero.items]
assert(copy and copy.code == "I035" and copy.created and copy.charges == 1 and bound[copy] == red, "cancel refunds a bound I035")

use(redHero, {code = "I02Y", charges = 1})
state = SkillBooks.pending(red)
assert(SkillBooks.click(red, {text = "stranger"}) == nil, "unknown button")
assert(redHero.abilities.A01I == 1 and redHero.abilities.A01K == 1, "no fallback skill")
assert(redHero.items[#redHero.items].code == "I02Y", "unknown button refunds")

local stack = {code = "I02Y", charges = 3}
use(redHero, stack)
assert(stack.charges == 2, "one charge used")
local count = #redHero.items
SkillBooks.click(red, SkillBooks.pending(red).cancel)
assert(stack.charges == 3 and #redHero.items == count, "a stack gets its charge back, no copy")

local maxed = hero(red, "H00J", {A01I = 2, A01J = 2, A01K = 2})
local before = #messages
use(maxed, {code = "I02Y", charges = 1})
assert(SkillBooks.pending(red) == nil, "no dialog when nothing qualifies")
assert(messages[#messages].text == "TRIGSTR_5635" and messages[#messages].player == red, "none message to the user")
assert(#maxed.items == 0, "refund waits until the used book is gone")
runTimers()
assert(#maxed.items == 1 and maxed.items[1].code == "I02Y", "refunded after the event")

local orc = hero(blue, "H004", {A02Z = 1})
use(orc, {code = "I02Y", charges = 1})
assert(messages[#messages].text == "TRIGSTR_5634", "base hero: profession message")
runTimers()
assert(#orc.items == 1, "base hero refunded")

local swapped = hero(red, "H00J", {A01I = 1, A01J = 1, A01K = 1})
use(swapped, {code = "I02Y", charges = 1})
swapped.removed = true
local current = hero(red, "H00J", {A01I = 1, A01J = 1, A01K = 1})
udg_HeroPlayer[1] = current
assert(SkillBooks.click(red, SkillBooks.pending(red).buttons[1]) == nil, "the hero is gone")
assert(#current.items == 1, "refund goes to the player's current hero")

use(redHero, {code = "I02Y", charges = 1})
local first = SkillBooks.pending(red)
count = #redHero.items
use(redHero, {code = "I035", charges = 1})
assert(SkillBooks.pending(red) ~= first and #redHero.items == count + 1, "a second book refunds the first")

local veteran = hero(red, "H00J", {A01I = 3, A01J = 1, A01K = 2})
udg_HeroPlayer[1] = veteran
use(veteran, {code = "I037", charges = 1})
state = SkillBooks.pending(red)
assert(state.tier == 4 and #state.skills == 1 and state.skills[1].code == "A01I", "book IV lists the level 3 skill")
assert(SkillBooks.click(red, state.buttons[1]).code == "A01I" and veteran.abilities.A01I == 4, "book IV raises 3 -> 4")
use(veteran, {code = "I038", charges = 1})
state = SkillBooks.pending(red)
assert(state.tier == 5 and SkillBooks.click(red, state.buttons[1]).code == "A01I" and veteran.abilities.A01I == 5, "book V raises 4 -> 5")
use(veteran, {code = "I038", charges = 1})
assert(SkillBooks.pending(red) == nil and messages[#messages].text == "TRIGSTR_5635", "book V refused when no skill is at level 4")
runTimers()
assert(veteran.items[#veteran.items].code == "I038", "refused book V refunded")

for _, handler in ipairs(handlers[EVENT_PLAYER_HERO_LEVEL]) do handler(redHero) end
assert(techs[red] == 20, "R000 follows the hero level")
for _, handler in ipairs(handlers[EVENT_PLAYER_HERO_LEVEL]) do handler(hero(red, "U002", {})) end
assert(techs[red] == 20, "the pet does not set R000")

print("SKILL_BOOKS_OK")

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
assert(SkillBooks.bookOf(FourCC("I2B1")).tier == 2 and SkillBooks.bookOf(FourCC("I2B1")).skillTier == 2, "tier-2 Book I raises 1 -> 2")
assert(SkillBooks.bookOf(FourCC("I2B2")).tier == 3 and SkillBooks.bookOf(FourCC("I2B2")).skillTier == 2, "tier-2 Book II raises 2 -> 3")
assert(SkillBooks.bookOf(FourCC("I2B3")).tier == 4 and SkillBooks.bookOf(FourCC("I2B3")).skillTier == 2, "tier-2 Book III raises 3 -> 4")
assert(SkillBooks.bookOf(FourCC("I2B4")).tier == 5 and SkillBooks.bookOf(FourCC("I2B4")).skillTier == 2, "tier-2 Book IV raises 4 -> 5")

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
assert(#redState.dialog.buttons == 4 and redState.dialog.buttons[4].text == "Cancel", "3 skills plus Cancel")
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
assert(messages[#messages].text == "|cff999999None of your skills can be upgraded with this Spellbook..." and messages[#messages].player == red, "none message to the user")
assert(#maxed.items == 0, "refund waits until the used book is gone")
runTimers()
assert(#maxed.items == 1 and maxed.items[1].code == "I02Y", "refunded after the event")

local orc = hero(blue, "H004", {A02Z = 1})
use(orc, {code = "I02Y", charges = 1})
assert(messages[#messages].text == "Only profession heroes can use this Spellbook.", "base hero: profession message")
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
assert(SkillBooks.pending(red) == nil and messages[#messages].text == "|cff999999None of your skills can be upgraded with this Spellbook...", "book V refused when no skill is at level 4")
runTimers()
assert(veteran.items[#veteran.items].code == "I038", "refused book V refunded")

for _, handler in ipairs(handlers[EVENT_PLAYER_HERO_LEVEL]) do handler(redHero) end
assert(techs[red] == 20, "R000 follows the hero level")
for _, handler in ipairs(handlers[EVENT_PLAYER_HERO_LEVEL]) do handler(hero(red, "U002", {})) end
assert(techs[red] == 20, "the pet does not set R000")

-- Tier-2 books on fixture rows: their item types do not exist yet.
assert(SkillBooks.bookOf(FourCC("I02Y")).skillTier == 1, "tier-1 books carry skillTier 1")
local function booksError(rows)
	local ok, err = pcall(SkillBooks.compile, rows)
	assert(not ok, "book compile should fail")
	return err
end
assert(booksError({{item = "I02Y", tier = 2, skillTier = 1}, {item = "I02Y", tier = 3, skillTier = 1}}):find("listed twice"), "book twice")
assert(booksError({{item = "I02Y", tier = 0, skillTier = 1}}):find("tier must be 1 to 5"), "tier 0")
assert(booksError({{item = "I02Y", tier = 2}}):find("skillTier"), "skillTier required")
assert(booksError({{item = "A02Y", tier = 2, skillTier = 1}}):find("item rawcode"), "item rawcode")

function UnitAddAbility(u, id) u.abilities[code(id)] = 1; return true end
for _, c in ipairs({"A009", "A008", "A00Q", "A0U1", "A0N1", "A0N2", "A0N3", "A0P1", "A0P2", "A0P3"}) do maxLevels[c] = 5 end
local fixture = Professions.compile({
	{id = "knight", tier = 1, from = {"H001"}, to = "H00A", book = "I004", mentor = "h01L", minLevel = 10, skills = {"A009", "A008", "A00Q"}},
	{id = "defender", tier = 2, from = {"H00A"}, to = "H00M", mentor = "h0T1", minLevel = 40,
		skills = {"A0U1", "A0N1", "A0N2", "A0N3"}, inherits = {A0U1 = "A008"}, granted = {"A0U1", "A0N1"}},
	{id = "paladin", tier = 2, from = {"H00A"}, to = "H00P", mentor = "h0T2", minLevel = 40,
		skills = {"A00Q", "A0P1", "A0P2", "A0P3"}, granted = {"A00Q", "A0P1"}},
})
local productionList, productionBase = Professions.list, Professions.baseList
Professions.install(fixture, productionBase)
SkillBooks.install({
	{item = "I02Y", tier = 2, skillTier = 1}, {item = "I035", tier = 3, skillTier = 1},
	{item = "I037", tier = 4, skillTier = 1}, {item = "I038", tier = 5, skillTier = 1},
	{item = "I0B1", tier = 1, skillTier = 2}, {item = "I0B2", tier = 2, skillTier = 2},
})
local defender, paladin = fixture[2], fixture[3]
local function noLevels(id) return 0 end
assert(codes(SkillBooks.candidates(defender, 1, levels({A0U1 = 2, A0N1 = 1}), noLevels, 2)) == "A0N2,A0N3", "Book I: unlearned tier-2 skills, no level count needed")
assert(codes(SkillBooks.candidates(defender, 2, levels({A0U1 = 1, A0N1 = 1, A0N2 = 1}), maxOf, 2)) == "A0U1,A0N1,A0N2", "Book II: tier-2 skills at 1, the upgrade too")
assert(codes(SkillBooks.candidates(paladin, 2, levels({A00Q = 1, A0P1 = 1}), maxOf, 1)) == "A00Q", "tier-1 book: only the kept skill")
assert(codes(SkillBooks.candidates(paladin, 2, levels({A00Q = 1, A0P1 = 1}), maxOf, 2)) == "A0P1", "tier-2 book never touches the kept skill")
assert(codes(SkillBooks.candidates(paladin, 1, levels({A00Q = 3, A0P1 = 1}), maxOf, 1)) == "", "tier-1 skills are never learned from 0")
assert(codes(SkillBooks.candidates(warlock, 2, levels({A01I = 1, A01J = 1, A01K = 1}), maxOf, 2)) == "", "a tier-2 book on a tier-1 hero: none")

local green = {id = 3}
local defenderHero = hero(green, "H00M", {A0U1 = 2, A0N1 = 1})
udg_HeroPlayer[3] = defenderHero
use(defenderHero, {code = "I0B1", charges = 1})
state = SkillBooks.pending(green)
assert(state ~= nil and state.tier == 1 and state.dialog.message == "Select skill to learn", "Book I dialog")
assert(#state.skills == 2 and state.dialog.buttons[1].text == "A0N2" and state.dialog.buttons[3].text == "Cancel", "two unlearned skills plus Cancel")
assert(SkillBooks.click(green, state.buttons[2]).code == "A0N3", "learns A0N3")
assert(defenderHero.abilities.A0N3 == 1 and defenderHero.abilities.A0N2 == nil, "A0N3 added at level 1, A0N2 still unlearned")
use(defenderHero, {code = "I0B2", charges = 1})
state = SkillBooks.pending(green)
assert(state.tier == 2 and codes(state.skills) == "A0N1,A0N3", "Book II: the level 1 tier-2 skills")
assert(SkillBooks.click(green, state.buttons[1]).code == "A0N1" and defenderHero.abilities.A0N1 == 2, "Book II raises 1 -> 2")
before = #messages
use(defenderHero, {code = "I02Y", charges = 1})
assert(SkillBooks.pending(green) == nil and messages[#messages].text == "|cff999999None of your skills can be upgraded with this Spellbook...", "a tier-1 book finds nothing on a Defender")
runTimers()
assert(defenderHero.items[#defenderHero.items].code == "I02Y", "refunded")

Professions.install(productionList, productionBase)
print("SKILL_BOOKS_OK")

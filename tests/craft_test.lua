local root = arg[1]

function FourCC(s) return string.unpack(">I4", s) end
local function code(id) return string.pack(">I4", id) end
bj_MAX_INVENTORY = 6

local bound = {}
Items = {bind = function(item, owner) bound[item] = owner end}
local players = {{id = 1}, {id = 2}}
udg_HeroPlayer = {}
udg_Pet = {}
function GetOwningPlayer(u) return u.owner end
function GetConvertedPlayerId(p) return p.id end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function UnitItemInSlot(u, slot) return u.slots[slot + 1] end
function GetItemTypeId(it) return it.removed and 0 or FourCC(it.code) end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, charges) it.charges = charges end
local effects = 0
function AddSpecialEffectTarget() effects = effects + 1; return {} end
function DestroyEffect() end

local units = {}
function RemoveItem(it)
	for i = 1, #units do
		for slot = 1, 6 do
			if units[i].slots[slot] == it then
				units[i].slots[slot] = nil
			end
		end
	end
	it.removed = true
end
local ground = {}
function CreateItem(typeId, x, y)
	local it = {code = code(typeId), charges = 0, x = x, y = y}
	ground[#ground + 1] = it
	return it
end
-- The engine fires a pickup, which the Items dispatcher answers with another craft.
function UnitAddItem(u, it)
	for slot = 1, 6 do
		if u.slots[slot] == nil then
			u.slots[slot] = it
			Craft.run(u)
			return true
		end
	end
	return false
end

dofile(root .. "/src/systems/craft.lua")

local function expectError(rows, pattern, label)
	local ok, err = pcall(Craft.compile, rows)
	assert(not ok, label .. ": no error")
	assert(tostring(err):find(pattern, 1, true), label .. ": unexpected error " .. tostring(err))
end

expectError({{result = "I001", needs = {}}}, "no ingredients", "empty needs")
expectError({{result = "I001"}}, "no ingredients", "missing needs")
expectError({{result = "X001", needs = {{"I002", 1}}}}, "result is not an item rawcode", "bad result code")
expectError({{result = "I001", needs = {{"I02", 1}}}}, "ingredient I02 is not an item rawcode", "short ingredient code")
expectError({{result = "I001", needs = {{"I002", 0}}}}, "count must be a positive integer", "zero count")
expectError({{result = "I001", needs = {{"I002", 1.5}}}}, "count must be a positive integer", "fractional count")
expectError({{result = "I001", needs = {{"I002", 1}, {"I002", 2}}}}, "I002 listed twice", "duplicate ingredient")
expectError({{result = "I001", needs = {{"I002", 1}}}, {result = "I001", needs = {{"I003", 1}}}}, "same result as recipe 1", "duplicate result")
expectError({{result = "I001", needs = {{"I002", 1}, {"I003", 2}}}, {result = "I004", needs = {{"I003", 2}, {"I002", 1}}}}, "same ingredients as recipe 1", "identical needs")
expectError({{result = "I001", needs = {{"I001", 1}}}}, "recipe cycle", "result is its own ingredient")
expectError({{result = "I001", needs = {{"I002", 1}}}, {result = "I002", needs = {{"I001", 1}}}}, "recipe cycle", "two-recipe cycle")

assert(#Craft.recipes == 42, "42 recipes, got " .. #Craft.recipes)
for i, code in ipairs({"I590", "I591", "I592"}) do
	local r = Craft.recipes[39 + i]
	assert(r.code == code and #r.needs == 3 and r.needs[2].code == "I596" and r.needs[2].count == 1, "Bandit set piece recipe " .. code)
end
assert(Craft.recipes[1].code == "I01J" and Craft.recipes[18].code == "I026", "recipe order kept")
assert(Craft.recipes[19].code == "I03E" and #Craft.recipes[19].needs == 4, "Signet of the Frozen Heart recipe")
assert(Craft.recipes[20].code == "I03S" and Craft.recipes[21].code == "I03V" and Craft.recipes[22].code == "I03O", "Frozen Valley set recipes")
assert(Craft.recipes[23].code == "I511" and Craft.recipes[24].code == "I515" and Craft.recipes[25].code == "I517", "Deadly Way set recipes")
for i, pair in ipairs({{"I03B", "I031"}, {"I03D", "I034"}, {"I501", "I043"}, {"I504", "I031"}, {"I506", "I034"}}) do
	local r = Craft.recipes[25 + i]
	assert(r.code == pair[1] and r.needs[2].code == pair[2] and #r.needs == 5, "non-set recipe " .. i .. " upgrades a shop item")
end
local refined = {I01Y = "I01K", I01X = "I01J", I01W = "I01V"}
for i = 31, 33 do
	local r = Craft.recipes[i]
	assert(refined[r.code] == r.needs[2].code and r.needs[2].count == 3, "refined resource " .. r.code .. " from 3 basic ones")
end
for i, code in ipairs({"I03N", "I03R", "I03U", "I510", "I513", "I516"}) do
	assert(Craft.recipes[33 + i].code == code, "set piece recipe " .. code)
end
for _, i in ipairs({19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 34, 35, 36, 37, 38, 39}) do
	local uses = false
	for _, need in ipairs(Craft.recipes[i].needs) do
		uses = uses or refined[need.code] ~= nil
	end
	assert(uses, Craft.recipes[i].code .. ": level 35+ recipes take a refined resource")
end

local function slots(list)
	local out = {}
	for i = 1, #list do
		out[i] = {typeId = FourCC(list[i][1]), charges = list[i][2] or 0, owner = list[i][3] or "hero", slot = i - 1}
	end
	return out
end
local function planText(plan)
	local parts = {}
	for i = 1, #plan do
		local step = plan[i]
		parts[i] = step.slot.owner .. step.slot.slot .. ":" .. step.take .. (step.remove and "x" or "")
	end
	return table.concat(parts, ",")
end
local function expectMatch(list, held, result, plan, label)
	local recipe, got = Craft.match(list, slots(held))
	if result == nil then
		assert(recipe == nil, label .. ": matched " .. tostring(recipe and recipe.code))
		return
	end
	assert(recipe ~= nil and recipe.code == result, label .. ": expected " .. result .. ", got " .. tostring(recipe and recipe.code))
	assert(planText(got) == plan, label .. "\n  expected: " .. plan .. "\n  got:      " .. planText(got))
end

local leather = Craft.compile({{result = "I01J", needs = {{"I01F", 3}, {"I01B", 1}}}})
expectMatch(leather, {{"I01F", 3}, {"I01B"}}, "I01J", "hero0:3x,hero1:1x", "charged stack consumed whole")
expectMatch(leather, {{"I01F", 5}, {"I01B"}}, "I01J", "hero0:3,hero1:1x", "charged stack keeps the rest")
expectMatch(leather, {{"I01F", 2}, {"I01F", 2}, {"I01B"}}, "I01J", "hero0:2x,hero1:1,hero2:1x", "charges summed over stacks")
expectMatch(leather, {{"I01F", 2}, {"I01B"}}, nil, nil, "too few charges")
expectMatch(leather, {{"I01F"}, {"I01F"}, {"I01F"}, {"I01B"}}, "I01J", "hero0:1x,hero1:1x,hero2:1x,hero3:1x", "uncharged duplicates count one each")
expectMatch(leather, {{"I01F", 3}}, nil, nil, "partial: missing ingredient")
expectMatch(leather, {}, nil, nil, "empty")
expectMatch(leather, {{"I01F", 3}, {"I01B", 0, "pet"}}, "I01J", "hero0:3x,pet1:1x", "hero and pet split")
expectMatch(leather, {{"I01F", 1}, {"I01F", 2, "pet"}, {"I01B", 0, "pet"}}, "I01J", "hero0:1x,pet1:2x,pet2:1x", "hero slots consumed first")

local warlord = Craft.recipes[4]
assert(warlord.code == "I01E" and #warlord.needs == 6, "recipe 4 has 6 ingredient types")
local six = {{"I01K", 2}, {"I01I"}, {"I01J"}, {"I00K"}, {"I022"}, {"I020", 1}}
expectMatch(Craft.recipes, six, "I01E", "hero0:2x,hero1:1x,hero2:1x,hero3:1x,hero4:1x,hero5:1x", "exact 6 slots")
local split = {{"I01K", 2}, {"I01I"}, {"I01J"}, {"I00A"}, {"I00C"}, {"I00D"}, {"I00K", 0, "pet"}, {"I022", 0, "pet"}, {"I020", 1, "pet"}}
local recipe, plan = Craft.match(Craft.recipes, slots(split))
assert(recipe == warlord, "6 types over hero and pet: " .. tostring(recipe and recipe.code))
assert(planText(plan) == "hero0:2x,hero1:1x,hero2:1x,pet6:1x,pet7:1x,pet8:1x", "split plan: " .. planText(plan))

local priority = Craft.compile({
	{result = "I0A1", needs = {{"I001", 1}, {"I002", 1}}},
	{result = "I0A2", needs = {{"I001", 1}}},
})
expectMatch(priority, {{"I001"}, {"I002"}}, "I0A1", "hero0:1x,hero1:1x", "first recipe in table order wins")
expectMatch(priority, {{"I001"}}, "I0A2", "hero0:1x", "later recipe when the first is incomplete")
expectMatch(Craft.recipes, {{"I01G", 2}, {"I01C"}, {"I01U", 3}, {"I01D"}}, "I01K", "hero0:2x,hero1:1x", "real data: Steel (3) before Treated Wood (11)")

local function unit(owner, x)
	local u = {owner = owner, slots = {}, x = x, y = x}
	units[#units + 1] = u
	return u
end
local function item(c, charges) return {code = c, charges = charges or 0} end
local function held(u)
	local list = {}
	for slot = 1, 6 do
		local it = u.slots[slot]
		list[slot] = it and (it.code .. (it.charges > 0 and ("x" .. it.charges) or "")) or "-"
	end
	return table.concat(list, " ")
end

local hero, pet = unit(players[1], 10), unit(players[1], 20)
udg_HeroPlayer[1], udg_Pet[1] = hero, pet
hero.slots = {item("I01F", 3), item("I00A")}
local recipeItem = item("I01B")
pet.slots = {recipeItem, item("I01F", 4)}
Craft.run(pet)
assert(held(hero) == "I01J I00A - - - -", "pet pickup crafts into the hero: " .. held(hero))
assert(held(pet) == "- I01Fx4 - - - -", "pet ingredient consumed, pet stack untouched: " .. held(pet))
assert(recipeItem.removed, "pet recipe item removed")
assert(bound[hero.slots[1]] == players[1], "result bound to the crafter")
assert(effects == 1, "one effect")

hero.slots = {item("I01G", 2), item("I01C"), item("I01K"), item("I01I"), item("I01J"), item("I00K")}
pet.slots = {item("I022"), item("I020", 1)}
Craft.run(hero)
assert(held(hero) == "I01E - - - - -", "Steel crafted, then its pickup crafts the Warlord's Helmet: " .. held(hero))
assert(held(pet) == "- - - - - -", "pet ingredients of the chained recipe consumed: " .. held(pet))

hero.slots = {item("I01F", 6), item("I01B"), item("I01B")}
pet.slots = {}
Craft.run(hero)
assert(held(hero) == "I01J I01J - - - -", "ingredients for two crafts give two results: " .. held(hero))

hero.slots = {item("I01F", 5), item("I00A"), item("I00C"), item("I00D"), item("I006"), item("I009")}
pet.slots = {item("I01B")}
ground = {}
Craft.run(pet)
assert(held(hero) == "I01Fx2 I00A I00C I00D I006 I009", "full hero keeps its items: " .. held(hero))
assert(#ground == 1 and ground[1].code == "I01J" and ground[1].x == hero.x, "result left at the hero's feet")
assert(bound[ground[1]] == players[1], "dropped result still bound")

local other = unit(players[2], 30)
other.slots = {item("I01F", 3), item("I01B")}
hero.slots = {item("I01F", 3)}
pet.slots = {item("I01B")}
Craft.run(other)
assert(held(other) == "I01J - - - - -", "another unit crafts alone into itself: " .. held(other))
assert(held(hero) == "I01Fx3 - - - - -" and held(pet) == "I01B - - - - -", "other player's hero and pet untouched")

local stranger = unit(players[1], 40)
stranger.slots = {item("I01F", 3)}
Craft.run(stranger)
assert(held(stranger) == "I01Fx3 - - - - -", "a non-hero unit does not use the pet's bag")

print("CRAFT_OK")

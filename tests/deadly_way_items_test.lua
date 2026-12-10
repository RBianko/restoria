local root = arg[1]

function FourCC(s) return s end
udg_Quest_Index, udg_Quest_Part = {}, {}

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

local function unescape(value)
	if value:sub(1, 1) ~= "\"" then
		return tonumber(value)
	end
	return (value:sub(2, -2):gsub("\\(.)", {["\\"] = "\\", ["\""] = "\""}))
end

local function setOp(line)
	local sobj, field, level, value = line:match('^{"op": "set", "obj": "(%w+)", "field": "(%w+)", "level": (%d+), "value": (.-)}?,?$')
	if sobj then
		value = value:gsub("}$", ""):gsub(", \"type\": \"%w+\"$", "")
		return sobj, field .. ":" .. level, unescape(value)
	end
end

-- One op per line, as tools/objops files are written.
local function readOps(name)
	local objects, order = {}, {}
	for line in io.lines(root .. "/tools/objops/" .. name) do
		local obj, base, like = line:match('^{"op": "new", "obj": "(%w+)", "base": "(%w+)", "like": "(%w+)"}')
		if obj then
			check(objects[obj] == nil, name .. ": " .. obj .. " created twice")
			objects[obj] = {base = base, like = like, fields = {}}
			order[#order + 1] = obj
		end
		local sobj, key, value = setOp(line)
		if sobj then
			local o = objects[sobj]
			check(o ~= nil, name .. ": set on " .. sobj .. " before its new op")
			o.fields[key] = value
		end
	end
	return objects, order
end

local function overlay(objects, name)
	for line in io.lines(root .. "/tools/objops/" .. name) do
		local sobj, key, value = setOp(line)
		if sobj and objects[sobj] then
			objects[sobj].fields[key] = value
		end
	end
end

local items, itemOrder = readOps("deadly_way_items_w3t.json")
local abilities = readOps("deadly_way_items_w3a.json")
local buffs = readOps("deadly_way_items_w3h.json")
check(#itemOrder == 30, "30 new items, got " .. #itemOrder)
overlay(items, "feat-item-refactor_w3t.json")
overlay(items, "feat-item-refactor-2_w3t.json")

local function field(o, f, level) return o.fields[f .. ":" .. (level or 0)] end
local EXISTING = {I01K = true, I01I = true, I01J = true, I01Y = true, I01X = true, I01W = true, I029 = true, I2U1 = true, I56A = true, I56B = true, I5E3 = true}
local scrolls = readOps("nonset_recipes_w3t.json")
for code, o in pairs(readOps("feat-items-shops-recipes_w3t.json")) do
	scrolls[code] = o
end
local function isItem(code) return items[code] ~= nil or EXISTING[code] or scrolls[code] ~= nil end

local statRows = {}
local STAT_NAMES = {spellPower = true, healPower = true, critChance = true, critDamage = true, spellCritChance = true,
	spellCritDamage = true, castingSpeed = true, dodge = true, parry = true}
Stats = {addSource = function() end, define = function(code, row) statRows[code] = row end, isStat = function(stat) return STAT_NAMES[stat] == true end}
dofile(root .. "/src/quests/chain.lua")
dofile(root .. "/src/systems/drops.lua")
dofile(root .. "/src/systems/item_sets.lua")
dofile(root .. "/src/systems/craft.lua")
dofile(root .. "/src/systems/item_stats.lua")
dofile(root .. "/src/systems/unique_items.lua")
dofile(root .. "/src/systems/save_load/save_load.lua")

for _, code in ipairs(itemOrder) do
	local o = items[code]
	local name = field(o, "unam")
	check(type(name) == "string" and type(field(o, "ides")) == "string" and type(field(o, "igol")) == "number", code .. " has a name, a text and a price")
	if field(o, "ihtp") ~= nil and name:find("level%)") then
		local level = tonumber(name:match("%((%d+)%a%a level%)"))
		if not name:find("Recipe", 1, true) then
			check(field(o, "ihtp") == level, code .. " required level " .. tostring(field(o, "ihtp")) .. " differs from its name")
		end
	end
	check(field(o, "unam") == field(o, "utip") and field(o, "ides") == field(o, "utub"), code .. " tooltip copies")
end

-- Save codes: every new item appended once, in creation order, right after the tier-2 books.
local saved = SaveLoad.ITEM_TYPES
local at = nil
for i, code in ipairs(saved) do
	if code == "I2B2" then at = i end
end
check(at == 135, "I2B2 keeps save number 135")
for i, code in ipairs(itemOrder) do
	check(saved[at + i] == code, "save number " .. (at + i) .. " is " .. tostring(saved[at + i]) .. ", expected " .. code)
end
local later = {"I2B3", "I2B4", "I2U1"}
for i, code in ipairs(later) do
	check(saved[at + #itemOrder + i] == code, "tier-2 books III, IV and the Ultimate Tome after the zone items: " .. tostring(saved[at + #itemOrder + i]))
end
local recipes = {"I044", "I045", "I553", "I554", "I555", "I046", "I047", "I048"}
for i, code in ipairs(recipes) do
	check(saved[at + #itemOrder + #later + i] == code, "non-set recipes after the Ultimate Tome: " .. tostring(saved[at + #itemOrder + #later + i]))
end
local base = at + #itemOrder + #later + #recipes
check(saved[base + 1] == "I017", "Elixir of Health after the non-set recipes")
local tail = {"I560", "I561", "I562", "I563", "I564", "I565", "I566", "I567", "I568", "I569", "I56A", "I56B",
	"I588", "I589", "I58A", "I58B", "I58C", "I58D", "I590", "I591", "I592", "I593", "I594", "I595", "I596", "I597", "I598", "I599", "I59A", "I59B", "I5E2", "I5E3"}
for i, code in ipairs(tail) do
	check(saved[base + 1 + i] == code, "set piece recipes, elixirs, bandit items, boss uniques and enhancement stones after I017: " .. tostring(saved[base + 1 + i]))
end
check(#saved == base + 1 + #tail, "nothing else appended")

-- Drops: the zone's creeps and Grif.
local zoneRows = {}
for _, r in ipairs(Drops.creeps) do
	if r.zone == "The Deadly Way" then
		zoneRows[r.unit] = r
	end
end
local MATERIALS = {I540 = true, I541 = true, I542 = true}
for _, unit in ipairs({"n5C1", "n5C4", "n5C5", "n5C6", "n5C7"}) do
	local r = zoneRows[unit]
	check(r ~= nil and r.groups ~= nil, unit .. " has a creep row")
	local byName = {}
	for _, g in ipairs(r.groups) do
		byName[g.name] = g
		for _, e in ipairs(g.entries) do
			check(isItem(e.code), unit .. ": " .. e.code .. " is not created")
			if g.name == "materials" then
				check(MATERIALS[e.code], unit .. ": " .. e.code .. " is not a zone material")
			elseif g.name == "recipes" then
				check(scrolls[e.code] ~= nil, unit .. ": " .. e.code .. " is not a recipe scroll")
				local name = field(scrolls[e.code], "unam")
				check(name:find("(45th level)", 1, true) or name:find("(50th level)", 1, true), unit .. ": " .. e.code .. " is a recipe of the zone")
			elseif g.name == "gear" or g.name == "crafted" then
				check(field(items[e.code], "ihtp") >= 45, unit .. ": equipment is of the zone")
			end
		end
	end
	check(byName.materials and byName.materials.entries[1].code == "I540" and byName.materials.chance >= 12, unit .. ": every creep of the zone drops Grave Dust")
	check(byName.recipes and byName.recipes.chance == 2.5, unit .. ": recipes at 2.5 %")
	check(byName.gear and byName.gear.chance > 0 and byName.gear.chance <= 3, unit .. ": gear stays rare")
end
check(zoneRows.n5C2 == nil and zoneRows.n5C3 == nil, "Bone Pile and Risen Bonewalker are helpers without drops")
check(zoneRows.n5C7.groups[2].name == "materials" and zoneRows.n5C7.groups[2].chance == 20, "the elite Abomination drops Grave Dust at 20 %")

local grif
for _, r in ipairs(Drops.bosses) do
	if r.boss == "grif" then grif = r end
end
check(grif ~= nil, "Grif boss row")
local count = {}
for _, g in ipairs(grif.groups) do
	for _, e in ipairs(g.entries) do
		count[e.code] = (count[e.code] or 0) + (e.count or e.countRange[2])
	end
end
check(count.I543 == 2 and count.I540 == 6 and count.I029 == 6, "Grif materials and coins for 3 participants")
for _, code in ipairs({"I520", "I521", "I522"}) do
	check(count[code] == 1, "Grif drops unique " .. code)
end

-- Item sets: rows, tooltip objects and set-only bonuses.
local itemAbilities = {}
for _, code in ipairs(itemOrder) do
	for id in (field(items[code], "iabi") or ""):gmatch("%w+") do
		itemAbilities[id] = true
	end
end
local zoneSets = {["Gravewatch Bulwark"] = true, ["Mourning Weave"] = true, ["Ghoulhide"] = true}
local found = 0
for _, row in ipairs(ItemSets.ROWS) do
	if zoneSets[row.name] then
		found = found + 1
		local book = abilities[row.tooltip]
		check(book ~= nil and field(book, "anam") == "The " .. row.name .. " Set", row.name .. " tooltip spellbook")
		for level = 1, 3 do
			local auraId = field(book, "spb1", level)
			local aura = abilities[auraId]
			check(aura ~= nil and field(aura, "abuf", 1) == row.buffs[level], row.name .. " level " .. level .. " aura shows its buff")
			check(buffs[row.buffs[level]] ~= nil and field(buffs[row.buffs[level]], "fnsf") == tostring(level), row.name .. " buff " .. level)
		end
		for _, code in ipairs(row.items) do
			check(items[code] ~= nil and field(items[code], "ihtp") == 50, row.name .. ": " .. code .. " is a level 50 piece")
			check(field(items[code], "ides"):find("Set: " .. row.name, 1, true), code .. " names its set")
		end
		for _, tier in pairs(row.tiers) do
			for _, id in ipairs(type(tier) == "table" and tier or {tier}) do
				check(abilities[id] ~= nil, row.name .. ": tier ability " .. id .. " is not created")
				check(not itemAbilities[id], row.name .. ": " .. id .. " is also on an item")
			end
		end
	end
end
check(found == 3, "three Deadly Way sets")

-- Attack bonus abilities must be listed for Stats.attackBonus.
local statsSource = io.open(root .. "/src/core/stats.lua"):read("a")
for id, o in pairs(abilities) do
	if o.base == "AItc" then
		check(statsSource:find('"' .. id .. '"', 1, true), id .. " is an attack bonus and must be in the Stats attack list")
	end
end

-- Recipes: each recipe item crafts the item its name promises, from created materials.
local byName = {}
for _, code in ipairs(itemOrder) do
	local plain = field(items[code], "unam"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	byName[plain] = code
end
for _, recipeCode in ipairs({"I550", "I551", "I552"}) do
	local promised = field(items[recipeCode], "unam"):match("%[Recipe%]|r (.+)$")
	local result = byName[promised]
	check(result ~= nil, recipeCode .. " promises an unknown item " .. tostring(promised))
	local recipe
	for _, r in ipairs(Craft.recipes) do
		if r.code == result then recipe = r end
	end
	check(recipe ~= nil and recipe.needs[1].code == recipeCode and recipe.needs[1].count == 1, result .. " is crafted with " .. recipeCode)
	for _, need in ipairs(recipe.needs) do
		check(isItem(need.code), result .. ": ingredient " .. need.code .. " is not created")
	end
end

-- Spell and heal power rows and unique codes point at created items.
for code, row in pairs(statRows) do
	if code:match("^I5[0-5]") then
		check(items[code] ~= nil, "Stats row for missing item " .. code)
		local text = field(items[code], "ides")
		if row.spellPower then
			check(text:lower():find("+" .. math.floor(row.spellPower * 100 + 0.5) .. "%|r spell power", 1, true), code .. " tooltip shows its spell power")
		end
		if row.healPower then
			check(text:lower():find("+" .. math.floor(row.healPower * 100 + 0.5) .. "%|r heal power", 1, true), code .. " tooltip shows its heal power")
		end
	end
end
for _, key in ipairs({"HEARTWOOD", "GROVE_RING", "ROOTRENDER"}) do
	local o = items[UniqueItems[key]]
	check(o ~= nil and field(o, "ihtp") == 55 and field(o, "ides"):find("Unique", 1, true), key .. " is a level 55 unique item")
end

-- Quest rows.
dofile(root .. "/src/quests/quest_kit.lua")
dofile(root .. "/src/quests/frozen_valley.lua")
dofile(root .. "/src/quests/deadly_way.lua")
local ids = {"dw_road", "dw_bones", "dw_choir", "dw_grif", "dw_skeletons", "dw_sap", "dw_carrion", "dw_dust"}
for _, id in ipairs(ids) do
	local q = QuestKit.get(id)
	check(q ~= nil and q.minLevel == 45 and q.level == 55, id .. ": window 45-55")
	for _, text in ipairs({q.startText, q.endText}) do
		local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
		check(#plain <= 280, id .. ": a line is " .. #plain .. " characters")
		check(not plain:find("%-%-") and not plain:find(" %- "), id .. ": no dashes")
	end
	for _, entry in ipairs(q.rewardItems or {}) do
		check(items[entry.code] ~= nil, id .. ": reward " .. entry.code .. " is not created")
	end
	if q.collectRow then
		check(items[q.collectRow.code] ~= nil, id .. ": collect item " .. q.collectRow.code .. " is not created")
	end
end
check(QuestKit.get("dw_road").visit == "dw_halvar" and QuestKit.get("dw_road").giverDef.id == "frozen_valley", "the chain starts at the Frozen Valley giver")
check(QuestKit.get("dw_sap").collectRow.chance == 35 and QuestKit.get("dw_sap").collectRow.count == 8, "Black Sap: 8 vials at 35 %")
check(QuestKit.get("dw_dust").collectRow.from == nil and QuestKit.get("dw_dust").repeatable, "Grave Dust is collected from the inventory")
local grifQuest = QuestKit.get("dw_grif")
check(#grifQuest.rewardItems == 3 and grifQuest.exp == 28000 and grifQuest.kill[1] == "n5G0", "the boss quest")

print("DEADLY_WAY_ITEMS_OK")

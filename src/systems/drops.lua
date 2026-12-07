Drops = {}

do
	local CREEP_EFFECT = "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl"

	-- A creep row is a list of groups. Each group rolls once on its own; a hit drops one of its items, picked by weight.
	-- An item is a rawcode (weight 1), {rawcode, weight} or {make = name, weight = n}; `when` gates it at death time.
	-- Crafted items come finished only from bosses; creeps drop their recipe, the item itself at 0.5 % per group at most.
	local ZONES = {
		{zone = "Wolf Forest", creeps = {
			{unit = "n001", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {"I00F", "I00I"}},
			}},
			{unit = "n002", groups = {
				{name = "gear", chance = 5, items = {"I00C", "I008", "I00G"}},
			}},
			{unit = "n005", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {"I00A", "I015"}},
			}},
		}},
		{zone = "Deep Forest", creeps = {
			{unit = "n009", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {{"I00H", 5}, {"I00D", 6}}},
			}},
			{unit = "n007", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {"I00J", "I02C", "I01P"}},
			}},
			{unit = "n00H", groups = {
				{name = "materials", chance = 10, items = {"I01H"}},
				{name = "gear", chance = 5, items = {{"I018", 10}, {"I00B", 5}, {"I000", 5}}},
			}},
		}},
		{zone = "Poisonous Lands", creeps = {
			{unit = "n00C", groups = {
				{name = "recipes", chance = 5, items = {"I01M"}},
				{name = "gear", chance = 5, items = {"I02H", "I00B", "I000"}},
				{name = "crafted", chance = 0.1, items = {"I01L"}},
			}},
			{unit = "n00D", groups = {
				{name = "recipes", chance = 5, items = {"I01N"}},
				{name = "gear", chance = 5, items = {"I02G", "I02E", "I00L"}},
				{name = "crafted", chance = 0.1, items = {"I01O"}},
			}},
		}},
		{zone = "Magic Grove", creeps = {
			{unit = "n006", groups = {
				{name = "recipes", chance = 5, items = {"I02R", "I025", "I02W", "I022"}},
				{name = "crafted", chance = 0.4, items = {"I02N", "I024", "I027", "I01E"}},
			}},
			{unit = "n003", groups = {
				{name = "recipes", chance = 5, items = {"I02T", "I01T", "I01A", "I02Q"}},
				{name = "crafted", chance = 0.4, items = {"I02O", "I01Q", "I021", "I026"}},
			}},
		}},
		{zone = "Frozen Valley", creeps = {
			{unit = "ngh2", groups = {
				{name = "recipes", chance = 5, items = {"I044", "I045"}},
				{name = "materials", chance = 10, items = {"I03I"}},
				{name = "gear", chance = 1, items = {"I03C"}},
			}},
			{unit = "ndmu", groups = {
				{name = "recipes", chance = 5, items = {"I045"}},
				{name = "materials", chance = 12, items = {"I03I"}},
				{name = "gear", chance = 2, items = {"I039", "I03A"}},
			}},
			{unit = "n019", groups = {
				{name = "recipes", chance = 5, items = {{"I561", 0.75}, {"I562", 0.75}, {"I044", 0.5}}},
				{name = "materials", chance = 14, items = {"I03I"}},
				{name = "crafted", chance = 0.2, items = {"I03R", "I03U"}},
			}},
			{unit = "n01A", groups = {
				{name = "recipes", chance = 5, items = {"I560", "I562"}},
				{name = "materials", chance = 16, items = {"I03I"}},
				{name = "gear", chance = 0.5, items = {"I039"}},
				{name = "crafted", chance = 0.2, items = {"I03N", "I03U"}},
			}},
		}},
		{zone = "The Deadly Way", creeps = {
			{unit = "n5C1", groups = {
				{name = "recipes", chance = 5, items = {"I555"}},
				{name = "materials", chance = 12, items = {"I540"}},
				{name = "gear", chance = 2, items = {"I502", "I500"}},
			}},
			{unit = "n5C4", groups = {
				{name = "recipes", chance = 5, items = {{"I565", 0.75}, {"I555", 0.5}}},
				{name = "materials", chance = 12, items = {{"I540", 12}, {"I541", 10}}},
				{name = "gear", chance = 1, items = {"I503"}},
				{name = "crafted", chance = 0.1, items = {"I516"}},
			}},
			{unit = "n5C5", groups = {
				{name = "recipes", chance = 5, items = {{"I554", 1}, {"I553", 0.5}}},
				{name = "materials", chance = 14, items = {"I540"}},
				{name = "gear", chance = 1, items = {"I505"}},
			}},
			{unit = "n5C6", groups = {
				{name = "recipes", chance = 5, items = {{"I564", 0.75}, {"I554", 0.5}}},
				{name = "materials", chance = 14, items = {{"I540", 14}, {"I542", 10}}},
				{name = "gear", chance = 0.5, items = {"I505"}},
				{name = "crafted", chance = 0.1, items = {"I513"}},
			}},
			{unit = "n5C7", groups = {
				{name = "recipes", chance = 5, items = {"I563", "I553"}},
				{name = "materials", chance = 20, items = {"I540"}},
				{name = "gear", chance = 0.5, items = {"I500"}},
				{name = "crafted", chance = 0.1, items = {"I510"}},
			}},
		}},
	}

	local BOSSES = {
		{boss = "vulfern", items = {
			{"I02A", 15}, {"I00K", 55}, {"I02U", 45}, {"I020", 35}, {"I00Y", 2}, {"I01H", 85}, {"I01F", 85}, {"I01J", 35},
			{"I029", 70}, {"I029", 50}, {"I001", 100},
		}},
		{boss = "bernaoz", items = {
			{"I012", 25}, {"I00B", 45}, {"I00L", 45}, {"I01M", 65}, {"I020", 65}, {"I00S", 50}, {"I004", 50}, {"I00W", 50}, {"I01J", 85}, {"I01K", 35},
			{"I029", 100}, {"I029", 50}, {"I029", 50}, {"I029", 50},
		}},
		{boss = "taro", items = {
			{"I01M", 35}, {"I01N", 35}, {"I02C", 30}, {"I01P", 40}, {"I01J", 75}, {"I01I", 75}, {"I00U", 50}, {"I00V", 50}, {"I003", 50}, {"I020", 47},
			{"I029", 50}, {"I029", 75}, {"I029", 50}, {"I029", 50}, {"I029", 25}, {"I019", 100},
		}},
		{boss = "amatista", items = {
			{"I02G", 35}, {"I02H", 35}, {"I020", 45}, {"I025", 25}, {"I02Q", 25}, {"I022", 25}, {"I02P", 20}, {"I02I", 35}, {"I020", 25}, {"I02R", 25},
		}},
		{boss = "noaru", items = {
			{"I027", 25}, {"I02M", 25}, {"I01E", 25}, {"I01Q", 25}, {"I024", 25}, {"I02O", 25}, {"I026", 25}, {"I028", 25}, {"I007", 25}, {"I013", 20},
		}},
		{boss = "cospar", items = {
			{"I593", 15}, {"I594", 15}, {"I595", 15}, {"I596", 50},
		}},
		{boss = "askara", items = {
			{"I03J", 100}, {"I03I", 100}, {"I03I", 100}, {"I03I", 100}, {"I03Q", 25}, {"I03W", 12}, {"I029", 100}, {"I029", 50},
		}},
		{boss = "cronk", items = {
			{"I03K", 100}, {"I03K", 50}, {"I03I", 100}, {"I03I", 100}, {"I03I", 100}, {"I03T", 25}, {"I03X", 12}, {"I029", 100}, {"I029", 50},
		}},
		{boss = "balar", items = {
			{"I03L", 100}, {"I03I", 100}, {"I03I", 100}, {"I03I", 100}, {"I03P", 25}, {"I03Y", 10}, {"I029", 100}, {"I029", 50},
		}},
		{boss = "grif", items = {
			{"I543", 100}, {"I543", 100}, {"I540", 100}, {"I540", 100}, {"I540", 100}, {"I540", 100}, {"I540", 100},
			{"I512", 20}, {"I514", 20}, {"I518", 20}, {"I520", 10}, {"I521", 10}, {"I522", 8},
			{"I029", 100}, {"I029", 100}, {"I029", 50}, {"I2U1", 25},
		}},
	}

	-- Chain trophies: 100 % while the boss quest and the quest the trophy opens are both idle.
	for i = 1, #Chain.STEPS do
		local step = Chain.STEPS[i]
		local row = nil
		for j = 1, #BOSSES do
			if BOSSES[j].boss == step.boss then
				row = BOSSES[j]
			end
		end
		if row == nil then
			row = {boss = step.boss, items = {}}
			BOSSES[#BOSSES + 1] = row
		end
		row.items[#row.items + 1] = {step.trophy, 100, when = function()
			return Chain.trophyDrops(step.id)
		end}
	end

	local function isCode(code)
		return type(code) == "string" and code:match("^%w%w%w%w$") ~= nil
	end

	local function checkKeys(t, keys, label)
		for key in pairs(t) do
			if not keys[key] then
				error(label .. ": unknown field " .. tostring(key), 3)
			end
		end
	end

	local function checkPercent(value, label, what)
		if type(value) ~= "number" or value <= 0 or value > 100 then
			error(label .. ": " .. what .. " must be above 0 and at most 100", 3)
		end
	end

	-- amount is "chance" (boss entries) or "weight" (group items).
	local function compileEntry(entry, label, amount)
		if type(entry) == "string" and amount == "weight" then
			entry = {entry, 1}
		end
		if type(entry) ~= "table" then
			error(label .. ": " .. tostring(entry) .. " is not an item rawcode", 3)
		end
		checkKeys(entry, {[1] = true, [2] = true, make = true, [amount] = true, when = true}, label)
		local compiled = {when = entry.when}
		if entry.make ~= nil then
			if type(entry.make) ~= "string" or entry[1] ~= nil or entry[2] ~= nil then
				error(label .. ": a make entry is {make = name, " .. amount .. " = n}", 3)
			end
			compiled.make, compiled[amount] = entry.make, entry[amount]
		else
			if not isCode(entry[1]) or entry[amount] ~= nil then
				error(label .. ": " .. tostring(entry[1]) .. " is not an item rawcode", 3)
			end
			compiled.code, compiled.typeId, compiled[amount] = entry[1], FourCC(entry[1]), entry[2]
		end
		if amount == "chance" then
			checkPercent(compiled.chance, label, "chance")
		elseif type(compiled.weight) ~= "number" or compiled.weight <= 0 then
			error(label .. ": weight must be above 0", 3)
		end
		if compiled.when ~= nil and type(compiled.when) ~= "function" then
			error(label .. ": when must be a function", 3)
		end
		return compiled
	end

	function Drops.compileItems(items, name)
		if type(items) ~= "table" or #items == 0 then
			error(name .. ": no items", 2)
		end
		local list = {}
		for i = 1, #items do
			list[i] = compileEntry(items[i], name .. " item " .. i, "chance")
		end
		return list
	end

	local GROUP_KEYS = {name = true, chance = true, items = true}

	function Drops.compileGroups(groups, name)
		if type(groups) ~= "table" or #groups == 0 then
			error(name .. ": no groups", 2)
		end
		local list, names = {}, {}
		for i = 1, #groups do
			local group = groups[i]
			local label = name .. " group " .. i
			checkKeys(group, GROUP_KEYS, label)
			if type(group.name) ~= "string" or names[group.name] then
				error(label .. ": missing or duplicate group name " .. tostring(group.name), 2)
			end
			names[group.name] = true
			label = name .. " " .. group.name
			checkPercent(group.chance, label, "chance")
			if type(group.items) ~= "table" or #group.items == 0 then
				error(label .. ": no items", 2)
			end
			local entries = {}
			for j = 1, #group.items do
				entries[j] = compileEntry(group.items[j], label .. " item " .. j, "weight")
			end
			list[i] = {name = group.name, chance = group.chance, entries = entries}
		end
		return list
	end

	function Drops.compile(zones, bosses)
		local creeps, byUnit, zoneNames = {}, {}, {}
		for i = 1, #zones do
			local zone = zones[i]
			if type(zone.zone) ~= "string" or zoneNames[zone.zone] then
				error("Drops: zone " .. i .. " has no name or a duplicate name " .. tostring(zone.zone), 2)
			end
			zoneNames[zone.zone] = true
			for j = 1, #(zone.creeps or {}) do
				local row = zone.creeps[j]
				local name = "Drops: " .. zone.zone .. " " .. tostring(row.unit)
				checkKeys(row, {unit = true, groups = true}, name)
				if not isCode(row.unit) then
					error(name .. ": unit is not a rawcode", 2)
				end
				if byUnit[row.unit] then
					error(name .. ": unit listed twice", 2)
				end
				local compiled = {zone = zone.zone, unit = row.unit, typeId = FourCC(row.unit), groups = Drops.compileGroups(row.groups, name)}
				byUnit[row.unit] = compiled
				creeps[#creeps + 1] = compiled
			end
		end
		local bossRows, byBoss = {}, {}
		for i = 1, #bosses do
			local row = bosses[i]
			local name = "Drops: boss " .. tostring(row.boss)
			checkKeys(row, {boss = true, items = true}, name)
			if type(row.boss) ~= "string" or byBoss[row.boss] then
				error(name .. ": missing or duplicate boss id", 2)
			end
			local compiled = {boss = row.boss, entries = Drops.compileItems(row.items, name)}
			byBoss[row.boss] = compiled
			bossRows[#bossRows + 1] = compiled
		end
		return creeps, bossRows
	end

	Drops.creeps, Drops.bosses = Drops.compile(ZONES, BOSSES)

	local function open(entry)
		return entry.when == nil or entry.when()
	end

	-- random() returns a number in [0, 100]; an entry hits when it is at most the chance. An entry whose when is false does not roll.
	function Drops.roll(entries, random)
		local hits = {}
		for i = 1, #entries do
			local entry = entries[i]
			if open(entry) and random() <= entry.chance then
				hits[#hits + 1] = entry
			end
		end
		return hits
	end

	-- roll in [0, 100] picks along the summed weights (field "weight", or "chance" for boss entries): 0 is the first entry, 100 the last.
	function Drops.pickWeighted(entries, roll, field)
		field = field or "weight"
		local total = 0
		for i = 1, #entries do
			total = total + entries[i][field]
		end
		local target, sum = roll / 100 * total, 0
		for i = 1, #entries do
			sum = sum + entries[i][field]
			if target <= sum then
				return i, entries[i]
			end
		end
		return #entries, entries[#entries]
	end

	Drops.BOSS_MINIMUM = 3

	-- Tops hits up to `minimum` from the entries that missed, weighted by chance, each at most once; gated entries
	-- (`when`, chain trophies) neither count nor are drawn.
	function Drops.atLeast(entries, hits, minimum, random)
		local hit, count = {}, 0
		for i = 1, #hits do
			hit[hits[i]] = true
			if hits[i].when == nil then
				count = count + 1
			end
		end
		local pool = {}
		for i = 1, #entries do
			if entries[i].when == nil and not hit[entries[i]] then
				pool[#pool + 1] = entries[i]
			end
		end
		local out = {table.unpack(hits)}
		while count < minimum and #pool > 0 do
			local i, entry = Drops.pickWeighted(pool, random(), "chance")
			out[#out + 1] = entry
			table.remove(pool, i)
			count = count + 1
		end
		return out
	end

	function Drops.rollBoss(entries, random)
		return Drops.atLeast(entries, Drops.roll(entries, random), Drops.BOSS_MINIMUM, random)
	end

	-- Each group rolls on its own (one roll for the group, one for the pick); a group whose items are all gated off does not roll.
	function Drops.rollGroups(groups, random)
		local hits = {}
		for i = 1, #groups do
			local group = groups[i]
			local eligible = {}
			for j = 1, #group.entries do
				if open(group.entries[j]) then
					eligible[#eligible + 1] = group.entries[j]
				end
			end
			if #eligible > 0 and random() <= group.chance then
				local _, entry = Drops.pickWeighted(eligible, random())
				hits[#hits + 1] = entry
			end
		end
		return hits
	end

	Drops.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	local makers = {}

	-- A maker creates the item itself (e.g. a base item with rolled affixes) and returns it.
	function Drops.maker(name, fn)
		assert(type(name) == "string" and type(fn) == "function", "Drops.maker: name and function expected")
		assert(makers[name] == nil, "Drops.maker: " .. name .. " registered twice")
		makers[name] = fn
	end

	function Drops.spawn(hits, x, y, source)
		local items = {}
		for i = 1, #hits do
			local entry = hits[i]
			local item
			if entry.make then
				item = makers[entry.make](x, y, source)
			else
				item = CreateItem(entry.typeId, x, y)
			end
			if item ~= nil then
				items[#items + 1] = item
			end
		end
		return items
	end

	local function announce(name, items)
		local all = GetPlayersAll()
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00Congratulations! You killed: " .. name .. " |cffffcc00!|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00Your reward:|r")
		for i = 1, #items do
			DisplayTimedTextToForce(all, 30.00, GetItemName(items[i]))
		end
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
	end

	local creepByType = {}

	local function onDeath(u)
		if IsUnitHidden(u) then
			return
		end
		local x, y = GetUnitX(u), GetUnitY(u)
		for i = 1, #Drops.bosses do
			local row = Drops.bosses[i]
			if row.def ~= nil and row.def.unit == u then
				local items = Drops.spawn(Drops.rollBoss(row.entries, Drops.random), x, y, u)
				announce(row.def.name or GetUnitName(u), items)
				return
			end
		end
		local row = creepByType[GetUnitTypeId(u)]
		if row ~= nil then
			local items = Drops.spawn(Drops.rollGroups(row.groups, Drops.random), x, y, u)
			if #items > 0 then
				DestroyEffect(AddSpecialEffect(CREEP_EFFECT, x, y))
			end
		end
	end

	-- Returns the problems and the set of rows that have one; the other rows stay usable.
	function Drops.verify(creeps, bosses, exists)
		local problems, broken = {}, {}
		local function report(row, text)
			problems[#problems + 1] = text
			broken[row] = true
		end
		local function entries(row, list, name)
			for i = 1, #list do
				local entry = list[i]
				if entry.make then
					if makers[entry.make] == nil then
						report(row, name .. ": no maker " .. entry.make)
					end
				elseif not exists.item(entry.code) then
					report(row, name .. ": " .. entry.code .. " is not an item type")
				end
			end
		end
		for i = 1, #creeps do
			local name = "Drops: " .. creeps[i].zone .. " " .. creeps[i].unit
			if not exists.unit(creeps[i].unit) then
				report(creeps[i], name .. ": not a unit type")
			end
			for j = 1, #creeps[i].groups do
				entries(creeps[i], creeps[i].groups[j].entries, name)
			end
		end
		for i = 1, #bosses do
			local name = "Drops: boss " .. bosses[i].boss
			if not exists.boss(bosses[i].boss) then
				report(bosses[i], name .. ": no Boss.define with this id")
			end
			entries(bosses[i], bosses[i].entries, name)
		end
		return problems, broken
	end

	local function memo(probe)
		local known = {}
		return function(code)
			if known[code] == nil then
				known[code] = probe(code)
			end
			return known[code]
		end
	end

	function Drops.init()
		local x, y = GetRectCenterX(gg_rct________________110), GetRectCenterY(gg_rct________________110)
		local problems, broken = Drops.verify(Drops.creeps, Drops.bosses, {
			item = memo(function(code)
				local item = CreateItem(FourCC(code), x, y)
				if item == nil then
					return false
				end
				RemoveItem(item)
				return true
			end),
			unit = memo(function(code)
				local unit = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(code), x, y, bj_UNIT_FACING)
				if unit == nil then
					return false
				end
				RemoveUnit(unit)
				return true
			end),
			boss = function(id)
				return Boss.get(id) ~= nil
			end,
		})
		for i = 1, #Drops.creeps do
			local row = Drops.creeps[i]
			row.live = not broken[row]
			creepByType[row.typeId] = row.live and row or nil
		end
		for i = 1, #Drops.bosses do
			local row = Drops.bosses[i]
			row.live = not broken[row]
			row.def = row.live and Boss.get(row.boss) or nil
		end
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
		if #problems > 0 then
			error("rows skipped: " .. table.concat(problems, "; "))
		end
	end
end

function GoldCoin_OnPickup(unit, item)
	if GetItemTypeId(item) == FourCC("I029") then
		local owner = GetOwningPlayer(unit)
		SetPlayerStateBJ(owner, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(owner, PLAYER_STATE_RESOURCE_GOLD) + (GetRandomInt(10, 15) + (GetUnitLevel(unit) * 2)))
	end
end

Drops = {}

do
	local CREEP_EFFECT = "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl"

	-- pick "one": entries roll in order and the first hit is the only drop; pick "each": every entry rolls on its own.
	-- An entry is {item, chance} or {make = name, chance = n}; `when` gates it at death time;
	-- `independent = true` rolls on its own and never ends a "one" cascade.
	-- Crafted items come finished only from bosses; creeps drop their recipe, the item itself at 0.1 % at most.
	local ZONES = {
		{zone = "Wolf Forest", creeps = {
			{unit = "n001", items = {{"I01F", 5}, {"I00F", 5}, {"I00I", 5}}},
			{unit = "n002", items = {{"I00C", 5}, {"I008", 5}, {"I00G", 5}}},
			{unit = "n005", items = {{"I01F", 4}, {"I00A", 5}, {"I015", 5}}},
		}},
		{zone = "Deep Forest", creeps = {
			{unit = "n009", items = {{"I01F", 5}, {"I00H", 5}, {"I00D", 6}}},
			{unit = "n007", items = {{"I01F", 10}, {"I00J", 5}, {"I02C", 5}, {"I01P", 5}}},
			{unit = "n00H", items = {{"I01H", 5}, {"I018", 10}, {"I00B", 5}, {"I000", 5}}},
		}},
		{zone = "Poisonous Lands", creeps = {
			{unit = "n00C", items = {{"I02H", 5}, {"I01M", 5}, {"I00B", 5}, {"I000", 5}, {"I01L", 0.1}}},
			{unit = "n00D", items = {{"I01N", 5}, {"I02G", 5}, {"I02E", 5}, {"I00L", 5}, {"I01O", 0.1}}},
		}},
		{zone = "Magic Grove", creeps = {
			{unit = "n006", items = {{"I02R", 5}, {"I025", 5}, {"I02W", 5}, {"I022", 5}, {"I02N", 0.1}, {"I024", 0.1}, {"I027", 0.1}, {"I01E", 0.1}}},
			{unit = "n003", items = {{"I02T", 5}, {"I01T", 5}, {"I01A", 5}, {"I02Q", 5}, {"I02O", 0.1}, {"I01Q", 0.1}, {"I021", 0.1}, {"I026", 0.1}}},
		}},
		{zone = "Frozen Valley", creeps = {
			{unit = "ngh2", items = {{"I03I", 10, independent = true}, {"I044", 1}, {"I03C", 1}, {"I045", 1}}},
			{unit = "ndmu", items = {{"I03I", 12, independent = true}, {"I039", 1}, {"I03A", 1}, {"I045", 0.5}}},
			{unit = "n019", items = {{"I03I", 14, independent = true}, {"I561", 0.75}, {"I562", 0.75}, {"I044", 0.5}, {"I03R", 0.1}, {"I03U", 0.1}}},
			{unit = "n01A", items = {{"I03I", 16, independent = true}, {"I560", 0.75}, {"I562", 0.75}, {"I039", 0.5}, {"I03N", 0.1}, {"I03U", 0.1}}},
		}},
		{zone = "The Deadly Way", creeps = {
			{unit = "n5C1", items = {{"I540", 12, independent = true}, {"I502", 1}, {"I500", 1}, {"I555", 0.5}}},
			{unit = "n5C4", items = {{"I540", 12, independent = true}, {"I541", 10, independent = true}, {"I565", 0.75}, {"I503", 1}, {"I555", 0.5}, {"I516", 0.1}}},
			{unit = "n5C5", items = {{"I540", 14, independent = true}, {"I554", 1}, {"I505", 1}, {"I553", 0.5}}},
			{unit = "n5C6", items = {{"I540", 14, independent = true}, {"I542", 10, independent = true}, {"I564", 0.75}, {"I554", 0.5}, {"I505", 0.5}, {"I513", 0.1}}},
			{unit = "n5C7", items = {{"I540", 20, independent = true}, {"I540", 20, independent = true}, {"I563", 1}, {"I553", 1}, {"I500", 0.5}, {"I510", 0.1}}},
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

	local ENTRY_KEYS = {[1] = true, [2] = true, make = true, chance = true, when = true, independent = true}

	function Drops.compileItems(items, name)
		if type(items) ~= "table" or #items == 0 then
			error(name .. ": no items", 2)
		end
		local list = {}
		for i = 1, #items do
			local entry = items[i]
			local label = name .. " item " .. i
			for key in pairs(entry) do
				if not ENTRY_KEYS[key] then
					error(label .. ": unknown field " .. tostring(key), 2)
				end
			end
			local compiled = {when = entry.when, independent = entry.independent}
			if entry.independent ~= nil and entry.independent ~= true then
				error(label .. ": independent must be true or absent", 2)
			end
			if entry.make ~= nil then
				if type(entry.make) ~= "string" or entry[1] ~= nil or entry[2] ~= nil then
					error(label .. ": a make entry is {make = name, chance = n}", 2)
				end
				compiled.make, compiled.chance = entry.make, entry.chance
			else
				if not isCode(entry[1]) or entry.chance ~= nil then
					error(label .. ": " .. tostring(entry[1]) .. " is not an item rawcode", 2)
				end
				compiled.code, compiled.typeId, compiled.chance = entry[1], FourCC(entry[1]), entry[2]
			end
			if type(compiled.chance) ~= "number" or compiled.chance <= 0 or compiled.chance > 100 then
				error(label .. ": chance must be above 0 and at most 100", 2)
			end
			if compiled.when ~= nil and type(compiled.when) ~= "function" then
				error(label .. ": when must be a function", 2)
			end
			list[i] = compiled
		end
		return list
	end

	local function pickOf(row, default, name)
		local pick = row.pick or default
		if pick ~= "one" and pick ~= "each" then
			error(name .. ": pick must be \"one\" or \"each\"", 3)
		end
		return pick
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
				if not isCode(row.unit) then
					error(name .. ": unit is not a rawcode", 2)
				end
				if byUnit[row.unit] then
					error(name .. ": unit listed twice", 2)
				end
				local compiled = {zone = zone.zone, unit = row.unit, typeId = FourCC(row.unit), pick = pickOf(row, "one", name), entries = Drops.compileItems(row.items, name)}
				byUnit[row.unit] = compiled
				creeps[#creeps + 1] = compiled
			end
		end
		local bossRows, byBoss = {}, {}
		for i = 1, #bosses do
			local row = bosses[i]
			local name = "Drops: boss " .. tostring(row.boss)
			if type(row.boss) ~= "string" or byBoss[row.boss] then
				error(name .. ": missing or duplicate boss id", 2)
			end
			local compiled = {boss = row.boss, pick = pickOf(row, "each", name), entries = Drops.compileItems(row.items, name)}
			byBoss[row.boss] = compiled
			bossRows[#bossRows + 1] = compiled
		end
		return creeps, bossRows
	end

	Drops.creeps, Drops.bosses = Drops.compile(ZONES, BOSSES)

	-- random() returns a number in [0, 100]; an entry hits when it is at most the chance.
	function Drops.roll(entries, pick, random)
		local hits = {}
		local picked = false
		for i = 1, #entries do
			local entry = entries[i]
			local cascades = pick == "one" and not entry.independent
			if not (cascades and picked) and (entry.when == nil or entry.when()) and random() <= entry.chance then
				hits[#hits + 1] = entry
				picked = picked or cascades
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
				local items = Drops.spawn(Drops.roll(row.entries, row.pick, Drops.random), x, y, u)
				announce(row.def.name or GetUnitName(u), items)
				return
			end
		end
		local row = creepByType[GetUnitTypeId(u)]
		if row ~= nil then
			local items = Drops.spawn(Drops.roll(row.entries, row.pick, Drops.random), x, y, u)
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
		local function entries(row, name)
			for i = 1, #row.entries do
				local entry = row.entries[i]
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
			entries(creeps[i], name)
		end
		for i = 1, #bosses do
			local name = "Drops: boss " .. bosses[i].boss
			if not exists.boss(bosses[i].boss) then
				report(bosses[i], name .. ": no Boss.define with this id")
			end
			entries(bosses[i], name)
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

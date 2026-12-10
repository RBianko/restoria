Drops = {}

do
	local CREEP_EFFECT = "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl"

	-- Each group rolls once and drops one item by weight; creeps drop a crafted item at 0.5 % per group at most.
	local ZONES = {
		{zone = "Wolf Forest", creeps = {
			{unit = "n001", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {"I00F", "I00I"}},
				{name = "elixirs", chance = 2.5, items = {"I017", "I018"}},
			}},
			{unit = "n002", groups = {
				{name = "gear", chance = 5, items = {"I00C", "I008", "I00G"}},
				{name = "resources", chance = 2.5, items = {"I01F"}},
				{name = "elixirs", chance = 2.5, items = {"I017", "I018"}},
			}},
			{unit = "n005", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {"I00A", "I015"}},
				{name = "resources", chance = 2.5, items = {"I01H"}},
				{name = "elixirs", chance = 2.5, items = {"I017", "I018"}},
			}},
		}},
		{zone = "Deep Forest", creeps = {
			{unit = "n009", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {{"I00H", 5}, {"I00D", 6}}},
				{name = "elixirs", chance = 2.5, items = {"I017", "I018"}},
			}},
			{unit = "n007", groups = {
				{name = "materials", chance = 10, items = {"I01F"}},
				{name = "gear", chance = 5, items = {"I00J", "I02C", "I01P"}},
				{name = "resources", chance = 2.5, items = {"I01U"}},
				{name = "elixirs", chance = 2.5, items = {"I017", "I018"}},
			}},
			{unit = "n00H", groups = {
				{name = "materials", chance = 10, items = {"I01H"}},
				{name = "gear", chance = 5, items = {{"I018", 10}, {"I00B", 5}, {"I000", 5}}},
				{name = "resources", chance = 2.5, items = {"I016"}},
				{name = "elixirs", chance = 2.5, items = {"I017", "I018"}},
			}},
		}},
		{zone = "Poisonous Lands", creeps = {
			{unit = "n00C", groups = {
				{name = "recipes", chance = 2.5, items = {"I01M"}},
				{name = "gear", chance = 5, items = {"I02H", "I00B", "I000"}},
				{name = "crafted", chance = 0.1, items = {"I01L"}},
				{name = "resources", chance = 2.5, items = {"I016"}},
				{name = "elixirs", chance = 2.5, items = {"I566", "I567"}},
			}},
			{unit = "n00D", groups = {
				{name = "recipes", chance = 2.5, items = {"I01N"}},
				{name = "gear", chance = 5, items = {"I02G", "I02E", "I00L"}},
				{name = "crafted", chance = 0.1, items = {"I01O"}},
				{name = "resources", chance = 2.5, items = {"I01F", "I016"}},
				{name = "elixirs", chance = 2.5, items = {"I566", "I567"}},
			}},
		}},
		{zone = "Magic Grove", creeps = {
			{unit = "n006", groups = {
				{name = "recipes", chance = 2.5, items = {"I02R", "I025", "I02W", "I022"}},
				{name = "crafted", chance = 0.4, items = {"I02N", "I024", "I027", "I01E"}},
				{name = "resources", chance = 2.5, items = {"I01U"}},
				{name = "elixirs", chance = 2.5, items = {"I566", "I567"}},
			}},
			{unit = "n003", groups = {
				{name = "recipes", chance = 2.5, items = {"I02T", "I01T", "I01A", "I02Q"}},
				{name = "crafted", chance = 0.4, items = {"I02O", "I01Q", "I021", "I026"}},
				{name = "resources", chance = 2.5, items = {"I01F"}},
				{name = "elixirs", chance = 2.5, items = {"I566", "I567"}},
			}},
		}},
		{zone = "Bandit Camps", creeps = {
			{unit = "n00J", groups = {
				{name = "resources", chance = 2.5, items = {"I01I", "I01K"}},
				{name = "elixirs", chance = 2.5, items = {"I566", "I567"}},
			}},
			{unit = "n00K", groups = {
				{name = "resources", chance = 2.5, items = {"I01I", "I023"}},
				{name = "elixirs", chance = 2.5, items = {"I566", "I567"}},
			}},
		}},
		{zone = "Frozen Valley", creeps = {
			{unit = "ngh2", groups = {
				{name = "recipes", chance = 2.5, items = {"I044", "I045"}},
				{name = "materials", chance = 10, items = {"I03I"}},
				{name = "gear", chance = 1, items = {"I03C"}},
				{name = "resources", chance = 2.5, items = {"I01I"}},
				{name = "elixirs", chance = 2.5, items = {"I568", "I569"}},
			}},
			{unit = "ndmu", groups = {
				{name = "recipes", chance = 2.5, items = {"I045"}},
				{name = "materials", chance = 12, items = {"I03I"}},
				{name = "gear", chance = 2, items = {"I039", "I03A"}},
				{name = "resources", chance = 2.5, items = {"I01K", "I023"}},
				{name = "elixirs", chance = 2.5, items = {"I568", "I569"}},
			}},
			{unit = "n019", groups = {
				{name = "recipes", chance = 2.5, items = {{"I561", 0.75}, {"I562", 0.75}, {"I044", 0.5}}},
				{name = "materials", chance = 14, items = {"I03I"}},
				{name = "crafted", chance = 0.2, items = {"I03R", "I03U"}},
				{name = "elixirs", chance = 2.5, items = {"I568", "I569"}},
			}},
			{unit = "n01A", groups = {
				{name = "recipes", chance = 2.5, items = {"I560", "I562"}},
				{name = "materials", chance = 16, items = {"I03I"}},
				{name = "gear", chance = 0.5, items = {"I039"}},
				{name = "crafted", chance = 0.2, items = {"I03N", "I03U"}},
				{name = "elixirs", chance = 2.5, items = {"I568", "I569"}},
			}},
		}},
		{zone = "The Deadly Way", creeps = {
			{unit = "n5C1", groups = {
				{name = "recipes", chance = 2.5, items = {"I555"}},
				{name = "materials", chance = 12, items = {"I540"}},
				{name = "gear", chance = 2, items = {"I502", "I500"}},
				{name = "elixirs", chance = 2.5, items = {"I56A", "I56B"}},
			}},
			{unit = "n5C4", groups = {
				{name = "recipes", chance = 2.5, items = {{"I565", 0.75}, {"I555", 0.5}}},
				{name = "materials", chance = 12, items = {{"I540", 12}, {"I541", 10}}},
				{name = "gear", chance = 1, items = {"I503"}},
				{name = "crafted", chance = 0.1, items = {"I516"}},
				{name = "elixirs", chance = 2.5, items = {"I56A", "I56B"}},
			}},
			{unit = "n5C5", groups = {
				{name = "recipes", chance = 2.5, items = {{"I554", 1}, {"I553", 0.5}}},
				{name = "materials", chance = 14, items = {"I540"}},
				{name = "gear", chance = 1, items = {"I505"}},
				{name = "resources", chance = 2.5, items = {"I01I"}},
				{name = "elixirs", chance = 2.5, items = {"I56A", "I56B"}},
			}},
			{unit = "n5C6", groups = {
				{name = "recipes", chance = 2.5, items = {{"I564", 0.75}, {"I554", 0.5}}},
				{name = "materials", chance = 14, items = {{"I540", 14}, {"I542", 10}}},
				{name = "gear", chance = 0.5, items = {"I505"}},
				{name = "crafted", chance = 0.1, items = {"I513"}},
				{name = "elixirs", chance = 2.5, items = {"I56A", "I56B"}},
			}},
			{unit = "n5C7", groups = {
				{name = "recipes", chance = 2.5, items = {"I563", "I553"}},
				{name = "materials", chance = 20, items = {"I540"}},
				{name = "gear", chance = 0.5, items = {"I500"}},
				{name = "crafted", chance = 0.1, items = {"I510"}},
				{name = "resources", chance = 2.5, items = {"I01J"}},
				{name = "elixirs", chance = 2.5, items = {"I56A", "I56B"}},
			}},
		}},
	}

	-- `always` drops all, `slot` draws 1 (2 at 4+ players), `chance` drops 1 on a hit; counts are for 3 players.
	local BOSSES = {
		{boss = "vulfern", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 2}, {"I01F", count = 3}}},
			{name = "gear", slot = true, items = {{"I02A", 15}, {"I00K", 30}, {"I02U", 25}, {"I00A", 15}, {"I00C", 15}}},
			{name = "recipes", slot = true, items = {{"I01B", 40}, {"I01Z", 40}, {"I01M", 20}}},
			{name = "books", slot = true, items = {{"I001", 50}, {"I002", 25}, {"I00Y", 25}}},
			{name = "materials", chance = 50, scaled = true, items = {{"I01H", 1, count = 2}, "I020", "I01J"}},
			{name = "unique", chance = 9.6, items = {"I598"}},
		}},
		{boss = "bernaoz", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, "I01J"}},
			{name = "gear", slot = true, items = {{"I012", 20}, {"I00B", 25}, {"I00L", 20}, {"I00J", 20}, {"I01L", 15}}},
			{name = "recipes", slot = true, items = {{"I01M", 50}, {"I01N", 30}, {"I022", 20}}},
			{name = "books", slot = true, items = {{"I00S", 25}, {"I004", 25}, {"I00W", 25}, {"I00X", 25}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I01K", 1, count = 2}, {"I020", 1, count = 2}, "I01I"}},
			{name = "unique", chance = 9.6, items = {"I599"}},
		}},
		{boss = "taro", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, "I01I"}},
			{name = "gear", slot = true, items = {{"I02C", 25}, {"I01P", 25}, {"I01O", 20}, {"I000", 15}, {"I02G", 15}}},
			{name = "recipes", slot = true, items = {{"I01N", 50}, {"I01M", 30}, {"I025", 20}}},
			{name = "books", slot = true, items = {{"I00U", 25}, {"I00V", 25}, {"I003", 25}, {"I00Z", 25}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I01J", 1, count = 2}, {"I020", 1, count = 2}, "I01K"}},
			{name = "unique", chance = 9.6, items = {"I59A"}},
			{name = "trophies", always = true, items = {"I019"}},
		}},
		{boss = "amatista", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, {"I020", count = 4}}},
			{name = "gear", slot = true, items = {{"I02I", 25}, {"I01E", 15}, {"I024", 15}, {"I026", 15}, {"I02N", 15}}},
			{name = "recipes", slot = true, items = {{"I025", 25}, {"I02Q", 25}, {"I022", 25}, {"I02R", 25}}},
			{name = "books", slot = true, items = {{"I02Y", 40}, {"I035", 60}}},
			{name = "materials", chance = 80, scaled = true, items = {{"I01J", 1, count = 3}, {"I01I", 1, count = 2}, {"I01K", 1, count = 2}}},
			{name = "unique", chance = 9.6, items = {"I02P"}},
		}},
		{boss = "noaru", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, {"I020", count = 3}}},
			{name = "gear", slot = true, items = {{"I007", 12}, {"I013", 12}, {"I027", 12}, {"I028", 12}, {"I02M", 12}, {"I02O", 12}, {"I02Z", 14}, {"I030", 14}}},
			{name = "recipes", slot = true, items = {{"I02S", 20}, {"I02X", 20}, {"I02W", 20}, {"I02T", 20}, {"I01T", 20}}},
			{name = "books", slot = true, items = {{"I02Y", 20}, {"I035", 40}, {"I037", 40}}},
			{name = "materials", chance = 75, scaled = true, items = {{"I023", 1, count = 3}, {"I01K", 1, count = 3}, {"I01V", 1, count = 3}}},
			{name = "unique", chance = 9.6, items = {"I59B"}},
		}},
		{boss = "cospar", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, "I596", {"I5E2", count = {0, 3}}}},
			{name = "gear", slot = true, items = {"I588", "I589", "I58A", "I58B", "I58C", "I58D"}},
			{name = "recipes", slot = true, items = {"I593", "I594", "I595"}},
			{name = "books", slot = true, items = {{"I035", 20}, {"I037", 40}, {"I038", 40}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I01K", 1, count = 4}, {"I01I", 1, count = 3}, {"I01J", 1, count = 4}}},
			{name = "unique", chance = 9.6, items = {"I597"}},
		}},
		{boss = "askara", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, "I03J", {"I03I", count = 3}, {"I5E2", count = {0, 3}}}},
			{name = "gear", slot = true, items = {{"I03Q", 30}, {"I03R", 20}, {"I03S", 20}, {"I03B", 15}, {"I03C", 15}}},
			{name = "recipes", slot = true, items = {{"I561", 40}, {"I03Z", 30}, {"I044", 30}}},
			{name = "books", slot = true, items = {{"I037", 50}, {"I038", 50}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I01Y", 1, count = 2}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
			{name = "unique", chance = 9.6, items = {"I03W"}},
		}},
		{boss = "cronk", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, {"I03K", count = 2}, {"I03I", count = 4}, {"I5E2", count = {0, 3}}}},
			{name = "gear", slot = true, items = {{"I03T", 30}, {"I03U", 20}, {"I03V", 20}, {"I03D", 15}, {"I03A", 15}}},
			{name = "recipes", slot = true, items = {{"I562", 40}, {"I040", 30}, {"I045", 30}}},
			{name = "books", slot = true, items = {{"I037", 25}, {"I038", 75}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I01X", 2, count = 2}, {"I01W", 1, count = 2}, {"I01Y", 1, count = 2}}},
			{name = "unique", chance = 9.6, items = {"I03X"}},
		}},
		{boss = "balar", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 5}, "I03L", {"I03I", count = 5}, {"I5E3", count = {0, 3}}}},
			{name = "gear", slot = true, items = {{"I03P", 30}, {"I03N", 20}, {"I03O", 20}, {"I03E", 15}, {"I039", 15}}},
			{name = "recipes", slot = true, items = {{"I560", 40}, {"I041", 30}, {"I03M", 30}}},
			{name = "books", slot = true, items = {{"I038", 40}, {"I2B1", 60}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I01Y", 2, count = 3}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
			{name = "unique", chance = 8, items = {"I03Y"}},
		}},
		{boss = "grif", groups = {
			{name = "always", always = true, scaled = true, items = {{"I029", count = 6}, {"I543", count = 2}, {"I540", count = 6}, {"I5E3", count = {0, 3}}}},
			{name = "gear", slot = true, items = {{"I512", 25}, {"I514", 25}, {"I518", 25}, {"I511", 9}, {"I515", 8}, {"I517", 8}}},
			{name = "recipes", slot = true, items = {{"I563", 2}, {"I564", 2}, {"I565", 2}, "I550", "I551", "I552"}},
			{name = "books", slot = true, items = {{"I2B1", 30}, {"I2B2", 30}, {"I2B3", 20}, {"I2U1", 20}}},
			{name = "materials", chance = 60, scaled = true, items = {{"I541", 1, count = 4}, {"I542", 1, count = 4}, {"I01Y", 1, count = 4}}},
			{name = "unique", chance = 22.4, items = {{"I520", 10}, {"I521", 10}, {"I522", 8}}},
		}},
	}

	for i = 1, #Chain.STEPS do
		local step = Chain.STEPS[i]
		local row = nil
		for j = 1, #BOSSES do
			if BOSSES[j].boss == step.boss then
				row = BOSSES[j]
			end
		end
		if row == nil then
			row = {boss = step.boss, groups = {}}
			BOSSES[#BOSSES + 1] = row
		end
		local trophies = nil
		for j = 1, #row.groups do
			if row.groups[j].name == "trophies" then
				trophies = row.groups[j]
			end
		end
		if trophies == nil then
			trophies = {name = "trophies", always = true, items = {}}
			row.groups[#row.groups + 1] = trophies
		end
		trophies.items[#trophies.items + 1] = {step.trophy, when = function()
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

	-- weighted: slot and chance entries ("I03W" or {"I03Q", weight}); otherwise always entries ("I029" or {"I029", count = n}).
	local function compileEntry(entry, label, weighted, counted)
		if type(entry) == "string" then
			entry = weighted and {entry, 1} or {entry}
		end
		if type(entry) ~= "table" then
			error(label .. ": " .. tostring(entry) .. " is not an item rawcode", 3)
		end
		checkKeys(entry, {[1] = true, [2] = weighted or nil, make = true, weight = weighted or nil, count = counted or nil, when = true}, label)
		local compiled = {when = entry.when, count = entry.count or 1, weight = weighted and (entry.weight or entry[2]) or nil}
		if type(compiled.count) == "table" then
			local range = compiled.count
			checkKeys(range, {[1] = true, [2] = true}, label .. " count")
			if math.type(range[1]) ~= "integer" or math.type(range[2]) ~= "integer" or range[1] < 0 or range[2] <= range[1] then
				error(label .. ": a count range is {low, high} with integers 0 <= low < high", 3)
			end
			compiled.count, compiled.countRange = nil, {range[1], range[2]}
		end
		if entry.make ~= nil then
			if type(entry.make) ~= "string" or entry[1] ~= nil or entry[2] ~= nil then
				error(label .. ": a make entry is {make = name" .. (weighted and ", weight = n}" or "}"), 3)
			end
			compiled.make = entry.make
		else
			if not isCode(entry[1]) or entry.weight ~= nil then
				error(label .. ": " .. tostring(entry[1]) .. " is not an item rawcode", 3)
			end
			compiled.code, compiled.typeId = entry[1], FourCC(entry[1])
		end
		if weighted and (type(compiled.weight) ~= "number" or compiled.weight <= 0) then
			error(label .. ": weight must be above 0", 3)
		end
		if compiled.countRange == nil and (math.type(compiled.count) ~= "integer" or compiled.count < 1) then
			error(label .. ": count must be a positive integer", 3)
		end
		if compiled.when ~= nil and type(compiled.when) ~= "function" then
			error(label .. ": when must be a function", 3)
		end
		return compiled
	end

	local CREEP_GROUP = {name = true, chance = true, items = true}
	local BOSS_GROUP = {name = true, chance = true, always = true, slot = true, scaled = true, items = true}

	-- Creep groups are chance groups only; boss groups take any kind.
	function Drops.compileGroups(groups, name, boss)
		if type(groups) ~= "table" or #groups == 0 then
			error(name .. ": no groups", 2)
		end
		local list, names = {}, {}
		for i = 1, #groups do
			local group = groups[i]
			local label = name .. " group " .. i
			checkKeys(group, boss and BOSS_GROUP or CREEP_GROUP, label)
			if type(group.name) ~= "string" or names[group.name] then
				error(label .. ": missing or duplicate group name " .. tostring(group.name), 2)
			end
			names[group.name] = true
			label = name .. " " .. group.name
			local kinds = (group.always == true and 1 or 0) + (group.slot == true and 1 or 0) + (group.chance ~= nil and 1 or 0)
			if kinds ~= 1 or (group.always ~= nil and group.always ~= true) or (group.slot ~= nil and group.slot ~= true) then
				error(label .. ": a group is exactly one of always = true, slot = true or chance = n", 2)
			end
			local kind = group.always and "always" or group.slot and "slot" or "chance"
			if kind == "chance" then
				checkPercent(group.chance, label, "chance")
			end
			if group.scaled ~= nil and (group.scaled ~= true or kind == "slot") then
				error(label .. ": scaled = true is for always and chance groups", 2)
			end
			if type(group.items) ~= "table" or #group.items == 0 then
				error(label .. ": no items", 2)
			end
			local entries, codes = {}, {}
			for j = 1, #group.items do
				local entry = compileEntry(group.items[j], label .. " item " .. j, kind ~= "always", boss)
				if kind == "slot" and entry.code ~= nil then
					if codes[entry.code] then
						error(label .. ": " .. entry.code .. " twice in a slot", 2)
					end
					codes[entry.code] = true
				end
				entries[j] = entry
			end
			if kind == "slot" and #entries < 2 then
				error(label .. ": a slot needs at least 2 items", 2)
			end
			list[i] = {name = group.name, kind = kind, chance = group.chance, scaled = group.scaled == true, entries = entries}
		end
		return list
	end

	local function neverEmpty(groups)
		for i = 1, #groups do
			if groups[i].kind ~= "chance" then
				for j = 1, #groups[i].entries do
					local entry = groups[i].entries[j]
					if entry.when == nil and (entry.countRange == nil or entry.countRange[1] > 0) then
						return true
					end
				end
			end
		end
		return false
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
				local compiled = {zone = zone.zone, unit = row.unit, typeId = FourCC(row.unit), groups = Drops.compileGroups(row.groups, name, false)}
				byUnit[row.unit] = compiled
				creeps[#creeps + 1] = compiled
			end
		end
		local bossRows, byBoss = {}, {}
		for i = 1, #bosses do
			local row = bosses[i]
			local name = "Drops: boss " .. tostring(row.boss)
			checkKeys(row, {boss = true, groups = true}, name)
			if type(row.boss) ~= "string" or byBoss[row.boss] then
				error(name .. ": missing or duplicate boss id", 2)
			end
			local compiled = {boss = row.boss, groups = Drops.compileGroups(row.groups, name, true)}
			if not neverEmpty(compiled.groups) then
				error(name .. ": no always or slot group with an ungated item", 2)
			end
			byBoss[row.boss] = compiled
			bossRows[#bossRows + 1] = compiled
		end
		return creeps, bossRows
	end

	Drops.creeps, Drops.bosses = Drops.compile(ZONES, BOSSES)

	local function openEntries(entries)
		local list = {}
		for i = 1, #entries do
			if entries[i].when == nil or entries[i].when() then
				list[#list + 1] = entries[i]
			end
		end
		return list
	end

	-- roll in [0, 100] picks along the summed weights: 0 is the first entry, 100 the last.
	function Drops.pickWeighted(entries, roll)
		local total = 0
		for i = 1, #entries do
			total = total + entries[i].weight
		end
		local target, sum = roll / 100 * total, 0
		for i = 1, #entries do
			sum = sum + entries[i].weight
			if target <= sum then
				return i, entries[i]
			end
		end
		return #entries, entries[#entries]
	end

	function Drops.slotSize(players)
		return players <= 3 and 1 or 2
	end

	function Drops.scale(count, players)
		return math.max(1, math.floor(count * players / 3 + 0.5))
	end

	-- Each chance group rolls on its own (one roll for the group, one for the pick); a group with nothing open does not roll.
	local function rollChance(group, random)
		local eligible = openEntries(group.entries)
		if #eligible > 0 and random() <= group.chance then
			local _, entry = Drops.pickWeighted(eligible, random())
			return entry
		end
		return nil
	end

	function Drops.rollGroups(groups, random)
		local hits = {}
		for i = 1, #groups do
			local entry = rollChance(groups[i], random)
			if entry ~= nil then
				hits[#hits + 1] = entry
			end
		end
		return hits
	end

	-- Returns {entry, count} hits in group order; a slot draws without replacement, one random() per pick.
	-- A count range takes one randomInt(low, high) per hit, rolled before the participant scaling; a 0 is no hit.
	function Drops.rollBoss(groups, players, random, randomInt)
		randomInt = randomInt or Drops.randomInt
		local hits = {}
		local function add(group, entry)
			local count = entry.count
			if entry.countRange ~= nil then
				count = randomInt(entry.countRange[1], entry.countRange[2])
			end
			if count > 0 then
				hits[#hits + 1] = {entry = entry, count = group.scaled and Drops.scale(count, players) or count}
			end
		end
		for i = 1, #groups do
			local group = groups[i]
			if group.kind == "always" then
				local entries = openEntries(group.entries)
				for j = 1, #entries do
					add(group, entries[j])
				end
			elseif group.kind == "slot" then
				local pool = openEntries(group.entries)
				for _ = 1, math.min(Drops.slotSize(players), #pool) do
					local j, entry = Drops.pickWeighted(pool, random())
					table.remove(pool, j)
					add(group, entry)
				end
			else
				local entry = rollChance(group, random)
				if entry ~= nil then
					add(group, entry)
				end
			end
		end
		return hits
	end

	Drops.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	Drops.randomInt = function(low, high)
		return GetRandomInt(low, high)
	end

	-- The players who took part in the fight that ended in this kill, never the players in the game.
	function Drops.participants(def)
		return BossMeter.participants(def.id, def.gen)
	end

	local makers = {}

	-- A maker creates the item itself (e.g. a base item with rolled affixes) and returns it.
	function Drops.maker(name, fn)
		assert(type(name) == "string" and type(fn) == "function", "Drops.maker: name and function expected")
		assert(makers[name] == nil, "Drops.maker: " .. name .. " registered twice")
		makers[name] = fn
	end

	-- Charged items take the count as charges split at the stack limit; others and powerups (Gold Coin) are made count times.
	function Drops.spawn(hits, x, y, source)
		local items, lines = {}, {}
		for i = 1, #hits do
			local entry, count = hits[i], 1
			if entry.entry ~= nil then
				entry, count = entry.entry, entry.count
			end
			local left, first = count, nil
			while left > 0 do
				local item
				if entry.make then
					item = makers[entry.make](x, y, source)
				else
					item = CreateItem(entry.typeId, x, y)
				end
				if item == nil then
					break
				end
				items[#items + 1] = item
				first = first or item
				if GetItemCharges(item) > 0 and not IsItemPowerup(item) then
					local charges = math.min(left, s__ItemStack__staticgetindex(GetItemTypeId(item)))
					SetItemCharges(item, charges)
					left = left - charges
				else
					left = left - 1
				end
			end
			if first ~= nil then
				lines[#lines + 1] = {item = first, count = count}
			end
		end
		return items, lines
	end

	local function announce(name, lines)
		local all = GetPlayersAll()
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00Congratulations! You killed: " .. name .. " |cffffcc00!|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00Your reward:|r")
		for i = 1, #lines do
			local count = lines[i].count
			DisplayTimedTextToForce(all, 30.00, GetItemName(lines[i].item) .. (count > 1 and (" x" .. count) or ""))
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
				local players = math.max(1, Drops.participants(row.def))
				local _, lines = Drops.spawn(Drops.rollBoss(row.groups, players, Drops.random, Drops.randomInt), x, y, u)
				announce(row.def.name or GetUnitName(u), lines)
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
			for j = 1, #bosses[i].groups do
				entries(bosses[i], bosses[i].groups[j].entries, name)
			end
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

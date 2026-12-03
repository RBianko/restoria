Craft = {}

do
	local EFFECT = "Abilities\\Spells\\Human\\Polymorph\\PolyMorphDoneGround.mdl"

	-- The first recipe in this order whose needs are all held wins.
	local RECIPES = {
		{result = "I01J", needs = {{"I01F", 3}, {"I01B", 1}}},
		{result = "I01I", needs = {{"I01H", 2}, {"I01Z", 1}, {"I016", 1}}},
		{result = "I01K", needs = {{"I01G", 2}, {"I01C", 1}}},
		{result = "I01E", needs = {{"I01K", 2}, {"I01I", 1}, {"I01J", 1}, {"I00K", 1}, {"I022", 1}, {"I020", 1}}},
		{result = "I01L", needs = {{"I016", 1}, {"I01I", 1}, {"I01J", 3}, {"I008", 1}, {"I01M", 1}}},
		{result = "I01O", needs = {{"I018", 5}, {"I01I", 2}, {"I00F", 1}, {"I01N", 1}, {"I016", 1}}},
		{result = "I01Q", needs = {{"I01V", 5}, {"I020", 2}, {"I01T", 1}, {"I00I", 1}}},
		{result = "I01R", needs = {{"I01S", 1}, {"I01P", 2}, {"I020", 1}, {"I01U", 6}, {"I023", 1}}},
		{result = "I021", needs = {{"I01A", 1}, {"I01K", 3}, {"I01V", 3}, {"I020", 1}, {"I009", 1}}},
		{result = "I024", needs = {{"I025", 1}, {"I01J", 4}, {"I016", 3}, {"I020", 1}}},
		{result = "I01V", needs = {{"I01U", 3}, {"I01D", 1}}},
		{result = "I02B", needs = {{"I02S", 1}, {"I01K", 5}, {"I01I", 2}, {"I020", 2}, {"I023", 2}}},
		{result = "I02M", needs = {{"I02V", 1}, {"I016", 5}, {"I01I", 5}, {"I020", 2}, {"I00B", 1}}},
		{result = "I02O", needs = {{"I02T", 1}, {"I023", 2}, {"I01K", 3}, {"I020", 1}, {"I02U", 1}}},
		{result = "I02N", needs = {{"I02R", 1}, {"I016", 3}, {"I01I", 4}, {"I020", 1}, {"I008", 1}}},
		{result = "I027", needs = {{"I02W", 1}, {"I01J", 4}, {"I01I", 2}, {"I020", 2}, {"I00K", 1}, {"I01K", 2}}},
		{result = "I028", needs = {{"I02X", 1}, {"I023", 3}, {"I01V", 1}, {"I020", 1}, {"I006", 1}, {"I01K", 3}}},
		{result = "I026", needs = {{"I02Q", 1}, {"I01J", 3}, {"I016", 2}, {"I020", 1}, {"I00F", 1}}},
		{result = "I03E", needs = {{"I03M", 1}, {"I03I", 10}, {"I01Y", 2}, {"I020", 2}}},
		{result = "I03S", needs = {{"I03Z", 1}, {"I03J", 1}, {"I03I", 8}, {"I01I", 4}, {"I01Y", 2}}},
		{result = "I03V", needs = {{"I040", 1}, {"I03K", 2}, {"I03I", 8}, {"I01X", 3}}},
		{result = "I03O", needs = {{"I041", 1}, {"I03L", 1}, {"I03I", 10}, {"I01Y", 3}}},
		{result = "I511", needs = {{"I550", 1}, {"I543", 1}, {"I540", 14}, {"I01Y", 4}}},
		{result = "I515", needs = {{"I551", 1}, {"I542", 4}, {"I540", 12}, {"I01I", 5}, {"I01W", 2}}},
		{result = "I517", needs = {{"I552", 1}, {"I541", 4}, {"I540", 12}, {"I01X", 4}}},
		{result = "I03B", needs = {{"I044", 1}, {"I031", 1}, {"I03I", 8}, {"I01W", 2}, {"I020", 1}}},
		{result = "I03D", needs = {{"I045", 1}, {"I034", 1}, {"I03I", 8}, {"I01X", 2}, {"I020", 1}}},
		{result = "I501", needs = {{"I553", 1}, {"I043", 1}, {"I540", 14}, {"I01Y", 4}, {"I020", 1}}},
		{result = "I504", needs = {{"I554", 1}, {"I031", 1}, {"I540", 12}, {"I01W", 3}, {"I020", 1}}},
		{result = "I506", needs = {{"I555", 1}, {"I034", 1}, {"I540", 12}, {"I01X", 3}, {"I020", 1}}},
		{result = "I01Y", needs = {{"I046", 1}, {"I01K", 3}, {"I023", 1}}},
		{result = "I01X", needs = {{"I047", 1}, {"I01J", 3}, {"I016", 2}}},
		{result = "I01W", needs = {{"I048", 1}, {"I01V", 3}, {"I023", 1}}},
		{result = "I03N", needs = {{"I560", 1}, {"I03I", 10}, {"I01Y", 3}, {"I01W", 1}, {"I020", 1}}},
		{result = "I03R", needs = {{"I561", 1}, {"I03I", 10}, {"I01W", 2}, {"I01I", 3}, {"I020", 1}}},
		{result = "I03U", needs = {{"I562", 1}, {"I03I", 10}, {"I01W", 2}, {"I01X", 2}, {"I020", 1}}},
		{result = "I510", needs = {{"I563", 1}, {"I540", 14}, {"I01Y", 4}, {"I01W", 1}, {"I020", 1}}},
		{result = "I513", needs = {{"I564", 1}, {"I540", 12}, {"I01I", 4}, {"I01W", 2}, {"I020", 1}}},
		{result = "I516", needs = {{"I565", 1}, {"I540", 12}, {"I541", 2}, {"I01X", 4}, {"I020", 1}}},
		{result = "I590", needs = {{"I593", 1}, {"I596", 1}, {"I01K", 4}}},
		{result = "I591", needs = {{"I594", 1}, {"I596", 1}, {"I01I", 3}}},
		{result = "I592", needs = {{"I595", 1}, {"I596", 1}, {"I01J", 4}}},
	}

	local function isRawcode(code)
		return type(code) == "string" and code:match("^I%w%w%w$") ~= nil
	end

	local function needsKey(needs)
		local parts = {}
		for i = 1, #needs do
			parts[i] = needs[i][1] .. "x" .. needs[i][2]
		end
		table.sort(parts)
		return table.concat(parts, ",")
	end

	function Craft.compile(rows)
		local list, byResult, byNeeds = {}, {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Craft: recipe " .. i .. " (" .. tostring(row.result) .. ")"
			if not isRawcode(row.result) then
				error(name .. ": result is not an item rawcode", 2)
			end
			if byResult[row.result] ~= nil then
				error(name .. ": same result as recipe " .. byResult[row.result], 2)
			end
			byResult[row.result] = i
			if type(row.needs) ~= "table" or #row.needs == 0 then
				error(name .. ": no ingredients", 2)
			end
			local recipe = {index = i, code = row.result, result = FourCC(row.result), needs = {}, effect = row.effect or EFFECT}
			local seen = {}
			for j = 1, #row.needs do
				local code, count = row.needs[j][1], row.needs[j][2]
				if not isRawcode(code) then
					error(name .. ": ingredient " .. tostring(code) .. " is not an item rawcode", 2)
				end
				if math.type(count) ~= "integer" or count < 1 then
					error(name .. ": " .. code .. " count must be a positive integer", 2)
				end
				if seen[code] then
					error(name .. ": " .. code .. " listed twice", 2)
				end
				seen[code] = true
				recipe.needs[j] = {code = code, typeId = FourCC(code), count = count}
			end
			local key = needsKey(row.needs)
			if byNeeds[key] ~= nil then
				error(name .. ": same ingredients as recipe " .. byNeeds[key], 2)
			end
			byNeeds[key] = i
			list[i] = recipe
		end
		-- A result that is (indirectly) its own ingredient would craft forever.
		local state = {}
		local function visit(code, path)
			if state[code] == "done" then
				return
			end
			if state[code] == "open" then
				error("Craft: recipe cycle through " .. path, 3)
			end
			state[code] = "open"
			local index = byResult[code]
			if index ~= nil then
				local needs = rows[index].needs
				for j = 1, #needs do
					visit(needs[j][1], path .. " <- " .. needs[j][1])
				end
			end
			state[code] = "done"
		end
		for i = 1, #rows do
			visit(rows[i].result, rows[i].result)
		end
		return list
	end

	local recipes = Craft.compile(RECIPES)
	Craft.recipes = recipes

	-- Slots are consumed in list order; an item with 0 charges counts as one.
	function Craft.match(list, slots)
		local held = {}
		for i = 1, #slots do
			local entry = slots[i]
			held[entry.typeId] = (held[entry.typeId] or 0) + math.max(entry.charges, 1)
		end
		for i = 1, #list do
			local recipe = list[i]
			local complete = true
			for j = 1, #recipe.needs do
				local need = recipe.needs[j]
				if (held[need.typeId] or 0) < need.count then
					complete = false
					break
				end
			end
			if complete then
				local plan = {}
				for j = 1, #recipe.needs do
					local need = recipe.needs[j]
					local remaining = need.count
					for k = 1, #slots do
						if remaining == 0 then
							break
						end
						local entry = slots[k]
						if entry.typeId == need.typeId then
							local units = math.max(entry.charges, 1)
							local take = math.min(units, remaining)
							plan[#plan + 1] = {slot = entry, take = take, remove = take == units}
							remaining = remaining - take
						end
					end
				end
				return recipe, plan
			end
		end
		return nil
	end

	local function collect(slots, unit, owner)
		if unit == nil then
			return
		end
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil then
				slots[#slots + 1] = {typeId = GetItemTypeId(item), charges = GetItemCharges(item), owner = owner, slot = slot, item = item}
			end
		end
	end

	-- The hero and the pet craft together into the hero; any other unit crafts alone.
	local function crafterOf(unit)
		local pid = GetConvertedPlayerId(GetOwningPlayer(unit))
		local hero, pet = udg_HeroPlayer[pid], udg_Pet[pid]
		if hero ~= nil and (unit == hero or unit == pet) then
			return hero, pet
		end
		return unit, nil
	end

	local function consume(plan)
		for i = 1, #plan do
			local step = plan[i]
			local item = step.slot.item
			if step.remove then
				RemoveItem(item)
			else
				SetItemCharges(item, GetItemCharges(item) - step.take)
			end
		end
	end

	-- Each pass rescans the slots, so a craft nested in the result's pickup never leaves stale data behind.
	function Craft.run(unit)
		while true do
			local hero, pet = crafterOf(unit)
			local slots = {}
			collect(slots, hero, "hero")
			collect(slots, pet, "pet")
			local recipe, plan = Craft.match(recipes, slots)
			if recipe == nil then
				return
			end
			consume(plan)
			-- Created at the hero's feet, where it stays when the inventory is full.
			local result = CreateItem(recipe.result, GetUnitX(hero), GetUnitY(hero))
			Items.bind(result, GetOwningPlayer(hero))
			UnitAddItem(hero, result)
			DestroyEffect(AddSpecialEffectTarget(recipe.effect, hero, "origin"))
		end
	end

	function Craft.unknownItems(list)
		local unknown = {}
		local checked = {}
		local function probe(code, typeId)
			if checked[code] then
				return
			end
			checked[code] = true
			local item = CreateItem(typeId, 0, 0)
			if item == nil then
				unknown[#unknown + 1] = code
			else
				RemoveItem(item)
			end
		end
		for i = 1, #list do
			probe(list[i].code, list[i].result)
			for j = 1, #list[i].needs do
				probe(list[i].needs[j].code, list[i].needs[j].typeId)
			end
		end
		return unknown
	end

	function Craft.init()
		local unknown = Craft.unknownItems(recipes)
		if #unknown > 0 then
			error("Craft: unknown item types " .. table.concat(unknown, ", "))
		end
	end
end

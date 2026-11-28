do
	local P = Player(0)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) - 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
	end

	local function newItem(code, charges)
		local it = CreateItem(FourCC(code), spot())
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		if charges then
			SetItemCharges(it, charges)
		end
		return it
	end

	local function give(u, code, charges)
		local it = newItem(code, charges)
		UnitAddItem(u, it)
		return it
	end

	local function holds(u, code)
		for slot = 0, 5 do
			local it = UnitItemInSlot(u, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				return it
			end
		end
		return nil
	end

	local function nearby(u, code)
		local x, y = GetUnitX(u), GetUnitY(u)
		local area = Rect(x - 200, y - 200, x + 200, y + 200)
		local found = nil
		EnumItemsInRect(area, nil, function()
			local it = GetEnumItem()
			if GetItemTypeId(it) == FourCC(code) and not IsItemOwned(it) then
				found = it
			end
		end)
		RemoveRect(area)
		return found
	end

	-- The test hero and pet stand in for the player's own, so craft pairs them.
	local function withCrafter(fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, 99, false)
		local pet = CreateUnit(P, FourCC("U002"), x + 100, y, 0)
		SetUnitInvulnerable(pet, true)
		SetHeroLevel(pet, 99, false)
		s__Bag_setBagAmount(pet, 2)
		local previousHero, previousPet = udg_HeroPlayer[1], udg_Pet[1]
		udg_HeroPlayer[1], udg_Pet[1] = hero, pet
		local ok, err = pcall(fn, hero, pet)
		udg_HeroPlayer[1], udg_Pet[1] = previousHero, previousPet
		RemoveUnit(pet)
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("craft_unknown_item_probe", function()
		AT_Equal(#Craft.unknownItems(Craft.recipes), 0, "unknown recipe items")
		local fake = {{code = "IZZZ", result = FourCC("IZZZ"), needs = {{code = "I01F", typeId = FourCC("I01F")}}}}
		AT_Equal(table.concat(Craft.unknownItems(fake), ","), "IZZZ", "missing item type not reported")
	end)

	AT_Test("craft_hero_slots_bound_to_crafter", function()
		withCrafter(function(hero)
			local skins = give(hero, "I01F", 3)
			local recipe = give(hero, "I01B")
			local leather = holds(hero, "I01J")
			AT_Check(leather ~= nil, "Leather not crafted")
			AT_Check(Items.ownerOf(leather) == P, "result not bound to the crafter")
			AT_Check(GetItemTypeId(skins) == 0 and GetItemTypeId(recipe) == 0, "ingredients not removed")
		end)
	end)

	AT_Test("craft_pet_open_bag_ingredient", function()
		withCrafter(function(hero, pet)
			local recipe = give(pet, "I01B")
			AT_Check(UnitHasItem(pet, recipe), "pet refused I01B")
			local skins = give(hero, "I01F", 4)
			AT_Check(holds(hero, "I01J") ~= nil, "hero pickup with I01B in the pet's open bag did not craft")
			AT_Check(GetItemTypeId(recipe) == 0, "pet ingredient not consumed")
			AT_Equal(GetItemCharges(skins), 1, "hero skins left")

			give(hero, "I01F", 2)
			AT_Equal(GetItemCharges(skins), 3, "skins after merging two more")
			local second = give(pet, "I01B")
			AT_Check(GetItemTypeId(second) == 0, "pet pickup did not craft with hero ingredients")
			local count = 0
			for slot = 0, 5 do
				local it = UnitItemInSlot(hero, slot)
				if it ~= nil and GetItemTypeId(it) == FourCC("I01J") then
					count = count + math.max(GetItemCharges(it), 1)
				end
			end
			AT_Equal(count, 2, "Leather on the hero after the pet's pickup")
			AT_Check(holds(pet, "I01J") == nil, "result went to the pet")
		end)
	end)

	AT_Test("craft_closed_bag_ignored", function()
		withCrafter(function(hero, pet)
			local recipe = newItem("I01B")
			s__Bag_setItem(pet, recipe, 1, 0)
			local skins = give(hero, "I01F", 3)
			AT_Check(holds(hero, "I01J") == nil, "crafted from a closed bag")
			AT_Equal(GetItemCharges(skins), 3, "skins used")
			AT_Check(GetItemTypeId(recipe) ~= 0, "closed bag item removed")

			AT_Check(s__Bag_setCurrentBag(pet, 1), "switch to bag 1 failed")
			AT_Check(UnitHasItem(pet, recipe), "bag 1 not open")
			AT_Check(holds(hero, "I01J") == nil and GetItemCharges(skins) == 3, "bag switch crafted")
			give(hero, "I00A")
			AT_Check(holds(hero, "I01J") ~= nil, "next pickup did not craft with the now open bag")
			AT_Check(GetItemTypeId(recipe) == 0, "open bag ingredient not consumed")
		end)
	end)

	AT_Test("craft_chain_from_result", function()
		withCrafter(function(hero, pet)
			give(pet, "I022")
			give(pet, "I020", 1)
			give(hero, "I01K")
			give(hero, "I01I")
			give(hero, "I01J")
			give(hero, "I00K")
			give(hero, "I01C")
			AT_Check(holds(hero, "I01E") == nil, "helmet crafted with one Steel")
			give(hero, "I01G", 2)
			local helmet = holds(hero, "I01E")
			AT_Check(helmet ~= nil, "Steel result did not complete the Warlord's Helmet")
			AT_Check(Items.ownerOf(helmet) == P, "chained result not bound")
			AT_Check(holds(hero, "I01K") == nil and holds(pet, "I022") == nil and holds(pet, "I020") == nil, "chained ingredients left")
		end)
	end)

	AT_Test("craft_full_hero_drops_result", function()
		withCrafter(function(hero, pet)
			local skins = give(hero, "I01F", 5)
			local others = {give(hero, "I00A"), give(hero, "I00C"), give(hero, "I00K"), give(hero, "I006"), give(hero, "I009")}
			for i = 1, #others do
				AT_Check(UnitHasItem(hero, others[i]), "filler " .. i .. " refused")
			end
			give(pet, "I01B")
			AT_Equal(GetItemCharges(skins), 2, "skins left")
			local leather = nearby(hero, "I01J")
			AT_Check(leather ~= nil, "result not on the ground near the hero")
			AT_Check(Items.ownerOf(leather) == P, "dropped result not bound")
			RemoveItem(leather)
		end)
	end)
end

do
	local P = Player(0)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) - 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
	end

	-- A stand-in hero and pet take the player's slots, so the real ones keep their levels.
	local function withPetPair(fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(hero, true)
		local pet = CreateUnit(P, FourCC("U002"), x + 100, y, 0)
		SetUnitInvulnerable(pet, true)
		local previousHero, previousPetHero, previousPet = udg_HeroPlayer[1], udg_PetHero[1], udg_Pet[1]
		udg_HeroPlayer[1], udg_PetHero[1], udg_Pet[1] = hero, hero, pet
		local ok, err = pcall(fn, hero, pet)
		udg_HeroPlayer[1], udg_PetHero[1], udg_Pet[1] = previousHero, previousPetHero, previousPet
		RemoveUnit(pet)
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("fact_set_hero_level_while_xp_suspended", function()
		local x, y = spot()
		local u = CreateUnit(P, FourCC("U002"), x, y - 200, 0)
		SuspendHeroXP(u, true)
		local before = GetHeroLevel(u)
		SetHeroLevel(u, before + 3, false)
		AT_Log("FACT SetHeroLevel on a hero with suspended XP = level " .. before .. " -> " .. GetHeroLevel(u))
		RemoveUnit(u)
	end)

	AT_Test("pet_levels_with_hero", function()
		withPetPair(function(hero, pet)
			PetSyncLevel(pet, hero)
			AT_Equal(GetHeroLevel(pet), GetHeroLevel(hero) + 5, "pet level after sync")
			AT_Check(IsSuspendedXP(pet), "pet XP not suspended")
			SetHeroLevel(hero, 7, false)
			AT_Equal(GetHeroLevel(pet), 12, "pet level after SetHeroLevel 7")
			SetHeroLevel(hero, 8, false)
			AT_Equal(GetHeroLevel(pet), 13, "pet level after SetHeroLevel 8")
			AddHeroXP(hero, 5000, false)
			AT_Check(GetHeroLevel(hero) > 8, "AddHeroXP did not level the hero")
			AT_Equal(GetHeroLevel(pet), GetHeroLevel(hero) + 5, "pet level after XP level-ups")
			AT_Check(IsSuspendedXP(pet), "pet XP not suspended after level-ups")
		end)
	end)

	local function withLowHeroAndPet(fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, 3, false)
		local pet = CreateUnit(P, FourCC("U002"), x + 100, y, 0)
		SetUnitInvulnerable(pet, true)
		SetHeroLevel(pet, 99, false)
		s__Bag_setBagAmount(pet, 2)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local created = {}
		local function newItem(code, life, dx, dy)
			local it = CreateItem(FourCC(code), GetUnitX(pet) + (dx or 0), GetUnitY(pet) + (dy or 0))
			AT_Check(it ~= nil, "item " .. code .. " does not exist")
			SetWidgetLife(it, life)
			created[#created + 1] = it
			return it
		end
		local ok, err = pcall(fn, hero, pet, newItem)
		udg_HeroPlayer[1] = previous
		RemoveUnit(pet)
		RemoveUnit(hero)
		for i = 1, #created do
			RemoveItem(created[i])
		end
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("pet_pickup_held_to_hero_level", function()
		withLowHeroAndPet(function(hero, pet, newItem)
			local high = newItem("I00G", 6)
			UnitAddItem(pet, high)
			AT_Check(not UnitHasItem(pet, high), "a level 99 pet took a level 6 item for a level 3 hero")
			local low = newItem("I00G", 3)
			UnitAddItem(pet, low)
			AT_Check(UnitHasItem(pet, low), "the pet refused an item within the hero's level")
		end)
	end)

	AT_Test("pet_full_bag_pickup_level_check", function()
		withLowHeroAndPet(function(hero, pet, newItem)
			for _ = 1, 6 do
				local filler = newItem("I00A", 1)
				AT_Check(UnitAddItem(pet, filler) and UnitHasItem(pet, filler), "filler not taken")
			end
			local data = GetUnitUserData(pet)
			AT_Check(s__Inventory_hasFreeSlot(data), "closed bags have no free slot")
			local high = newItem("I00G", 6, 0, 200)
			IssueTargetOrder(pet, "smart", high)
			AT_Wait(2.5)
			AT_Check(not s__Inventory_hasItem(data, high), "a full pet stored a level 6 item for a level 3 hero")
			AT_Check(IsItemVisible(high) and not IsItemOwned(high), "the refused item left the ground")
			SetHeroLevel(hero, 6, false)
			IssueTargetOrder(pet, "smart", high)
			AT_Check(AT_WaitUntil(function() return s__Inventory_hasItem(data, high) end, 4), "a full pet did not store the item once the hero reached its level")
		end)
	end)
end

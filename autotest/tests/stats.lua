do
	local P = Player(0)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
	end

	local function withHero(code, level, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		if current ~= hero and current ~= previous then
			RemoveUnit(current)
		end
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function give(u, code, charges)
		local it = CreateItem(FourCC(code), spot())
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		if charges then
			SetItemCharges(it, charges)
		end
		UnitAddItem(u, it)
		return it
	end

	local function expectStats(u, sp, hp, label)
		local gotSp, gotHp = Stats.get(u, "spellPower"), Stats.get(u, "healPower")
		AT_Check(math.abs(gotSp - sp) < 0.001 and math.abs(gotHp - hp) < 0.001,
			label .. ": spell/heal power " .. gotSp .. "/" .. gotHp .. ", expected " .. sp .. "/" .. hp)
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

	AT_Test("stats_pickup_drop", function()
		withHero("H001", 99, function(hero)
			expectStats(hero, 0, 0, "bare hero")
			local branch = give(hero, "I00H")
			local staff = give(hero, "I02G")
			AT_Check(UnitHasItem(hero, branch) and UnitHasItem(hero, staff), "I00H and I02G kept")
			expectStats(hero, 0.05, 0.15, "after pickups")

			local heldDuringDrop, seenInHandler = nil, nil
			local t = CreateTrigger()
			TriggerRegisterPlayerUnitEvent(t, P, EVENT_PLAYER_UNIT_DROP_ITEM, nil)
			TriggerAddAction(t, function()
				if GetManipulatedItem() == staff then
					heldDuringDrop = UnitHasItem(hero, staff)
				end
			end)
			local watching = true
			Items.onChanged(function(u)
				if watching and u == hero then
					seenInHandler = Stats.get(hero, "healPower")
				end
			end)
			UnitRemoveItem(hero, staff)
			watching = false
			DestroyTrigger(t)
			AT_Log("FACT item still held during its drop event = " .. tostring(heldDuringDrop))
			AT_Check(seenInHandler ~= nil and math.abs(seenInHandler - 0.05) < 0.001, "heal power seen inside the drop notification: " .. tostring(seenInHandler))
			expectStats(hero, 0.05, 0.05, "after drop")
			RemoveItem(branch)
			expectStats(hero, 0, 0, "after RemoveItem")
			RemoveItem(staff)
		end)
	end)

	AT_Test("stats_duplicates", function()
		withHero("H001", 99, function(hero)
			local a, b = give(hero, "I00H"), give(hero, "I00H")
			AT_Check(UnitHasItem(hero, a) and UnitHasItem(hero, b), "two I00H kept")
			expectStats(hero, 0.10, 0.10, "two copies stack")
			RemoveItem(a)
			expectStats(hero, 0.05, 0.05, "one copy left")
			RemoveItem(b)
		end)
	end)

	AT_Test("stats_pet_not_counted", function()
		withHero("H001", 99, function(hero)
			local branch = give(hero, "I00H")
			local x, y = spot()
			local pet = CreateUnit(P, FourCC("U002"), x, y, 0)
			SetHeroLevel(pet, 99, false)
			s__Bag_setBagAmount(pet, 2)
			local carried = give(pet, "I031")
			local stored = CreateItem(FourCC("I02M"), x, y)
			s__Bag_setItem(pet, stored, 1, 0)
			expectStats(pet, 0, 0, "pet with I031")
			expectStats(hero, 0.05, 0.05, "hero next to a pet with I031")
			AT_Check(s__Bag_setCurrentBag(pet, 1), "switch to bag 1 failed")
			AT_Check(UnitHasItem(pet, stored) and not UnitHasItem(pet, carried), "bag 1 not open")
			expectStats(pet, 0, 0, "pet after bag switch")
			expectStats(hero, 0.05, 0.05, "hero after the pet's bag switch")
			AT_Check(s__Bag_setCurrentBag(pet, 0), "switch to bag 0 failed")
			expectStats(hero, 0.05, 0.05, "hero after switching back")
			RemoveUnit(pet)
			RemoveItem(branch)
			RemoveItem(carried)
			RemoveItem(stored)
		end)
	end)

	local function craftSageRobe(hero, healFirst)
		if healFirst then
			give(hero, "I00B")
			expectStats(hero, 0, 0.10, "I00B before the craft")
		end
		give(hero, "I02V")
		give(hero, "I016", 5)
		give(hero, "I01I", 5)
		give(hero, "I020", 2)
		if not healFirst then
			give(hero, "I00B")
		end
		AT_Check(holds(hero, "I02M") ~= nil, "recipe 13 did not craft I02M")
		AT_Check(holds(hero, "I00B") == nil, "I00B not consumed")
		expectStats(hero, 0.20, 0, "after the craft")
	end

	AT_Test("stats_recipe_consumes_held_item", function()
		withHero("H001", 99, function(hero)
			craftSageRobe(hero, true)
		end)
	end)

	AT_Test("stats_recipe_consumes_picked_item", function()
		withHero("H001", 99, function(hero)
			craftSageRobe(hero, false)
		end)
	end)

	AT_Test("stats_profession_swap", function()
		withHero("H004", 10, function(orc)
			AT_Check(UnitHasItem(orc, give(orc, "I002")), "orc refused the Shaman book I002")
			local branch = give(orc, "I00H")
			AT_Check(UnitHasItem(orc, branch), "orc refused I00H")
			expectStats(orc, 0.05, 0.05, "orc before the swap")
			SetUnitPosition(orc, GetRectCenterX(gg_rct________________102), GetRectCenterY(gg_rct________________102))
			AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= orc end, 3), "no profession swap")
			local shaman = udg_HeroPlayer[1]
			AT_Equal(GetUnitTypeId(shaman), FourCC("H00F"), "new hero type")
			local kept = UnitHasItem(shaman, branch)
			AT_Log("INFO I00H kept through the swap = " .. tostring(kept) .. ", new hero level " .. GetHeroLevel(shaman))
			expectStats(shaman, kept and 0.05 or 0, kept and 0.05 or 0, "shaman right after the swap")
			if not kept then
				SetItemPosition(branch, GetUnitX(shaman), GetUnitY(shaman))
				UnitAddItem(shaman, branch)
				AT_Check(UnitHasItem(shaman, branch), "shaman refused I00H at level " .. GetHeroLevel(shaman))
			end
			expectStats(shaman, 0.05, 0.05, "shaman holding I00H")
			RemoveItem(branch)
		end)
	end)

	AT_Test("stats_load_restores", function()
		local hero = udg_HeroPlayer[1]
		SetHeroLevel(hero, 10, false)
		local branch, staff = give(hero, "I00H"), give(hero, "I02G")
		expectStats(hero, 0.05, 0.15, "before save")
		AT_LastSaveCode = nil
		AT_Chat(P, "-save")
		AT_Check(AT_LastSaveCode ~= nil, "-save produced no code")
		AT_Chat(P, "-load " .. AT_LastSaveCode)
		AT_Wait(0.5)
		local loaded = udg_HeroPlayer[1]
		AT_Check(loaded ~= hero, "no new hero after -load")
		SetUnitInvulnerable(loaded, true)
		expectStats(loaded, 0, 0, "loaded hero before picking up its items")
		local found = {}
		EnumItemsInRect(gg_rct_LoadingAreaRed, nil, function()
			local it = GetEnumItem()
			local id = GetItemTypeId(it)
			if id == FourCC("I00H") or id == FourCC("I02G") then
				found[#found + 1] = it
			end
		end)
		AT_Equal(#found, 2, "saved SP items on the ground")
		for i = 1, #found do
			UnitAddItem(loaded, found[i])
		end
		expectStats(loaded, 0.05, 0.15, "loaded hero with its items")
	end)
end

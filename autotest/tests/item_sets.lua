do
	local P = Player(0)
	local MANAGED = {"A04Z", "A02G", "A054", "A058", "A03K", "A03J", "A03L", "A045", "A044", "A03T", "A03R", "A05C"}

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) - 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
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

	local function newItem(code)
		local it = CreateItem(FourCC(code), spot())
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		return it
	end

	local function give(u, code)
		local it = newItem(code)
		UnitAddItem(u, it)
		AT_Check(UnitHasItem(u, it), GetUnitName(u) .. " refused " .. code)
		return it
	end

	local function setAbilities(u)
		local list = {}
		for i = 1, #MANAGED do
			local level = GetUnitAbilityLevel(u, FourCC(MANAGED[i]))
			if level > 0 then
				list[#list + 1] = MANAGED[i] .. (level > 1 and (":" .. level) or "")
			end
		end
		return table.concat(list, ",")
	end

	local function expectSets(u, expected, label)
		AT_Equal(setAbilities(u), expected, label)
	end

	local function a02vCopies(u)
		local copies, i = 0, 0
		while true do
			local ability = BlzGetUnitAbilityByIndex(u, i)
			if ability == nil then
				return copies
			end
			if BlzGetAbilityId(ability) == FourCC("A02V") then
				copies = copies + 1
			end
			i = i + 1
		end
	end

	AT_Test("sets_fact_item_ability_overlap", function()
		withHero("H001", 99, function(hero)
			local base = Stats.attackBonus(hero)
			local blade = give(hero, "I02I")
			local withItem = Stats.attackBonus(hero)
			local added = UnitAddAbility(hero, FourCC("A02V"))
			local afterAdd = Stats.attackBonus(hero)
			local removed = UnitRemoveAbility(hero, FourCC("A02V"))
			local afterRemove = Stats.attackBonus(hero)
			AT_Log("FACT item gives A02V first: bonus " .. base .. " -> " .. withItem .. ", UnitAddAbility " .. tostring(added)
				.. " -> " .. afterAdd .. ", UnitRemoveAbility " .. tostring(removed) .. " -> " .. afterRemove .. " (strips the item's copy)")
			RemoveItem(blade)

			local unitAdded = UnitAddAbility(hero, FourCC("A02V"))
			local unitOnly = Stats.attackBonus(hero)
			local second = give(hero, "I02I")
			local both = Stats.attackBonus(hero)
			local stripped = UnitRemoveAbility(hero, FourCC("A02V"))
			local afterStrip = Stats.attackBonus(hero)
			AT_Log("FACT unit gets A02V first: add " .. tostring(unitAdded) .. " -> " .. unitOnly .. ", picking I02I -> " .. both
				.. " (" .. a02vCopies(hero) + (stripped and 1 or 0) .. " copies), remove " .. tostring(stripped) .. " -> " .. afterStrip)
			RemoveItem(second)
			UnitRemoveAbility(hero, FourCC("A02V"))
		end)
	end)

	AT_Test("sets_tiers_exact", function()
		withHero("H001", 99, function(hero)
			local base = Stats.attackBonus(hero)
			give(hero, "I027")
			expectSets(hero, "A04Z", "Bandit 1 piece")
			give(hero, "I026")
			expectSets(hero, "A04Z:2,A03K", "Bandit 2 pieces")
			AT_Equal(Stats.attackBonus(hero) - base, 15, "A03K attack bonus")
			give(hero, "I028")
			expectSets(hero, "A04Z:3,A03K,A03L", "Bandit 3 pieces (tiers are cumulative)")
			give(hero, "I02M")
			give(hero, "I02N")
			give(hero, "I02O")
			expectSets(hero, "A04Z:3,A02G:3,A03K,A03L,A045,A044", "Bandit and Sage complete")
			AT_Check(math.abs(Stats.get(hero, "spellPower") - 0.04) < 0.001, "Sage set and cloak spell power: " .. Stats.get(hero, "spellPower"))
		end)
	end)

	AT_Test("sets_duplicates_ignored", function()
		withHero("H001", 99, function(hero)
			give(hero, "I028")
			give(hero, "I028")
			expectSets(hero, "A04Z", "two copies of one piece")
			give(hero, "I027")
			expectSets(hero, "A04Z:2,A03K", "two copies and another piece")
		end)
	end)

	AT_Test("sets_unequip_steps_down", function()
		withHero("H001", 99, function(hero)
			local helmet, blade, gloves = give(hero, "I027"), give(hero, "I028"), give(hero, "I026")
			expectSets(hero, "A04Z:3,A03K,A03L", "full Bandit")
			UnitRemoveItem(hero, gloves)
			expectSets(hero, "A04Z:2,A03K", "after dropping one piece")
			RemoveItem(blade)
			expectSets(hero, "A04Z", "after RemoveItem of another")
			UnitRemoveItem(hero, helmet)
			expectSets(hero, "", "after dropping the last piece")
			RemoveItem(helmet)
			RemoveItem(gloves)
		end)
	end)

	AT_Test("sets_shared_bonus", function()
		withHero("H001", 99, function(hero)
			local blade = give(hero, "I028")
			give(hero, "I027")
			local cloak = give(hero, "I024")
			give(hero, "I01R")
			expectSets(hero, "A04Z:2,A058:2,A03K,A03J", "Bandit and Huntress at 2")
			UnitRemoveItem(hero, blade)
			expectSets(hero, "A04Z,A058:2,A03J", "Bandit at 1, Huntress keeps its own bonus")
			UnitRemoveItem(hero, cloak)
			expectSets(hero, "A04Z,A058", "no set at 2")
			RemoveItem(blade)
			RemoveItem(cloak)
		end)
	end)

	AT_Test("sets_huntress_and_warlord", function()
		withHero("H001", 99, function(hero)
			local base = Stats.attackBonus(hero)
			give(hero, "I024")
			local bow = give(hero, "I01Q")
			give(hero, "I01R")
			expectSets(hero, "A058:3,A03J,A05C", "Huntress 3 pieces")
			AT_Equal(Stats.attackBonus(hero) - base, 20 + 10 + 15, "Huntress bow, arrows and 2-piece attack")
			UnitRemoveItem(hero, bow)
			expectSets(hero, "A058:2,A03J", "Huntress back at 2")
			RemoveItem(bow)
		end)
		withHero("H001", 99, function(hero)
			local armor = BlzGetUnitArmor(hero)
			give(hero, "I01E")
			give(hero, "I02B")
			expectSets(hero, "A054:2,A03T", "Warlord 2 pieces")
			AT_Check(math.abs(BlzGetUnitArmor(hero) - armor - (3 + 3 + 3)) < 0.01, "Warlord armor: " .. (BlzGetUnitArmor(hero) - armor))
		end)
	end)

	AT_Test("sets_pet_bag_switch", function()
		withHero("H001", 99, function(hero)
			give(hero, "I027")
			give(hero, "I028")
			expectSets(hero, "A04Z:2,A03K", "hero before")
			local x, y = spot()
			local pet = CreateUnit(P, FourCC("U002"), x, y, 0)
			SetHeroLevel(pet, 99, false)
			s__Bag_setBagAmount(pet, 2)
			local carried = give(pet, "I026")
			local stored = {newItem("I024"), newItem("I01R"), newItem("I021")}
			for i = 1, #stored do
				s__Bag_setItem(pet, stored[i], 1, i - 1)
			end
			give(pet, "I01E")
			give(pet, "I02B")
			expectSets(pet, "", "pet with set pieces")
			expectSets(hero, "A04Z:2,A03K", "hero next to the pet")
			AT_Check(s__Bag_setCurrentBag(pet, 1), "switch to bag 1 failed")
			AT_Check(UnitHasItem(pet, stored[1]) and not UnitHasItem(pet, carried), "bag 1 not open")
			expectSets(pet, "", "pet after bag switch")
			expectSets(hero, "A04Z:2,A03K", "hero after the pet's bag switch")
			AT_Check(s__Bag_setCurrentBag(pet, 0), "switch to bag 0 failed")
			expectSets(hero, "A04Z:2,A03K", "hero after switching back")
			RemoveUnit(pet)
			RemoveItem(carried)
			for i = 1, #stored do
				RemoveItem(stored[i])
			end
		end)
	end)

	AT_Test("sets_profession_swap", function()
		withHero("H004", 20, function(orc)
			give(orc, "I002")
			local helmet, blade = newItem("I027"), newItem("I028")
			SetWidgetLife(helmet, 1)
			SetWidgetLife(blade, 1)
			UnitAddItem(orc, helmet)
			UnitAddItem(orc, blade)
			expectSets(orc, "A04Z:2,A03K", "orc before the swap")
			local mentor = Professions.mentorOf(Professions.of(FourCC("H00F")))
			SetUnitPosition(orc, GetUnitX(mentor) + 100, GetUnitY(mentor))
			AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= orc end, 3), "no profession swap")
			local shaman = udg_HeroPlayer[1]
			AT_Check(UnitHasItem(shaman, helmet) and UnitHasItem(shaman, blade), "level-1 set pieces not kept through the swap")
			expectSets(shaman, "A04Z:2,A03K", "shaman right after the swap")
			RemoveItem(helmet)
			RemoveItem(blade)
		end)
	end)

	AT_Test("sets_load_restores", function()
		local hero = udg_HeroPlayer[1]
		SetHeroLevel(hero, 20, false)
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
		give(hero, "I027")
		give(hero, "I028")
		expectSets(hero, "A04Z:2,A03K", "before save")
		AT_LastSaveCode = nil
		AT_Chat(P, "-save")
		AT_Check(AT_LastSaveCode ~= nil, "-save produced no code")
		AT_Chat(P, "-load " .. AT_LastSaveCode)
		AT_Wait(0.5)
		local loaded = udg_HeroPlayer[1]
		AT_Check(loaded ~= hero, "no new hero after -load")
		SetUnitInvulnerable(loaded, true)
		expectSets(loaded, "", "loaded hero before picking up its items")
		local found = {}
		EnumItemsInRect(gg_rct_LoadingAreaRed, nil, function()
			local id = GetItemTypeId(GetEnumItem())
			if id == FourCC("I027") or id == FourCC("I028") then
				found[#found + 1] = GetEnumItem()
			end
		end)
		AT_Equal(#found, 2, "saved set pieces on the ground")
		for i = 1, #found do
			UnitAddItem(loaded, found[i])
		end
		expectSets(loaded, "A04Z:2,A03K", "loaded hero with its items")
	end)
end

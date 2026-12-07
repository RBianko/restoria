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
		local pet = CreateUnit(P, FourCC("U002"), x + 100, y, 0)
		SetUnitInvulnerable(pet, true)
		PetSyncLevel(pet, hero)
		AT_Equal(GetHeroLevel(hero), 1, "stand-in hero level")
		AT_Equal(GetHeroLevel(pet), 6, "stand-in pet level")
		s__Bag_setBagAmount(pet, 2)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local created = {}
		local function newItem(code, life, dx, dy)
			local it = CreateItem(FourCC(code), GetUnitX(pet) + (dx or 0), GetUnitY(pet) + (dy or 0))
			AT_Check(it ~= nil, "item " .. code .. " does not exist")
			SetWidgetLife(it, life)
			AT_Equal(R2I(GetWidgetLife(it)), life, code .. " life (an item's life is capped at its max life)")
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

	AT_Test("pet_pickup_own_level", function()
		withLowHeroAndPet(function(hero, pet, newItem)
			local five, six = newItem("I00J", 5), newItem("I00J", 6, 0, 50)
			UnitAddItem(pet, five)
			UnitAddItem(pet, six)
			AT_Check(UnitHasItem(pet, five), "a level 6 pet refused a level 5 item")
			AT_Check(UnitHasItem(pet, six), "a level 6 pet refused a level 6 item")
			local seven = newItem("I00J", 7, 0, 100)
			UnitAddItem(pet, seven)
			AT_Check(not UnitHasItem(pet, seven), "a level 6 pet took a level 7 item")
			UnitRemoveItem(pet, six)
			UnitAddItem(hero, six)
			AT_Check(not UnitHasItem(hero, six), "a level 1 hero took the level 6 item the pet carried")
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
			local high = newItem("I00J", 7, 0, 200)
			-- A scripted smart on an item with a full inventory is rejected with no order event; getitem gets one.
			AT_Check(IssueTargetOrder(pet, "getitem", high), "getitem rejected")
			AT_Wait(2.5)
			local dx, dy = GetUnitX(pet) - GetItemX(high), GetUnitY(pet) - GetItemY(high)
			AT_Check(dx * dx + dy * dy < 150 * 150, "the full pet did not walk to the item")
			AT_Check(not s__Inventory_hasItem(data, high), "a full level 6 pet stored a level 7 item")
			AT_Check(IsItemVisible(high) and not IsItemOwned(high), "the refused item left the ground")
			SetWidgetLife(high, 6)
			AT_Check(IssueTargetOrder(pet, "getitem", high), "getitem rejected")
			AT_Check(AT_WaitUntil(function() return s__Inventory_hasItem(data, high) end, 4), "a full level 6 pet did not store a level 6 item")
		end)
	end)

	local PET_TELEPORT = FourCC("A04X")

	local function rectDistance(u, r)
		local dx, dy = GetUnitX(u) - GetRectCenterX(r), GetUnitY(u) - GetRectCenterY(r)
		return math.sqrt(dx * dx + dy * dy)
	end

	local function castPetTeleport(pet, hero)
		udg_PetShow[1] = 1
		SetUnitPosition(pet, GetUnitX(hero) + 100, GetUnitY(hero))
		if GetUnitAbilityLevel(pet, PET_TELEPORT) == 0 then
			SelectHeroSkill(pet, PET_TELEPORT)
		end
		AT_Check(GetUnitAbilityLevel(pet, PET_TELEPORT) > 0, "pet has no A04X")
		SetUnitState(pet, UNIT_STATE_MANA, GetUnitState(pet, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(pet, PET_TELEPORT)
		AT_Check(IssueImmediateOrder(pet, "divineshield"), "A04X order rejected")
	end

	local function checkTeleportBuff(hero)
		local e = BuffBar.entry(hero, "pet_teleport")
		AT_Check(e ~= nil, "no Teleporting entry on the buff bar during the channel")
		AT_Equal(e.name, "Teleporting", "teleport entry name")
		AT_Check(e.harmful == false, "the teleport entry is a debuff")
		AT_Check(e.icon ~= nil and e.tip ~= nil and e.tip ~= "", "teleport entry has no icon or description")
		AT_Check(e.expires ~= nil and math.abs(e.expires - e.since - 5) < 0.05, "teleport entry time is not 5 s")
	end

	AT_Test("pet_teleport_channel_to_respawn_point", function()
		local hero, pet = udg_HeroPlayer[1], udg_Pet[1]
		local from, to = gg_rct_TeleportT2T1, gg_rct_HeroSpawn1stVillage
		if gg_rct_DeadlyWay ~= nil and gg_rct_GravewatchRespawn ~= nil then
			from, to = gg_rct_DeadlyWay, gg_rct_GravewatchRespawn
		end
		SetUnitPosition(hero, GetRectCenterX(from), GetRectCenterY(from))
		local x, y = GetUnitX(hero), GetUnitY(hero)
		castPetTeleport(pet, hero)
		AT_Wait(1)
		IssuePointOrder(hero, "move", x + 600, y)
		AT_Wait(2)
		AT_Check(math.abs(GetUnitX(hero) - x) < 5 and math.abs(GetUnitY(hero) - y) < 5, "the hero moved during the channel")
		AT_Check(rectDistance(hero, to) > 600, "teleported before 5 s")
		checkTeleportBuff(hero)
		AT_Check(AT_WaitUntil(function() return rectDistance(hero, to) < 300 end, 4), "hero not at the respawn point after the channel")
		AT_Check(BuffBar.entry(hero, "pet_teleport") == nil, "the Teleporting entry stayed after the teleport")
		IssuePointOrder(hero, "move", GetUnitX(hero) + 300, GetUnitY(hero))
		local ax = GetUnitX(hero)
		AT_Check(AT_WaitUntil(function() return math.abs(GetUnitX(hero) - ax) > 20 end, 3), "hero still held after the teleport")
		IssueImmediateOrder(hero, "stop")
		SetUnitPosition(hero, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
	end)

	AT_Test("pet_teleport_interrupted_by_lost_life", function()
		local hero, pet = udg_HeroPlayer[1], udg_Pet[1]
		local forest = gg_rct_TeleportT2T1
		SetUnitPosition(hero, GetRectCenterX(forest), GetRectCenterY(forest))
		SetWidgetLife(hero, GetUnitState(hero, UNIT_STATE_MAX_LIFE))
		local since = #AT_Messages
		castPetTeleport(pet, hero)
		AT_Wait(1)
		checkTeleportBuff(hero)
		SetWidgetLife(hero, GetWidgetLife(hero) - 50)
		AT_Check(AT_WaitUntil(function() return AT_MessagesSince(since, "Teleport interrupted") ~= nil end, 1), "no interrupt message")
		AT_Check(BuffBar.entry(hero, "pet_teleport") == nil, "the Teleporting entry stayed after the interrupt")
		AT_Check(BlzGetUnitAbilityCooldownRemaining(pet, PET_TELEPORT) <= 0, "cooldown not given back after the interrupt")
		local x = GetUnitX(hero)
		IssuePointOrder(hero, "move", x + 300, GetUnitY(hero))
		AT_Check(AT_WaitUntil(function() return math.abs(GetUnitX(hero) - x) > 20 end, 3), "hero still held after the interrupt")
		IssueImmediateOrder(hero, "stop")
		AT_Wait(5)
		AT_Check(rectDistance(hero, forest) < 600, "an interrupted teleport still moved the hero")
		SetWidgetLife(hero, GetUnitState(hero, UNIT_STATE_MAX_LIFE))
		SetUnitPosition(hero, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
	end)
end

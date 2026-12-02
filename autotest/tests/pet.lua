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
end

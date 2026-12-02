do
	local P = Player(0)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
	end

	AT_Test("beginner_heroes_no_inner_fire", function()
		local x, y = spot()
		for i = 1, #Professions.baseList do
			local base = Professions.baseList[i]
			local hero = CreateUnit(P, base.id, x, y, 0)
			local a049, ainf = GetUnitAbilityLevel(hero, FourCC("A049")), GetUnitAbilityLevel(hero, FourCC("Ainf"))
			RemoveUnit(hero)
			AT_Equal(a049, 0, base.code .. " has A049 Inner Fire")
			AT_Equal(ainf, 0, base.code .. " has stock Inner Fire")
		end
	end)

	local function professionById(id)
		for i = 1, #Professions.list do
			if Professions.list[i].id == id then
				return Professions.list[i]
			end
		end
		error("no profession " .. id)
	end

	-- The players have no food supply, and ReviveHero fails for a hero whose food cost cannot be paid.
	AT_Test("profession_heroes_use_no_food", function()
		local x, y = spot()
		local ids = {}
		for i = 1, #Professions.baseList do
			ids[#ids + 1] = Professions.baseList[i].id
		end
		for i = 1, #Professions.list do
			ids[#ids + 1] = Professions.list[i].toId
		end
		for i = 1, #ids do
			local hero = CreateUnit(P, ids[i], x, y, 0)
			local food = GetUnitFoodUsed(hero)
			RemoveUnit(hero)
			AT_Equal(food, 0, GetObjectName(ids[i]) .. " food")
		end
	end)

	AT_Test("tier2_hero_respawns_after_swap", function()
		local rider = professionById("rider")
		local mentor = Professions.mentorOf(rider)
		AT_Check(mentor ~= nil, "no Rider mentor")
		local previous, previousPet, previousShow = udg_HeroPlayer[1], udg_PetHero[1], udg_PetShow[1]
		local old = CreateUnit(P, rider.fromIds[1], GetUnitX(mentor) + 800, GetUnitY(mentor), 0)
		SetHeroLevel(old, rider.minLevel, false)
		Professions.grantSkills(old)
		udg_HeroPlayer[1] = old
		udg_PetHero[1] = old
		udg_PetShow[1] = 0
		local hero = nil
		local ok, err = pcall(function()
			AT_Tier2QuestDone(old, rider)
			SetUnitPosition(old, GetUnitX(mentor) + 100, GetUnitY(mentor))
			AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3), "no swap into " .. rider.code)
			hero = udg_HeroPlayer[1]
			AT_Equal(GetUnitTypeId(hero), rider.toId, "swapped hero type")
			local spawn = Respawn.spawnRect(GetUnitX(hero), GetUnitY(hero))
			KillUnit(hero)
			AT_Check(not UnitAlive(hero), "Rider did not die")
			AT_Check(AT_WaitUntil(function() return UnitAlive(hero) end, 13), "Rider not revived")
			local dx, dy = GetUnitX(hero) - GetRectCenterX(spawn), GetUnitY(hero) - GetRectCenterY(spawn)
			AT_Check(dx * dx + dy * dy < 400 * 400, "Rider revived away from the spawn")
		end)
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		udg_PetShow[1] = previousShow
		if hero ~= nil then
			RemoveUnit(hero)
		end
		if GetUnitTypeId(old) ~= 0 then
			RemoveUnit(old)
		end
		if not ok then
			error(err, 0)
		end
	end)
end

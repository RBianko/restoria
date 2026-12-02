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

	AT_Test("profession_mentor_range_200", function()
		AT_Equal(Professions.MENTOR_RANGE, 200, "mentor range")
		local knight = professionById("knight")
		local mentor = Professions.mentorOf(knight)
		AT_Check(mentor ~= nil, "no Knight mentor")
		local mx, my = GetUnitX(mentor), GetUnitY(mentor)
		local previous, previousPet, previousShow = udg_HeroPlayer[1], udg_PetHero[1], udg_PetShow[1]
		local old = CreateUnit(P, knight.fromIds[1], mx + 800, my, 0)
		SetHeroLevel(old, knight.minLevel, false)
		local book = CreateItem(knight.bookId, mx + 800, my)
		UnitAddItem(old, book)
		udg_HeroPlayer[1] = old
		udg_PetHero[1] = old
		udg_PetShow[1] = 0
		local ok, err = pcall(function()
			AT_Check(UnitHasItem(old, book), "book not taken")
			local placed = false
			for _, dx in ipairs({300, 280, -300, -280}) do
				for _, dy in ipairs({0, 120, -120}) do
					if not placed then
						SetUnitPosition(old, mx + dx, my + dy)
						local ox, oy = GetUnitX(old) - mx, GetUnitY(old) - my
						local d2 = ox * ox + oy * oy
						if d2 > 260 * 260 and d2 < 340 * 340 then
							placed = true
						else
							SetUnitPosition(old, mx + 800, my)
						end
					end
				end
			end
			AT_Check(placed, "no free spot 260..340 from the Knight mentor")
			AT_Wait(0.5)
			AT_Equal(udg_HeroPlayer[1], old, "swapped outside 200")
			SetUnitPosition(old, mx + 100, my)
			AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3), "no swap inside 200")
			AT_Equal(GetUnitTypeId(udg_HeroPlayer[1]), knight.toId, "swapped hero type")
		end)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		udg_PetShow[1] = previousShow
		for _, u in ipairs({current, old}) do
			if u ~= previous and GetUnitTypeId(u) ~= 0 then
				for slot = 0, 5 do
					local it = UnitItemInSlot(u, slot)
					if it ~= nil then
						RemoveItem(it)
					end
				end
				RemoveUnit(u)
			end
		end
		if not ok then
			error(err, 0)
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

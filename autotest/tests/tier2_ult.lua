do
	local P = Tier2Test.P
	local ULT = FourCC("A2D6")
	local WALL_BUFF = FourCC("B2D2")
	local TECH = FourCC(Ultimates.TECH)

	local function fact(key, value)
		AT_Log("FACT " .. key .. " = " .. tostring(value))
	end

	local function defenderAt(level, fn)
		Tier2Test.withHero("H00M", level, function(hero)
			BlzSetUnitMaxMana(hero, 1000)
			SetUnitState(hero, UNIT_STATE_MANA, 1000)
			Professions.grantSkills(hero)
			fn(hero)
		end)
	end

	local function tryWall(hero)
		IssueImmediateOrder(hero, "stop")
		BlzEndUnitAbilityCooldown(hero, ULT)
		SetUnitState(hero, UNIT_STATE_MANA, 1000)
		UnitRemoveAbility(hero, WALL_BUFF)
		local ordered = IssueImmediateOrder(hero, "berserk")
		AT_Wait(0.4)
		return ordered, GetUnitAbilityLevel(hero, WALL_BUFF) > 0
	end

	local function giveTome(hero)
		local it = CreateItem(FourCC(Ultimates.TOME), GetUnitX(hero), GetUnitY(hero))
		Items.bind(it, P)
		UnitAddItem(hero, it)
		AT_Check(UnitHasItem(hero, it), GetUnitName(hero) .. " refused the Ultimate Tome at level " .. GetHeroLevel(hero))
		return it
	end

	-- Returns whether the tome was used up, and the message the hero got.
	local function useTome(hero, it)
		local since = #AT_Messages
		AT_Check(UnitUseItem(hero, it), "could not use the Ultimate Tome")
		AT_Wait(0.1)
		local gone = GetItemTypeId(it) == 0 or not UnitHasItem(hero, it)
		return gone, AT_Messages[since + 1]
	end

	-- SCREENSHOT lines let an outside capture of the command card catch the locked and the unlocked icon.
	AT_Test("fact_ult_requirement_lock", function()
		defenderAt(50, function(hero)
			Ultimates.set(hero, 0)
			SelectUnitForPlayerSingle(hero, P)
			AT_Log("INFO SCREENSHOT ult_locked")
			AT_Wait(3.0)
			local lockedOrder, lockedBuff = tryWall(hero)
			fact("ability with areq on an unresearched upgrade, added by UnitAddAbility: order accepted / buff", tostring(lockedOrder) .. " / " .. tostring(lockedBuff))
			Ultimates.set(hero, 1)
			AT_Equal(GetPlayerTechCount(P, TECH, true), 1, "tech researched")
			AT_Log("INFO SCREENSHOT ult_unlocked")
			AT_Wait(3.0)
			local unlockedOrder, unlockedBuff = tryWall(hero)
			fact("same ability after SetPlayerTechResearched(1): order accepted / buff", tostring(unlockedOrder) .. " / " .. tostring(unlockedBuff))
			Ultimates.set(hero, 0)
			local count = GetPlayerTechCount(P, TECH, true)
			local relockedOrder, relockedBuff = tryWall(hero)
			fact("after BlzDecPlayerTechResearched back to 0: tech count / order accepted / buff", count .. " / " .. tostring(relockedOrder) .. " / " .. tostring(relockedBuff))
			Ultimates.set(hero, 1)
			BlzUnitDisableAbility(hero, ULT, true, false)
			local disabledOrder = tryWall(hero)
			BlzUnitDisableAbility(hero, ULT, false, false)
			local enabledOrder = tryWall(hero)
			fact("BlzUnitDisableAbility(true, false) / (false, false): order accepted", tostring(disabledOrder) .. " / " .. tostring(enabledOrder))
			AT_Check(not lockedOrder and not lockedBuff, "the locked ultimate was cast")
			AT_Check(unlockedOrder and unlockedBuff, "the unlocked ultimate was not cast")
			AT_Check(count == 0 and not relockedOrder and not relockedBuff, "the tech did not lock again")
		end)
	end)

	AT_Test("tier2_ult_tome_refused_and_kept", function()
		defenderAt(49, function(hero)
			local it = giveTome(hero)
			local gone, said = useTome(hero, it)
			AT_Check(not gone, "the tome was used up at level 49")
			AT_Equal(said, Ultimates.message("level", Professions.of(GetUnitTypeId(hero)), 50), "message at 49")
			AT_Equal(Ultimates.level(hero), 0, "ult still locked")
			AT_Check(Ultimates.locked(hero), "locked")
			gone = useTome(hero, it)
			AT_Check(not gone, "a second try used it up")
		end)
		local plain = nil
		for _, profession in ipairs(Professions.list) do
			if plain == nil and profession.tier == 2 and profession.ult == nil then
				plain = profession
			end
		end
		if plain ~= nil then
			Tier2Test.withHero(plain.code, 60, function(hero)
				Professions.grantSkills(hero)
				local it = giveTome(hero)
				local gone, said = useTome(hero, it)
				AT_Check(not gone and said ~= nil and said:find("has no ultimate yet", 1, true) ~= nil, "a row without an ult: " .. tostring(said))
			end)
		else
			AT_Equal(select(2, Ultimates.plan({tier = 2}, 0, 60)), "none", "a tier-2 row without an ult")
		end
		Tier2Test.withHero("H00A", 60, function(hero)
			local it = giveTome(hero)
			local gone, said = useTome(hero, it)
			AT_Check(not gone and said == Ultimates.message("profession"), "a tier-1 hero: " .. tostring(said))
		end)
	end)

	AT_Test("tier2_ult_tome_learns_and_raises", function()
		defenderAt(50, function(hero)
			local lockedOrder = tryWall(hero)
			AT_Check(not lockedOrder, "Shield Wall cast while locked")
			local gone, said = useTome(hero, giveTome(hero))
			AT_Check(gone, "the tome stayed after learning")
			AT_Equal(said, Ultimates.message("learned", Professions.of(GetUnitTypeId(hero)), 1), "learn message")
			AT_Equal(Ultimates.level(hero), 1, "ult learned at 50")
			AT_Equal(GetUnitAbilityLevel(hero, ULT), 1, "ability level 1")
			local ordered, buff = tryWall(hero)
			AT_Check(ordered and buff, "Shield Wall not cast after the tome")
			local second = giveTome(hero)
			gone = useTome(hero, second)
			AT_Check(not gone and Ultimates.level(hero) == 1, "a second tome at 50 was taken")
			SetHeroLevel(hero, 55, false)
			gone = useTome(hero, second)
			AT_Check(gone and Ultimates.level(hero) == 2 and GetUnitAbilityLevel(hero, ULT) == 2, "level 2 at 55")
			local third = giveTome(hero)
			SetHeroLevel(hero, 59, false)
			gone = useTome(hero, third)
			AT_Check(not gone and Ultimates.level(hero) == 2, "a third tome at 59 was taken")
			SetHeroLevel(hero, 60, false)
			gone = useTome(hero, third)
			AT_Check(gone and Ultimates.level(hero) == 3 and GetUnitAbilityLevel(hero, ULT) == 3, "level 3 at 60")
			local fourth = giveTome(hero)
			local said4
			gone, said4 = useTome(hero, fourth)
			AT_Check(not gone and said4 ~= nil and said4:find("highest level", 1, true) ~= nil, "a fourth tome: " .. tostring(said4))
		end)
	end)
end

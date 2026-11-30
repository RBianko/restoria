do
	local P = Player(0)

	-- Live stand-ins for tier-2 rows until their objects exist: real hero types and tier-1 abilities.
	local function fixtureRows()
		return {
			{id = "knight", tier = 1, from = {"H001"}, to = "H00A", book = "I004", mentor = "h01L", minLevel = 10, skills = {"A009", "A008", "A00Q"}},
			{id = "probe_defender", tier = 2, from = {"H00A"}, to = "H00M", mentor = "h0Z1", minLevel = 40,
				skills = {"A01J", "A01G", "A01H", "A00T"}, inherits = {A01J = "A008"}, granted = {"A01J", "A01G"}},
			{id = "probe_paladin", tier = 2, from = {"H00A"}, to = "H00P", mentor = "h0Z2", minLevel = 40,
				skills = {"A00Q", "A016", "A01O", "A01P"}, granted = {"A00Q", "A016"}},
		}
	end

	local function withFixture(fn)
		local list, base = Professions.list, Professions.baseList
		local fixture = Professions.compile(fixtureRows())
		Professions.install(fixture, base)
		SkillBooks.install({
			{item = "I02Y", tier = 2, skillTier = 1}, {item = "I038", tier = 5, skillTier = 1},
			{item = "I035", tier = 1, skillTier = 2}, {item = "I037", tier = 2, skillTier = 2},
		})
		local spawned = {}
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		local function hero(code, level, x, y)
			local u = CreateUnit(P, FourCC(code), x, y, 0)
			SetUnitInvulnerable(u, true)
			SetHeroLevel(u, level, false)
			Professions.grantSkills(u)
			spawned[#spawned + 1] = u
			return u
		end
		local ok, err = pcall(fn, fixture, hero, spawned)
		Professions.install(list, base)
		SkillBooks.install(SkillBooks.ROWS)
		local state = SkillBooks.pending(P)
		if state ~= nil then
			DialogDisplay(P, state.dialog, false)
		end
		if udg_HeroPlayer[1] ~= previous then
			spawned[#spawned + 1] = udg_HeroPlayer[1]
		end
		udg_HeroPlayer[1], udg_PetHero[1] = previous, previousPet
		for i = 1, #spawned do
			for slot = 0, 5 do
				local it = UnitItemInSlot(spawned[i], slot)
				if it ~= nil then
					RemoveItem(it)
				end
			end
			RemoveUnit(spawned[i])
		end
		if not ok then
			error(err, 0)
		end
	end

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
	end

	local function levelsOf(u, codes)
		local out = {}
		for i = 1, #codes do
			out[i] = GetUnitAbilityLevel(u, FourCC(codes[i]))
		end
		return table.concat(out, ",")
	end

	AT_Test("tier2_swap_fixture", function()
		withFixture(function(fixture, hero, spawned)
			AT_Check(IsHeroUnitId(FourCC("H00M")) and IsHeroUnitId(FourCC("H00P")), "H00M and H00P are hero types")
			local x, y = spot()
			local knight = hero("H00A", 41, x, y)
			AddHeroXP(knight, 55, false)
			SetUnitAbilityLevel(knight, FourCC("A008"), 3)
			SetUnitAbilityLevel(knight, FourCC("A00Q"), 4)
			local xp = GetHeroXP(knight)
			udg_HeroPlayer[1] = knight
			local defender = Professions.swap(knight, fixture[2])
			spawned[#spawned + 1] = defender
			AT_Equal(GetUnitTypeId(defender), FourCC("H00M"), "tier-2 hero type")
			AT_Equal(GetHeroLevel(defender), 41, "level kept")
			AT_Equal(GetHeroXP(defender), xp, "XP kept")
			AT_Equal(levelsOf(defender, {"A01J", "A01G", "A01H", "A00T"}), "2,1,0,0", "upgrade at 2 (parent was 3), signature at 1, book skills unlearned")
			AT_Equal(levelsOf(defender, {"A009", "A008", "A00Q"}), "0,0,0", "dropped tier-1 skills")
			local knight2 = hero("H00A", 40, x + 150, y)
			SetUnitAbilityLevel(knight2, FourCC("A00Q"), 4)
			SetUnitAbilityLevel(knight2, FourCC("A008"), 2)
			udg_HeroPlayer[1] = knight2
			local paladin = Professions.swap(knight2, fixture[3])
			spawned[#spawned + 1] = paladin
			AT_Equal(levelsOf(paladin, {"A00Q", "A016", "A01O", "A01P"}), "4,1,0,0", "kept skill at its level")
		end)
	end)

	AT_Test("tier2_book_learn_fixture", function()
		withFixture(function(fixture, hero)
			local x, y = spot()
			local defender = hero("H00M", 45, x, y)
			Professions.applyLevels(defender, {2, 1, 0, 0})
			local codes = {"A01J", "A01G", "A01H", "A00T"}
			AT_Equal(levelsOf(defender, codes), "2,1,0,0", "setup")
			local function use(code)
				local it = CreateItem(FourCC(code), x, y)
				Items.bind(it, P)
				UnitAddItem(defender, it)
				AT_Check(UnitHasItem(defender, it), "refused " .. code)
				AT_Check(UnitUseItem(defender, it), "could not use " .. code)
				return SkillBooks.pending(P)
			end
			local state = use("I035")
			AT_Check(state ~= nil and state.tier == 1, "Book I dialog")
			AT_Equal(#state.skills, 2, "two unlearned skills")
			AT_Equal(state.skills[2].code, "A00T", "second choice")
			AT_Equal(SkillBooks.click(P, state.buttons[2]).code, "A00T", "learned")
			AT_Equal(levelsOf(defender, codes), "2,1,0,1", "A00T learned at level 1")
			state = use("I037")
			AT_Check(state ~= nil and state.tier == 2, "Book II dialog")
			AT_Equal(SkillBooks.click(P, state.buttons[1]).code, "A01G", "raised")
			AT_Equal(levelsOf(defender, codes), "2,2,0,1", "A01G 1 -> 2")
			local since = #AT_Messages
			AT_Equal(use("I02Y"), nil, "a tier-1 book has nothing to raise on a tier-2 hero")
			AT_Check(AT_MessagesSince(since, "|cff999999None of your skills can be upgraded with this Spellbook...") ~= nil, "none message")
			AT_Wait(0.2)
		end)
	end)

	AT_Test("tier2_level_notice_and_mentor_guide_fixture", function()
		withFixture(function(fixture, hero)
			local x, y = spot()
			local knight = hero("H00A", 39, x, y)
			udg_HeroPlayer[1] = knight
			udg_PetHero[1] = knight
			local since = #AT_Messages
			SetHeroLevel(knight, 40, false)
			AT_Wait(0.1)
			local ready = Professions.message("ready", fixture[2], fixture[1].mentorId)
			AT_Check(AT_MessagesSince(since, ready) ~= nil, "no level-40 notice '" .. ready .. "'")
			since = #AT_Messages
			SetHeroLevel(knight, 41, false)
			AT_Wait(0.1)
			AT_Equal(AT_MessagesSince(since, ready), nil, "notice repeated")
			local mentor = Professions.mentorOf(fixture[1])
			AT_Check(mentor ~= nil, "no h01L mentor unit")
			since = #AT_Messages
			SetUnitPosition(knight, GetUnitX(mentor) + 100, GetUnitY(mentor))
			AT_Wait(0.5)
			local seek = Professions.message("seek", fixture[3])
			AT_Check(AT_MessagesSince(since, seek) ~= nil, "no guide message at the tier-1 mentor '" .. seek .. "'")
			AT_Equal(udg_HeroPlayer[1], knight, "the tier-1 mentor never swaps")
		end)
	end)
end

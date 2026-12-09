do
	local P = Player(0)
	local WARLOCK = {"A01I", "A01J", "A01K"}
	local ELF = {"A01S", "A003"}

	local function newPlayerHero(code, level)
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		Professions.grantSkills(hero)
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		return hero
	end

	local function levelsOf(hero, codes)
		local out = {}
		for i = 1, #codes do
			out[i] = GetUnitAbilityLevel(hero, FourCC(codes[i]))
		end
		return table.concat(out)
	end

	local function give(hero, code)
		local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
		Items.bind(it, P)
		UnitAddItem(hero, it)
		AT_Check(UnitHasItem(hero, it), GetUnitName(hero) .. " refused " .. code)
		return it
	end

	local function readBook(hero, code, skill)
		AT_Check(UnitUseItem(hero, give(hero, code)), "could not use " .. code)
		local state = SkillBooks.pending(P)
		AT_Check(state ~= nil, code .. ": no dialog")
		for i = 1, #state.skills do
			if state.skills[i].code == skill then
				AT_Equal(SkillBooks.click(P, state.buttons[i]).code, skill, code .. " choice")
				return
			end
		end
		error("no button for " .. skill)
	end

	local function save()
		AT_LastSaveCode = nil
		AT_Chat(P, "-save")
		AT_Check(AT_LastSaveCode ~= nil, "-save produced no code")
		return AT_LastSaveCode
	end

	local function load(code)
		local before = udg_HeroPlayer[1]
		local since = #AT_Messages
		AT_Chat(P, "-load " .. code)
		AT_Wait(0.3)
		AT_Equal(AT_MessagesSince(since, "Load failed"), nil, "load failed")
		local hero = udg_HeroPlayer[1]
		AT_Check(hero ~= before, "no new hero after -load")
		SetUnitInvulnerable(hero, true)
		return hero
	end

	local function saveNamed(name)
		AT_Chat(P, "-save " .. name)
		AT_Check(SaveSlots.slots(P) ~= nil and SlotFormat.find(SaveSlots.slots(P), name) ~= nil, "-save " .. name .. " wrote no slot")
	end

	local function loadNamed(name)
		local before = udg_HeroPlayer[1]
		local since = #AT_Messages
		AT_Chat(P, "-load " .. name)
		AT_Wait(0.3)
		AT_Equal(AT_MessagesSince(since, "Load failed"), nil, "load failed")
		local hero = udg_HeroPlayer[1]
		AT_Check(hero ~= before, "no new hero after -load " .. name)
		SetUnitInvulnerable(hero, true)
		return hero
	end

	local function expectFail(label, values)
		local before = udg_HeroPlayer[1]
		local since = #AT_Messages
		AT_Chat(P, "-load " .. SaveCodec.encode(values, GetPlayerName(P)))
		AT_Check(AT_MessagesSince(since, "Load failed") ~= nil, label .. ": no 'Load failed'")
		AT_Check(udg_HeroPlayer[1] == before, label .. ": hero was replaced")
	end

	local function withSlots(values)
		for _ = 1, 6 + 3 * 7 do
			values[#values + 1] = 0
		end
		return values
	end

	local function boundOnGround(rect, code)
		local count = 0
		EnumItemsInRect(rect, nil, function()
			local it = GetEnumItem()
			if GetItemTypeId(it) == FourCC(code) and Items.ownerOf(it) == P then
				count = count + 1
			end
		end)
		return count
	end

	local function giveStack(unit, code, charges)
		local it = CreateItem(FourCC(code), GetUnitX(unit), GetUnitY(unit))
		SetItemCharges(it, charges)
		Items.bind(it, P)
		UnitAddItem(unit, it)
		AT_Check(UnitHasItem(unit, it), GetUnitName(unit) .. " refused " .. code)
		return it
	end

	local function chargesOnGround(rect, code)
		local out = {}
		EnumItemsInRect(rect, nil, function()
			local it = GetEnumItem()
			if GetItemTypeId(it) == FourCC(code) and Items.ownerOf(it) == P then
				out[#out + 1] = GetItemCharges(it)
			end
		end)
		table.sort(out)
		return table.concat(out, ",")
	end

	AT_Test("save_load_stack_charges", function()
		load(save())
		local hero = newPlayerHero("H00J", 30)
		local pet = udg_Pet[1]
		AT_Check(pet ~= nil and UnitAlive(pet), "no pet to carry items")
		giveStack(hero, "I017", 3)
		giveStack(hero, "I03I", 0)
		giveStack(hero, "I03I", 25)
		giveStack(hero, "I03I", 28)
		giveStack(hero, "I03I", 17)
		giveStack(pet, "I03I", 9)
		giveStack(pet, "I018", 4)
		load(save())
		AT_Equal(chargesOnGround(gg_rct_LoadingAreaRed, "I017"), "3", "Elixir of Health saved with its charges")
		AT_Equal(chargesOnGround(gg_rct_LoadingAreaRed, "I03I"), "0,17,25,28", "material stacks back with their charges, 0 kept")
		AT_Equal(chargesOnGround(gg_rct_LoadingAreaRedPet, "I03I"), "9", "pet stack back")
		AT_Equal(chargesOnGround(gg_rct_LoadingAreaRedPet, "I018"), "4", "pet elixir back")
	end)

	AT_Test("save_load_no_stack_dupe", function()
		local hero = newPlayerHero("H00J", 30)
		local stack = giveStack(hero, "I03I", 12)
		local code = save()
		IssueTargetOrderById(hero, s__Bag_SLOT_OFFSET + 0, stack)
		local piece = UnitItemInSlot(hero, 1)
		AT_Check(piece ~= nil and GetItemCharges(stack) == 11, "split did not happen")
		UnitRemoveItem(hero, piece)
		SetItemPosition(piece, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
		UnitRemoveItem(hero, stack)
		SetItemVisible(stack, false)
		load(code)
		AT_Equal(GetItemTypeId(piece), 0, "split piece kept after loading the code that holds its charges")
		AT_Equal(GetItemTypeId(stack), 0, "hidden saved stack kept after the load")
		AT_Equal(chargesOnGround(gg_rct_LoadingAreaRed, "I03I"), "12", "the code's stack back once")
	end)

	AT_Test("save_load_v2_warlock_book_levels", function()
		local hero = newPlayerHero("H00J", 20)
		AddHeroXP(hero, 37, false)
		readBook(hero, "I02Y", "A01J")
		readBook(hero, "I035", "A01J")
		AT_Equal(levelsOf(hero, WARLOCK), "131", "levels before save")
		give(hero, "I00H")
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, 777)
		local xp = GetHeroXP(hero)
		local code = save()
		local values = SaveCodec.decode(code, GetPlayerName(P))
		AT_Equal(values[1], 2, "format version")
		AT_Equal(values[6], 3, "skill count")
		AT_Equal(values[8], 3, "saved A01J level")
		local loaded = load(code)
		AT_Equal(GetUnitTypeId(loaded), FourCC("H00J"), "loaded hero type")
		AT_Equal(GetHeroLevel(loaded), 20, "loaded level")
		AT_Equal(GetHeroXP(loaded), xp, "loaded XP")
		AT_Equal(levelsOf(loaded, WARLOCK), "131", "loaded skill levels")
		AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD), 777, "loaded gold")
		AT_Equal(boundOnGround(gg_rct_LoadingAreaRed, "I00H"), 1, "saved item dropped at the hero spot")
		AT_Check(udg_Pet[1] ~= nil and UnitAlive(udg_Pet[1]), "no pet after load")
		AT_Equal(GetHeroLevel(udg_Pet[1]), 25, "pet level")
		AT_Equal(udg_PetShow[1], 1, "pet shown")
	end)

	AT_Test("save_load_v2_level5_and_books", function()
		local hero = newPlayerHero("H00J", 30)
		readBook(hero, "I02Y", "A01J")
		readBook(hero, "I035", "A01J")
		readBook(hero, "I037", "A01J")
		readBook(hero, "I038", "A01J")
		AT_Equal(levelsOf(hero, WARLOCK), "151", "A01J read to level 5")
		give(hero, "I037")
		give(hero, "I038")
		local values = SaveCodec.decode(save(), GetPlayerName(P))
		AT_Equal(values[8], 5, "saved A01J level")
		local loaded = load(SaveCodec.encode(values, GetPlayerName(P)))
		AT_Equal(levelsOf(loaded, WARLOCK), "151", "loaded level 5")
		AT_Equal(boundOnGround(gg_rct_LoadingAreaRed, "I037"), 1, "book IV saved")
		AT_Equal(boundOnGround(gg_rct_LoadingAreaRed, "I038"), 1, "book V saved")
	end)

	AT_Test("save_load_v2_base_skills", function()
		local elf = newPlayerHero("H002", 9)
		for _ = 1, 3 do
			SelectHeroSkill(elf, FourCC("A01S"))
		end
		for _ = 1, 2 do
			SelectHeroSkill(elf, FourCC("A003"))
		end
		AT_Equal(levelsOf(elf, ELF), "32", "test setup: learned levels")
		AT_Equal(GetHeroSkillPoints(elf), 4, "test setup: unspent points")
		saveNamed("elf")
		local loaded = loadNamed("elf")
		AT_Equal(GetUnitTypeId(loaded), FourCC("H002"), "loaded hero type")
		AT_Equal(levelsOf(loaded, ELF), "32", "loaded learned levels")
		AT_Equal(GetHeroSkillPoints(loaded), 4, "unspent points kept")
	end)

	AT_Test("save_load_v2_tier1_rows", function()
		for i = 1, #Professions.list do
			local profession = Professions.list[i]
			if profession.tier > 1 then
				break
			end
			local hero = newPlayerHero(profession.code, profession.minLevel)
			local codes, expected = {}, {}
			for j = 1, #profession.skills do
				codes[j] = profession.skills[j].code
				expected[j] = j == 2 and 2 or 1
			end
			SetUnitAbilityLevel(hero, profession.skills[2].id, 2)
			saveNamed("tier1")
			local loaded = loadNamed("tier1")
			AT_Equal(GetUnitTypeId(loaded), profession.toId, profession.id .. " hero type")
			AT_Equal(levelsOf(loaded, codes), table.concat(expected), profession.id .. " skill levels")
		end
	end)

	-- 32-bit WC3 Lua: a negative hash once broke the checksum for some codes (no code at all on -save).
	AT_Test("save_codec_many_codes_round_trip", function()
		local failed = 0
		for n = 1, 1500 do
			local values = {2, GetRandomInt(1, 19), GetRandomInt(1, 60), GetRandomInt(0, 900000), GetRandomInt(0, 100000), 4}
			for _ = 1, 4 + 27 do
				values[#values + 1] = GetRandomInt(0, 5)
			end
			local ok, code = pcall(SaveCodec.encode, values, "Tester" .. n % 7)
			local back = ok and SaveCodec.decode(code, "Tester" .. n % 7) or nil
			if back == nil or table.concat(back, ",") ~= table.concat(values, ",") then
				failed = failed + 1
				if failed <= 3 then
					AT_Log("INFO codec failure " .. n .. ": " .. tostring(code) .. " for " .. table.concat(values, ","))
				end
			end
		end
		AT_Equal(failed, 0, "codes that do not round-trip")
	end)

	AT_Test("save_load_v2_tier2_rows", function()
		for i = 1, #Professions.list do
			local profession = Professions.list[i]
			if profession.tier == 2 then
				local hero = newPlayerHero(profession.code, 45)
				local codes, expected = {}, {}
				for j = 1, #profession.skills do
					codes[j] = profession.skills[j].code
					expected[j] = profession.skills[j].granted and 1 or 0
				end
				local book = profession.skills[#profession.skills]
				if not book.granted then
					UnitAddAbility(hero, book.id)
					expected[#expected] = 1
				end
				AT_Equal(levelsOf(hero, codes), table.concat(expected), profession.id .. " setup")
				local code = save()
				AT_Equal(SaveCodec.decode(code, GetPlayerName(P))[6], #profession.saved, profession.id .. " skill count")
				local loaded = load(code)
				AT_Equal(GetUnitTypeId(loaded), profession.toId, profession.id .. " hero type")
				AT_Equal(levelsOf(loaded, codes), table.concat(expected), profession.id .. " skill levels with an unread one at 0")
			end
		end
	end)

	AT_Test("save_load_v2_tier2_ult", function()
		local DEFENDER = {"A2D1", "A2D5", "A2D3", "A2D4", "A2D6"}
		local tech = FourCC(Ultimates.TECH)
		local hero = newPlayerHero("H00M", 55)
		AT_Equal(levelsOf(hero, DEFENDER), "11111", "granted, ult locked at ability level 1")
		Ultimates.set(hero, 2)
		SetUnitAbilityLevel(hero, FourCC("A2D5"), 3)
		local values = SaveCodec.decode(save(), GetPlayerName(P))
		AT_Equal(values[6], 5, "four skills and the ult")
		AT_Equal(values[11], 2, "saved ult level")
		local loaded = load(SaveCodec.encode(values, GetPlayerName(P)))
		AT_Equal(levelsOf(loaded, DEFENDER), "13112", "loaded levels")
		AT_Equal(Ultimates.level(loaded), 2, "ult level after load")
		AT_Equal(GetPlayerTechCount(P, tech, true), 1, "unlock tech after load")
		local old = {}
		for i = 1, 5 do
			old[i] = values[i]
		end
		old[6] = 4
		for i = 7, 10 do
			old[i] = values[i]
		end
		for i = 12, #values do
			old[#old + 1] = values[i]
		end
		local migrated = load(SaveCodec.encode(old, GetPlayerName(P)))
		AT_Equal(levelsOf(migrated, DEFENDER), "13111", "a code from before the ult: Shield Slam keeps the old slot level, ult at 1")
		AT_Check(Ultimates.locked(migrated), "ult locked after an old code")
		AT_Equal(GetPlayerTechCount(P, tech, true), 0, "unlock tech taken back")
		expectFail("ult above its 3 levels", withSlots({2, values[2], 60, 0, 0, 5, 1, 1, 1, 1, 4}))
	end)

	AT_Test("save_load_v2_fallen_and_warden_ult", function()
		local tech = FourCC(Ultimates.TECH)
		local FALLEN = {"A2F1", "A2F2", "A2F3", "A2F4", "A2F5"}
		local fallen = newPlayerHero("H000", 55)
		AT_Equal(levelsOf(fallen, FALLEN), "11111", "Fallen granted, Deathless Rage locked at ability level 1")
		Ultimates.set(fallen, 2)
		SetUnitAbilityLevel(fallen, FourCC("A2F2"), 3)
		local values = SaveCodec.decode(save(), GetPlayerName(P))
		AT_Equal(values[6], 5, "Fallen: four skills and the ult")
		local loaded = load(SaveCodec.encode(values, GetPlayerName(P)))
		AT_Equal(levelsOf(loaded, FALLEN), "13112", "Fallen loaded levels")
		AT_Equal(Ultimates.level(loaded), 2, "Deathless Rage level after load")
		local WARDEN = {"A2U4", "A2U1", "A2U2", "A2U3", "A2U5"}
		local warden = newPlayerHero("H00X", 50)
		AT_Equal(levelsOf(warden, WARDEN), "11111", "Soul Warden granted, Spirit Beast locked")
		AT_Equal(GetUnitAbilityLevel(warden, FourCC("A01B")), 0, "no Druid Armour on the Soul Warden")
		Ultimates.set(warden, 1)
		SetUnitAbilityLevel(warden, FourCC("A2U4"), 3)
		values = SaveCodec.decode(save(), GetPlayerName(P))
		loaded = load(SaveCodec.encode(values, GetPlayerName(P)))
		AT_Equal(levelsOf(loaded, WARDEN), "31111", "Soul Warden loaded levels")
		AT_Equal(Ultimates.level(loaded), 1, "Spirit Beast level after load")
		AT_Equal(GetPlayerTechCount(P, tech, true), 1, "unlock tech after load")
		local old = {}
		for i = 1, 5 do
			old[i] = values[i]
		end
		old[6] = 4
		old[7] = 4
		for i = 8, 10 do
			old[i] = values[i]
		end
		for i = 12, #values do
			old[#old + 1] = values[i]
		end
		local migrated = load(SaveCodec.encode(old, GetPlayerName(P)))
		AT_Equal(levelsOf(migrated, WARDEN), "41111", "a code from before: Druid Armour's level 4 on Primal Balance, ult at 1")
		AT_Check(Ultimates.locked(migrated), "Spirit Beast locked after an old code")
		AT_Equal(GetPlayerTechCount(P, tech, true), 0, "unlock tech taken back")
	end)

	AT_Test("save_load_v2_tier2_healers", function()
		local tech = FourCC(Ultimates.TECH)
		local rows = {
			{hero = "H00T", skills = {"A2K1", "A2K5", "A2K3", "A2K4", "A2K2"}, old = {1, 3, 1, 1}, oldLevels = "13111"},
			{hero = "H00V", skills = {"A016", "A2P1", "A2P2", "A2P4", "A2P3"}, old = {1, 1, 1, 3}, oldLevels = "11131"},
			{hero = "H00P", skills = {"A00Q", "A2L1", "A2L2", "A2L3", "A2L4"}, old = {2, 1, 3, 1}, oldLevels = "21311"},
		}
		for _, t in ipairs(rows) do
			local hero = newPlayerHero(t.hero, 60)
			AT_Equal(levelsOf(hero, t.skills), "11111", t.hero .. ": granted, ult on the card at 1")
			AT_Check(Ultimates.locked(hero), t.hero .. ": ult locked")
			Ultimates.set(hero, 3)
			SetUnitAbilityLevel(hero, FourCC(t.skills[2]), 4)
			local values = SaveCodec.decode(save(), GetPlayerName(P))
			AT_Equal(values[6], 5, t.hero .. ": four skills and the ult")
			AT_Equal(values[11], 3, t.hero .. ": saved ult level")
			local loaded = load(SaveCodec.encode(values, GetPlayerName(P)))
			AT_Equal(levelsOf(loaded, t.skills), "14113", t.hero .. ": loaded levels")
			AT_Equal(Ultimates.level(loaded), 3, t.hero .. ": ult level after load")
			AT_Equal(GetPlayerTechCount(P, tech, true), 1, t.hero .. ": unlock tech after load")
			local old = {values[1], values[2], values[3], values[4], values[5], 4, t.old[1], t.old[2], t.old[3], t.old[4]}
			for i = 12, #values do
				old[#old + 1] = values[i]
			end
			local migrated = load(SaveCodec.encode(old, GetPlayerName(P)))
			AT_Equal(levelsOf(migrated, t.skills), t.oldLevels, t.hero .. ": a code from before revision 2 keeps the slot levels, ult at 1")
			AT_Check(Ultimates.locked(migrated), t.hero .. ": ult locked after an old code")
			AT_Equal(GetPlayerTechCount(P, tech, true), 0, t.hero .. ": unlock tech taken back")
		end
	end)

	AT_Test("save_load_v1_code_migrates", function()
		local hero = newPlayerHero("H00J", 20)
		SetUnitAbilityLevel(hero, FourCC("A01I"), 3)
		local xp = GetHeroXP(hero)
		local v2 = SaveCodec.decode(save(), GetPlayerName(P))
		local v1 = {1, v2[2], v2[3], v2[4], v2[5]}
		for i = 7 + v2[6], #v2 do
			v1[#v1 + 1] = v2[i]
		end
		local loaded = load(SaveCodec.encode(v1, GetPlayerName(P)))
		AT_Equal(GetUnitTypeId(loaded), FourCC("H00J"), "v1 hero type")
		AT_Equal(GetHeroLevel(loaded), 20, "v1 level")
		AT_Equal(GetHeroXP(loaded), xp, "v1 XP")
		AT_Equal(levelsOf(loaded, WARLOCK), "111", "v1 skills at their defaults")
	end)

	AT_Test("save_load_v2_limits", function()
		newPlayerHero("H00J", 20)
		local number = SaveCodec.decode(save(), GetPlayerName(P))[2]
		local loaded = load(SaveCodec.encode(withSlots({2, number, 20, 0, 0, 3, 5, 5, 5}), GetPlayerName(P)))
		AT_Equal(levelsOf(loaded, WARLOCK), "555", "every skill at its max level 5")
		expectFail("A01K above its 5 levels", withSlots({2, number, 20, 0, 0, 3, 1, 1, 6}))
		expectFail("count above the skill list", withSlots({2, number, 20, 0, 0, 4, 1, 1, 1, 1}))
		newPlayerHero("H00B", 10)
		local berserkNumber = SaveCodec.decode(save(), GetPlayerName(P))[2]
		local berserk = load(SaveCodec.encode(withSlots({2, berserkNumber, 10, 0, 0, 3, 2, 1, 3}), GetPlayerName(P)))
		AT_Equal(levelsOf(berserk, {"A012", "A00V", "A013"}), "213", "no Berserk skill is locked at level 10")
		local elf = newPlayerHero("H002", 4)
		local elfNumber = SaveCodec.decode(save(), GetPlayerName(P))[2]
		expectFail("base level 3 needs hero level 5", withSlots({2, elfNumber, 4, 0, 0, 2, 3, 0}))
		local code = save()
		local i = math.floor(#code / 2)
		while code:sub(i, i) == "-" do
			i = i + 1
		end
		local since = #AT_Messages
		AT_Chat(P, "-load " .. code:sub(1, i - 1) .. (code:sub(i, i) == "a" and "b" or "a") .. code:sub(i + 1))
		AT_Check(AT_MessagesSince(since, "Load failed") ~= nil, "tampered code: no 'Load failed'")
		AT_Check(udg_HeroPlayer[1] == elf, "tampered code replaced the hero")
		RemoveUnit(berserk)
	end)

	AT_Test("inventory_reused_index_no_bag_link", function()
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 600
		local first = CreateUnit(P, FourCC("U002"), x, y, 0)
		s__Bag_setBagAmount(first, 3)
		local index = GetUnitUserData(first)
		local stale = s__Inventory_inventory[index]
		RemoveUnit(first)
		AT_Wait(0.1)
		local hero = CreateUnit(P, FourCC("H00J"), x, y, 0)
		SetHeroLevel(hero, 20, false)
		local pet = CreateUnit(P, FourCC("U002"), x, y, 0)
		s__Bag_setBagAmount(pet, 3)
		local it = CreateItem(FourCC("I00H"), x, y)
		local ok, err = pcall(function()
			AT_Equal(GetUnitUserData(hero), index, "the hero took the removed bag owner's index")
			AT_Log("INFO inventory vectors: removed owner " .. stale .. ", hero " .. s__Inventory_inventory[index]
				.. ", new pet " .. s__Inventory_inventory[GetUnitUserData(pet)])
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "hero holds the item")
			AT_Check(not HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it)),
				"a hero without bags links his item into a bag")
		end)
		RemoveItem(it)
		RemoveUnit(hero)
		RemoveUnit(pet)
		if not ok then
			error(err, 0)
		end
	end)
end

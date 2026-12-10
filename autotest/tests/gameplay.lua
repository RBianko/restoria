do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function hero()
		return udg_HeroPlayer[1]
	end

	local function unitsOf(owner, typeCode)
		local result = {}
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, owner, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(typeCode) and UnitAlive(u) then
				result[#result + 1] = u
			end
		end)
		DestroyGroup(g)
		return result
	end

	local function rectCenter(r)
		return GetRectCenterX(r), GetRectCenterY(r)
	end

	local function moveTo(u, r)
		local x, y = rectCenter(r)
		SetUnitPosition(u, x, y)
	end

	local function distanceToRect(u, r)
		local x, y = rectCenter(r)
		local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
		return math.sqrt(dx * dx + dy * dy)
	end

	local function near(a, b)
		return math.abs(a - b) <= 0.01 * math.max(1, math.abs(b))
	end

	local function spawnTarget(nearUnit)
		local u = CreateUnit(AGGRO, FourCC("hfoo"), GetUnitX(nearUnit) + 150, GetUnitY(nearUnit), 180)
		BlzSetUnitMaxHP(u, 1000000)
		SetWidgetLife(u, 1000000)
		PauseUnit(u, true)
		return u
	end

	local function prepareCaster(u)
		SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
	end

	local function castAndCaptureDamage(caster, abilityCode, order, target)
		prepareCaster(caster)
		BlzEndUnitAbilityCooldown(caster, FourCC(abilityCode))
		local before = #AT_Damage
		AT_Check(IssueTargetOrder(caster, order, target), abilityCode .. ": order '" .. order .. "' rejected")
		local amount = nil
		AT_WaitUntil(function()
			for i = before + 1, #AT_Damage do
				local d = AT_Damage[i]
				if d.source == caster and d.target == target then
					amount = d.amount
					return true
				end
			end
			return false
		end, 6)
		AT_Check(amount ~= nil, abilityCode .. ": no PK damage from caster to target")
		return amount
	end

	local function learn(u, abilityCode, times)
		for _ = 1, times do
			SelectHeroSkill(u, FourCC(abilityCode))
		end
		return GetUnitAbilityLevel(u, FourCC(abilityCode))
	end

	AT_Test("pick_human", function()
		local souls = unitsOf(P, "e000")
		AT_Equal(#souls, 1, "soul count")
		moveTo(souls[1], gg_rct_PickHuman)
		AT_Check(AT_WaitUntil(function() return hero() ~= nil end, 5), "hero not created")
		AT_Equal(GetUnitTypeId(hero()), FourCC("H001"), "hero type")
		AT_Check(udg_Pet[1] ~= nil and GetUnitTypeId(udg_Pet[1]) == FourCC("U002"), "pet not created")
		AT_Equal(GetHeroLevel(udg_Pet[1]), GetHeroLevel(hero()) + 5, "pet level")
		AT_Equal(udg_PetShow[1], 1, "pet show state")
		SetUnitInvulnerable(hero(), true)
	end, {always = true})

	AT_Test("pick_every_race", function()
		local h, pet = hero(), udg_Pet[1]
		local x, y = rectCenter(gg_rct_WispSpawn)
		for _, race in ipairs({{gg_rct_PickOrc, "H004"}, {gg_rct_PickHightElf, "H00K"}, {gg_rct_PickElf, "H002"}}) do
			local soul = CreateUnit(P, FourCC("e000"), x, y, 0)
			moveTo(soul, race[1])
			local created = AT_WaitUntil(function() return hero() ~= h end, 5)
			local heroType, petType = GetUnitTypeId(hero()), udg_Pet[1] ~= pet and GetUnitTypeId(udg_Pet[1]) or 0
			if created then
				RemoveUnit(hero())
				if udg_Pet[1] ~= pet then
					RemoveUnit(udg_Pet[1])
				end
			else
				RemoveUnit(soul)
			end
			udg_HeroPlayer[1], udg_PetHero[1], udg_Pet[1], udg_PetShow[1] = h, h, pet, 1
			AT_Check(created, race[2] .. " hero not created")
			AT_Equal(heroType, FourCC(race[2]), "hero type")
			AT_Equal(petType, FourCC("U002"), race[2] .. " pet")
		end
		SelectUnitForPlayerSingle(h, P)
	end)

	local function showPetNearHero()
		udg_PetShow[1] = 1
		SetUnitPosition(udg_Pet[1], GetUnitX(hero()) + 100, GetUnitY(hero()))
	end

	AT_Test("pet_afraid_only_for_hero_and_pet", function()
		local h = hero()
		showPetNearHero()
		local footman = CreateUnit(P, FourCC("hfoo"), GetUnitX(h) + 1500, GetUnitY(h), 0)
		BlzSetUnitMaxHP(footman, 1000000)
		SetWidgetLife(footman, 1000000)
		local creep = CreateUnit(AGGRO, FourCC("hfoo"), GetUnitX(h) + 1600, GetUnitY(h), 0)
		BlzSetUnitMaxHP(creep, 1000000)
		SetWidgetLife(creep, 1000000)
		PauseUnit(creep, true)
		AT_Check(IssueTargetOrder(footman, "attack", creep), "footman attack order rejected")
		AT_Wait(2.5)
		AT_Equal(udg_PetShow[1], 1, "pet show after another own unit attacked a creep")
		PauseUnit(creep, false)
		IssueImmediateOrder(footman, "stop")
		PauseUnit(footman, true)
		AT_Check(IssueTargetOrder(creep, "attack", footman), "creep attack order rejected")
		AT_Wait(2.5)
		AT_Equal(udg_PetShow[1], 1, "pet show after a creep attacked another own unit")
		PauseUnit(creep, true)
		SetUnitPosition(creep, GetUnitX(h) - 150, GetUnitY(h))
		AT_Check(IssueTargetOrder(h, "attack", creep), "hero attack order rejected")
		AT_Check(AT_WaitUntil(function() return udg_PetShow[1] == 0 end, 4), "pet did not flee when the hero attacked")
		IssueImmediateOrder(h, "stop")
		RemoveUnit(footman)
		RemoveUnit(creep)
		showPetNearHero()
	end)

	AT_Test("pet_town_portal_on_effect_only", function()
		local h = hero()
		local pet = udg_Pet[1]
		showPetNearHero()
		if GetUnitAbilityLevel(pet, FourCC("A04X")) == 0 then
			SelectHeroSkill(pet, FourCC("A04X"))
		end
		AT_Check(GetUnitAbilityLevel(pet, FourCC("A04X")) > 0, "pet has no A04X")
		local function cast()
			prepareCaster(pet)
			BlzEndUnitAbilityCooldown(pet, FourCC("A04X"))
			AT_Check(IssueImmediateOrder(pet, "divineshield"), "A04X order rejected")
		end
		local cancel = CreateTrigger()
		TriggerRegisterUnitEvent(cancel, pet, EVENT_UNIT_SPELL_CAST)
		TriggerAddAction(cancel, function()
			IssueImmediateOrder(pet, "stop")
		end)
		moveTo(h, gg_rct_TeleportT2T1)
		showPetNearHero()
		cast()
		AT_Wait(6)
		DestroyTrigger(cancel)
		AT_Check(distanceToRect(h, gg_rct_TeleportT2T1) < 300, "a cancelled cast teleported the hero")
		cast()
		AT_Check(AT_WaitUntil(function() return distanceToRect(h, gg_rct_HeroSpawn1stVillage) < 300 end, 8), "hero not teleported to the respawn point by the pet portal")
		showPetNearHero()
	end)

	AT_Test("stunning_strike_10x_armor", function()
		local h = hero()
		SetHeroLevel(h, 10, false)
		AT_Check(learn(h, "A005", 1) >= 1, "A005 not learned")
		local target = spawnTarget(h)
		local expected = BlzGetUnitArmor(h) * 10
		local amount = castAndCaptureDamage(h, "A005", "thunderbolt", target)
		RemoveUnit(target)
		AT_Log("INFO stunning strike armor=" .. BlzGetUnitArmor(h) .. " damage=" .. amount)
		AT_Check(near(amount, expected), "damage " .. amount .. " ~= 10 x armor " .. expected)
	end)

	AT_Test("elf_strikes_scale_with_level", function()
		local h = hero()
		local elf = CreateUnit(P, FourCC("H002"), GetUnitX(h) - 150, GetUnitY(h), 0)
		SetUnitInvulnerable(elf, true)
		SetHeroLevel(elf, 10, false)
		local target = spawnTarget(elf)

		local manaLevel = learn(elf, "A01S", 2)
		AT_Equal(manaLevel, 2, "A01S level")
		-- H002 object data: base 6, 1d3, primary INT; no items, so no attack bonus. The engine floors the attribute bonus.
		local expectedAttack = 6 + 1 * (3 + 1) / 2 + math.floor(GetHeroInt(elf, true) * 0.5)
		AT_Check(near(Stats.attackDamage(elf), expectedAttack), "Stats.attackDamage of a bare H002 " .. Stats.attackDamage(elf) .. " ~= " .. expectedAttack)
		local expectedMana = expectedAttack * (1.75 + 0.25 * manaLevel)
		local mana = castAndCaptureDamage(elf, "A01S", "chainlightning", target)
		AT_Log("INFO mana strike lvl=" .. manaLevel .. " damage=" .. mana .. " expected=" .. expectedMana)
		AT_Check(near(mana, expectedMana), "mana strike " .. mana .. " ~= " .. expectedMana)

		local natureLevel = learn(elf, "A003", 3)
		AT_Equal(natureLevel, 3, "A003 level")
		local stats = GetHeroStr(elf, true) + GetHeroAgi(elf, true) + GetHeroInt(elf, true)
		local sp = Stats.get(elf, "spellPower")
		local expectedNature = stats * (0.40 + 0.02 * natureLevel) * (sp + 1)
		AT_Wait(1)
		local nature = castAndCaptureDamage(elf, "A003", "drunkenhaze", target)
		AT_Log("INFO nature strike lvl=" .. natureLevel .. " damage=" .. nature .. " expected=" .. expectedNature)
		AT_Check(near(nature, expectedNature), "nature strike " .. nature .. " ~= " .. expectedNature)
		RemoveUnit(target)
		RemoveUnit(elf)
	end)

	local function boundItemsIn(r)
		local found = {}
		EnumItemsInRect(r, nil, function()
			local it = GetEnumItem()
			found[#found + 1] = string.format("%d:%d", GetItemTypeId(it), GetItemCharges(it))
		end)
		table.sort(found)
		return found
	end

	local function codeItems(values)
		local items = {}
		local pos = 7 + values[6]
		for _ = 1, 6 + 3 * 7 do
			local index = values[pos]
			if index ~= 0 then
				items[#items + 1] = {index = index, charges = values[pos + 1]}
				pos = pos + 2
			else
				pos = pos + 1
			end
		end
		return items
	end

	AT_Test("save_load", function()
		local h = hero()
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, 5000)
		UnitAddItemById(h, FourCC("I018"))
		UnitAddItemById(h, FourCC("I017"))
		UnitAddItemById(udg_Pet[1], FourCC("I018"))
		AT_Wait(0.5)
		local level, xp = GetHeroLevel(h), GetHeroXP(h)
		local heroItems = 0
		for slot = 0, 5 do
			if UnitItemInSlot(h, slot) ~= nil then
				heroItems = heroItems + 1
			end
		end
		AT_Log("INFO before save: level=" .. level .. " xp=" .. xp .. " hero items=" .. heroItems)

		AT_LastSaveCode = nil
		AT_Chat(P, "-save")
		local code = AT_LastSaveCode
		AT_Check(code ~= nil, "-save produced no code")
		local values = SaveCodec.decode(code, GetPlayerName(P))
		AT_Check(values ~= nil, "own code does not decode")
		AT_Equal(values[3], level, "saved level")
		AT_Equal(values[4], xp, "saved xp")
		AT_Equal(values[5], 5000, "saved gold")
		local saved = codeItems(values)
		AT_Check(#saved >= heroItems, "saved item count " .. #saved .. " < hero items " .. heroItems)

		AT_Chat(P, "-load " .. code)
		AT_Wait(0.5)
		local loaded = hero()
		AT_Check(loaded ~= h, "no new hero after -load")
		AT_Equal(GetUnitTypeId(loaded), FourCC("H001"), "loaded hero type")
		AT_Equal(GetHeroLevel(loaded), level, "loaded level")
		AT_Equal(GetHeroXP(loaded), xp, "loaded xp")
		AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD), 5000, "loaded gold")
		AT_Check(udg_Pet[1] ~= nil and UnitAlive(udg_Pet[1]), "no pet after load")
		AT_Equal(GetHeroLevel(udg_Pet[1]), level + 5, "loaded pet level")
		local ground = #boundItemsIn(gg_rct_LoadingAreaRed) + #boundItemsIn(gg_rct_LoadingAreaRedPet)
		AT_Equal(ground, #saved, "items dropped after load")
		SetUnitInvulnerable(loaded, true)

		local function expectFail(label, text)
			local before = #AT_Messages
			AT_Chat(P, text)
			AT_Check(AT_MessagesSince(before, "Load failed") ~= nil, label .. ": no 'Load failed'")
			AT_Check(hero() == loaded, label .. ": hero was replaced")
		end
		local i = math.floor(#code / 2)
		while code:sub(i, i) == "-" do
			i = i + 1
		end
		local replacement = code:sub(i, i) == "a" and "b" or "a"
		expectFail("tampered", "-load " .. code:sub(1, i - 1) .. replacement .. code:sub(i + 1))
		AT_Chat(P, "-load ")
		local menu = SaveSlots.menu(P)
		AT_Check(menu ~= nil, "-load without a code opens the saves menu")
		SaveSlots.click(P, menu.cancel)
		AT_Check(hero() == loaded, "Cancel keeps the hero")
		expectFail("foreign", "-load " .. SaveCodec.encode(values, "SomeoneElse"))
		AT_Equal(udg_PetShow[1], 1, "pet show state after load")
	end)

	AT_Test("teleport_player_heroes", function()
		local h = hero()
		local petX, petY = GetUnitX(udg_Pet[1]), GetUnitY(udg_Pet[1])
		TeleportPlayerHeroes(P, gg_rct_TeleportT2T1)
		AT_Check(distanceToRect(h, gg_rct_TeleportT2T1) < 300, "hero not teleported")
		AT_Check(GetUnitX(udg_Pet[1]) == petX and GetUnitY(udg_Pet[1]) == petY, "pet teleported")
		moveTo(h, gg_rct_HeroSpawn1stVillage)
	end)

	AT_Test("hero_death_spawns_no_creeps", function()
		local h = hero()
		local x, y = GetUnitX(h), GetUnitY(h)
		local function creepsNear()
			local n = 0
			local g = CreateGroup()
			GroupEnumUnitsInRange(g, x, y, 2000, nil)
			ForGroup(g, function()
				local u = GetEnumUnit()
				if GetOwningPlayer(u) == AGGRO and UnitAlive(u) then
					n = n + 1
				end
			end)
			DestroyGroup(g)
			return n
		end
		local before = creepsNear()
		SetUnitInvulnerable(h, false)
		KillUnit(h)
		AT_Wait(2)
		local after = creepsNear()
		AT_Check(after <= before, "creeps near hero " .. before .. " -> " .. after)
		AT_Check(AT_WaitUntil(function() return UnitAlive(h) end, 15), "hero not revived in 15 s")
		SetUnitInvulnerable(h, true)
	end)

	AT_Test("vote_kick_exact_vote_commands", function()
		local showBoard = udg_VKSetup[6]
		udg_VKSetup[6] = 0
		udg_VKCheck = false
		udg_VKVoted[1] = 0
		udg_VKVotes[0], udg_VKVotes[1] = 0, 0
		local ok, err = pcall(function()
			AT_Chat(P, "-normal")
			AT_Chat(P, "-yesterday")
			AT_Equal(udg_VKVotes[0], 0, "yes votes after -yesterday")
			AT_Equal(udg_VKVotes[1], 0, "no votes after -normal")
			AT_Equal(udg_VKVoted[1], 0, "votes used by the player")
			AT_Chat(P, "-no")
			AT_Equal(udg_VKVotes[1], 1, "no votes after -no")
		end)
		udg_VKCheck = true
		udg_VKVoted[1] = 0
		udg_VKVotes[0], udg_VKVotes[1] = 0, 0
		udg_VKSetup[6] = showBoard
		AT_Check(ok, err)
	end)

	-- Single player: Player(1) is reported as playing only while "-kick 2" starts the real vote; requirement 99 kicks nobody.
	AT_Test("vote_kick_board_stays_up", function()
		local board = PlayerBoardView.board()
		AT_Check(board ~= nil and board == udg_MultiboardPlayers, "no player board")
		AT_Check(udg_VKCheck == true, "a vote is already running")
		AT_Check(IsPlayerAlly(P, Player(1)), "Player(1) is not an ally of Player(0), so -kick 2 cannot start a vote")
		local setup = {[0] = udg_VKSetup[0], [5] = udg_VKSetup[5], [6] = udg_VKSetup[6]}
		local slotState = GetPlayerSlotState
		udg_VKSetup[0], udg_VKSetup[5], udg_VKSetup[6] = 6, 99, 1
		local ok, err = pcall(function()
			GetPlayerSlotState = function(p)
				if GetPlayerId(p) == 1 then
					return PLAYER_SLOT_STATE_PLAYING
				end
				return slotState(p)
			end
			local since = #AT_Messages
			AT_Chat(P, "-kick 2")
			GetPlayerSlotState = slotState
			AT_Check(udg_VKCheck == false, "the vote did not start")
			AT_Check(IsMultiboardDisplayed(udg_VKMultiboard), "vote board not shown at the start")
			AT_Equal(PlayerBoardView.covered(), udg_VKMultiboard, "the player board is not covered by the vote board")
			AT_Log("FACT vote_board_hides_player_board = " .. tostring(not IsMultiboardDisplayed(board)))
			Trig_PartyActions()
			AT_Check(IsMultiboardDisplayed(udg_VKMultiboard), "a Party tick hid the vote board")
			AT_Wait(3.5)
			AT_Check(udg_VKCheck == false, "the vote ended before 3.5 s")
			AT_Check(IsMultiboardDisplayed(udg_VKMultiboard), "vote board hidden 3.5 s into the vote")
			AT_Check(AT_WaitUntil(function() return udg_VKCheck == true end, 5), "the 6 s vote did not end")
			AT_Check(IsMultiboardDisplayed(board), "player board not shown after the vote")
			AT_Equal(PlayerBoardView.covered(), nil, "player board still covered after the vote")
			AT_Check(AT_MessagesSince(since, "was not kicked") ~= nil, "the vote did not end as failed")
		end)
		GetPlayerSlotState = slotState
		if udg_VKCheck == false then
			PauseTimer(udg_VKTime)
			DestroyTimerDialog(udg_VKTimeWindow)
			DestroyMultiboard(udg_VKMultiboard)
			for id = 1, 12 do
				udg_VKVoted[id] = 0
			end
			udg_VKCheck = true
		end
		PlayerBoardView.uncover()
		udg_VKSetup[0], udg_VKSetup[5], udg_VKSetup[6] = setup[0], setup[5], setup[6]
		AT_Check(ok, err)
	end)
end

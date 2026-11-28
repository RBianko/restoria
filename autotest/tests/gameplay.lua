do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local bossKillTime = nil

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
		AT_Equal(GetHeroLevel(udg_Pet[1]), 5, "pet level")
		AT_Equal(udg_PetShow[1], 1, "pet show state")
		SetUnitInvulnerable(hero(), true)
	end, {always = true})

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
		cast()
		AT_Wait(1.5)
		DestroyTrigger(cancel)
		AT_Check(distanceToRect(h, gg_rct_TeleportT2T1) > 600, "a cancelled cast teleported the hero")
		cast()
		AT_Check(AT_WaitUntil(function() return distanceToRect(h, gg_rct_TeleportT2T1) < 300 end, 3), "hero not teleported by the pet portal")
		moveTo(h, gg_rct_HeroSpawn1stVillage)
		showPetNearHero()
	end)

	AT_Test("bernaoz_aura_lasts_9s", function()
		local boss = unitsOf(AGGRO, "n00G")[1]
		AT_Check(boss ~= nil, "Bernaoz not found")
		AT_Check(GetUnitAbilityLevel(boss, FourCC("A03P")) > 0, "Bernaoz has no A03P")
		BlzEndUnitAbilityCooldown(boss, FourCC("A03P"))
		AT_Check(IssueImmediateOrder(boss, "berserk"), "berserk order rejected")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(boss, FourCC("A03Q")) > 0 end, 2), "aura not added")
		AT_Wait(7)
		AT_Check(GetUnitAbilityLevel(boss, FourCC("A03Q")) > 0, "aura gone before 9 s")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(boss, FourCC("A03Q")) == 0 end, 4), "aura still there after 9 s")
	end)

	local function checkTaroPhase(boss, label)
		local berserks, shamans = #unitsOf(AGGRO, "n010"), #unitsOf(AGGRO, "n00Z")
		AT_Log("INFO " .. label .. " taro life=" .. GetWidgetLife(boss) .. "/" .. GetUnitState(boss, UNIT_STATE_MAX_LIFE)
			.. " start enabled=" .. tostring(IsTriggerEnabled(gg_trg_TaroZulagStart)) .. " adds before=" .. berserks .. "/" .. shamans)
		-- Life events fire on damage, not on SetWidgetLife.
		SetWidgetLife(boss, TaroZulag_Phase1Threshold(boss) + 5)
		UnitDamageTarget(hero(), boss, 30, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Wait(1)
		AT_Equal(#unitsOf(AGGRO, "n010"), berserks + 1, label .. ": troll berserk adds")
		AT_Equal(#unitsOf(AGGRO, "n00Z"), shamans + 1, label .. ": troll shaman adds")
	end

	AT_Test("taro_phase_original", function()
		AT_Check(UnitAlive(gg_unit_n00N_0152), "Taro'zulag not alive")
		checkTaroPhase(gg_unit_n00N_0152, "original")
	end)

	AT_Test("vulfern_retargets_only_player_units", function()
		local boss = unitsOf(AGGRO, "n004")[1]
		AT_Check(boss ~= nil, "Vulfern not found")
		local x, y = GetUnitX(boss), GetUnitY(boss)
		local extras = {}
		local function add(owner, dx, dy)
			local u = CreateUnit(owner, FourCC("hfoo"), x + dx, y + dy, 0)
			PauseUnit(u, true)
			SetUnitInvulnerable(u, true)
			extras[#extras + 1] = u
			return u
		end
		for i = 1, 3 do
			add(Player(PLAYER_NEUTRAL_PASSIVE), 120 * i, 150)
			add(AGGRO, -120 * i, 150)
		end
		local footman = add(P, 150, -150)
		PauseUnit(footman, false)
		local targets = {}
		local nativeOrder = IssueTargetOrder
		IssueTargetOrder = function(u, order, target)
			if u == boss and order == "attack" then
				targets[#targets + 1] = target
			end
			return nativeOrder(u, order, target)
		end
		local ok, err = pcall(function()
			AT_Check(nativeOrder(footman, "attack", boss), "footman attack order rejected")
			AT_WaitUntil(function() return #targets >= 4 end, 8)
		end)
		IssueTargetOrder = nativeOrder
		for _, u in ipairs(extras) do
			RemoveUnit(u)
		end
		AT_Check(ok, err)
		AT_Check(#targets >= 1, "Vulfern1 never picked a target")
		for _, t in ipairs(targets) do
			AT_Check(t ~= nil and GetOwningPlayer(t) == P, "Vulfern picked " .. (t and GetUnitName(t) .. " of player " .. GetPlayerId(GetOwningPlayer(t)) or "nil"))
		end
	end)

	local function killBosses()
		local killer = hero()
		for _, code in ipairs({"n004", "n00G", "n00N"}) do
			local bosses = unitsOf(AGGRO, code)
			AT_Check(#bosses >= 1, code .. " not found")
			for _, b in ipairs(bosses) do
				SetUnitInvulnerable(b, false)
				UnitDamageTarget(killer, b, 10000000, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			end
		end
		AT_Wait(1)
		for _, code in ipairs({"n004", "n00G", "n00N"}) do
			AT_Equal(#unitsOf(AGGRO, code), 0, code .. " still alive")
		end
		bossKillTime = AT_Now()
	end

	AT_Test("boss_kill", killBosses)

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
		-- H002 object data: base 6, 1d3, primary INT; no items, so no attack bonus.
		local expectedAttack = 6 + 1 * (3 + 1) / 2 + GetHeroInt(elf, true) * 0.5
		AT_Check(near(Stats.attackDamage(elf), expectedAttack), "Stats.attackDamage of a bare H002 " .. Stats.attackDamage(elf) .. " ~= " .. expectedAttack)
		local expectedMana = expectedAttack * (1.75 + 0.25 * manaLevel)
		local mana = castAndCaptureDamage(elf, "A01S", "chainlightning", target)
		AT_Log("INFO mana strike lvl=" .. manaLevel .. " damage=" .. mana .. " expected=" .. expectedMana)
		AT_Check(near(mana, expectedMana), "mana strike " .. mana .. " ~= " .. expectedMana)

		local natureLevel = learn(elf, "A003", 3)
		AT_Equal(natureLevel, 3, "A003 level")
		local stats = GetHeroStr(elf, true) + GetHeroAgi(elf, true) + GetHeroInt(elf, true)
		local sp = Stats.get(elf, "spellPower")
		local expectedNature = stats * (0.80 + 0.20 * natureLevel) * (sp + 1)
		AT_Wait(1)
		local nature = castAndCaptureDamage(elf, "A003", "thunderbolt", target)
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
		expectFail("empty", "-load ")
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

	local function noDebugText(since)
		AT_Check(AT_MessagesSince(since, "EVADE") == nil, "EVADE debug text shown")
		AT_Check(AT_MessagesSince(since, "Begin") == nil, "Begin debug text shown")
	end

	AT_Test("amatista_reset_on_leave", function()
		local h = hero()
		local boss = gg_unit_n00E_0787
		local since = #AT_Messages
		AT_Check(UnitAlive(boss), "Amatista not alive")
		local maxLife = GetUnitState(boss, UNIT_STATE_MAX_LIFE)
		moveTo(h, gg_rct_AmatistaEnter)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 1 end, 3), "fight did not begin")
		AT_Check(RectContainsUnit(gg_rct_AmatistaArea, h), "hero not inside the instance")
		SetWidgetLife(boss, maxLife * 0.5)
		AT_Wait(2)
		moveTo(h, gg_rct_HeroSpawn1stVillage)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 0 end, 3), "phase not reset, phase=" .. tostring(udg_BossPhase[1]))
		AT_Equal(udg_BossPPL[1], 0, "players inside")
		AT_Check(GetWidgetLife(boss) >= maxLife * 0.99, "boss HP not restored: " .. GetWidgetLife(boss) .. "/" .. maxLife)
		AT_Check(distanceToRect(boss, gg_rct________________064) < 400, "boss not home")
		noDebugText(since)
	end)

	AT_Test("amatista_skills_cleanup_on_reset", function()
		local h = hero()
		moveTo(h, gg_rct_AmatistaEnter)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 1 end, 3), "fight did not begin")
		udg_BossPhase[1] = 2
		udg_AmatistaGoTo = gg_rct_Amatista_spawnEgg1
		ConditionalTriggerExecute(gg_trg_Amatista_egg_create)
		AT_Check(udg_AmatistaEgg ~= nil and UnitAlive(udg_AmatistaEgg), "egg not created")
		AT_Check(udg_AmatistaEffect[2] ~= nil, "web effect not created")
		local dummies = #unitsOf(AGGRO, "h01T")
		ConditionalTriggerExecute(gg_trg_AmatistaPoison)
		AT_Equal(#unitsOf(AGGRO, "h01T"), dummies + 1, "poison dummy")
		AT_Wait(1)
		moveTo(h, gg_rct_HeroSpawn1stVillage)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 0 end, 3), "phase not reset")
		AT_Check(udg_AmatistaEgg == nil, "egg kept after reset")
		AT_Check(udg_AmatistaEffect[2] == nil, "web effect kept after reset")
		AT_Wait(5)
		AT_Equal(#unitsOf(AGGRO, "h01T"), dummies, "poison dummy not removed")
	end)

	AT_Test("noaru_skills_cleanup_on_reset", function()
		local h = hero()
		local boss = gg_unit_n008_0180
		local function inArena(code)
			local n = 0
			for _, u in ipairs(unitsOf(AGGRO, code)) do
				if RectContainsUnit(gg_rct_SovuhArea, u) then
					n = n + 1
				end
			end
			return n
		end
		moveTo(h, gg_rct_SovuhEnter)
		AT_Wait(1)
		moveTo(h, gg_rct_Sovuh1)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[2] == 1 end, 3), "fight did not begin")
		ConditionalTriggerExecute(gg_trg_SovuhSkillsTP)
		AT_Wait(2)
		AT_Equal(inArena("n00X"), 1, "spirit sphere")
		AT_Check(RectContainsUnit(gg_rct_SovuhArea, boss), "boss not back in the arena after teleport")
		ConditionalTriggerExecute(gg_trg_SovuhSkillsSovaLoop)
		AT_Check(udg_SovuhSova ~= nil and GetUnitTypeId(udg_SovuhSova) == FourCC("n00L"), "bird not created")
		local before = #unitsOf(AGGRO, "n00W") + #unitsOf(AGGRO, "n00Y")
		ConditionalTriggerExecute(gg_trg_SovuhSkillsSovaCreate)
		AT_Equal(#unitsOf(AGGRO, "n00W") + #unitsOf(AGGRO, "n00Y"), before + 1, "bird add")
		TriggerExecute(gg_trg_SovuhSkillsUltimate)
		AT_Check(BlzIsUnitInvulnerable(boss), "ultimate did not make the boss invulnerable")
		moveTo(h, gg_rct_HeroSpawn1stVillage)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[2] == 0 end, 3), "phase not reset")
		AT_Check(not BlzIsUnitInvulnerable(boss), "boss invulnerable after reset")
		AT_Equal(inArena("n00X"), 0, "spirit sphere after reset")
		AT_Wait(6)
		AT_Equal(inArena("n006") + inArena("n003") + inArena("n00W") + inArena("n00Y"), 0, "adds in arena after reset")
	end)

	AT_Test("amatista_one_egg_cycle_after_quick_reentry", function()
		local h = hero()
		local runs = 0
		local original = Amatista_StartEggRun
		Amatista_StartEggRun = function()
			runs = runs + 1
		end
		local ok, err = pcall(function()
			AT_Check(udg_BossPhase[1] == 0, "phase before entering " .. tostring(udg_BossPhase[1]))
			moveTo(h, gg_rct_AmatistaEnter)
			AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 1 end, 3), "first fight did not begin")
			moveTo(h, gg_rct_HeroSpawn1stVillage)
			AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 0 end, 3), "first fight not reset")
			AT_Wait(1)
			moveTo(h, gg_rct_AmatistaEnter)
			AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 1 end, 3), "second fight did not begin")
			AT_Wait(16)
		end)
		Amatista_StartEggRun = original
		moveTo(h, gg_rct_HeroSpawn1stVillage)
		AT_Check(ok, err)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[1] == 0 end, 3), "second fight not reset")
		AT_Equal(runs, 1, "egg runs started in the second fight")
	end)

	AT_Test("amatista_ensnare_existing_targets_only", function()
		local boss = gg_unit_n00E_0787
		local dummies = #unitsOf(AGGRO, "h01T")
		GroupClear(udg_AmatistaShakleGroup)
		GroupAddUnit(udg_AmatistaShakleGroup, hero())
		Amatista_EnsnareMore(boss)
		AT_Equal(#unitsOf(AGGRO, "h01T"), dummies + 1, "ensnare dummies for one enemy")
		AT_Equal(CountUnitsInGroup(udg_AmatistaShakleGroup), 0, "enemies left in the group")
		Amatista_EnsnareMore(boss)
		AT_Equal(#unitsOf(AGGRO, "h01T"), dummies + 1, "ensnare dummies for no enemy")
	end)

	AT_Test("amatista_dead_stays_dead", function()
		local h = hero()
		local boss = gg_unit_n00E_0787
		UnitDamageTarget(h, boss, 10000000, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Wait(1)
		AT_Check(not UnitAlive(boss), "Amatista did not die")
		AT_Equal(udg_BossPhase[1], 4, "phase after death")
		moveTo(h, gg_rct_AmatistaEnter)
		AT_Wait(1)
		AT_Equal(udg_BossPhase[1], 4, "phase after entering again")
		AT_Check(not UnitAlive(boss), "Amatista revived")
		moveTo(h, gg_rct_HeroSpawn1stVillage)
		AT_Wait(1)
		AT_Equal(udg_BossPhase[1], 4, "phase after leaving")
	end)

	AT_Test("noaru_reset_on_death_inside", function()
		local h = hero()
		local boss = gg_unit_n008_0180
		local since = #AT_Messages
		AT_Check(UnitAlive(boss), "Noaru not alive")
		local maxLife = GetUnitState(boss, UNIT_STATE_MAX_LIFE)
		moveTo(h, gg_rct_SovuhEnter)
		AT_Wait(1)
		moveTo(h, gg_rct_Sovuh1)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[2] == 1 end, 3), "fight did not begin")
		SetWidgetLife(boss, maxLife * 0.6)
		AT_Wait(2)
		SetUnitInvulnerable(h, false)
		KillUnit(h)
		AT_Check(AT_WaitUntil(function() return udg_BossPhase[2] == 0 end, 3), "phase not reset, phase=" .. tostring(udg_BossPhase[2]))
		AT_Equal(udg_BossPPL[2], 0, "players inside")
		AT_Check(GetWidgetLife(boss) >= maxLife * 0.99, "boss HP not restored: " .. GetWidgetLife(boss) .. "/" .. maxLife)
		AT_Check(distanceToRect(boss, gg_rct_SovuhResp) < 400, "boss not home")
		noDebugText(since)
		AT_Check(AT_WaitUntil(function() return UnitAlive(h) end, 15), "hero not revived")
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

	AT_Test("boss_respawn_240s", function()
		if bossKillTime == nil then
			killBosses()
		end
		local remaining = bossKillTime + 245 - AT_Now()
		if remaining > 0 then
			AT_Log("INFO waiting " .. math.floor(remaining) .. " s for boss respawn")
			AT_Wait(remaining)
		end
		for _, code in ipairs({"n004", "n00G", "n00N"}) do
			AT_Equal(#unitsOf(AGGRO, code), 1, code .. " respawned count")
		end
		AT_Check(UnitAlive(gg_unit_n00N_0152), "gg_unit_n00N_0152 does not point to the new Taro'zulag")
		checkTaroPhase(gg_unit_n00N_0152, "respawned")
	end, {slow = true})

	local function gateKeysOnGround()
		local keys = {}
		EnumItemsInRect(bj_mapInitialPlayableArea, nil, function()
			local it = GetEnumItem()
			if GetItemTypeId(it) == FourCC("I019") then
				keys[#keys + 1] = it
			end
		end)
		return keys
	end

	AT_Test("taro_respawn_drops_key", function()
		for _, b in ipairs(unitsOf(AGGRO, "n00N")) do
			UnitDamageTarget(hero(), b, 10000000, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		end
		AT_Wait(1)
		for _, it in ipairs(gateKeysOnGround()) do
			RemoveItem(it)
		end
		TimerStart(udg_RB_Resp_Timer[3], 0.10, false, nil)
		AT_Check(AT_WaitUntil(function() return #unitsOf(AGGRO, "n00N") == 1 end, 3), "Taro'zulag not respawned")
		local boss = gg_unit_n00N_0152
		AT_Check(UnitAlive(boss), "gg_unit_n00N_0152 does not point to the new Taro'zulag")
		local x, y = GetUnitX(boss), GetUnitY(boss)
		UnitDamageTarget(hero(), boss, 10000000, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Wait(1)
		local keys = gateKeysOnGround()
		AT_Equal(#keys, 1, "I019 keys on the ground")
		local dx, dy = GetItemX(keys[1]) - x, GetItemY(keys[1]) - y
		AT_Check(dx * dx + dy * dy < 400 * 400, "key not at the death point")
	end)
end

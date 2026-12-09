SaveLoad = {}

do
	local FORMAT_VERSION = 2
	local V1 = 1
	local SAVE_DIRECTORY = "RestoriaORPG"
	local PROBE = "h01T"
	local ORDER_PATROL = 851990
	-- Gameplay constant: learned level n of a base skill needs hero level 1 + 2 (n - 1); no base skill overrides it.
	local SKILL_LEVEL_SKIP = 2
	local HERO_SLOTS = 6
	local BAGS = 3
	local BAG_SLOTS = 7
	local MAX_HERO_LEVEL = 125
	local MAX_GOLD = 1000000
	local MAX_CHARGES = 1000

	-- Append only: a value's position is its number inside save codes.
	local HERO_TYPES = {
		"H001", "H004", "H002", "H00K", "H00D", "H00C", "H00B", "H00A",
		"H00I", "H00L", "H00G", "H00E", "H00H", "H00F", "H00J", "H00N", "H00U", "H00V",
		"H00M",
		"H000",
		"H00P",
		"H003",
		"H2W0",
		"H00S",
		"H00X", "H00T", "H00Q", "H00W", "H023",
		"H02L",
	}
	local ITEM_TYPES = {
		"I00B", "I007", "I00J", "I01L", "I02H", "I008", "I015", "I00K", "I027", "I02M",
		"I02N", "I01E", "I02B", "I02C", "I01P", "I02G", "I02I", "I000", "I00G", "I00H",
		"I006", "I009", "I00I", "I028", "I01Q", "I024", "I01R", "I021", "I01O", "I02A",
		"I012", "I00L", "I00D", "I00F", "I02U", "I00A", "I00C", "I013", "I026", "I014",
		"I02O", "I02P", "I00U", "I00W", "I001", "I00X", "I00Y", "I00S", "I00Z", "I004",
		"I00V", "I002", "I003", "I01N", "I02R", "I02V", "I02T", "I02E", "I020", "I01S",
		"I01T", "I025", "I01M", "I02F", "I01F", "I01I", "I01Y", "I01W", "I01G", "I01J",
		"I01X", "I023", "I01K", "I016", "I01H", "I01V", "I01U", "I02Q", "I02W", "I02X",
		"I022", "I01A", "I02S", "I018", "I01B", "I01C", "I01D", "I01Z", "I029", "I02J",
		"I02K", "I02L", "I031", "I02Y", "I035", "I037", "I038", "I02Z", "I030", "I032",
		"I033", "I034", "I039", "I03A", "I03B", "I03C", "I03D", "I03E", "I03F", "I03G",
		"I03H", "I03I", "I03J", "I03K", "I03L", "I03M", "I03N", "I03O", "I03P", "I03Q",
		"I03R", "I03S", "I03T", "I03U", "I03V", "I03W", "I03X", "I03Y", "I03Z", "I040",
		"I041", "I042", "I043", "I2B1", "I2B2", "I500", "I501", "I502", "I503", "I504",
		"I505", "I506", "I510", "I511", "I512", "I513", "I514", "I515", "I516", "I517",
		"I518", "I520", "I521", "I522", "I530", "I531", "I532", "I540", "I541", "I542",
		"I543", "I544", "I550", "I551", "I552", "I2B3", "I2B4", "I2U1",
		"I044", "I045", "I553", "I554", "I555", "I046", "I047", "I048",
		"I017",
		"I560", "I561", "I562", "I563", "I564", "I565",
		"I566", "I567", "I568", "I569", "I56A", "I56B",
		"I588", "I589", "I58A", "I58B", "I58C", "I58D",
		"I590", "I591", "I592", "I593", "I594", "I595", "I596",
		"I597",
		"I598", "I599", "I59A", "I59B",
		"I5E2", "I5E3",
	}
	SaveLoad.ITEM_TYPES = ITEM_TYPES

	local heroIds, heroIndex, itemIds, itemIndex = {}, {}, {}, {}
	local heroSpot, petSpot = {}, {}
	local maxLevels = {}

	local function buildIndex(codes, ids, index)
		for i, code in ipairs(codes) do
			ids[i] = FourCC(code)
			index[ids[i]] = i
		end
	end

	local function pushItem(values, it)
		local index = it ~= nil and itemIndex[GetItemTypeId(it)] or nil
		if index == nil then
			values[#values + 1] = 0
		else
			values[#values + 1] = index
			values[#values + 1] = math.min(GetItemCharges(it), MAX_CHARGES)
		end
	end

	local function show(p, duration, text)
		DisplayTimedTextToPlayer(p, 0, 0, duration, text)
	end

	local function save(p)
		local pid = GetConvertedPlayerId(p)
		local hero = udg_HeroPlayer[pid]
		local pet = udg_Pet[pid]
		local heroNumber = hero ~= nil and heroIndex[GetUnitTypeId(hero)] or nil
		if heroNumber == nil then
			show(p, 10, "|cffff4040Nothing to save:|r pick a hero first.")
			return
		end
		local skills = Professions.savedSkills(GetUnitTypeId(hero))
		local values = {
			FORMAT_VERSION,
			heroNumber,
			GetHeroLevel(hero),
			GetHeroXP(hero),
			math.min(GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD), MAX_GOLD),
			#skills,
		}
		for i = 1, #skills do
			values[#values + 1] = Professions.levelOf(hero, skills[i])
		end
		for slot = 0, HERO_SLOTS - 1 do
			local it = UnitItemInSlot(hero, slot)
			pushItem(values, it)
			if it ~= nil then
				Items.bind(it, p)
			end
		end
		if pet ~= nil then
			s__Bag_setCurrentBag(pet, 0)
		end
		for bag = 0, BAGS - 1 do
			for slot = 0, BAG_SLOTS - 1 do
				local it = pet ~= nil and s__Bag_getItem(pet, bag, slot) or nil
				pushItem(values, it)
				if it ~= nil then
					Items.bind(it, p)
				end
			end
		end
		local code = SaveCodec.encode(values, GetPlayerName(p))
		show(p, 60, "|cffffcc00Your save code:|r " .. code)
		if GetLocalPlayer() == p then
			PreloadGenClear()
			PreloadGenStart()
			Preload(code)
			PreloadGenEnd(SAVE_DIRECTORY .. "\\" .. GetPlayerName(p) .. "  " .. GetUnitName(hero) .. " (" .. I2S(GetHeroLevel(hero)) .. ").txt")
		end
	end

	local function skillsFit(data, maxLevelOf)
		local skills, learned = Professions.savedSkills(data.hero)
		local points = 0
		for i = 1, #data.skills do
			local level, skill = data.skills[i], skills[i]
			if level > maxLevelOf(skill.id) then
				return false
			end
			if learned then
				if level > 0 and data.level < 1 + SKILL_LEVEL_SKIP * (level - 1) then
					return false
				end
				points = points + level
			end
		end
		return points <= data.level
	end

	-- values: decoded code; maxLevelOf(abilityId): level count of an ability. Returns the load data or nil and why.
	function SaveLoad.parse(values, maxLevelOf)
		local pos = 0
		local function nextValue()
			pos = pos + 1
			return values[pos]
		end
		local function readItem()
			local index = nextValue()
			if index == nil or index > #itemIds then
				return nil, "unknown item"
			end
			if index == 0 then
				return false
			end
			local charges = nextValue()
			if charges == nil or charges > MAX_CHARGES then
				return nil, "bad item charges"
			end
			return {id = itemIds[index], charges = charges}
		end

		local version = nextValue()
		if version ~= FORMAT_VERSION and version ~= V1 then
			return nil, "code from another map version"
		end
		local data = {
			hero = heroIds[nextValue() or 0],
			level = nextValue(),
			xp = nextValue(),
			gold = nextValue(),
			skills = {},
			heroItems = {},
			bagItems = {},
		}
		if data.hero == nil or data.level == nil or data.level < 1 or data.level > MAX_HERO_LEVEL or data.xp == nil or data.gold == nil or data.gold > MAX_GOLD then
			return nil, "invalid code"
		end
		-- A v1 code has no skill list: skills load at their defaults.
		if version == FORMAT_VERSION then
			local count = nextValue()
			if count == nil or count > #Professions.savedSkills(data.hero) then
				return nil, "invalid code"
			end
			for i = 1, count do
				local level = nextValue()
				if level == nil then
					return nil, "invalid code"
				end
				data.skills[i] = level
			end
		end
		for slot = 1, HERO_SLOTS do
			local item, err = readItem()
			if item == nil then
				return nil, err
			end
			data.heroItems[slot] = item
		end
		for slot = 1, BAGS * BAG_SLOTS do
			local item, err = readItem()
			if item == nil then
				return nil, err
			end
			data.bagItems[slot] = item
		end
		if pos ~= #values then
			return nil, "invalid code"
		end
		if not skillsFit(data, maxLevelOf) then
			return nil, "invalid skill levels"
		end
		return data
	end

	local function maxLevelOf(abilityId)
		return maxLevels[abilityId] or 0
	end

	-- Base skills are learned with the hero's skill points; a profession skill saved at 0 stays unlearned.
	local function restoreSkills(hero, levels)
		Professions.grantSkills(hero)
		local skills, learned = Professions.savedSkills(GetUnitTypeId(hero))
		if not learned then
			Professions.applyLevels(hero, levels)
			return
		end
		for i = 1, #levels do
			for _ = 1, levels[i] do
				SelectHeroSkill(hero, skills[i].id)
			end
		end
	end

	-- Unlearned skills are not on any unit, so their level counts are read once from a dummy.
	local function measureMaxLevels()
		local probe = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(PROBE), 0, 0, bj_UNIT_FACING)
		local function measure(skills)
			for i = 1, #skills do
				local id = skills[i].id
				if maxLevels[id] == nil then
					UnitAddAbility(probe, id)
					maxLevels[id] = SkillBooks.maxLevel(probe, id)
					UnitRemoveAbility(probe, id)
				end
			end
		end
		for i = 1, #Professions.list do
			measure(Professions.list[i].saved)
		end
		for i = 1, #Professions.baseList do
			measure(Professions.baseList[i].skills)
		end
		RemoveUnit(probe)
	end

	local function spawnItems(items, rect, owner)
		local x, y = GetRectCenterX(rect), GetRectCenterY(rect)
		for _, item in ipairs(items) do
			if item then
				local it = CreateItem(item.id, x, y)
				-- A charged item kept at 0 charges must not come back with its default charges.
				if GetItemCharges(it) ~= item.charges then
					SetItemCharges(it, item.charges)
				end
				Items.bind(it, owner)
			end
		end
	end

	local function load(p, code)
		local values, err = SaveCodec.decode(code, GetPlayerName(p))
		local data
		if values ~= nil then
			data, err = SaveLoad.parse(values, maxLevelOf)
		end
		if data == nil then
			show(p, 10, "|cffff4040Load failed:|r " .. err)
			return
		end

		local pid = GetConvertedPlayerId(p)
		local owned = CreateGroup()
		GroupEnumUnitsOfPlayer(owned, p, nil)
		ForGroup(owned, function()
			RemoveUnit(GetEnumUnit())
		end)
		DestroyGroup(owned)
		-- Wherever the player's bound items are (ground, a closed bag, another unit), the code brings them back.
		local bound = Items.boundTo(p)
		for i = 1, #bound do
			local it = bound[i]
			if s__InventoryData_isItemOwned(it) then
				s__InventoryData_removeItem(s__InventoryData_getItemVector(it), it)
			end
			RemoveItem(it)
		end

		local spot = heroSpot[pid]
		local hero = CreateUnit(p, data.hero, GetRectCenterX(spot), GetRectCenterY(spot), bj_UNIT_FACING)
		udg_Hero = hero
		udg_HeroPlayer[pid] = hero
		udg_PetHero[pid] = hero
		SelectUnitForPlayerSingle(hero, p)
		if GetLocalPlayer() == p then
			PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 0.10)
		end
		-- One level at a time so level-up triggers (tech R000) fire for every level.
		while GetHeroLevel(hero) < data.level do
			SetHeroLevel(hero, GetHeroLevel(hero) + 1, false)
		end
		if data.xp > GetHeroXP(hero) then
			SetHeroXP(hero, data.xp, false)
		end
		restoreSkills(hero, data.skills)

		local pspot = petSpot[pid]
		local pet = CreateUnit(p, FourCC("U002"), GetRectCenterX(pspot), GetRectCenterY(pspot), bj_UNIT_FACING)
		SetHeroLevel(pet, GetHeroLevel(hero) + 5, false)
		SuspendHeroXP(pet, true)
		udg_Pet[pid] = pet
		udg_TempPet = pet
		udg_DPet = pet
		s__Bag_setBagAmount(pet, 2)
		udg_i = s__Bag_getCurrentBag(pet)
		udg_PetShow[pid] = 1
		IssueTargetOrderById(pet, ORDER_PATROL, hero)

		SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, data.gold)
		spawnItems(data.heroItems, spot, p)
		spawnItems(data.bagItems, pspot, p)
		Items.refresh(hero)
	end

	function InitSaveLoad()
		buildIndex(HERO_TYPES, heroIds, heroIndex)
		buildIndex(ITEM_TYPES, itemIds, itemIndex)
		measureMaxLevels()
		heroSpot = {
			gg_rct_LoadingAreaRed, gg_rct_LoadingAreaRed_Copy, gg_rct_LoadingAreaRed_Copy_2, gg_rct_LoadingAreaRed_Copy_3,
			gg_rct_LoadingAreaRed_Copy_4, gg_rct_LoadingAreaRed_Copy_5, gg_rct_LoadingAreaRed_Copy_6,
		}
		petSpot = {
			gg_rct_LoadingAreaRedPet, gg_rct_LoadingAreaRedPet_Copy, gg_rct_LoadingAreaRedPet_Copy_2, gg_rct_LoadingAreaRedPet_Copy_3,
			gg_rct_LoadingAreaRedPet_Copy_4, gg_rct_LoadingAreaRedPet_Copy_5, gg_rct_LoadingAreaRedPet_Copy_6,
		}

		local saveTrigger = CreateTrigger()
		local loadTrigger = CreateTrigger()
		for i = 0, 6 do
			TriggerRegisterPlayerChatEvent(saveTrigger, Player(i), "-save", true)
			TriggerRegisterPlayerChatEvent(loadTrigger, Player(i), "-load ", false)
		end
		TriggerAddAction(saveTrigger, function()
			save(GetTriggerPlayer())
		end)
		TriggerAddAction(loadTrigger, function()
			local message = GetEventPlayerChatString()
			if StringCase(SubString(message, 0, 6), false) == "-load " then
				load(GetTriggerPlayer(), SubString(message, 6, StringLength(message)))
			end
		end)
	end
end

SaveLoad = {}

do
	local FORMAT_VERSION = 1
	local SAVE_DIRECTORY = "RestoriaORPG"
	local HERO_SLOTS = 6
	local BAGS = 3
	local BAG_SLOTS = 7
	local MAX_HERO_LEVEL = 125
	local MAX_GOLD = 1000000
	local MAX_CHARGES = 1000

	-- Append only: a value's position is its number inside save codes.
	local HERO_TYPES = {
		"H001", "H004", "H002", "H00K", "H00D", "H00C", "H00B", "H00A",
		"H00I", "H00L", "H00G", "H00E", "H00H", "H00F", "H00J",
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
		"I02K", "I02L", "I031",
	}

	local heroIds, heroIndex, itemIds, itemIndex = {}, {}, {}, {}
	local heroSpot, petSpot = {}, {}

	local function buildIndex(codes, ids, index)
		for i, code in ipairs(codes) do
			ids[i] = FourCC(code)
			index[ids[i]] = i
		end
	end

	local function bindItem(it, owner)
		local key = GetHandleId(it)
		SaveBoolean(udg_IB_Hashtable, key, 0, true)
		SavePlayerHandle(udg_IB_Hashtable, key, 1, owner)
	end

	local function isBoundTo(it, owner)
		local key = GetHandleId(it)
		return HaveSavedBoolean(udg_IB_Hashtable, key, 0) and LoadPlayerHandle(udg_IB_Hashtable, key, 1) == owner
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
		local values = {
			FORMAT_VERSION,
			heroNumber,
			GetHeroLevel(hero),
			GetHeroXP(hero),
			math.min(GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD), MAX_GOLD),
		}
		for slot = 0, HERO_SLOTS - 1 do
			local it = UnitItemInSlot(hero, slot)
			pushItem(values, it)
			if it ~= nil then
				bindItem(it, p)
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
					bindItem(it, p)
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

	local function parse(values)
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

		if nextValue() ~= FORMAT_VERSION then
			return nil, "code from another map version"
		end
		local data = {
			hero = heroIds[nextValue() or 0],
			level = nextValue(),
			xp = nextValue(),
			gold = nextValue(),
			heroItems = {},
			bagItems = {},
		}
		if data.hero == nil or data.level == nil or data.level < 1 or data.level > MAX_HERO_LEVEL or data.xp == nil or data.gold == nil or data.gold > MAX_GOLD then
			return nil, "invalid code"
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
		return data
	end

	local function spawnItems(items, rect, owner)
		local x, y = GetRectCenterX(rect), GetRectCenterY(rect)
		for _, item in ipairs(items) do
			if item then
				local it = CreateItem(item.id, x, y)
				if item.charges > 0 then
					SetItemCharges(it, item.charges)
				end
				bindItem(it, owner)
			end
		end
	end

	local function load(p, code)
		local values, err = SaveCodec.decode(code, GetPlayerName(p))
		local data
		if values ~= nil then
			data, err = parse(values)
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
		EnumItemsInRect(GetPlayableMapRect(), nil, function()
			if isBoundTo(GetEnumItem(), p) then
				RemoveItem(GetEnumItem())
			end
		end)

		local spot = heroSpot[pid]
		local hero = CreateUnit(p, data.hero, GetRectCenterX(spot), GetRectCenterY(spot), bj_UNIT_FACING)
		udg_Hero = hero
		udg_HeroPlayer[pid] = hero
		udg_PetHero[pid] = hero
		SelectUnitForPlayerSingle(hero, p)
		if GetLocalPlayer() == p then
			PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 0.10)
		end
		-- One level at a time so level-up triggers (skill requirements) fire for every level.
		while GetHeroLevel(hero) < data.level do
			SetHeroLevel(hero, GetHeroLevel(hero) + 1, false)
		end
		if data.xp > GetHeroXP(hero) then
			SetHeroXP(hero, data.xp, false)
		end

		local pspot = petSpot[pid]
		local pet = CreateUnit(p, FourCC("U002"), GetRectCenterX(pspot), GetRectCenterY(pspot), bj_UNIT_FACING)
		SetHeroLevel(pet, GetHeroLevel(hero) + 5, false)
		SuspendHeroXP(pet, true)
		udg_Pet[pid] = pet
		udg_TempPet = pet
		udg_DPet = pet
		s__Bag_setBagAmount(pet, 2)
		udg_i = s__Bag_getCurrentBag(pet)
		udg_PetShow[pid - 1] = 1

		SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, data.gold)
		spawnItems(data.heroItems, spot, p)
		spawnItems(data.bagItems, pspot, p)
	end

	function InitSaveLoad()
		buildIndex(HERO_TYPES, heroIds, heroIndex)
		buildIndex(ITEM_TYPES, itemIds, itemIndex)
		heroSpot = {
			gg_rct_LoadingAreaRed, gg_rct_LoadingAreaRed_Copy, gg_rct_LoadingAreaRed_Copy_2, gg_rct_LoadingAreaRed_Copy_3,
			gg_rct_LoadingAreaRed_Copy_4, gg_rct_LoadingAreaRed_Copy_5, gg_rct_LoadingAreaRed_Copy_6,
		}
		petSpot = {
			gg_rct_LoadingAreaRedPet, gg_rct_LoadingAreaRedPet_Copy, gg_rct_LoadingAreaRedPet_Copy_2, gg_rct_LoadingAreaRedPet_Copy_3,
			gg_rct_LoadingAreaRedPet_Copy_4, gg_rct_LoadingAreaRedPet_Copy_5, gg_rct_LoadingAreaRedPet_Copy_6,
		}

		udg_SaveLoad_Abilities[0] = FourCC("A00V")
		udg_SaveLoad_Abilities[1] = FourCC("A012")
		udg_SaveLoad_Abilities[2] = FourCC("A013")
		udg_SaveLoad_Abilities[3] = FourCC("A00T")
		udg_SaveLoad_Abilities[4] = FourCC("A01R")
		udg_SaveLoad_Abilities[5] = FourCC("A017")
		udg_SaveLoad_AbilityCount = 5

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

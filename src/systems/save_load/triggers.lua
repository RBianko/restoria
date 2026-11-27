--/////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////===========================================================================
-- Trigger: CodeGen Init
--===========================================================================
function Trig_CodeGen_InitActions()
	-- --------------------
	-- The below options are for saving load codes to the Warcraft III folder.
	-- You can modify the filename via the SaveLoad_Filename variable within the save trigger.
	-- --------------------
	udg_SaveLoad_SaveToDisk = true
	udg_SaveLoad_Directory = "RestoriaORPG"
	udg_SaveLoad_Filename = "ORPG"
	-- --------------------
	-- Some configurables
	-- --------------------
	udg_SaveLoad_Alphabet = "abcdefghkmnopqrstuvwxyzABCDEFGHJKLMNOPQRSTUVWXYZ0123456789"
	udg_SaveLoad_CheckName = true
	udg_SaveLoad_Security = true
	udg_SaveLoad_HyphenSpace = 4
	udg_SaveLoad_SeperationChar = "-"
	udg_SaveLoad_Lower = "|cffffcc00"
	udg_SaveLoad_Number = ""
	udg_SaveLoad_Upper = "|cffffcc00"
	-- --------------------
	-- Increase the value if you want to save bigger numbers
	-- Decrease it if you want to generate a smaller save code but only be able to save smaller values
	-- It's suggested to not increase it above 7
	-- --------------------
	udg_SaveLoad_MaxValue = 7
	-- --------------------
	-- Store all the heroes you want to be able to be saved below.
	-- --------------------
	udg_SaveLoad_Hero[0] = FourCC("H001")
	udg_SaveLoad_Hero[1] = FourCC("H004")
	udg_SaveLoad_Hero[2] = FourCC("H002")
	udg_SaveLoad_Hero[3] = FourCC("H00K")
	-- --------------------
	udg_SaveLoad_Hero[4] = FourCC("H00D")
	udg_SaveLoad_Hero[5] = FourCC("H00C")
	udg_SaveLoad_Hero[6] = FourCC("H00B")
	udg_SaveLoad_Hero[7] = FourCC("H00A")
	udg_SaveLoad_Hero[8] = FourCC("H00I")
	udg_SaveLoad_Hero[9] = FourCC("H00L")
	udg_SaveLoad_Hero[10] = FourCC("H00G")
	udg_SaveLoad_Hero[11] = FourCC("H00E")
	udg_SaveLoad_Hero[12] = FourCC("H00H")
	udg_SaveLoad_Hero[13] = FourCC("H00F")
	udg_SaveLoad_Hero[14] = FourCC("H00J")
	-- --------------------
	udg_SaveLoad_HeroCount = 14
	-- --------------------
	udg_SaveLoad_Abilities[0] = FourCC("A00V")
	udg_SaveLoad_Abilities[1] = FourCC("A012")
	udg_SaveLoad_Abilities[2] = FourCC("A013")
	udg_SaveLoad_Abilities[3] = FourCC("A00T")
	udg_SaveLoad_Abilities[4] = FourCC("A01R")
	udg_SaveLoad_Abilities[5] = FourCC("A017")
	udg_SaveLoad_AbilityCount = 5
	-- --------------------
	udg_SaveLoad_Item[0] = GetItemTypeId(nil)
	udg_SaveLoad_Item[1] = FourCC("I00B")
	udg_SaveLoad_Item[2] = FourCC("I007")
	udg_SaveLoad_Item[3] = FourCC("I00J")
	udg_SaveLoad_Item[4] = FourCC("I01L")
	udg_SaveLoad_Item[5] = FourCC("I02H")
	udg_SaveLoad_Item[6] = FourCC("I008")
	udg_SaveLoad_Item[7] = FourCC("I015")
	udg_SaveLoad_Item[8] = FourCC("I00K")
	udg_SaveLoad_Item[9] = FourCC("I027")
	udg_SaveLoad_Item[10] = FourCC("I02M")
	udg_SaveLoad_Item[11] = FourCC("I02N")
	udg_SaveLoad_Item[12] = FourCC("I01E")
	udg_SaveLoad_Item[13] = FourCC("I02B")
	udg_SaveLoad_Item[14] = FourCC("I02C")
	udg_SaveLoad_Item[15] = FourCC("I01P")
	udg_SaveLoad_Item[16] = FourCC("I02G")
	udg_SaveLoad_Item[17] = FourCC("I02I")
	udg_SaveLoad_Item[18] = FourCC("I000")
	udg_SaveLoad_Item[19] = FourCC("I00G")
	udg_SaveLoad_Item[20] = FourCC("I00H")
	udg_SaveLoad_Item[21] = FourCC("I006")
	udg_SaveLoad_Item[22] = FourCC("I009")
	udg_SaveLoad_Item[23] = FourCC("I00I")
	udg_SaveLoad_Item[24] = FourCC("I028")
	udg_SaveLoad_Item[25] = FourCC("I01Q")
	udg_SaveLoad_Item[26] = FourCC("I024")
	udg_SaveLoad_Item[27] = FourCC("I01R")
	udg_SaveLoad_Item[28] = FourCC("I021")
	udg_SaveLoad_Item[29] = FourCC("I01O")
	udg_SaveLoad_Item[30] = FourCC("I02A")
	udg_SaveLoad_Item[31] = FourCC("I012")
	udg_SaveLoad_Item[32] = FourCC("I00L")
	udg_SaveLoad_Item[33] = FourCC("I00D")
	udg_SaveLoad_Item[34] = FourCC("I00F")
	udg_SaveLoad_Item[35] = FourCC("I02U")
	udg_SaveLoad_Item[36] = FourCC("I00A")
	udg_SaveLoad_Item[37] = FourCC("I00C")
	udg_SaveLoad_Item[38] = FourCC("I013")
	udg_SaveLoad_Item[39] = FourCC("I026")
	udg_SaveLoad_Item[40] = FourCC("I014")
	udg_SaveLoad_Item[41] = FourCC("I02O")
	udg_SaveLoad_Item[42] = FourCC("I02P")
	udg_SaveLoad_Item[43] = FourCC("I00U")
	udg_SaveLoad_Item[44] = FourCC("I00W")
	udg_SaveLoad_Item[45] = FourCC("I001")
	udg_SaveLoad_Item[46] = FourCC("I00X")
	udg_SaveLoad_Item[47] = FourCC("I00Y")
	udg_SaveLoad_Item[48] = FourCC("I00S")
	udg_SaveLoad_Item[49] = FourCC("I00Z")
	udg_SaveLoad_Item[50] = FourCC("I004")
	udg_SaveLoad_Item[51] = FourCC("I00V")
	udg_SaveLoad_Item[52] = FourCC("I002")
	udg_SaveLoad_Item[53] = FourCC("I003")
	udg_SaveLoad_Item[54] = FourCC("I01N")
	udg_SaveLoad_Item[55] = FourCC("I02R")
	udg_SaveLoad_Item[56] = FourCC("I02V")
	udg_SaveLoad_Item[57] = FourCC("I02T")
	udg_SaveLoad_Item[58] = FourCC("I02E")
	udg_SaveLoad_Item[59] = FourCC("I020")
	udg_SaveLoad_Item[60] = FourCC("I01S")
	udg_SaveLoad_Item[61] = FourCC("I01T")
	udg_SaveLoad_Item[62] = FourCC("I025")
	udg_SaveLoad_Item[63] = FourCC("I01M")
	udg_SaveLoad_Item[64] = FourCC("I02F")
	udg_SaveLoad_Item[65] = FourCC("I01F")
	udg_SaveLoad_Item[66] = FourCC("I01I")
	udg_SaveLoad_Item[67] = FourCC("I01Y")
	udg_SaveLoad_Item[68] = FourCC("I01W")
	udg_SaveLoad_Item[69] = FourCC("I01G")
	udg_SaveLoad_Item[70] = FourCC("I01J")
	udg_SaveLoad_Item[71] = FourCC("I01X")
	udg_SaveLoad_Item[72] = FourCC("I023")
	udg_SaveLoad_Item[73] = FourCC("I01K")
	udg_SaveLoad_Item[74] = FourCC("I016")
	udg_SaveLoad_Item[75] = FourCC("I01H")
	udg_SaveLoad_Item[76] = FourCC("I01V")
	udg_SaveLoad_Item[77] = FourCC("I01U")
	udg_SaveLoad_Item[78] = FourCC("I02Q")
	udg_SaveLoad_Item[79] = FourCC("I02W")
	udg_SaveLoad_Item[80] = FourCC("I02X")
	udg_SaveLoad_Item[81] = FourCC("I022")
	udg_SaveLoad_Item[82] = FourCC("I01A")
	udg_SaveLoad_Item[83] = FourCC("I02S")
	udg_SaveLoad_ItemCount = 83
	-- --------------------
	udg_SaveLoad_SpotHero[1] = gg_rct_LoadingAreaRed
	udg_SaveLoad_SpotPet[1] = gg_rct_LoadingAreaRedPet
	udg_SaveLoad_SpotHero[2] = gg_rct_LoadingAreaRed_Copy
	udg_SaveLoad_SpotPet[2] = gg_rct_LoadingAreaRedPet_Copy
	udg_SaveLoad_SpotHero[3] = gg_rct_LoadingAreaRed_Copy_2
	udg_SaveLoad_SpotPet[3] = gg_rct_LoadingAreaRedPet_Copy_2
	udg_SaveLoad_SpotHero[4] = gg_rct_LoadingAreaRed_Copy_3
	udg_SaveLoad_SpotPet[4] = gg_rct_LoadingAreaRedPet_Copy_3
	udg_SaveLoad_SpotHero[5] = gg_rct_LoadingAreaRed_Copy_4
	udg_SaveLoad_SpotPet[5] = gg_rct_LoadingAreaRedPet_Copy_4
	udg_SaveLoad_SpotHero[6] = gg_rct_LoadingAreaRed_Copy_5
	udg_SaveLoad_SpotPet[6] = gg_rct_LoadingAreaRedPet_Copy_5
	udg_SaveLoad_SpotHero[7] = gg_rct_LoadingAreaRed_Copy_6
	udg_SaveLoad_SpotPet[7] = gg_rct_LoadingAreaRedPet_Copy_6
	-- --------------------
	udg_SaveLoad_Full = udg_SaveLoad_Alphabet
	udg_SaveLoad_Error = ""
	udg_SaveLoad_Base = StringLength(udg_SaveLoad_Alphabet)
	udg_SaveLoad_Char[0] = ""
	udg_Load[0] = 0
	udg_LoadCount = 0
	CodeGen_Init()
end

--===========================================================================
function InitTrig_CodeGen_Init()
	gg_trg_CodeGen_Init = CreateTrigger()
	TriggerAddAction(gg_trg_CodeGen_Init, Trig_CodeGen_InitActions)
end

--===========================================================================
-- Trigger: CodeGen Save
--===========================================================================
function Trig_CodeGen_SaveActions()
	-- --------------------
	-- Save players hero.
	-- --------------------
	udg_SaveCount = 0
	udg_Hero = udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())]
	udg_TempPet = udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]
	udg_Save[udg_SaveCount] = CodeGen_ConvertUnit(GetUnitTypeId(udg_Hero))
	-- --------------------
	-- Save heroes level.
	-- --------------------
	udg_SaveCount = udg_SaveCount + 1
	udg_Save[udg_SaveCount] = GetHeroLevel(udg_Hero)
	-- --------------------
	-- Save players gold.
	-- --------------------
	udg_SaveCount = udg_SaveCount + 1
	udg_Save[udg_SaveCount] = GetPlayerState(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD)
	-- --------------------
	-- Save heroes items.
	-- --------------------
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_SaveCount = udg_SaveCount + 1
		udg_Item = UnitItemInSlotBJ(udg_Hero, GetForLoopIndexA())
		udg_Save[udg_SaveCount] = CodeGen_ConvertItem(GetItemTypeId(udg_Item))
		-- BOUND
		udg_IB_Item = udg_Item
		udg_IB_Key = GetHandleId(udg_IB_Item)
		udg_IB_IsOwned = true
		udg_IB_PlayerOwned = GetTriggerPlayer()
		SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
		SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- --------------------
	-- Save backpack items.
	-- --------------------
	s__Bag_setCurrentBag(udg_TempPet, 0)
	udg_i = s__Bag_getCurrentBag(udg_TempPet)
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = 2
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		-- Loop for Bags
		udg_Bag = GetForLoopIndexA()
		bj_forLoopBIndex = 0
		bj_forLoopBIndexEnd = 6
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			-- Loop for Items in Bag
			udg_SaveCount = udg_SaveCount + 1
			udg_Slot = GetForLoopIndexB()
			udg_Item = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(udg_TempPet)]]], udg_Bag)]], udg_Slot)
			udg_Save[udg_SaveCount] = CodeGen_ConvertItem(GetItemTypeId(udg_Item))
			-- BOUND
			udg_IB_Item = udg_Item
			udg_IB_Key = GetHandleId(udg_IB_Item)
			udg_IB_IsOwned = true
			udg_IB_PlayerOwned = GetOwningPlayer(GetTriggerUnit())
			SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
			SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- --------------------
	-- Set the filename for where the loadcode will be stored.
	-- --------------------
	udg_SaveLoad_Filename = GetPlayerName(GetTriggerPlayer()) .. (" " .. (" " .. ((GetUnitName(udg_Hero) .. (" (" .. (I2S(GetUnitLevel(udg_Hero)) .. ")"))) .. ".txt")))
	-- --------------------
	-- Show Code
	-- --------------------
	udg_Code = CodeGen_Compile()
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 60.00, udg_Code)
end

--===========================================================================
function InitTrig_CodeGen_Save()
	gg_trg_CodeGen_Save = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(0), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(1), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(2), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(3), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(4), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(5), "-save", true)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Save, Player(6), "-save", true)
	TriggerAddAction(gg_trg_CodeGen_Save, Trig_CodeGen_SaveActions)
end

--===========================================================================
-- Trigger: CodeGen Load
--===========================================================================
function Trig_CodeGen_LoadConditions()
	return StringCase(SubStringBJ(GetEventPlayerChatString(), 1, 6), false) == "-load "
end

function Trig_CodeGen_LoadFunc010002()
	RemoveUnit(GetEnumUnit())
end

function Trig_CodeGen_LoadFunc011A()
	udg_IB_Item = GetEnumItem()
	udg_IB_Key = GetHandleId(udg_IB_Item)
	if HaveSavedBoolean(udg_IB_Hashtable, udg_IB_Key, 0) then
		udg_IB_PlayerOwned = LoadPlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1)
		if GetTriggerPlayer() == udg_IB_PlayerOwned then
			RemoveItem(GetEnumItem())
		end
	end
end

function Trig_CodeGen_LoadActions()
	-- --------------------
	-- Check if load is valid
	-- --------------------
	udg_Code = SubStringBJ(GetEventPlayerChatString(), 7, 999)
	CodeGen_Load(udg_Code)
	if udg_SaveLoad_Valid == false then
		DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 10.00, udg_SaveLoad_Error)
		return
	end
	-- --------------------
	udg_LoadCount = 0
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_CodeGen_LoadFunc010002)
	EnumItemsInRectBJ(GetPlayableMapRect(), Trig_CodeGen_LoadFunc011A)
	-- --------------------
	-- We being with loading the hero first (because that's what we saved first).
	-- --------------------
	CreateNUnitsAtLoc(1, udg_SaveLoad_Hero[udg_Load[udg_LoadCount]], GetTriggerPlayer(), GetRectCenter(udg_SaveLoad_SpotHero[GetConvertedPlayerId(GetTriggerPlayer())]), bj_UNIT_FACING)
	udg_Hero = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetTriggerPlayer())
	udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())] = GetLastCreatedUnit()
	PanCameraToTimedLocForPlayer(GetTriggerPlayer(), GetUnitLoc(GetLastCreatedUnit()), 0.10)
	-- --------------------
	-- Load heroes level
	-- --------------------
	udg_LoadCount = udg_LoadCount + 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Load[udg_LoadCount] - 1
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		SetHeroLevelBJ(udg_Hero, GetHeroLevel(udg_Hero) + 1, false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- Create pet
	CreateNUnitsAtLoc(1, FourCC("U002"), GetTriggerPlayer(), GetRectCenter(udg_SaveLoad_SpotPet[GetConvertedPlayerId(GetTriggerPlayer())]), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), GetHeroLevel(udg_Hero) + 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())] = GetLastCreatedUnit()
	udg_TempPet = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer()) - 1] = 1
	-- --------------------
	-- Load players gold
	-- --------------------
	udg_LoadCount = udg_LoadCount + 1
	SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, udg_Load[udg_LoadCount])
	-- --------------------
	-- Hero items
	-- --------------------
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_LoadCount = udg_LoadCount + 1
		CreateItemLoc(udg_SaveLoad_Item[udg_Load[udg_LoadCount]], GetRectCenter(udg_SaveLoad_SpotHero[GetConvertedPlayerId(GetTriggerPlayer())]))
		-- BOUND
		udg_IB_Item = GetLastCreatedItem()
		udg_IB_Key = GetHandleId(udg_IB_Item)
		udg_IB_IsOwned = true
		udg_IB_PlayerOwned = GetTriggerPlayer()
		SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
		SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	-- --------------------
	-- Load backpack
	-- --------------------
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 3
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		-- Loop for Bags
		udg_Bag = GetForLoopIndexA()
		bj_forLoopBIndex = 1
		bj_forLoopBIndexEnd = 7
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			udg_LoadCount = udg_LoadCount + 1
			CreateItemLoc(udg_SaveLoad_Item[udg_Load[udg_LoadCount]], GetRectCenter(udg_SaveLoad_SpotPet[GetConvertedPlayerId(GetTriggerPlayer())]))
			-- BOUND
			udg_IB_Item = GetLastCreatedItem()
			udg_IB_Key = GetHandleId(udg_IB_Item)
			udg_IB_IsOwned = true
			udg_IB_PlayerOwned = GetTriggerPlayer()
			SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
			SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_CodeGen_Load()
	gg_trg_CodeGen_Load = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(0), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(1), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(2), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(3), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(4), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(5), "-load ", false)
	TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(6), "-load ", false)
	TriggerAddCondition(gg_trg_CodeGen_Load, Condition(Trig_CodeGen_LoadConditions))
	TriggerAddAction(gg_trg_CodeGen_Load, Trig_CodeGen_LoadActions)
end


--===========================================================================
-- Trigger: Spawn Souls
--===========================================================================
function Trig_Spawn_SoulsActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			CreateNUnitsAtLoc(1, FourCC("e000"), ConvertedPlayer(GetForLoopIndexA()), GetRectCenter(gg_rct_WispSpawn), bj_UNIT_FACING)
			SelectUnitForPlayerSingle(GetLastCreatedUnit(), ConvertedPlayer(GetForLoopIndexA()))
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Spawn_Souls()
	gg_trg_Spawn_Souls = CreateTrigger()
	TriggerAddAction(gg_trg_Spawn_Souls, Trig_Spawn_SoulsActions)
end

--===========================================================================
-- Trigger: Pick Human
--===========================================================================
function Trig_Pick_HumanConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_HumanActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H001"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_Human()
	gg_trg_Pick_Human = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Human, gg_rct_PickHuman)
	TriggerAddCondition(gg_trg_Pick_Human, Condition(Trig_Pick_HumanConditions))
	TriggerAddAction(gg_trg_Pick_Human, Trig_Pick_HumanActions)
end

--===========================================================================
-- Trigger: Pick Orc
--===========================================================================
function Trig_Pick_OrcConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_OrcActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H004"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_Orc()
	gg_trg_Pick_Orc = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Orc, gg_rct_PickOrc)
	TriggerAddCondition(gg_trg_Pick_Orc, Condition(Trig_Pick_OrcConditions))
	TriggerAddAction(gg_trg_Pick_Orc, Trig_Pick_OrcActions)
end

--===========================================================================
-- Trigger: Pick MageElf
--===========================================================================
function Trig_Pick_MageElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_MageElfActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H00K"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_MageElf()
	gg_trg_Pick_MageElf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_MageElf, gg_rct_PickHightElf)
	TriggerAddCondition(gg_trg_Pick_MageElf, Condition(Trig_Pick_MageElfConditions))
	TriggerAddAction(gg_trg_Pick_MageElf, Trig_Pick_MageElfActions)
end

--===========================================================================
-- Trigger: Pick Elf
--===========================================================================
function Trig_Pick_ElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_ElfActions()
	RemoveUnit(GetTriggerUnit())
	CreateNUnitsAtLoc(1, FourCC("H002"), GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
	CreateNUnitsAtLoc(1, FourCC("U002"), GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
	SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
	SuspendHeroXPBJ(false, GetLastCreatedUnit())
	udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_DPet = GetLastCreatedUnit()
	s__Bag_setBagAmount(udg_DPet, 2)
	udg_i = s__Bag_getCurrentBag(udg_DPet)
	udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] = 1
end

--===========================================================================
function InitTrig_Pick_Elf()
	gg_trg_Pick_Elf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Elf, gg_rct_PickElf)
	TriggerAddCondition(gg_trg_Pick_Elf, Condition(Trig_Pick_ElfConditions))
	TriggerAddAction(gg_trg_Pick_Elf, Trig_Pick_ElfActions)
end


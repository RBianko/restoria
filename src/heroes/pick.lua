-- Trigger: Spawn Souls
function Trig_Spawn_SoulsActions()
	local x, y = GetRectCenterX(gg_rct_WispSpawn), GetRectCenterY(gg_rct_WispSpawn)
	for i = 0, 6 do
		local p = Player(i)
		if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
			SelectUnitForPlayerSingle(CreateUnit(p, FourCC("e000"), x, y, bj_UNIT_FACING), p)
		end
	end
end

function InitTrig_Spawn_Souls()
	gg_trg_Spawn_Souls = CreateTrigger()
	TriggerAddAction(gg_trg_Spawn_Souls, Trig_Spawn_SoulsActions)
end

local function pickHero(heroType)
	local soul = GetTriggerUnit()
	local owner = GetOwningPlayer(soul)
	local i = GetConvertedPlayerId(owner)
	local r = gg_rct_HeroSpawn1stVillage
	RemoveUnit(soul)
	local hx = GetRandomReal(GetRectMinX(r), GetRectMaxX(r))
	local hy = GetRandomReal(GetRectMinY(r), GetRectMaxY(r))
	local hero = CreateUnit(owner, FourCC(heroType), hx, hy, bj_UNIT_FACING)
	SelectUnitForPlayerSingle(hero, owner)
	udg_HeroPlayer[i] = hero
	udg_PetHero[i] = hero
	SetCameraFieldForPlayer(owner, CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	if GetLocalPlayer() == owner then
		PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 0)
	end
	local pet = CreateUnit(owner, FourCC("U002"), GetRectCenterX(r), GetRectCenterY(r), bj_UNIT_FACING)
	SetHeroLevelBJ(pet, 5, false)
	SuspendHeroXP(pet, false)
	udg_Pet[i] = pet
	s__Bag_setBagAmount(pet, 2)
	udg_PetShow[i] = 1
end

-- Trigger: Pick Human
function Trig_Pick_HumanConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_HumanActions()
	pickHero("H001")
end

function InitTrig_Pick_Human()
	gg_trg_Pick_Human = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Human, gg_rct_PickHuman)
	TriggerAddCondition(gg_trg_Pick_Human, Condition(Trig_Pick_HumanConditions))
	TriggerAddAction(gg_trg_Pick_Human, Trig_Pick_HumanActions)
end

-- Trigger: Pick Orc
function Trig_Pick_OrcConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_OrcActions()
	pickHero("H004")
end

function InitTrig_Pick_Orc()
	gg_trg_Pick_Orc = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Orc, gg_rct_PickOrc)
	TriggerAddCondition(gg_trg_Pick_Orc, Condition(Trig_Pick_OrcConditions))
	TriggerAddAction(gg_trg_Pick_Orc, Trig_Pick_OrcActions)
end

-- Trigger: Pick MageElf
function Trig_Pick_MageElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_MageElfActions()
	pickHero("H00K")
end

function InitTrig_Pick_MageElf()
	gg_trg_Pick_MageElf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_MageElf, gg_rct_PickHightElf)
	TriggerAddCondition(gg_trg_Pick_MageElf, Condition(Trig_Pick_MageElfConditions))
	TriggerAddAction(gg_trg_Pick_MageElf, Trig_Pick_MageElfActions)
end

-- Trigger: Pick Elf
function Trig_Pick_ElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_ElfActions()
	pickHero("H002")
end

function InitTrig_Pick_Elf()
	gg_trg_Pick_Elf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Elf, gg_rct_PickElf)
	TriggerAddCondition(gg_trg_Pick_Elf, Condition(Trig_Pick_ElfConditions))
	TriggerAddAction(gg_trg_Pick_Elf, Trig_Pick_ElfActions)
end

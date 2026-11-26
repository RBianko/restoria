function Trig_Pick_ElfConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetTriggerUnit()) == 'e000' ) )
endfunction

function Trig_Pick_ElfActions takes nothing returns nothing
    call RemoveUnit(GetTriggerUnit())
    call CreateNUnitsAtLoc(1, 'H002', GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
    call SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
    set udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    set udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    call SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetLastCreatedUnit()), 0)
    call CreateNUnitsAtLoc(1, 'U002', GetOwningPlayer(GetTriggerUnit()), GetRectCenter(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
    call SetHeroLevelBJ(GetLastCreatedUnit(), 5, false)
    call SuspendHeroXPBJ(false, GetLastCreatedUnit())
    set udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]=GetLastCreatedUnit()
    set udg_DPet=GetLastCreatedUnit()
    call s__Bag_setBagAmount(udg_DPet , 2)
    set udg_i=s__Bag_getCurrentBag(udg_DPet)
    set udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]=1
endfunction

function InitTrig_Pick_Elf takes nothing returns nothing
    set gg_trg_Pick_Elf=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Elf , gg_rct_PickElf)
    call TriggerAddCondition(gg_trg_Pick_Elf, Condition(function Trig_Pick_ElfConditions))
    call TriggerAddAction(gg_trg_Pick_Elf, function Trig_Pick_ElfActions)
endfunction

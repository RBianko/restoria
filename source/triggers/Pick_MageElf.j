function Trig_Pick_MageElfConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetTriggerUnit()) == 'e000' ) )
endfunction

function Trig_Pick_MageElfActions takes nothing returns nothing
    call RemoveUnit(GetTriggerUnit())
    call CreateNUnitsAtLoc(1, 'H00K', GetOwningPlayer(GetTriggerUnit()), GetRandomLocInRect(gg_rct_HeroSpawn1stVillage), bj_UNIT_FACING)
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

function InitTrig_Pick_MageElf takes nothing returns nothing
    set gg_trg_Pick_MageElf=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_MageElf , gg_rct_PickHightElf)
    call TriggerAddCondition(gg_trg_Pick_MageElf, Condition(function Trig_Pick_MageElfConditions))
    call TriggerAddAction(gg_trg_Pick_MageElf, function Trig_Pick_MageElfActions)
endfunction

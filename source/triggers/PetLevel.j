function Trig_PetLevelConditions takes nothing returns boolean
    return ( ( GetLevelingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))] ) )
endfunction

function Trig_PetLevelActions takes nothing returns nothing
    call SuspendHeroXPBJ(true, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
    call SetHeroLevelBJ(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))], ( GetHeroLevel(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]) + 5 ), false)
    call SuspendHeroXPBJ(false, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))])
endfunction

function InitTrig_PetLevel takes nothing returns nothing
    set gg_trg_PetLevel=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetLevel, EVENT_PLAYER_HERO_LEVEL)
    call TriggerAddCondition(gg_trg_PetLevel, Condition(function Trig_PetLevelConditions))
    call TriggerAddAction(gg_trg_PetLevel, function Trig_PetLevelActions)
endfunction

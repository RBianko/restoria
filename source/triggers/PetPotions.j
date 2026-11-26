function Trig_PetPotionsConditions takes nothing returns boolean
    return ( ( GetTriggerUnit() == udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] ) )
endfunction

function Trig_PetPotionsActions takes nothing returns nothing
    if ( ( GetItemTypeId(GetManipulatedItem()) == 'I017' ) ) then
        call SetUnitLifeBJ(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]) + 150.00 ))
        call AddSpecialEffectTargetUnitBJ("chest", udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], "Abilities\\Spells\\Human\\Heal\\HealTarget.mdl")
    else
        if ( ( GetItemTypeId(GetManipulatedItem()) == 'I018' ) ) then
            call SetUnitManaBJ(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], ( GetUnitStateSwap(UNIT_STATE_MANA, udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]) + 50.00 ))
            call AddSpecialEffectTargetUnitBJ("chest", udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))], "Abilities\\Spells\\Items\\AIma\\AImaTarget.mdl")
        else
        endif
    endif
endfunction

function InitTrig_PetPotions takes nothing returns nothing
    set gg_trg_PetPotions=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetPotions, EVENT_PLAYER_UNIT_USE_ITEM)
    call TriggerAddCondition(gg_trg_PetPotions, Condition(function Trig_PetPotionsConditions))
    call TriggerAddAction(gg_trg_PetPotions, function Trig_PetPotionsActions)
endfunction

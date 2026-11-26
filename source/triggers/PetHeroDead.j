function Trig_PetHeroDeadConditions takes nothing returns boolean
    return ( ( GetDyingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))] ) )
endfunction

function Trig_PetHeroDeadActions takes nothing returns nothing
    set udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]=0
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], GetRandomLocInRect(gg_rct________________110))
    call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_PetHeroDead takes nothing returns nothing
    set gg_trg_PetHeroDead=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetHeroDead, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_PetHeroDead, Condition(function Trig_PetHeroDeadConditions))
    call TriggerAddAction(gg_trg_PetHeroDead, function Trig_PetHeroDeadActions)
endfunction

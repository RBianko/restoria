function Trig_PetAfraidAttacedConditions takes nothing returns boolean
    return ( ( GetOwningPlayer(GetAttackedUnitBJ()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) ) and ( GetOwningPlayer(GetAttacker()) == GetOwningPlayer(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]) ) and ( udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))] == 1 ) )
endfunction

function Trig_PetAfraidAttacedFunc001001001 takes nothing returns boolean
    return ( ( GetFilterPlayer() == GetOwningPlayer(GetAttacker()) ) )
endfunction

function Trig_PetAfraidAttacedActions takes nothing returns nothing
    call DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(function Trig_PetAfraidAttacedFunc001001001)), "TRIGSTR_4843")
    set udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]=0
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))], GetRandomLocInRect(gg_rct________________098))
    call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttacker()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_PetAfraidAttaced takes nothing returns nothing
    set gg_trg_PetAfraidAttaced=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttaced, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_PetAfraidAttaced, Condition(function Trig_PetAfraidAttacedConditions))
    call TriggerAddAction(gg_trg_PetAfraidAttaced, function Trig_PetAfraidAttacedActions)
endfunction

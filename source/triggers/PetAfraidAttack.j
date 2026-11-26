function Trig_PetAfraidAttackConditions takes nothing returns boolean
    return ( ( GetOwningPlayer(GetAttacker()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) ) and ( GetOwningPlayer(GetAttackedUnitBJ()) == GetOwningPlayer(udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]) ) and ( udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))] == 1 ) )
endfunction

function Trig_PetAfraidAttackFunc001001001 takes nothing returns boolean
    return ( ( GetFilterPlayer() == GetOwningPlayer(GetAttackedUnitBJ()) ) )
endfunction

function Trig_PetAfraidAttackActions takes nothing returns nothing
    call DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(function Trig_PetAfraidAttackFunc001001001)), "TRIGSTR_4413")
    set udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]=0
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))], GetRandomLocInRect(gg_rct________________098))
    call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetAttackedUnitBJ()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_PetAfraidAttack takes nothing returns nothing
    set gg_trg_PetAfraidAttack=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttack, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_PetAfraidAttack, Condition(function Trig_PetAfraidAttackConditions))
    call TriggerAddAction(gg_trg_PetAfraidAttack, function Trig_PetAfraidAttackActions)
endfunction

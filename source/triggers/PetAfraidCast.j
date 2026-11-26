function Trig_PetAfraidCastConditions takes nothing returns boolean
    return ( ( GetSpellAbilityUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))] ) and ( GetOwningPlayer(GetSpellTargetUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) ) and ( udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))] == 1 ) )
endfunction

function Trig_PetAfraidCastFunc001001001 takes nothing returns boolean
    return ( ( GetFilterPlayer() == GetOwningPlayer(GetSpellAbilityUnit()) ) )
endfunction

function Trig_PetAfraidCastActions takes nothing returns nothing
    call DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(function Trig_PetAfraidCastFunc001001001)), "TRIGSTR_4414")
    set udg_PetShow[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))]=0
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))], GetRandomLocInRect(gg_rct________________098))
    call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetSpellAbilityUnit()))], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_PetAfraidCast takes nothing returns nothing
    set gg_trg_PetAfraidCast=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidCast, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_PetAfraidCast, Condition(function Trig_PetAfraidCastConditions))
    call TriggerAddAction(gg_trg_PetAfraidCast, function Trig_PetAfraidCastActions)
endfunction

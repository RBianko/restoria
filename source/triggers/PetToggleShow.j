function Trig_PetToggleShowConditions takes nothing returns boolean
    return ( ( IsUnitAliveBJ(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]) == true ) and ( udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] != 2 ) )
endfunction

function Trig_PetToggleShowActions takes nothing returns nothing
    if ( ( udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] == 0 ) ) then
        set udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())]=2
        call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], GetUnitLoc(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]))
        call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
        call DestroyEffect(bj_lastCreatedEffect)
        call TriggerSleepAction(2)
        set udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())]=1
    else
        if ( ( udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] == 1 ) ) then
            set udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())]=2
            call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
            call DestroyEffect(bj_lastCreatedEffect)
            call SetUnitPositionLoc(udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], GetRandomLocInRect(gg_rct________________098))
            call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
            call DestroyEffect(bj_lastCreatedEffect)
            call TriggerSleepAction(2)
            set udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())]=0
        else
        endif
    endif
endfunction

function InitTrig_PetToggleShow takes nothing returns nothing
    set gg_trg_PetToggleShow=CreateTrigger()
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(0))
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(1))
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(2))
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(3))
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(4))
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(5))
    call TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(6))
    call TriggerAddCondition(gg_trg_PetToggleShow, Condition(function Trig_PetToggleShowConditions))
    call TriggerAddAction(gg_trg_PetToggleShow, function Trig_PetToggleShowActions)
endfunction

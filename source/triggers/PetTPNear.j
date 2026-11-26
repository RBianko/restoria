function Trig_PetTPNearActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( DistanceBetweenPoints(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), GetUnitLoc(udg_Pet[GetForLoopIndexA()])) >= 650.00 ) and ( udg_PetShow[GetForLoopIndexA()] == 1 ) ) then
            call AddSpecialEffectLocBJ(GetUnitLoc(udg_Pet[GetForLoopIndexA()]), "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl")
            call SetUnitPositionLoc(udg_Pet[GetForLoopIndexA()], GetRandomLocInRect(RectFromCenterSizeBJ(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), 150.00, 150.00)))
            call AddSpecialEffectTargetUnitBJ("chest", udg_Pet[GetForLoopIndexA()], "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl")
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_PetTPNear takes nothing returns nothing
    set gg_trg_PetTPNear=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_PetTPNear, 2)
    call TriggerAddAction(gg_trg_PetTPNear, function Trig_PetTPNearActions)
endfunction

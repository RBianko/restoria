function Trig_PetSyncHPActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( R2I(GetUnitLifePercent(udg_PetHero[GetForLoopIndexA()])) >= 5 ) ) then
            call SetUnitLifePercentBJ(udg_Pet[GetForLoopIndexA()], GetUnitLifePercent(udg_PetHero[GetForLoopIndexA()]))
            call SetUnitManaPercentBJ(udg_Pet[GetForLoopIndexA()], GetUnitManaPercent(udg_PetHero[GetForLoopIndexA()]))
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_PetSyncHP takes nothing returns nothing
    set gg_trg_PetSyncHP=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_PetSyncHP, 0.50)
    call TriggerAddAction(gg_trg_PetSyncHP, function Trig_PetSyncHPActions)
endfunction

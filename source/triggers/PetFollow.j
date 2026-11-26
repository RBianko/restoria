function Trig_PetFollowActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( DistanceBetweenPoints(GetUnitLoc(udg_PetHero[GetForLoopIndexA()]), GetUnitLoc(udg_Pet[GetForLoopIndexA()])) >= 300.00 ) and ( udg_PetShow[GetForLoopIndexA()] == 1 ) ) then
            call IssueTargetOrderById(udg_Pet[GetForLoopIndexA()], 851990, udg_PetHero[GetForLoopIndexA()])
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_PetFollow takes nothing returns nothing
    set gg_trg_PetFollow=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_PetFollow, 2.00)
    call TriggerAddAction(gg_trg_PetFollow, function Trig_PetFollowActions)
endfunction

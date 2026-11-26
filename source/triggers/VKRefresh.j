function Trig_VKRefreshActions takes nothing returns nothing
    set udg_VKSetup[5]=0
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) ) then
            set udg_VKSetup[5]=( udg_VKSetup[5] + 1 )
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_VKRefresh takes nothing returns nothing
    set gg_trg_VKRefresh=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_VKRefresh, 60.00)
    call TriggerAddAction(gg_trg_VKRefresh, function Trig_VKRefreshActions)
endfunction

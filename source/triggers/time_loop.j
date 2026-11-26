function Trig_time_loopActions takes nothing returns nothing
    set udg_TimeOfGame=( udg_TimeOfGame + 1 )
endfunction

function InitTrig_time_loop takes nothing returns nothing
    set gg_trg_time_loop=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_time_loop, 60.00)
    call TriggerAddAction(gg_trg_time_loop, function Trig_time_loopActions)
endfunction

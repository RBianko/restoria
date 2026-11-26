function Trig_Difficulty_LoopActions takes nothing returns nothing
    call ConditionalTriggerExecute(gg_trg_Difficulty_Set)
endfunction

function InitTrig_Difficulty_Loop takes nothing returns nothing
    set gg_trg_Difficulty_Loop=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_Difficulty_Loop, 60.00)
    call TriggerAddAction(gg_trg_Difficulty_Loop, function Trig_Difficulty_LoopActions)
endfunction

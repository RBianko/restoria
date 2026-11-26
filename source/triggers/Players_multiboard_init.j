function InitTrig_Players_multiboard_init takes nothing returns nothing
    set gg_trg_Players_multiboard_init=CreateTrigger()
    call TriggerRegisterTimerEventSingle(gg_trg_Players_multiboard_init, 1.00)
    call TriggerAddAction(gg_trg_Players_multiboard_init, function Trig_Players_multiboard_initActions)
endfunction

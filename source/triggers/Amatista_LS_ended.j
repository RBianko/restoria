function Trig_Amatista_LS_endedActions takes nothing returns nothing
    call EnableTrigger(gg_trg_Amatista_LS_chance)
    set udg_AmatistaLSUnit=null
    call DestroyEffect(udg_AmatistaEffect[1])
endfunction

function InitTrig_Amatista_LS_ended takes nothing returns nothing
    set gg_trg_Amatista_LS_ended=CreateTrigger()
    call TriggerAddAction(gg_trg_Amatista_LS_ended, function Trig_Amatista_LS_endedActions)
endfunction

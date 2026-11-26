function Trig_Respmob_start_resp_pleerActions takes nothing returns nothing
    // Добавляем в список нейтрально-враждебного
    if ( true ) then
        set udg_Respmob_pleer_resp_int=( udg_Respmob_pleer_resp_int + 1 )
        set udg_Respmob_pleer_resp[udg_Respmob_pleer_resp_int]=Player(PLAYER_NEUTRAL_AGGRESSIVE)
    else
    endif
endfunction

function InitTrig_Respmob_start_resp_pleer takes nothing returns nothing
    set gg_trg_Respmob_start_resp_pleer=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_start_resp_pleer, function Trig_Respmob_start_resp_pleerActions)
endfunction

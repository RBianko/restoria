function Trig_Respmob_start_game_pleerFunc001Func001A takes nothing returns nothing
    if ( ( GetPlayerController(GetEnumPlayer()) == MAP_CONTROL_USER ) ) then
        set udg_Respmob_pleer_game_int=( udg_Respmob_pleer_game_int + 1 )
        set udg_Respmob_pleer_game[udg_Respmob_pleer_game_int]=GetEnumPlayer()
    else
    endif
endfunction

function Trig_Respmob_start_game_pleerActions takes nothing returns nothing
    if ( true ) then
        call ForForce(YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER), function Trig_Respmob_start_game_pleerFunc001Func001A)
    else
    endif
endfunction

function InitTrig_Respmob_start_game_pleer takes nothing returns nothing
    set gg_trg_Respmob_start_game_pleer=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_start_game_pleer, function Trig_Respmob_start_game_pleerActions)
endfunction

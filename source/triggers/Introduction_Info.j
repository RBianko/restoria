function Trig_Introduction_InfoActions takes nothing returns nothing
    call DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4412")
    set udg_PlayersCount=0
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) ) then
            set udg_PlayersCount=( udg_PlayersCount + 1 )
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_Introduction_Info takes nothing returns nothing
    set gg_trg_Introduction_Info=CreateTrigger()
    call TriggerAddAction(gg_trg_Introduction_Info, function Trig_Introduction_InfoActions)
endfunction

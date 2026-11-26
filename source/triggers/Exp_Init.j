function Trig_Exp_InitActions takes nothing returns nothing
    // The rate of experience gain can depend on the number of players in the game
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) and ( GetPlayerController(ConvertedPlayer(GetForLoopIndexA())) == MAP_CONTROL_USER ) ) ) then
            set udg_PlayerNumber=( udg_PlayerNumber + 1 )
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    set udg_ExpGain=( 0.93 + ( 0.07 * I2R(udg_PlayerNumber) ) )
    call DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4729")
    call DisplayTimedTextToForce(GetPlayersAll(), 60.00, ( "|cffffcc00Experience Rate - " + ( R2S(( udg_ExpGain * 100.00 )) + "%" ) ))
    call DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4730")
endfunction

function InitTrig_Exp_Init takes nothing returns nothing
    set gg_trg_Exp_Init=CreateTrigger()
    call TriggerAddAction(gg_trg_Exp_Init, function Trig_Exp_InitActions)
endfunction

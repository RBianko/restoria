function Trig_Difficulty_SetActions takes nothing returns nothing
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
    call SetUnitAbilityLevelSwapped('A04F', gg_unit_nina_0795, udg_PlayersCount)
    call SetUnitAbilityLevelSwapped('A04V', gg_unit_nina_0795, udg_PlayersCount)
endfunction

function InitTrig_Difficulty_Set takes nothing returns nothing
    set gg_trg_Difficulty_Set=CreateTrigger()
    call TriggerAddAction(gg_trg_Difficulty_Set, function Trig_Difficulty_SetActions)
endfunction

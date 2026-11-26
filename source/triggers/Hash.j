function InitTrig_Hash takes nothing returns nothing
    set udg_Hash=InitHashtableBJ()
endfunction//===========================================================================
// Trigger: Players multiboard init
//===========================================================================
function Trig_Players_multiboard_initActions takes nothing returns nothing
    call CreateMultiboardBJ(4, udg_PlayersCount, "TRIGSTR_4853")
    set udg_MultiboardPlayers=GetLastCreatedMultiboard()
    set udg_MultiboardIndex=1
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) ) then
            call YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard() , 1 , udg_MultiboardIndex , 9.00)
            call YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard() , 2 , udg_MultiboardIndex , 7.00)
            call YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard() , 1 , udg_MultiboardIndex , true , false)
            call YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard() , 2 , udg_MultiboardIndex , true , false)
            call YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard() , 3 , udg_MultiboardIndex , true , false)
            call YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard() , 4 , udg_MultiboardIndex , true , false)
            call YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers , 1 , udg_MultiboardIndex , ( udg_PlayerColor[GetForLoopIndexA()] + GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) ))
            set udg_MultiboardIndex=( udg_MultiboardIndex + 1 )
        else
            if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT ) ) then
                call YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers , 1 , udg_MultiboardIndex , ( "|cff999999" + GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) ))
                set udg_MultiboardIndex=( udg_MultiboardIndex + 1 )
            else
            endif
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    call MultiboardDisplayBJ(true, GetLastCreatedMultiboard())
endfunction

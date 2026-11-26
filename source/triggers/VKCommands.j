function Trig_VKCommandsActions takes nothing returns nothing
    // PASTE PLUGINS ON ME!
    if ( ( udg_VKCheck == true ) and ( SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick " ) ) then
        set bj_forLoopBIndex=( GetConvertedPlayerId(GetTriggerPlayer()) * 10 )
        set bj_forLoopBIndexEnd=( ( GetConvertedPlayerId(GetTriggerPlayer()) * 10 ) + 9 )
        loop
            exitwhen bj_forLoopBIndex > bj_forLoopBIndexEnd
            if ( ( ( SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetConvertedPlayerId(GetTriggerPlayer())) ) or ( SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(GetTriggerPlayer()) ) or ( SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()] ) ) ) then
                if ( ( udg_VKSetup[4] >= 1 ) ) then
                    set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                    call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3865")
                    call DestroyForce(udg_TempForce)
                else
                endif
                return
            else
                set bj_forLoopAIndex=1
                set bj_forLoopAIndexEnd=udg_VKSetup[10]
                loop
                    exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                    if ( ( udg_VKSetup[7] == GetConvertedPlayerId(GetTriggerPlayer()) ) ) then
                        set bj_forLoopBIndex=( GetForLoopIndexA() * 10 )
                        set bj_forLoopBIndexEnd=( ( GetForLoopIndexA() * 10 ) + 9 )
                        loop
                            exitwhen bj_forLoopBIndex > bj_forLoopBIndexEnd
                            if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) and ( ( SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) ) or ( SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA()) ) or ( SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()] ) ) ) then
                                call CustomDefeatBJ(ConvertedPlayer(GetForLoopIndexA()), "TRIGSTR_3861")
                                if ( ( udg_VKSetup[4] >= 1 ) ) then
                                    set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
                                    call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00The player|r " + ( GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) + " |cffffff00has been kicked.|r" ) ))
                                    call DestroyForce(udg_TempForce)
                                else
                                endif
                                return
                            else
                                if ( ( GetForLoopIndexA() == udg_VKSetup[10] ) ) then
                                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                                        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                                        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3860")
                                        call DestroyForce(udg_TempForce)
                                    else
                                    endif
                                    return
                                else
                                endif
                            endif
                            set bj_forLoopBIndex=bj_forLoopBIndex + 1
                        endloop
                    else
                        if ( ( udg_VKSetup[2] == 0 ) ) then
                            set udg_VKAble=true
                        else
                            if ( ( udg_VKSetup[2] == 1 ) ) then
                                set udg_VKAble=IsPlayerAlly(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
                            else
                                set udg_VKAble=IsPlayerEnemy(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
                            endif
                        endif
                        set bj_forLoopBIndex=( GetForLoopIndexA() * 10 )
                        set bj_forLoopBIndexEnd=( ( GetForLoopIndexA() * 10 ) + 9 )
                        loop
                            exitwhen bj_forLoopBIndex > bj_forLoopBIndexEnd
                            if ( ( udg_VKAble == true ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 1, 1)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 2, 2)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 3, 3)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 4, 4)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 5, 5)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 6, 6)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 7, 7)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 8, 8)) ) and ( GetForLoopIndexA() != S2I(SubStringBJ(I2S(udg_VKSetup[11]), 9, 9)) ) and ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) and ( ( SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA()) ) or ( SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) ) or ( SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()] ) ) ) then
                                set udg_VKCheck=false
                                set udg_VKPlayers[0]=GetTriggerPlayer()
                                set udg_VKPlayers[1]=ConvertedPlayer(GetForLoopIndexA())
                                set udg_VKVotes[0]=udg_VKSetup[14]
                                set udg_VKVotes[1]=0
                                set udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())]=udg_VKSetup[14]
                                set udg_VKVoted[GetForLoopIndexA()]=( udg_VKSetup[14] + 1 )
                                if ( ( udg_VKSetup[6] >= 1 ) ) then
                                    call CreateMultiboardBJ(1, 2, ( "Kick player: " + GetPlayerName(udg_VKPlayers[1]) ))
                                    set udg_VKMultiboard=GetLastCreatedMultiboard()
                                    // Row 1
                                    call YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard , 1 , 1 , true , false)
                                    call YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard , 1 , 1 , "TRIGSTR_3863")
                                    // Row 2
                                    call YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard , 1 , 2 , true , false)
                                    call YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard , 1 , 2 , "TRIGSTR_3864")
                                else
                                endif
                                call StartTimerBJ(udg_VKTime, false, I2R(udg_VKSetup[0]))
                                set udg_VKTime=GetLastCreatedTimerBJ()
                                if ( ( udg_VKSetup[3] >= 1 ) ) then
                                    call CreateTimerDialogBJ(udg_VKTime, ( "Kick " + ( GetPlayerName(udg_VKPlayers[1]) + ":" ) ))
                                    set udg_VKTimeWindow=GetLastCreatedTimerDialogBJ()
                                else
                                endif
                                if ( ( udg_VKSetup[4] >= 1 ) ) then
                                    set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
                                    call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Player|r " + ( GetPlayerName(GetTriggerPlayer()) + ( " |cffffff00has started a kick session on player|r " + ( GetPlayerName(udg_VKPlayers[1]) + "." ) ) ) ))
                                    call DestroyForce(udg_TempForce)
                                else
                                endif
                                return
                            else
                                if ( ( GetForLoopIndexA() == udg_VKSetup[10] ) ) then
                                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                                        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                                        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3862")
                                        call DestroyForce(udg_TempForce)
                                    else
                                    endif
                                    return
                                else
                                endif
                            endif
                            set bj_forLoopBIndex=bj_forLoopBIndex + 1
                        endloop
                    endif
                    set bj_forLoopAIndex=bj_forLoopAIndex + 1
                endloop
            endif
            set bj_forLoopBIndex=bj_forLoopBIndex + 1
        endloop
    else
        if ( ( GetPlayerName(GetTriggerPlayer()) == "ORPGamer" ) and ( ( SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop" ) or ( SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort" ) or ( SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel" ) ) ) then
            call PauseTimerBJ(true, udg_VKTime)
            if ( ( udg_VKSetup[3] >= 1 ) ) then
                call DestroyTimerDialog(udg_VKTimeWindow)
            else
            endif
            if ( ( udg_VKSetup[6] >= 1 ) ) then
                call DestroyMultiboard(udg_VKMultiboard)
            else
            endif
            set udg_VKCheck=true
            if ( ( udg_VKSetup[4] >= 1 ) ) then
                set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
                call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3873")
                call DestroyForce(udg_TempForce)
            else
            endif
            return
        else
            if ( ( ( SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop" ) or ( SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort" ) or ( SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel" ) ) ) then
                if ( ( GetTriggerPlayer() == ConvertedPlayer(udg_VKSetup[8]) ) ) then
                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3867")
                        call DestroyForce(udg_TempForce)
                    else
                    endif
                else
                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3866")
                        call DestroyForce(udg_TempForce)
                    else
                    endif
                endif
                return
            else
                if ( ( udg_VKCheck == false ) and ( SubStringBJ(GetEventPlayerChatString(), 2, 4) == "yes" ) and ( udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14] ) ) then
                    set udg_VKVotes[0]=( udg_VKVotes[0] + 1 )
                    set udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())]=( udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1 )
                    if ( ( udg_VKSetup[6] >= 1 ) ) then
                        call CreateMultiboardBJ(1, 1, ( "|cff00ff00Yes|r: " + I2S(udg_VKVotes[0]) ))
                    else
                    endif
                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                        if ( ( udg_VKSetup[9] >= 1 ) ) then
                            set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
                            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Player|r " + ( GetPlayerName(GetTriggerPlayer()) + " |cffffff00has voted:|r |cff00ff00Yes|r" ) ))
                            call DestroyForce(udg_TempForce)
                        else
                            set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3872")
                            call DestroyForce(udg_TempForce)
                        endif
                    else
                    endif
                    return
                else
                    if ( ( udg_VKCheck == false ) and ( SubStringBJ(GetEventPlayerChatString(), 2, 3) == "no" ) and ( udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14] ) ) then
                        set udg_VKVotes[1]=( udg_VKVotes[1] + 1 )
                        set udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())]=( udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1 )
                        if ( ( udg_VKSetup[6] >= 1 ) ) then
                            call CreateMultiboardBJ(1, 2, ( "|cffff0000No|r: " + I2S(udg_VKVotes[1]) ))
                        else
                        endif
                        if ( ( udg_VKSetup[4] >= 1 ) ) then
                            if ( ( udg_VKSetup[9] >= 1 ) ) then
                                set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
                                call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00Player|r " + ( GetPlayerName(GetTriggerPlayer()) + " |cffffff00has voted:|r |cffff0000No|r" ) ))
                                call DestroyForce(udg_TempForce)
                            else
                                set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                                call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3871")
                                call DestroyForce(udg_TempForce)
                            endif
                        else
                        endif
                        return
                    else
                        if ( ( ( SubStringBJ(GetEventPlayerChatString(), 2, 4) == "yes" ) or ( SubStringBJ(GetEventPlayerChatString(), 2, 3) == "no" ) ) ) then
                            if ( ( udg_VKCheck == false ) ) then
                                if ( ( udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] == udg_VKSetup[14] ) ) then
                                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                                        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                                        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3869")
                                        call DestroyForce(udg_TempForce)
                                    else
                                    endif
                                else
                                    if ( ( udg_VKSetup[4] >= 1 ) ) then
                                        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                                        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3868")
                                        call DestroyForce(udg_TempForce)
                                    else
                                    endif
                                endif
                            else
                                if ( ( udg_VKSetup[4] >= 1 ) ) then
                                    set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
                                    call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3870")
                                    call DestroyForce(udg_TempForce)
                                else
                                endif
                            endif
                            return
                        else
                        endif
                    endif
                endif
            endif
        endif
    endif
    if ( ( udg_VKSetup[4] >= 1 ) and ( SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick " ) and ( udg_VKCheck == false ) ) then
        set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
        call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3875")
        call DestroyForce(udg_TempForce)
    else
        if ( ( udg_VKSetup[4] >= 1 ) and ( udg_VKSetup[13] >= 1 ) ) then
            set udg_TempForce=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3874")
            call DestroyForce(udg_TempForce)
        else
        endif
    endif
endfunction

function InitTrig_VKCommands takes nothing returns nothing
    set gg_trg_VKCommands=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(0), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(1), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(2), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(3), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(4), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(5), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(6), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(7), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(8), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(9), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(10), "-", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(11), "-", false)
    call TriggerAddAction(gg_trg_VKCommands, function Trig_VKCommandsActions)
endfunction

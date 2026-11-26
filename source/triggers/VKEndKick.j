function Trig_VKEndKickFunc004Func004Func002002 takes nothing returns nothing
    call RemoveUnit(GetEnumUnit())
endfunction

function Trig_VKEndKickActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=12
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        set udg_VKVoted[GetForLoopIndexA()]=0
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    if ( ( udg_VKSetup[3] >= 1 ) ) then
        call DestroyTimerDialog(udg_VKTimeWindow)
    else
    endif
    if ( ( udg_VKSetup[6] >= 1 ) ) then
        call DestroyMultiboard(udg_VKMultiboard)
    else
    endif
    if ( ( udg_VKVotes[0] == ( udg_VKSetup[5] - 1 ) ) ) then
        call CustomDefeatBJ(udg_VKPlayers[1], "TRIGSTR_3876")
        if ( ( udg_VKSetup[12] >= 1 ) ) then
            set udg_TempGroup=(YDWEGetUnitsOfPlayerMatchingNull((udg_VKPlayers[1]) , null)) // INLINED!!
            call ForGroupBJ(udg_TempGroup, function Trig_VKEndKickFunc004Func004Func002002)
            call DestroyGroup(udg_TempGroup)
        else
        endif
        if ( ( udg_VKSetup[4] >= 1 ) ) then
            set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00The player|r " + ( GetPlayerName(udg_VKPlayers[1]) + " |cffffff00has been kicked.|r" ) ))
            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cff00ff00Yes|r: " + ( ( I2S(udg_VKVotes[0]) + " | " ) + ( "|cffff0000No|r: " + ( I2S(udg_VKVotes[1]) + ( " + " + I2S(udg_VKSetup[5]) ) ) ) ) ))
            call DestroyForce(udg_TempForce)
        else
        endif
    else
        if ( ( udg_VKSetup[4] >= 1 ) ) then
            set udg_TempForce=YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cffffff00The player|r " + ( GetPlayerName(udg_VKPlayers[1]) + " |cffffff00was not kicked.|r" ) ))
            call DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), ( "|cff00ff00Yes|r: " + ( ( I2S(udg_VKVotes[0]) + " | " ) + ( "|cffff0000No|r: " + ( I2S(udg_VKVotes[1]) + ( " + " + I2S(udg_VKSetup[5]) ) ) ) ) ))
            call DestroyForce(udg_TempForce)
        else
        endif
    endif
    set udg_VKCheck=true
endfunction

function InitTrig_VKEndKick takes nothing returns nothing
    set gg_trg_VKEndKick=CreateTrigger()
    call TriggerRegisterTimerExpireEvent(gg_trg_VKEndKick, udg_VKTime)
    call TriggerAddAction(gg_trg_VKEndKick, function Trig_VKEndKickActions)
endfunction

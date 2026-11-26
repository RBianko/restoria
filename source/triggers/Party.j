function Trig_PartyFunc001Func001A takes nothing returns nothing
    if ( ( GetConvertedPlayerId(GetEnumPlayer()) != GetForLoopIndexA() ) and ( IsPlayerAlly(ConvertedPlayer(GetForLoopIndexA()), GetEnumPlayer()) == true ) and ( DistanceBetweenPoints(GetUnitLoc(udg_HeroPlayer[GetForLoopIndexA()]), GetUnitLoc(udg_HeroPlayer[GetConvertedPlayerId(GetEnumPlayer())])) <= 2000.00 ) ) then
        call SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_ADVANCED_CONTROL, true, GetEnumPlayer())
        call SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_CONTROL, false, GetEnumPlayer())
    else
        call SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_ADVANCED_CONTROL, false, GetEnumPlayer())
        call SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_CONTROL, false, GetEnumPlayer())
    endif
endfunction

function Trig_PartyActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call ForForce(GetPlayersAll(), function Trig_PartyFunc001Func001A)
        call MultiboardDisplayBJ(true, udg_MultiboardPlayers)
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_Party takes nothing returns nothing
    set gg_trg_Party=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_Party, 3.00)
    call TriggerAddAction(gg_trg_Party, function Trig_PartyActions)
endfunction

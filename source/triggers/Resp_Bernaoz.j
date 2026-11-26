function Trig_Resp_BernaozActions takes nothing returns nothing
    call DisplayTimedTextToForce(GetPlayersAll(), 30.00, ( "|cffffcc00BOSS Respawned:" + ( " " + ( udg_IDB_BossName[2] + " |cffffcc00!|r" ) ) ))
    call CreateNUnitsAtLoc(1, udg_IDB_Boss[2], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_039), 45.00)
endfunction

function InitTrig_Resp_Bernaoz takes nothing returns nothing
    set gg_trg_Resp_Bernaoz=CreateTrigger()
    call TriggerRegisterTimerExpireEvent(gg_trg_Resp_Bernaoz, udg_RB_Resp_Timer[2])
    call TriggerAddAction(gg_trg_Resp_Bernaoz, function Trig_Resp_BernaozActions)
endfunction

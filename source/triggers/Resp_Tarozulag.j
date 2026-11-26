function Trig_Resp_TarozulagActions takes nothing returns nothing
    call DisplayTimedTextToForce(GetPlayersAll(), 30.00, ( "|cffffcc00BOSS Respawned:" + ( " " + ( udg_IDB_BossName[3] + " |cffffcc00!|r" ) ) ))
    call CreateNUnitsAtLoc(1, udg_IDB_Boss[3], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_040), 290.00)
endfunction

function InitTrig_Resp_Tarozulag takes nothing returns nothing
    set gg_trg_Resp_Tarozulag=CreateTrigger()
    call TriggerRegisterTimerExpireEvent(gg_trg_Resp_Tarozulag, udg_RB_Resp_Timer[3])
    call TriggerAddAction(gg_trg_Resp_Tarozulag, function Trig_Resp_TarozulagActions)
endfunction

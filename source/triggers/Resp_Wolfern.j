function Trig_Resp_WolfernActions takes nothing returns nothing
    call DisplayTimedTextToForce(GetPlayersAll(), 30.00, ( "|cffffcc00BOSS Respawned:" + ( " " + ( udg_IDB_BossName[1] + " |cffffcc00!|r" ) ) ))
    call CreateNUnitsAtLoc(1, udg_IDB_Boss[1], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_020), 90.00)
endfunction

function InitTrig_Resp_Wolfern takes nothing returns nothing
    set gg_trg_Resp_Wolfern=CreateTrigger()
    call TriggerRegisterTimerExpireEvent(gg_trg_Resp_Wolfern, udg_RB_Resp_Timer[1])
    call TriggerAddAction(gg_trg_Resp_Wolfern, function Trig_Resp_WolfernActions)
endfunction

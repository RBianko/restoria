function Trig_Spawn_SoulsActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) ) then
            call CreateNUnitsAtLoc(1, 'e000', ConvertedPlayer(GetForLoopIndexA()), GetRectCenter(gg_rct_WispSpawn), bj_UNIT_FACING)
            call SelectUnitForPlayerSingle(GetLastCreatedUnit(), ConvertedPlayer(GetForLoopIndexA()))
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_Spawn_Souls takes nothing returns nothing
    set gg_trg_Spawn_Souls=CreateTrigger()
    call TriggerAddAction(gg_trg_Spawn_Souls, function Trig_Spawn_SoulsActions)
endfunction

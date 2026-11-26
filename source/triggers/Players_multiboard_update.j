function Trig_Players_multiboard_updateActions takes nothing returns nothing
    set udg_MultiboardIndex=1
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=7
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) ) then
            call YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers , 2 , udg_MultiboardIndex , GetHeroProperName(udg_HeroPlayer[GetForLoopIndexA()]))
            call YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers , 3 , udg_MultiboardIndex , ( "Lvl: |cffffcc00" + I2S(GetUnitLevel(udg_HeroPlayer[GetForLoopIndexA()])) ))
            set udg_HeroItemLevel[GetForLoopIndexA()]=0
            set bj_forLoopBIndex=1
            set bj_forLoopBIndexEnd=6
            loop
                exitwhen bj_forLoopBIndex > bj_forLoopBIndexEnd
                set udg_HeroItemLevel[GetForLoopIndexA()]=( udg_HeroItemLevel[GetForLoopIndexA()] + R2I(GetItemLifeBJ(UnitItemInSlotBJ(udg_HeroPlayer[GetForLoopIndexA()], GetForLoopIndexB()))) )
                set bj_forLoopBIndex=bj_forLoopBIndex + 1
            endloop
            call YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers , 4 , udg_MultiboardIndex , ( "GS: |cffffcc00" + I2S(udg_HeroItemLevel[GetForLoopIndexA()]) ))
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
endfunction

function InitTrig_Players_multiboard_update takes nothing returns nothing
    set gg_trg_Players_multiboard_update=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_Players_multiboard_update, 3.00)
    call TriggerAddAction(gg_trg_Players_multiboard_update, function Trig_Players_multiboard_updateActions)
endfunction

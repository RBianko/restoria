function Trig_Quest_onKillActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=udg_Number_Total_Quest
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetUnitTypeId(GetTriggerUnit()) == udg_Type_Creeps[udg_Quest_Index[GetForLoopIndexA()]] ) ) then
            if ( ( udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] >= 1 ) and ( udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] < udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]] ) ) then
                set udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]]=( udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] + 1 )
                set udg_Kills_Message=( "|cffffcc00You killed|r " + ( I2S(udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]]) + ( "/" + ( I2S(udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) + ( " " + udg_Creep_Name[udg_Quest_Index[GetForLoopIndexA()]] ) ) ) ) )
                call DisplayTextToForce(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetKillingUnitBJ())), udg_Kills_Message)
                if ( ( udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] == udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]] ) ) then
                    call DestroyEffect(udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]])
                    call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[GetForLoopIndexA()]], "war3mapImported\\QuestYellow1.mdx")
                    set udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]]=bj_lastCreatedEffect
                    call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetKillingUnitBJ())), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
                    call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]], true)
                    call CreateQuestItemBJ(udg_Quest[udg_Quest_Index[GetForLoopIndexA()]], udg_Quest_DescriptionR_End)
                    set udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]]=GetLastCreatedQuestItemBJ()
                    set udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]]=( udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] + 1 )
                else
                endif
            else
            endif
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_Quest_onKill takes nothing returns nothing
    set gg_trg_Quest_onKill=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_onKill, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(gg_trg_Quest_onKill, function Trig_Quest_onKillActions)
endfunction

function Trig_Quest_11_Sovuhi_Rage_OldFunc002Func002Func002Func008A takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true ) and ( GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[11]] ) and ( GetHeroLevel(GetEnumUnit()) >= ( udg_Quest_Reward_Lvl[11] - 10 ) ) ) ) then
        call AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[11]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
        call AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[11]], GetEnumUnit(), true)
    else
    endif
endfunction

function Trig_Quest_11_Sovuhi_Rage_OldActions takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) and ( udg_Quest_Part[udg_Quest_Index[9]] >= 1 ) ) ) then
        if ( ( udg_Quest_Part[udg_Quest_Index[11]] == 0 ) and ( GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[11]] ) ) then
            call DestroyEffect(udg_Q_Mark[11])
            set udg_Quest_Part[udg_Quest_Index[11]]=1
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Index[11]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[11]] + "]" ) ) ), udg_Quest_Description[udg_Quest_Index[11]], udg_Quest_Icon[udg_Quest_Index[11]])
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[11]])
            set udg_Quest_Req[udg_Quest_Index[11]]=GetLastCreatedQuestItemBJ()
            set udg_Quest[udg_Quest_Index[11]]=GetLastCreatedQuestBJ()
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Index[11]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[11]] + "]" ) ) ) ) ))
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4939")
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[11]=bj_lastCreatedEffect
        else
            if ( ( udg_Quest_Part[udg_Quest_Index[11]] == 2 ) ) then
                call DestroyEffect(udg_Q_Mark[11])
                call DisableTrigger(GetTriggeringTrigger())
                set udg_Quest_Part[udg_Quest_Index[11]]=3
                call QuestSetCompleted(udg_Quest[udg_Quest_Index[11]], true)
                call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[11]], true)
                call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
                call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4938")
                call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((GetPlayableMapRect()) , null)), function Trig_Quest_11_Sovuhi_Rage_OldFunc002Func002Func002Func008A) // INLINED!!
                if ( ( GetRandomInt(1, 100) <= 50 ) ) then
                    call CreateItemLoc(udg_Reward_Item1[udg_Quest_Index[11]], GetUnitLoc(GetTriggerUnit()))
                else
                endif
                set bj_wantDestroyGroup=true
                if ( ( GetRandomInt(1, 100) <= 70 ) ) then
                    set udg_Quest_Number=11
                    set udg_TempInt=GetRandomInt(1, 6)
                    if ( ( udg_TempInt == 1 ) ) then
                        call CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
                    else
                    endif
                    if ( ( udg_TempInt == 2 ) ) then
                        call CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
                    else
                    endif
                    if ( ( udg_TempInt == 3 ) ) then
                        call CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
                    else
                    endif
                    if ( ( udg_TempInt == 4 ) ) then
                        call CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
                    else
                    endif
                    if ( ( udg_TempInt == 5 ) ) then
                        call CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
                    else
                    endif
                    if ( ( udg_TempInt == 6 ) ) then
                        call CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
                    else
                    endif
                else
                endif
                call TriggerSleepAction(1.00)
                call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
                set udg_Q_Mark[11]=bj_lastCreatedEffect
                set udg_Quest_Part[udg_Quest_Index[11]]=0
                set udg_Kills_Actual[udg_Quest_Index[11]]=0
            else
            endif
        endif
    else
    endif
endfunction

function InitTrig_Quest_11_Sovuhi_Rage_Old takes nothing returns nothing
    set gg_trg_Quest_11_Sovuhi_Rage_Old=CreateTrigger()
    call DisableTrigger(gg_trg_Quest_11_Sovuhi_Rage_Old)
    call TriggerAddAction(gg_trg_Quest_11_Sovuhi_Rage_Old, function Trig_Quest_11_Sovuhi_Rage_OldActions)
endfunction

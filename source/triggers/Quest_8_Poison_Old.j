function Trig_Quest_8_Poison_OldFunc002Func002Func001Func008A takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true ) and ( GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[8]] ) and ( GetHeroLevel(GetEnumUnit()) >= ( udg_Quest_Reward_Lvl[8] - 10 ) ) ) ) then
        call AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[8]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
        call AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[8]], GetEnumUnit(), true)
    else
    endif
endfunction

function Trig_Quest_8_Poison_OldActions takes nothing returns nothing
    if ( ( ( udg_Quest_Part[udg_Quest_Index[7]] >= 1 ) and ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) ) ) then
        if ( ( udg_Quest_Part[udg_Quest_Index[8]] == 0 ) and ( GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[8]] ) ) then
            set udg_Quest_Part[udg_Quest_Index[8]]=1
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Index[8]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[8]] + "]" ) ) ), udg_Quest_Description[udg_Quest_Index[8]], udg_Quest_Icon[udg_Quest_Index[8]])
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[8]])
            set udg_Quest_Req[udg_Quest_Index[8]]=GetLastCreatedQuestItemBJ()
            set udg_Quest[udg_Quest_Index[8]]=GetLastCreatedQuestBJ()
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Index[8]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[8]] + "]" ) ) ) ) ))
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4919")
            call DestroyEffect(udg_Q_Mark[8])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[8]=bj_lastCreatedEffect
        else
            if ( ( udg_Quest_Part[udg_Quest_Index[8]] == 2 ) ) then
                set udg_Quest_Part[udg_Quest_Index[8]]=3
                call DestroyEffect(udg_Q_Mark[8])
                call QuestSetCompleted(udg_Quest[udg_Quest_Index[8]], true)
                call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[8]], true)
                call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
                call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4918")
                call CreateItemLoc(udg_Reward_Item1[udg_Quest_Index[8]], GetUnitLoc(GetTriggerUnit()))
                call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((GetPlayableMapRect()) , null)), function Trig_Quest_8_Poison_OldFunc002Func002Func001Func008A) // INLINED!!
                set bj_wantDestroyGroup=true
                if ( ( GetRandomInt(1, 100) <= 70 ) ) then
                    set udg_Quest_Number=8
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
                call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
                set udg_Q_Mark[8]=bj_lastCreatedEffect
                set udg_Quest_Part[udg_Quest_Index[8]]=0
                set udg_Kills_Actual[udg_Quest_Index[8]]=0
            else
            endif
        endif
    else
    endif
endfunction

function InitTrig_Quest_8_Poison_Old takes nothing returns nothing
    set gg_trg_Quest_8_Poison_Old=CreateTrigger()
    call DisableTrigger(gg_trg_Quest_8_Poison_Old)
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_8_Poison_Old, 150.00, gg_unit_h02D_0001)
    call TriggerAddAction(gg_trg_Quest_8_Poison_Old, function Trig_Quest_8_Poison_OldActions)
endfunction

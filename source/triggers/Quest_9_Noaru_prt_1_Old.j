function Trig_Quest_9_Noaru_prt_1_OldFunc001Func002Func001Func008A takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true ) and ( GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[9]] ) and ( GetHeroLevel(GetEnumUnit()) >= ( udg_Quest_Reward_Lvl[9] - 10 ) ) ) ) then
        call AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[9]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
        set bj_forLoopAIndex=1
        set bj_forLoopAIndexEnd=10
        loop
            exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
            call AddHeroXPSwapped(( udg_Reward_Exp[udg_Quest_Index[9]] / 10 ), GetEnumUnit(), true)
            set bj_forLoopAIndex=bj_forLoopAIndex + 1
        endloop
    else
    endif
endfunction

function Trig_Quest_9_Noaru_prt_1_OldActions takes nothing returns nothing
    if ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) ) then
        if ( ( udg_Quest_Part[udg_Quest_Index[9]] == 0 ) and ( GetHeroLevel(GetEnteringUnit()) <= 35 ) and ( ( IsQuestCompleted(udg_Quest[udg_Quest_Index[7]]) == true ) or ( UnitHasItemOfTypeBJ(GetTriggerUnit(), 'I02J') == true ) ) ) then
            call UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), 'I02J'), GetTriggerUnit())
            call RemoveItem(GetLastRemovedItem())
            set udg_Quest_Part[udg_Quest_Index[9]]=1
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Index[9]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[9]] + "]" ) ) ), udg_Quest_Description[udg_Quest_Index[9]], udg_Quest_Icon[udg_Quest_Index[9]])
            set udg_Quest[udg_Quest_Index[9]]=GetLastCreatedQuestBJ()
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4927")
            set udg_Quest_Req[udg_Quest_Index[9]]=GetLastCreatedQuestItemBJ()
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Index[9]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[9]] + "]" ) ) ) ) ))
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4928")
            call DestroyEffect(udg_Q_Mark[7])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[9]], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[9]=bj_lastCreatedEffect
            call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow1.mdx")
            set udg_Q_Mark[91]=bj_lastCreatedEffect
            call DestroyEffect(udg_Q_Mark[10])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
            set udg_Q_Mark[10]=bj_lastCreatedEffect
            call DestroyEffect(udg_Q_Mark[11])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
            set udg_Q_Mark[11]=bj_lastCreatedEffect
        else
            if ( ( udg_Quest_Part[udg_Quest_Index[9]] == 4 ) ) then
                call DisableTrigger(GetTriggeringTrigger())
                call DestroyEffect(udg_Q_Mark[9])
                call QuestSetCompleted(udg_Quest[udg_Quest_Index[9]], true)
                call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
                call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
                call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4925")
                call DisplayTimedTextToForce(GetPlayersAll(), 120.00, "TRIGSTR_4926")
                call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((GetPlayableMapRect()) , null)), function Trig_Quest_9_Noaru_prt_1_OldFunc001Func002Func001Func008A) // INLINED!!
                set bj_wantDestroyGroup=true
                if ( ( GetRandomInt(1, 100) <= 70 ) ) then
                    set udg_Quest_Number=9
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
            else
            endif
        endif
    else
    endif
endfunction

function InitTrig_Quest_9_Noaru_prt_1_Old takes nothing returns nothing
    set gg_trg_Quest_9_Noaru_prt_1_Old=CreateTrigger()
    call DisableTrigger(gg_trg_Quest_9_Noaru_prt_1_Old)
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_1_Old, 150.00, gg_unit_h02A_0101)
    call TriggerAddAction(gg_trg_Quest_9_Noaru_prt_1_Old, function Trig_Quest_9_Noaru_prt_1_OldActions)
endfunction

function Trig_Quest_4_beorn_OldFunc001Func002Func001Func008A takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true ) and ( GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[4]] ) and ( GetHeroLevel(GetEnumUnit()) >= ( udg_Quest_Reward_Lvl[4] - 10 ) ) ) ) then
        call AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[4]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
        call AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[4]], GetEnumUnit(), true)
    else
    endif
endfunction

function Trig_Quest_4_beorn_OldActions takes nothing returns nothing
    if ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) ) then
        if ( ( udg_Quest_Part[udg_Quest_Index[4]] == 0 ) and ( GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[4]] ) and ( ( IsQuestCompleted(udg_Quest[udg_Quest_Index[3]]) == true ) or ( UnitHasItemOfTypeBJ(GetTriggerUnit(), 'I02L') == true ) ) ) then
            call UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), 'I02L'), GetTriggerUnit())
            call RemoveItem(GetLastRemovedItem())
            set udg_Quest_Part[udg_Quest_Index[4]]=1
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Index[4]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[4]] + "]" ) ) ), udg_Quest_Description[udg_Quest_Index[4]], udg_Quest_Icon[udg_Quest_Index[4]])
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[4]])
            set udg_Quest_Req[udg_Quest_Index[4]]=GetLastCreatedQuestItemBJ()
            set udg_Quest[udg_Quest_Index[4]]=GetLastCreatedQuestBJ()
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Index[4]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[4]] + "]" ) ) ) ) ))
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4888")
            call DestroyEffect(udg_Q_Mark[4])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[4]], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[4]=bj_lastCreatedEffect
        else
            if ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) and ( udg_Quest_Part[udg_Quest_Index[4]] == 2 ) ) then
                call DisableTrigger(GetTriggeringTrigger())
                call DisableTrigger(gg_trg_Quest_4_beorn_add)
                set udg_Quest_Part[udg_Quest_Index[4]]=3
                call QuestSetCompleted(udg_Quest[udg_Quest_Index[4]], true)
                call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[4]], true)
                call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
                call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((GetPlayableMapRect()) , null)), function Trig_Quest_4_beorn_OldFunc001Func002Func001Func008A) // INLINED!!
                call DestroyGroup(bj_lastCreatedGroup)
                if ( ( GetRandomInt(1, 100) <= 70 ) ) then
                    set udg_Quest_Number=4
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

function InitTrig_Quest_4_beorn_Old takes nothing returns nothing
    set gg_trg_Quest_4_beorn_Old=CreateTrigger()
    call DisableTrigger(gg_trg_Quest_4_beorn_Old)
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn_Old, 150.00, gg_unit_h01Q_0026)
    call TriggerAddAction(gg_trg_Quest_4_beorn_Old, function Trig_Quest_4_beorn_OldActions)
endfunction

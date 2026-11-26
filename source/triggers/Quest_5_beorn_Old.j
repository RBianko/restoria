function Trig_Quest_5_beorn_OldFunc002Func002Func002Func010A takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true ) and ( GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[5]] ) and ( GetHeroLevel(GetEnumUnit()) >= ( udg_Quest_Reward_Lvl[5] - 10 ) ) ) ) then
        call AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[5]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
        call AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[5]], GetEnumUnit(), true)
    else
    endif
endfunction

function Trig_Quest_5_beorn_OldActions takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) and ( IsQuestCompleted(udg_Quest[udg_Quest_Index[4]]) == true ) ) ) then
        if ( ( udg_Quest_Part[udg_Quest_Index[5]] == 0 ) and ( GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[5]] ) ) then
            call CreateItemLoc('I011', GetUnitLoc(GetTriggerUnit()))
            set udg_Quest_Part[udg_Quest_Index[5]]=1
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Index[5]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[5]] + "]" ) ) ), udg_Quest_Description[udg_Quest_Index[5]], udg_Quest_Icon[udg_Quest_Index[5]])
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[5]])
            set udg_Quest_Req[udg_Quest_Index[5]]=GetLastCreatedQuestItemBJ()
            set udg_Quest[udg_Quest_Index[5]]=GetLastCreatedQuestBJ()
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Index[5]] + ( " [" + ( udg_Quest_Dif[udg_Quest_Index[5]] + "]" ) ) ) ) ))
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4897")
            call DestroyEffect(udg_Q_Mark[4])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[5]], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[5]=bj_lastCreatedEffect
        else
            if ( ( udg_Quest_Part[udg_Quest_Index[5]] == 2 ) ) then
                call DisableTrigger(GetTriggeringTrigger())
                set udg_Quest_Part[udg_Quest_Index[5]]=3
                call QuestSetCompleted(udg_Quest[udg_Quest_Index[5]], true)
                call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[5]], true)
                call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
                call SetUnitAnimation(gg_unit_h01Q_0026, "spell")
                call AddSpecialEffectLocBJ(GetRectCenter(gg_rct_Eidirsgul), "Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl")
                call CreateItemLoc('I02D', GetRectCenter(gg_rct_Eidirsgul))
                call ResetUnitAnimation(gg_unit_h01Q_0026)
                call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((GetPlayableMapRect()) , null)), function Trig_Quest_5_beorn_OldFunc002Func002Func002Func010A) // INLINED!!
                set bj_wantDestroyGroup=true
                if ( ( GetRandomInt(1, 100) <= 70 ) ) then
                    set udg_Quest_Number=5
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

function InitTrig_Quest_5_beorn_Old takes nothing returns nothing
    set gg_trg_Quest_5_beorn_Old=CreateTrigger()
    call DisableTrigger(gg_trg_Quest_5_beorn_Old)
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn_Old, 150.00, gg_unit_h01Q_0026)
    call TriggerAddAction(gg_trg_Quest_5_beorn_Old, function Trig_Quest_5_beorn_OldActions)
endfunction

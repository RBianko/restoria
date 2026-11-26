function Trig_Quest_6_beornConditions takes nothing returns boolean
    return ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetTriggerUnit()) != 'U002' ) and ( IsQuestCompleted(udg_Quest[udg_Quest_Index[5]]) == true ) )
endfunction

function Trig_Quest_6_beornActions takes nothing returns nothing
    set udg_Quest_Number=udg_Quest_Index[6]
    // START QUEST
    if ( ( udg_Quest_Part[udg_Quest_Number] == 0 ) ) then
        if ( ( GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number] ) and ( GetHeroLevel(GetEnteringUnit()) >= ( udg_Quest_Reward_Lvl[udg_Quest_Number] - 20 ) ) ) then
            set udg_Quest_Part[udg_Quest_Number]=1
            // DYNAMIC
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4908")
            call SetUnitAnimation(gg_unit_h01Q_0026, "spell")
            call AddSpecialEffectLocBJ(GetRectCenter(gg_rct_Eidirsgul), "Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl")
            call CreateItemLoc('I02D', GetRectCenter(gg_rct_Eidirsgul))
            call ResetUnitAnimation(gg_unit_h01Q_0026)
            call DestroyEffect(udg_Q_Mark[udg_Quest_Number])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[udg_Quest_Number]=bj_lastCreatedEffect
            // STATIC
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
            set udg_Quest[udg_Quest_Number]=GetLastCreatedQuestBJ()
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
            set udg_Quest_Req[udg_Quest_Number]=GetLastCreatedQuestItemBJ()
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ) ) ))
        else
            call QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, ( ( ( "(Level |cffffcc00" + I2S(( udg_Quest_Reward_Lvl[udg_Quest_Number] - 20 )) ) + ( ( "-" + I2S(udg_Quest_Reward_Lvl[udg_Quest_Number]) ) + "|r) " ) ) + ( "" + ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ) ) ))
            call DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4905")
        endif
    else
    endif
    // COMPLETE QUEST
    if ( ( udg_Quest_Part[udg_Quest_Number] == 2 ) ) then
        // DYNAMIC
        call DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
        call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
        set udg_Q_Mark[udg_Quest_Index[7]]=bj_lastCreatedEffect
        call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4909")
        call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4910")
        // STATIC
        call DisableTrigger(GetTriggeringTrigger())
        set udg_Quest_Part[udg_Quest_Number]=3
        call QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
        call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
        call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
        call DestroyEffect(udg_Q_Mark[udg_Quest_Number])
        // REWARD EXP
        set bj_forLoopAIndex=1
        set bj_forLoopAIndexEnd=7
        loop
            exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
            if ( ( GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING ) and ( GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number] ) and ( GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= ( udg_Quest_Reward_Lvl[udg_Quest_Number] - 20 ) ) ) then
                call AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
                call AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
            else
                call QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, ( ( ( "(Level |cffffcc00" + I2S(( udg_Quest_Reward_Lvl[udg_Quest_Number] - 20 )) ) + ( ( "-" + I2S(udg_Quest_Reward_Lvl[udg_Quest_Number]) ) + "|r) " ) ) + ( "" + ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ) ) ))
                call DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4959")
            endif
            set bj_forLoopAIndex=bj_forLoopAIndex + 1
        endloop
        // REWARD ITEMS
        if ( ( GetRandomInt(1, 100) <= 70 ) ) then
            set udg_TempInt=GetRandomInt(1, 6)
            if ( ( udg_TempInt == 1 ) ) then
                call CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
            else
            endif
            if ( ( udg_TempInt == 2 ) ) then
                call CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
            else
            endif
            if ( ( udg_TempInt == 3 ) ) then
                call CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
            else
            endif
            if ( ( udg_TempInt == 4 ) ) then
                call CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
            else
            endif
            if ( ( udg_TempInt == 5 ) ) then
                call CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
            else
            endif
            if ( ( udg_TempInt == 6 ) ) then
                call CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
            else
            endif
        else
        endif
    else
    endif
endfunction

function InitTrig_Quest_6_beorn takes nothing returns nothing
    set gg_trg_Quest_6_beorn=CreateTrigger()
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn, 150.00, gg_unit_h01Q_0026)
    call TriggerAddCondition(gg_trg_Quest_6_beorn, Condition(function Trig_Quest_6_beornConditions))
    call TriggerAddAction(gg_trg_Quest_6_beorn, function Trig_Quest_6_beornActions)
endfunction

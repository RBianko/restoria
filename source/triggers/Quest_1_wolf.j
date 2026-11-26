function Trig_Quest_1_wolfConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetTriggerUnit()) != 'U002' ) )
endfunction

function Trig_Quest_1_wolfActions takes nothing returns nothing
    set udg_Quest_Number=udg_Quest_Index[1]
    // START QUEST
    if ( ( udg_Quest_Part[udg_Quest_Number] == 0 ) ) then
        if ( ( GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number] ) and ( GetHeroLevel(GetEnteringUnit()) >= ( udg_Quest_Reward_Lvl[udg_Quest_Number] - 20 ) ) ) then
            set udg_Quest_Part[udg_Quest_Number]=1
            // DYNAMIC
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4872")
            call DestroyEffect(udg_Q_Mark[udg_Quest_Number])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
            set udg_Q_Mark[udg_Quest_Number]=bj_lastCreatedEffect
            // STATIC
            call CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
            set udg_Quest[udg_Quest_Number]=GetLastCreatedQuestBJ()
            call CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
            set udg_Quest_Req[udg_Quest_Number]=GetLastCreatedQuestItemBJ()
            call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, ( udg_New_Quest_Message + ( ": " + ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ) ) ))
        else
            call QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, ( ( ( "(Level |cffffcc00" + I2S(( udg_Quest_Reward_Lvl[udg_Quest_Number] - 20 )) ) + ( ( "-" + I2S(udg_Quest_Reward_Lvl[udg_Quest_Number]) ) + "|r) " ) ) + ( "" + ( udg_Quest_Name[udg_Quest_Number] + ( " [" + ( udg_Quest_Dif[udg_Quest_Number] + "]" ) ) ) ) ))
            call DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4873")
        endif
    else
    endif
    if ( ( udg_Quest_Part[udg_Quest_Number] == 2 ) ) then
        // DYNAMIC
        // STATIC
        call DisableTrigger(GetTriggeringTrigger())
        set udg_Quest_Part[udg_Quest_Number]=3
        call QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
        call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
        call QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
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
                call DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4877")
            endif
            set bj_forLoopAIndex=bj_forLoopAIndex + 1
        endloop
    else
    endif
    // COMPLETE QUEST
endfunction

function InitTrig_Quest_1_wolf takes nothing returns nothing
    set gg_trg_Quest_1_wolf=CreateTrigger()
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_1_wolf, 150.00, gg_unit_h02I_0246)
    call TriggerAddCondition(gg_trg_Quest_1_wolf, Condition(function Trig_Quest_1_wolfConditions))
    call TriggerAddAction(gg_trg_Quest_1_wolf, function Trig_Quest_1_wolfActions)
endfunction

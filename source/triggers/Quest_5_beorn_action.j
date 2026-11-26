function Trig_Quest_5_beorn_actionConditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A02Q' ) and ( GetUnitTypeId(GetSpellTargetUnit()) == 'n007' ) )
endfunction

function Trig_Quest_5_beorn_actionActions takes nothing returns nothing
    if ( ( udg_Quest_Part[udg_Quest_Index[5]] == 1 ) ) then
        set udg_Kills_Actual[udg_Quest_Index[5]]=( udg_Kills_Actual[udg_Quest_Index[5]] + 1 )
        set udg_Kills_Message=( "|cffffcc00Вы зачаровали|r " + ( I2S(udg_Kills_Actual[udg_Quest_Index[5]]) + ( "/" + ( I2S(udg_Kills_Total[udg_Quest_Index[5]]) + ( " " + udg_Creep_Name[udg_Quest_Index[5]] ) ) ) ) )
        call DisplayTextToForce(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetSpellAbilityUnit())), udg_Kills_Message)
        call TriggerSleepAction(2.00)
        if ( ( udg_Kills_Actual[udg_Quest_Index[5]] >= udg_Kills_Total[udg_Quest_Index[5]] ) ) then
            call DestroyEffect(udg_Q_Mark[udg_Quest_Index[5]])
            call AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[5]], "war3mapImported\\QuestYellow1.mdx")
            set udg_Q_Mark[udg_Quest_Index[5]]=bj_lastCreatedEffect
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetSpellAbilityUnit())), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
            call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[5]], true)
            call CreateQuestItemBJ(udg_Quest[udg_Quest_Index[5]], udg_Quest_DescriptionR_End)
            call RemoveItem(GetItemOfTypeFromUnitBJ(GetSpellAbilityUnit(), 'I011'))
            set udg_Quest_Req[udg_Quest_Index[5]]=GetLastCreatedQuestItemBJ()
            set udg_Quest_Part[udg_Quest_Index[5]]=2
        else
        endif
        call KillUnit(GetSpellTargetUnit())
    else
    endif
endfunction

function InitTrig_Quest_5_beorn_action takes nothing returns nothing
    set gg_trg_Quest_5_beorn_action=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_5_beorn_action, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_Quest_5_beorn_action, Condition(function Trig_Quest_5_beorn_actionConditions))
    call TriggerAddAction(gg_trg_Quest_5_beorn_action, function Trig_Quest_5_beorn_actionActions)
endfunction

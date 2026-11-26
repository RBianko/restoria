function Trig_Quest_9_Noaru_prt_3Actions takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) and ( udg_Quest_Part[udg_Quest_Index[9]] == 2 ) ) ) then
        if ( ( GetHeroLevel(GetEnteringUnit()) <= 35 ) ) then
            call DisableTrigger(GetTriggeringTrigger())
            set udg_Quest_Part[udg_Quest_Index[9]]=3
            call DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
            call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_3930")
            call CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "TRIGSTR_3931")
            set udg_Quest_Req[udg_Quest_Index[9]]=GetLastCreatedQuestItemBJ()
            set udg_Type_Creeps[udg_Quest_Index[9]]='n008'
            set udg_Kills_Total[udg_Quest_Index[9]]=1
        else
        endif
    else
    endif
endfunction

function InitTrig_Quest_9_Noaru_prt_3 takes nothing returns nothing
    set gg_trg_Quest_9_Noaru_prt_3=CreateTrigger()
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_3, 150.00, gg_unit_h009_0164)
    call TriggerAddAction(gg_trg_Quest_9_Noaru_prt_3, function Trig_Quest_9_Noaru_prt_3Actions)
endfunction

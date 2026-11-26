function Trig_Quest_9_Noaru_prt_2Actions takes nothing returns nothing
    if ( ( ( IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true ) and ( udg_Quest_Part[udg_Quest_Index[9]] == 1 ) ) ) then
        if ( ( GetHeroLevel(GetEnteringUnit()) <= 35 ) ) then
            call DisableTrigger(GetTriggeringTrigger())
            set udg_Quest_Part[udg_Quest_Index[9]]=2
            call DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
            call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h009_0164, "war3mapImported\\QuestYellow1.mdx")
            set udg_Q_Mark[udg_Quest_Index[91]]=bj_lastCreatedEffect
            call QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_3928")
            call QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
            call CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "TRIGSTR_3929")
            set udg_Quest_Req[udg_Quest_Index[9]]=GetLastCreatedQuestItemBJ()
        else
        endif
    else
    endif
endfunction

function InitTrig_Quest_9_Noaru_prt_2 takes nothing returns nothing
    set gg_trg_Quest_9_Noaru_prt_2=CreateTrigger()
    call TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_2, 150.00, gg_unit_h01Q_0026)
    call TriggerAddAction(gg_trg_Quest_9_Noaru_prt_2, function Trig_Quest_9_Noaru_prt_2Actions)
endfunction

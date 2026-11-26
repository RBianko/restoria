function Trig_Setup_SystemActions takes nothing returns nothing
    // total number of existing quests using this system.
    set udg_Number_Total_Quest=11
    // put here the message that is displayed to the player when he gets a new quest.
    set udg_New_Quest_Message="|cffffcc00New Quest|r"
    // put here the message that is displayed to the player when he kill all the required monsters.
    set udg_Complete_Quest_Message="|cFF999999Come back for you reward.|r"
    // put here the message that is displayed to the player when he complete the mission and get your reward.
    set udg_End_Quest_Message="|cff00ff00Quest completed!|r"
    set udg_Quest_DescriptionR_End="Come back for reward."
    // don't mess
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=udg_Number_Total_Quest
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        set udg_Quest_Index[GetForLoopIndexA()]=( 100 * GetForLoopIndexA() )
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    call ConditionalTriggerExecute(gg_trg_Setup_Quests_1_to_10)
    call ConditionalTriggerExecute(gg_trg_Setup_Quests_11_to_20)
    call ConditionalTriggerExecute(gg_trg_Setup_Quests_QMarks)
endfunction

function InitTrig_Setup_System takes nothing returns nothing
    set gg_trg_Setup_System=CreateTrigger()
    call TriggerRegisterTimerEventSingle(gg_trg_Setup_System, 2.00)
    call TriggerAddAction(gg_trg_Setup_System, function Trig_Setup_SystemActions)
endfunction

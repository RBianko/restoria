function Trig_Setup_Quests_QMarksActions takes nothing returns nothing
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02I_0246, "war3mapImported\\QuestYellow0.mdx")
    set udg_Q_Mark[udg_Quest_Index[1]]=bj_lastCreatedEffect
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow0_Portrait.mdx")
    set udg_Q_Mark[udg_Quest_Index[4]]=bj_lastCreatedEffect
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02A_0101, "war3mapImported\\QuestYellow0_Portrait.mdx")
    set udg_Q_Mark[udg_Quest_Index[7]]=bj_lastCreatedEffect
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02D_0001, "war3mapImported\\QuestYellow0_Portrait.mdx")
    set udg_Q_Mark[udg_Quest_Index[8]]=bj_lastCreatedEffect
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02C_0245, "war3mapImported\\QuestYellow0_Portrait.mdx")
    set udg_Q_Mark[udg_Quest_Index[10]]=bj_lastCreatedEffect
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h005_0030, "war3mapImported\\QuestYellow0_Portrait.mdx")
    set udg_Q_Mark[udg_Quest_Index[11]]=bj_lastCreatedEffect
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02B_0480, "war3mapImported\\QuestYellow0_Portrait.mdx")
    call AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h029_0757, "war3mapImported\\QuestYellow0_Portrait.mdx")
endfunction

function InitTrig_Setup_Quests_QMarks takes nothing returns nothing
    set gg_trg_Setup_Quests_QMarks=CreateTrigger()
    call DisableTrigger(gg_trg_Setup_Quests_QMarks)
    call TriggerAddAction(gg_trg_Setup_Quests_QMarks, function Trig_Setup_Quests_QMarksActions)
endfunction

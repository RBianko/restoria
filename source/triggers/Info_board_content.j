function Trig_Info_board_contentActions takes nothing returns nothing
    call CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_3214", "TRIGSTR_3215", "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOff.blp")
    call CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4733")
    call CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_4721", "TRIGSTR_4722", "ReplaceableTextures\\CommandButtons\\BTNSpellBookBLS.blp")
    call CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4734")
    call CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_4723", "TRIGSTR_4724", "ReplaceableTextures\\CommandButtons\\BTNTreeOfLife.blp")
    call CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4735")
    call SetTimeOfDay(12.00)
    set udg_VKSetup[1]=3
    set udg_VKSetup[4]=1
endfunction

function InitTrig_Info_board_content takes nothing returns nothing
    set gg_trg_Info_board_content=CreateTrigger()
    call TriggerAddAction(gg_trg_Info_board_content, function Trig_Info_board_contentActions)
endfunction

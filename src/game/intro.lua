--===========================================================================
-- Trigger: Introduction Info
--===========================================================================
function Trig_Introduction_InfoActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4412")
	udg_PlayersCount = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_PlayersCount = udg_PlayersCount + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Introduction_Info()
	gg_trg_Introduction_Info = CreateTrigger()
	TriggerAddAction(gg_trg_Introduction_Info, Trig_Introduction_InfoActions)
end

--===========================================================================
-- Trigger: Info board content
--===========================================================================
function Trig_Info_board_contentActions()
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_3214", "TRIGSTR_3215", "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOff.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4733")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_4721", "TRIGSTR_4722", "ReplaceableTextures\\CommandButtons\\BTNSpellBookBLS.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4734")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "TRIGSTR_4723", "TRIGSTR_4724", "ReplaceableTextures\\CommandButtons\\BTNTreeOfLife.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4735")
	SetTimeOfDay(12.00)
	udg_VKSetup[1] = 3
	udg_VKSetup[4] = 1
end

--===========================================================================
function InitTrig_Info_board_content()
	gg_trg_Info_board_content = CreateTrigger()
	TriggerAddAction(gg_trg_Info_board_content, Trig_Info_board_contentActions)
end

--===========================================================================
-- Trigger: Hash
--===========================================================================
--TESH.scrollpos=0
--TESH.alwaysfold=0
function InitTrig_Hash()
	udg_Hash = InitHashtableBJ()
end

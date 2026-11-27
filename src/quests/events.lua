--===========================================================================
-- Trigger: Quest onKill
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_onKillActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Number_Total_Quest
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetTriggerUnit()) == udg_Type_Creeps[udg_Quest_Index[GetForLoopIndexA()]] then
			if (udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] >= 1) and (udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] < udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) then
				udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] = udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] + 1
				udg_Kills_Message = "|cffffcc00You killed|r " .. (I2S(udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]]) .. ("/" .. (I2S(udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) .. (" " .. udg_Creep_Name[udg_Quest_Index[GetForLoopIndexA()]]))))
				DisplayTextToForce(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetKillingUnitBJ())), udg_Kills_Message)
				if udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] == udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]] then
					DestroyEffect(udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]])
					AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[GetForLoopIndexA()]], "war3mapImported\\QuestYellow1.mdx")
					udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]] = bj_lastCreatedEffect
					QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetKillingUnitBJ())), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
					QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]], true)
					CreateQuestItemBJ(udg_Quest[udg_Quest_Index[GetForLoopIndexA()]], udg_Quest_DescriptionR_End)
					udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]] = GetLastCreatedQuestItemBJ()
					udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] = udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] + 1
				end
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Quest_onKill()
	gg_trg_Quest_onKill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_onKill, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Quest_onKill, Trig_Quest_onKillActions)
end

--===========================================================================
-- Trigger: OpenGates
--===========================================================================
function Trig_OpenGatesActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetItemTypeId(UnitItemInSlotBJ(GetEnteringUnit(), GetForLoopIndexA())) == FourCC("I019") then
			ModifyGateBJ(bj_GATEOPERATION_OPEN, gg_dest_B004_12312)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_OpenGates()
	gg_trg_OpenGates = CreateTrigger()
	DisableTrigger(gg_trg_OpenGates)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_OpenGates, gg_rct_5lvlinst_enter)
	TriggerAddAction(gg_trg_OpenGates, Trig_OpenGatesActions)
end


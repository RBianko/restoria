--===========================================================================
-- Trigger: Quest 1 wolf
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_1_wolfConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))
end

function Trig_Quest_1_wolfActions()
	udg_Quest_Number = udg_Quest_Index[1]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4872")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4873")
		end
	end
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4877")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
	end
	-- COMPLETE QUEST
end

--===========================================================================
function InitTrig_Quest_1_wolf()
	gg_trg_Quest_1_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_1_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_1_wolf, Condition(Trig_Quest_1_wolfConditions))
	TriggerAddAction(gg_trg_Quest_1_wolf, Trig_Quest_1_wolfActions)
end

--===========================================================================
-- Trigger: Quest 2 wolf
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_2_wolfConditions()
	return ((IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[1]]) == true)
end

function Trig_Quest_2_wolfActions()
	udg_Quest_Number = udg_Quest_Index[2]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4875")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4883")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4955")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_2_wolf()
	gg_trg_Quest_2_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_2_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_2_wolf, Condition(Trig_Quest_2_wolfConditions))
	TriggerAddAction(gg_trg_Quest_2_wolf, Trig_Quest_2_wolfActions)
end

--===========================================================================
-- Trigger: Quest 3 wolf
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_3_wolfConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[2]]) == true)
end

function Trig_Quest_3_wolfActions()
	udg_Quest_Number = udg_Quest_Index[3]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_2841")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4884")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4887")
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[4]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[4]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[4]] = bj_lastCreatedEffect
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4956")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetUnitLoc(GetTriggerUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_3_wolf()
	gg_trg_Quest_3_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_3_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_3_wolf, Condition(Trig_Quest_3_wolfConditions))
	TriggerAddAction(gg_trg_Quest_3_wolf, Trig_Quest_3_wolfActions)
end


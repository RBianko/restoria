-- Trigger: Quest 8 Poison
--
-- By: Felipe Gormadoc
function Trig_Quest_8_PoisonConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (udg_Quest_Part[udg_Quest_Index[7]] >= 1)
end

function Trig_Quest_8_PoisonActions()
	udg_Quest_Number = udg_Quest_Index[8]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Priestess of the Moon|r: Heroes, the |cffffcc00Poisonous spiders|r of Amatista's brood are spreading through the Poisonous Lands. Their webs choke the sacred groves and cut us off from Elune. Kill them and bring me their |cffffcc00Venom Sacs|r.")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			if udg_Quest[udg_Quest_Number] ~= nil then
				DestroyQuest(udg_Quest[udg_Quest_Number])
			end
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Priestess of the Moon|r: You have brought the venom sacs! Elune's light shines a little brighter already. But there are more spiders than I feared. Come back when you are ready to hunt again.")
		-- STATIC
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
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
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
		-- REPEATABLE
		TriggerSleepAction(1.00)
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[8]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[8]] = 0
		udg_Kills_Actual[udg_Quest_Index[8]] = 0
	end
end

function InitTrig_Quest_8_Poison()
	gg_trg_Quest_8_Poison = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_8_Poison, 150.00, gg_unit_h02D_0001)
	TriggerAddCondition(gg_trg_Quest_8_Poison, Condition(Trig_Quest_8_PoisonConditions))
	TriggerAddAction(gg_trg_Quest_8_Poison, Trig_Quest_8_PoisonActions)
end

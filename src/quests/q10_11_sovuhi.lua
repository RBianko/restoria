-- Trigger: Quest 10 Sovuhi Energy
--
-- By: Felipe Gormadoc
function Trig_Quest_10_Sovuhi_EnergyConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1)
end

function Trig_Quest_10_Sovuhi_EnergyActions()
	udg_Quest_Number = udg_Quest_Index[10]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Rilai|r: Heroes, I need your help. The |cffffcc00Sowuh|r of the Magic Grove are full of a strange energy that Noaru's magic left in them, and it drives them to attack. Hunt them and bring me their |cffffcc00Blighted Cores|r so I can study it.")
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
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Rilai|r: These cores still hum with power... Thank you, heroes, the grove is a little calmer now. But the Sowuh are many. Come back when you are ready to hunt again.")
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
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[10]] = 0
		udg_Kills_Actual[udg_Quest_Index[10]] = 0
	end
end

function InitTrig_Quest_10_Sovuhi_Energy()
	gg_trg_Quest_10_Sovuhi_Energy = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_10_Sovuhi_Energy, 150.00, gg_unit_h02C_0245)
	TriggerAddCondition(gg_trg_Quest_10_Sovuhi_Energy, Condition(Trig_Quest_10_Sovuhi_EnergyConditions))
	TriggerAddAction(gg_trg_Quest_10_Sovuhi_Energy, Trig_Quest_10_Sovuhi_EnergyActions)
end

-- Trigger: Quest 11 Sovuhi Rage
--
-- By: Felipe Gormadoc
function Trig_Quest_11_Sovuhi_RageConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1)
end

function Trig_Quest_11_Sovuhi_RageActions()
	udg_Quest_Number = udg_Quest_Index[11]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Garr|r: Greetings, adventurers! The |cffffcc00Wild Owls|r of the Magic Grove have gone mad with rage since Noaru came, and they tear at everything that moves. Hunt them and bring me their |cffffcc00Tainted Feathers|r. I want to know what drives them.")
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
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Garr|r: Fine feathers, and foul ones too! Good work, heroes. The owls will be back, so come again when you are ready for another hunt.")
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
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[11]] = 0
		udg_Kills_Actual[udg_Quest_Index[11]] = 0
	end
end

function InitTrig_Quest_11_Sovuhi_Rage()
	gg_trg_Quest_11_Sovuhi_Rage = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_11_Sovuhi_Rage, 150.00, gg_unit_h005_0030)
	TriggerAddCondition(gg_trg_Quest_11_Sovuhi_Rage, Condition(Trig_Quest_11_Sovuhi_RageConditions))
	TriggerAddAction(gg_trg_Quest_11_Sovuhi_Rage, Trig_Quest_11_Sovuhi_RageActions)
end

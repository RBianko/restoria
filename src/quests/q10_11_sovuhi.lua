--===========================================================================
-- Trigger: Quest 10 Sovuhi Energy
--
-- By: Felipe Gormadoc
--===========================================================================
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
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4944")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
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
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4940")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4945")
		-- STATIC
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4963")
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
		-- REPEATABLE
		TriggerSleepAction(1.00)
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[10]] = 0
		udg_Kills_Actual[udg_Quest_Index[10]] = 0
	end
end

--===========================================================================
function InitTrig_Quest_10_Sovuhi_Energy()
	gg_trg_Quest_10_Sovuhi_Energy = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_10_Sovuhi_Energy, 150.00, gg_unit_h02C_0245)
	TriggerAddCondition(gg_trg_Quest_10_Sovuhi_Energy, Condition(Trig_Quest_10_Sovuhi_EnergyConditions))
	TriggerAddAction(gg_trg_Quest_10_Sovuhi_Energy, Trig_Quest_10_Sovuhi_EnergyActions)
end

--===========================================================================
-- Trigger: Quest 10 Sovuhi Energy Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_10_Sovuhi_Energy_OldFunc002Func002Func002Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[10]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[10] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[10]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[10]], GetEnumUnit(), true)
	end
end

function Trig_Quest_10_Sovuhi_Energy_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1) then
		if (udg_Quest_Part[udg_Quest_Index[10]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[10]]) then
			DestroyEffect(udg_Q_Mark[10])
			udg_Quest_Part[udg_Quest_Index[10]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[10]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[10]] .. "]")), udg_Quest_Description[udg_Quest_Index[10]], udg_Quest_Icon[udg_Quest_Index[10]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[10]])
			udg_Quest_Req[udg_Quest_Index[10]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[10]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[10]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[10]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4937")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[10] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[10]] == 2 then
				DestroyEffect(udg_Q_Mark[10])
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[10]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[10]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[10]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4936")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_10_Sovuhi_Energy_OldFunc002Func002Func002Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 10
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
				TriggerSleepAction(1.00)
				AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
				udg_Q_Mark[8] = bj_lastCreatedEffect
				udg_Quest_Part[udg_Quest_Index[10]] = 0
				udg_Kills_Actual[udg_Quest_Index[10]] = 0
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_10_Sovuhi_Energy_Old()
	gg_trg_Quest_10_Sovuhi_Energy_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_10_Sovuhi_Energy_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_10_Sovuhi_Energy_Old, 150.00, gg_unit_h02C_0245)
	TriggerAddAction(gg_trg_Quest_10_Sovuhi_Energy_Old, Trig_Quest_10_Sovuhi_Energy_OldActions)
end

--===========================================================================
-- Trigger: Quest 11 Sovuhi Rage
--
-- By: Felipe Gormadoc
--===========================================================================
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
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4950")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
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
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4946")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4951")
		-- STATIC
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4964")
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
		-- REPEATABLE
		TriggerSleepAction(1.00)
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
		udg_Quest_Part[udg_Quest_Index[11]] = 0
		udg_Kills_Actual[udg_Quest_Index[11]] = 0
	end
end

--===========================================================================
function InitTrig_Quest_11_Sovuhi_Rage()
	gg_trg_Quest_11_Sovuhi_Rage = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_11_Sovuhi_Rage, 150.00, gg_unit_h005_0030)
	TriggerAddCondition(gg_trg_Quest_11_Sovuhi_Rage, Condition(Trig_Quest_11_Sovuhi_RageConditions))
	TriggerAddAction(gg_trg_Quest_11_Sovuhi_Rage, Trig_Quest_11_Sovuhi_RageActions)
end

--===========================================================================
-- Trigger: Quest 11 Sovuhi Rage Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_11_Sovuhi_Rage_OldFunc002Func002Func002Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[11]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[11] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[11]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[11]], GetEnumUnit(), true)
	end
end

function Trig_Quest_11_Sovuhi_Rage_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] >= 1) then
		if (udg_Quest_Part[udg_Quest_Index[11]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[11]]) then
			DestroyEffect(udg_Q_Mark[11])
			udg_Quest_Part[udg_Quest_Index[11]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[11]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[11]] .. "]")), udg_Quest_Description[udg_Quest_Index[11]], udg_Quest_Icon[udg_Quest_Index[11]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[11]])
			udg_Quest_Req[udg_Quest_Index[11]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[11]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[11]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[11]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4939")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[11] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[11]] == 2 then
				DestroyEffect(udg_Q_Mark[11])
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[11]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[11]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[11]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4938")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_11_Sovuhi_Rage_OldFunc002Func002Func002Func008A)
				if GetRandomInt(1, 100) <= 50 then
					CreateItemLoc(udg_Reward_Item1[udg_Quest_Index[11]], GetUnitLoc(GetTriggerUnit()))
				end
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 11
					udg_TempInt = GetRandomInt(1, 6)
					if udg_TempInt == 1 then
						CreateItemLoc(udg_Reward_Item1[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 2 then
						CreateItemLoc(udg_Reward_Item2[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 3 then
						CreateItemLoc(udg_Reward_Item3[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 4 then
						CreateItemLoc(udg_Reward_Item4[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 5 then
						CreateItemLoc(udg_Reward_Item5[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
					if udg_TempInt == 6 then
						CreateItemLoc(udg_Reward_Item6[udg_Quest_Number], GetRectCenter(GetPlayableMapRect()))
					end
				end
				TriggerSleepAction(1.00)
				AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
				udg_Q_Mark[11] = bj_lastCreatedEffect
				udg_Quest_Part[udg_Quest_Index[11]] = 0
				udg_Kills_Actual[udg_Quest_Index[11]] = 0
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_11_Sovuhi_Rage_Old()
	gg_trg_Quest_11_Sovuhi_Rage_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_11_Sovuhi_Rage_Old)
	TriggerAddAction(gg_trg_Quest_11_Sovuhi_Rage_Old, Trig_Quest_11_Sovuhi_Rage_OldActions)
end


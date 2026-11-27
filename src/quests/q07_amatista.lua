--===========================================================================
-- Trigger: Quest 7 Amatista
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_7_AmatistaConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[6]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02K")) == true)) or (udg_Quest_Part[udg_Quest_Index[7]] >= 1))
end

function Trig_Quest_7_AmatistaActions()
	udg_Quest_Number = udg_Quest_Index[7]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4916")
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02K")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[8]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[udg_Quest_Index[8]] = bj_lastCreatedEffect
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
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4913")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4917")
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[9]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[9]] = bj_lastCreatedEffect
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4960")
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
function InitTrig_Quest_7_Amatista()
	gg_trg_Quest_7_Amatista = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_7_Amatista, 150.00, gg_unit_h02A_0101)
	TriggerAddCondition(gg_trg_Quest_7_Amatista, Condition(Trig_Quest_7_AmatistaConditions))
	TriggerAddAction(gg_trg_Quest_7_Amatista, Trig_Quest_7_AmatistaActions)
end

--===========================================================================
-- Trigger: Quest 7 Amatista Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_7_Amatista_OldFunc001Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[7]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[7] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[7]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[7]], GetEnumUnit(), true)
	end
end

function Trig_Quest_7_Amatista_OldActions()
	if IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true then
		if ((udg_Quest_Part[udg_Quest_Index[7]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[7]])) and ((IsQuestCompleted(udg_Quest[udg_Quest_Index[6]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02K")) == true)) then
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02K")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			udg_Quest_Part[udg_Quest_Index[7]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[7]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[7]] .. "]")), udg_Quest_Description[udg_Quest_Index[7]], udg_Quest_Icon[udg_Quest_Index[7]])
			udg_Quest[udg_Quest_Index[7]] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[7]])
			udg_Quest_Req[udg_Quest_Index[7]] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[7]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[7]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4912")
			DestroyEffect(udg_Q_Mark[7])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[7] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[8])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[8]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[8] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[7]] == 2 then
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[7]] = 3
				DestroyEffect(udg_Q_Mark[7])
				QuestSetCompleted(udg_Quest[udg_Quest_Index[7]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[7]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4911")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_7_Amatista_OldFunc001Func002Func001Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 7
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
			end
		end
	end
end

--===========================================================================
function InitTrig_Quest_7_Amatista_Old()
	gg_trg_Quest_7_Amatista_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_7_Amatista_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_7_Amatista_Old, 150.00, gg_unit_h02A_0101)
	TriggerAddAction(gg_trg_Quest_7_Amatista_Old, Trig_Quest_7_Amatista_OldActions)
end


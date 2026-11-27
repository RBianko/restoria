--===========================================================================
-- Trigger: Quest 9 Noaru prt 1
--===========================================================================
function Trig_Quest_9_Noaru_prt_1Conditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[7]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02J")) == true)) or (udg_Quest_Part[udg_Quest_Index[9]] >= 1))
end

function Trig_Quest_9_Noaru_prt_1Actions()
	udg_Quest_Number = udg_Quest_Index[9]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4933")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02J")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[91]] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[10]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[11]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4929")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 4 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4934")
		DisplayTimedTextToForce(GetPlayersAll(), 120.00, "TRIGSTR_4935")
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4962")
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
function InitTrig_Quest_9_Noaru_prt_1()
	gg_trg_Quest_9_Noaru_prt_1 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_1, 150.00, gg_unit_h02A_0101)
	TriggerAddCondition(gg_trg_Quest_9_Noaru_prt_1, Condition(Trig_Quest_9_Noaru_prt_1Conditions))
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_1, Trig_Quest_9_Noaru_prt_1Actions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 1 Old
--===========================================================================
function Trig_Quest_9_Noaru_prt_1_OldFunc001Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[9]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[9] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[9]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 10
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			AddHeroXPSwapped(R2I(udg_Reward_Exp[udg_Quest_Index[9]] / 10), GetEnumUnit(), true)
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
	end
end

function Trig_Quest_9_Noaru_prt_1_OldActions()
	if IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true then
		if ((udg_Quest_Part[udg_Quest_Index[9]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= 35)) and ((IsQuestCompleted(udg_Quest[udg_Quest_Index[7]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02J")) == true)) then
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02J")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			udg_Quest_Part[udg_Quest_Index[9]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[9]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[9]] .. "]")), udg_Quest_Description[udg_Quest_Index[9]], udg_Quest_Icon[udg_Quest_Index[9]])
			udg_Quest[udg_Quest_Index[9]] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), "TRIGSTR_4927")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[9]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[9]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4928")
			DestroyEffect(udg_Q_Mark[7])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[9]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[9] = bj_lastCreatedEffect
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[91] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[10])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[10]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[10] = bj_lastCreatedEffect
			DestroyEffect(udg_Q_Mark[11])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[11]], "war3mapImported\\QuestYellow0.mdx")
			udg_Q_Mark[11] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[9]] == 4 then
				DisableTrigger(GetTriggeringTrigger())
				DestroyEffect(udg_Q_Mark[9])
				QuestSetCompleted(udg_Quest[udg_Quest_Index[9]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "TRIGSTR_4925")
				DisplayTimedTextToForce(GetPlayersAll(), 120.00, "TRIGSTR_4926")
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_9_Noaru_prt_1_OldFunc001Func002Func001Func008A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 9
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
function InitTrig_Quest_9_Noaru_prt_1_Old()
	gg_trg_Quest_9_Noaru_prt_1_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_9_Noaru_prt_1_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_1_Old, 150.00, gg_unit_h02A_0101)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_1_Old, Trig_Quest_9_Noaru_prt_1_OldActions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 2
--===========================================================================
function Trig_Quest_9_Noaru_prt_2Actions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] == 1) then
		if GetHeroLevel(GetEnteringUnit()) <= 35 then
			DisableTrigger(GetTriggeringTrigger())
			udg_Quest_Part[udg_Quest_Index[9]] = 2
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h009_0164, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[91]] = bj_lastCreatedEffect
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_3928")
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "TRIGSTR_3929")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
		end
	end
end

--===========================================================================
function InitTrig_Quest_9_Noaru_prt_2()
	gg_trg_Quest_9_Noaru_prt_2 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_2, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_2, Trig_Quest_9_Noaru_prt_2Actions)
end

--===========================================================================
-- Trigger: Quest 9 Noaru prt 3
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_9_Noaru_prt_3Actions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] == 2) then
		if GetHeroLevel(GetEnteringUnit()) <= 35 then
			DisableTrigger(GetTriggeringTrigger())
			udg_Quest_Part[udg_Quest_Index[9]] = 3
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_3930")
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "TRIGSTR_3931")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
			udg_Type_Creeps[udg_Quest_Index[9]] = FourCC("n008")
			udg_Kills_Total[udg_Quest_Index[9]] = 1
		end
	end
end

--===========================================================================
function InitTrig_Quest_9_Noaru_prt_3()
	gg_trg_Quest_9_Noaru_prt_3 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_3, 150.00, gg_unit_h009_0164)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_3, Trig_Quest_9_Noaru_prt_3Actions)
end


--===========================================================================
-- Trigger: Quest 4 beorn
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_4_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[3]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02L")) == true)) or (udg_Quest_Part[udg_Quest_Index[4]] >= 1))
end

function Trig_Quest_4_beornActions()
	udg_Quest_Number = udg_Quest_Index[4]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4895")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02L")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4894")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DisableTrigger(gg_trg_Quest_4_beorn_add)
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4957")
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
function InitTrig_Quest_4_beorn()
	gg_trg_Quest_4_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_4_beorn, Condition(Trig_Quest_4_beornConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn, Trig_Quest_4_beornActions)
end

--===========================================================================
-- Trigger: Quest 4 beorn Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_4_beorn_OldFunc001Func002Func001Func008A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[4]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[4] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[4]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[4]], GetEnumUnit(), true)
	end
end

function Trig_Quest_4_beorn_OldActions()
	if IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true then
		if ((udg_Quest_Part[udg_Quest_Index[4]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[4]])) and ((IsQuestCompleted(udg_Quest[udg_Quest_Index[3]]) == true) or (UnitHasItemOfTypeBJ(GetTriggerUnit(), FourCC("I02L")) == true)) then
			UnitRemoveItemSwapped(GetItemOfTypeFromUnitBJ(GetTriggerUnit(), FourCC("I02L")), GetTriggerUnit())
			RemoveItem(GetLastRemovedItem())
			udg_Quest_Part[udg_Quest_Index[4]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[4]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[4]] .. "]")), udg_Quest_Description[udg_Quest_Index[4]], udg_Quest_Icon[udg_Quest_Index[4]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[4]])
			udg_Quest_Req[udg_Quest_Index[4]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[4]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[4]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[4]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4888")
			DestroyEffect(udg_Q_Mark[4])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[4]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[4] = bj_lastCreatedEffect
		else
			if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[4]] == 2) then
				DisableTrigger(GetTriggeringTrigger())
				DisableTrigger(gg_trg_Quest_4_beorn_add)
				udg_Quest_Part[udg_Quest_Index[4]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[4]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[4]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_4_beorn_OldFunc001Func002Func001Func008A)
				DestroyGroup(bj_lastCreatedGroup)
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 4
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
function InitTrig_Quest_4_beorn_Old()
	gg_trg_Quest_4_beorn_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_4_beorn_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn_Old, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_4_beorn_Old, Trig_Quest_4_beorn_OldActions)
end

--===========================================================================
-- Trigger: Quest 4 beorn add
--===========================================================================
function Trig_Quest_4_beorn_addConditions()
	return (udg_Quest_Part[udg_Quest_Index[4]] == 1) and (GetUnitTypeId(GetDyingUnit()) == udg_Type_Creeps[udg_Quest_Index[4]])
end

function Trig_Quest_4_beorn_addActions()
	AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
	TriggerSleepAction(0.10)
	AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
	TriggerSleepAction(0.10)
	AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
	TriggerSleepAction(0.10)
end

--===========================================================================
function InitTrig_Quest_4_beorn_add()
	gg_trg_Quest_4_beorn_add = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_4_beorn_add, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Quest_4_beorn_add, Condition(Trig_Quest_4_beorn_addConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn_add, Trig_Quest_4_beorn_addActions)
end

--===========================================================================
-- Trigger: Quest 5 beorn
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_5_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[4]]) == true)
end

function Trig_Quest_5_beornActions()
	udg_Quest_Number = udg_Quest_Index[5]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4901")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			CreateItemLoc(FourCC("I011"), GetUnitLoc(GetTriggerUnit()))
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4898")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DisableTrigger(gg_trg_Quest_5_beorn_action)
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4958")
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
function InitTrig_Quest_5_beorn()
	gg_trg_Quest_5_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_5_beorn, Condition(Trig_Quest_5_beornConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn, Trig_Quest_5_beornActions)
end

--===========================================================================
-- Trigger: Quest 5 beorn Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_5_beorn_OldFunc002Func002Func002Func010A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[5]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[5] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[5]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[5]], GetEnumUnit(), true)
	end
end

function Trig_Quest_5_beorn_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[4]]) == true) then
		if (udg_Quest_Part[udg_Quest_Index[5]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[5]]) then
			CreateItemLoc(FourCC("I011"), GetUnitLoc(GetTriggerUnit()))
			udg_Quest_Part[udg_Quest_Index[5]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[5]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[5]] .. "]")), udg_Quest_Description[udg_Quest_Index[5]], udg_Quest_Icon[udg_Quest_Index[5]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[5]])
			udg_Quest_Req[udg_Quest_Index[5]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[5]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[5]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[5]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4897")
			DestroyEffect(udg_Q_Mark[4])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[5]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[5] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[5]] == 2 then
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[5]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[5]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[5]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				SetUnitAnimation(gg_unit_h01Q_0026, "spell")
				AddSpecialEffectLocBJ(GetRectCenter(gg_rct_Eidirsgul), "Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl")
				CreateItemLoc(FourCC("I02D"), GetRectCenter(gg_rct_Eidirsgul))
				ResetUnitAnimation(gg_unit_h01Q_0026)
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_5_beorn_OldFunc002Func002Func002Func010A)
				bj_wantDestroyGroup = true
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 5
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
function InitTrig_Quest_5_beorn_Old()
	gg_trg_Quest_5_beorn_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_5_beorn_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn_Old, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_5_beorn_Old, Trig_Quest_5_beorn_OldActions)
end

--===========================================================================
-- Trigger: Quest 5 beorn action
--===========================================================================
function Trig_Quest_5_beorn_actionConditions()
	return (GetSpellAbilityId() == FourCC("A02Q")) and (GetUnitTypeId(GetSpellTargetUnit()) == FourCC("n007"))
end

function Trig_Quest_5_beorn_actionActions()
	if udg_Quest_Part[udg_Quest_Index[5]] == 1 then
		udg_Kills_Actual[udg_Quest_Index[5]] = udg_Kills_Actual[udg_Quest_Index[5]] + 1
		udg_Kills_Message = "|cffffcc00Вы зачаровали|r " .. (I2S(udg_Kills_Actual[udg_Quest_Index[5]]) .. ("/" .. (I2S(udg_Kills_Total[udg_Quest_Index[5]]) .. (" " .. udg_Creep_Name[udg_Quest_Index[5]]))))
		DisplayTextToForce(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetSpellAbilityUnit())), udg_Kills_Message)
		TriggerSleepAction(2.00)
		if udg_Kills_Actual[udg_Quest_Index[5]] >= udg_Kills_Total[udg_Quest_Index[5]] then
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[5]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[5]], "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[5]] = bj_lastCreatedEffect
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetSpellAbilityUnit())), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[5]], true)
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[5]], udg_Quest_DescriptionR_End)
			RemoveItem(GetItemOfTypeFromUnitBJ(GetSpellAbilityUnit(), FourCC("I011")))
			udg_Quest_Req[udg_Quest_Index[5]] = GetLastCreatedQuestItemBJ()
			udg_Quest_Part[udg_Quest_Index[5]] = 2
		end
		KillUnit(GetSpellTargetUnit())
	end
end

--===========================================================================
function InitTrig_Quest_5_beorn_action()
	gg_trg_Quest_5_beorn_action = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_5_beorn_action, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Quest_5_beorn_action, Condition(Trig_Quest_5_beorn_actionConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn_action, Trig_Quest_5_beorn_actionActions)
end

--===========================================================================
-- Trigger: Quest 6 beorn
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_6_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[5]]) == true)
end

function Trig_Quest_6_beornActions()
	udg_Quest_Number = udg_Quest_Index[6]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4908")
			SetUnitAnimation(gg_unit_h01Q_0026, "spell")
			AddSpecialEffectLocBJ(GetRectCenter(gg_rct_Eidirsgul), "Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl")
			CreateItemLoc(FourCC("I02D"), GetRectCenter(gg_rct_Eidirsgul))
			ResetUnitAnimation(gg_unit_h01Q_0026)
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
			DisplayTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetTriggerUnit())), "TRIGSTR_4905")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4909")
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4910")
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
				DisplayTextToForce(YDWEGetForceOfPlayerNull(ConvertedPlayer(GetForLoopIndexA())), "TRIGSTR_4959")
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
function InitTrig_Quest_6_beorn()
	gg_trg_Quest_6_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_6_beorn, Condition(Trig_Quest_6_beornConditions))
	TriggerAddAction(gg_trg_Quest_6_beorn, Trig_Quest_6_beornActions)
end

--===========================================================================
-- Trigger: Quest 6 beorn Old
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Quest_6_beorn_OldFunc002Func002Func001Func012A()
	if ((IsUnitType(GetEnumUnit(), UNIT_TYPE_HERO) == true) and (GetHeroLevel(GetEnumUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[6]])) and (GetHeroLevel(GetEnumUnit()) >= (udg_Quest_Reward_Lvl[6] - 10)) then
		AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Index[6]], GetEnumPlayer(), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Index[6]], GetEnumUnit(), true)
	end
end

function Trig_Quest_6_beorn_OldActions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[5]]) == true) then
		if (udg_Quest_Part[udg_Quest_Index[6]] == 0) and (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Index[6]]) then
			udg_Quest_Part[udg_Quest_Index[6]] = 1
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Index[6]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[6]] .. "]")), udg_Quest_Description[udg_Quest_Index[6]], udg_Quest_Icon[udg_Quest_Index[6]])
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Index[6]])
			udg_Quest_Req[udg_Quest_Index[6]] = GetLastCreatedQuestItemBJ()
			udg_Quest[udg_Quest_Index[6]] = GetLastCreatedQuestBJ()
			QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Index[6]] .. (" [" .. (udg_Quest_Dif[udg_Quest_Index[6]] .. "]")))))
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "TRIGSTR_4904")
			DestroyEffect(udg_Q_Mark[5])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[6]], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[6] = bj_lastCreatedEffect
		else
			if udg_Quest_Part[udg_Quest_Index[6]] == 2 then
				DisableTrigger(GetTriggeringTrigger())
				udg_Quest_Part[udg_Quest_Index[6]] = 3
				QuestSetCompleted(udg_Quest[udg_Quest_Index[6]], true)
				QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[6]], true)
				QuestMessageBJ(YDWEGetPlayersAlliesNull(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
				SetUnitAnimation(gg_unit_h01Q_0026, "spell")
				ResetUnitAnimation(gg_unit_h01Q_0026)
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4902")
				QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "TRIGSTR_4903")
				DestroyEffect(udg_Q_Mark[6])
				if udg_Quest_Part[udg_Quest_Index[7]] == 0 then
					DestroyEffect(udg_Q_Mark[7])
					AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
					udg_Q_Mark[7] = bj_lastCreatedEffect
				end
				ForGroupBJ(YDWEGetUnitsInRectMatchingNull(GetPlayableMapRect(), nil), Trig_Quest_6_beorn_OldFunc002Func002Func001Func012A)
				DestroyGroup(bj_lastCreatedGroup)
				if GetRandomInt(1, 100) <= 70 then
					udg_Quest_Number = 6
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
function InitTrig_Quest_6_beorn_Old()
	gg_trg_Quest_6_beorn_Old = CreateTrigger()
	DisableTrigger(gg_trg_Quest_6_beorn_Old)
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn_Old, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_6_beorn_Old, Trig_Quest_6_beorn_OldActions)
end


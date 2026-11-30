-- Trigger: Quest 4 beorn
--
-- By: Felipe Gormadoc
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
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: Strange beasts have come to these woods, and they attack everything they see. I must know what they are. Kill the young ones, the |cffffcc00Beorns|r, and bring me their |cFFC22700blood|r.")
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
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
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
	end
end

function InitTrig_Quest_4_beorn()
	gg_trg_Quest_4_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_4_beorn, Condition(Trig_Quest_4_beornConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn, Trig_Quest_4_beornActions)
end

-- Trigger: Quest 4 beorn add
function Trig_Quest_4_beorn_addConditions()
	return (udg_Quest_Part[udg_Quest_Index[4]] == 1) and (GetUnitTypeId(GetDyingUnit()) == udg_Type_Creeps[udg_Quest_Index[4]])
end

function Trig_Quest_4_beorn_addActions()
	DestroyEffect(AddSpecialEffectTarget("Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl", GetDyingUnit(), "chest"))
	TriggerSleepAction(0.10)
	DestroyEffect(AddSpecialEffectTarget("Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl", GetDyingUnit(), "chest"))
	TriggerSleepAction(0.10)
	DestroyEffect(AddSpecialEffectTarget("Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl", GetDyingUnit(), "chest"))
	TriggerSleepAction(0.10)
end

function InitTrig_Quest_4_beorn_add()
	gg_trg_Quest_4_beorn_add = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_4_beorn_add, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Quest_4_beorn_add, Condition(Trig_Quest_4_beorn_addConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn_add, Trig_Quest_4_beorn_addActions)
end

-- Trigger: Quest 5 beorn
--
-- By: Felipe Gormadoc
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
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: This cannot be! This is the blood of night elves, twisted into beasts. Take this |cffffcc00Wand of Healing|r and use it on three |cffffcc00Evil beorns|r. Perhaps they can still be saved.")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			CreateItem(FourCC("I011"), GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			-- STATIC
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
		DisableTrigger(gg_trg_Quest_5_beorn_action)
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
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
	end
end

function InitTrig_Quest_5_beorn()
	gg_trg_Quest_5_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_5_beorn, Condition(Trig_Quest_5_beornConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn, Trig_Quest_5_beornActions)
end

-- Trigger: Quest 5 beorn action
function Trig_Quest_5_beorn_actionConditions()
	return (GetSpellAbilityId() == FourCC("A02Q")) and (GetUnitTypeId(GetSpellTargetUnit()) == FourCC("n007"))
end

function Trig_Quest_5_beorn_actionActions()
	local quest = udg_Quest_Index[5]
	local caster = GetSpellAbilityUnit()
	local target = GetSpellTargetUnit()
	if udg_Quest_Part[quest] ~= 1 then
		return
	end
	udg_Kills_Actual[quest] = udg_Kills_Actual[quest] + 1
	udg_Kills_Message = "|cffffcc00You enchanted|r " .. I2S(udg_Kills_Actual[quest]) .. "/" .. I2S(udg_Kills_Total[quest]) .. " " .. udg_Creep_Name[quest]
	local allies = CreateForce()
	ForceEnumAllies(allies, GetOwningPlayer(caster), nil)
	DisplayTextToForce(allies, udg_Kills_Message)
	TriggerSleepAction(2.00)
	-- Another cast may have completed the quest during the wait.
	if udg_Quest_Part[quest] == 1 and udg_Kills_Actual[quest] >= udg_Kills_Total[quest] then
		DestroyEffect(udg_Q_Mark[quest])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[quest], "war3mapImported\\QuestYellow1.mdx")
		udg_Q_Mark[quest] = bj_lastCreatedEffect
		QuestMessageBJ(allies, bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
		QuestItemSetCompleted(udg_Quest_Req[quest], true)
		CreateQuestItemBJ(udg_Quest[quest], udg_Quest_DescriptionR_End)
		RemoveItem(GetItemOfTypeFromUnitBJ(caster, FourCC("I011")))
		udg_Quest_Req[quest] = GetLastCreatedQuestItemBJ()
		udg_Quest_Part[quest] = 2
	end
	DestroyForce(allies)
	KillUnit(target)
end

function InitTrig_Quest_5_beorn_action()
	gg_trg_Quest_5_beorn_action = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_5_beorn_action, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Quest_5_beorn_action, Condition(Trig_Quest_5_beorn_actionConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn_action, Trig_Quest_5_beorn_actionActions)
end

-- Trigger: Quest 6 beorn
--
-- By: Felipe Gormadoc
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
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: The wand does not work... I feared as much. My eagles have seen a huge beorn deep in the forest. I think it is the beast of the old legends, returned: |cffffcc00Bernaoz|r. Take my rune, find him and kill him.")
			SetUnitAnimation(gg_unit_h01Q_0026, "spell")
			DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl", GetRectCenterX(gg_rct_Eidirsgul), GetRectCenterY(gg_rct_Eidirsgul)))
			CreateItem(FourCC("I02D"), GetRectCenterX(gg_rct_Eidirsgul), GetRectCenterY(gg_rct_Eidirsgul))
			ResetUnitAnimation(gg_unit_h01Q_0026)
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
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
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "|cffffcc00Eydirsgul|r: Bernaoz is dead? I never doubted you. But a beast like him does not wake without a reason. More and more evil is stirring in our world, and someone has to find out what is behind it. Or who.")
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "|cffffcc00Eydirsgul|r: Take the portal to |cFF77BBFFMiddlestone|r, find the |cffffcc00King|r and tell him what you have seen here. In his castle you will also find |cffffcc00mentors|r who can teach you new abilities.")
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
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
	end
end

function InitTrig_Quest_6_beorn()
	gg_trg_Quest_6_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_6_beorn, Condition(Trig_Quest_6_beornConditions))
	TriggerAddAction(gg_trg_Quest_6_beorn, Trig_Quest_6_beornActions)
end

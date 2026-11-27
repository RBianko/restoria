--===========================================================================
-- Trigger: Setup System
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Setup_SystemActions()
	-- total number of existing quests using this system.
	udg_Number_Total_Quest = 11
	-- put here the message that is displayed to the player when he gets a new quest.
	udg_New_Quest_Message = "|cffffcc00New Quest|r"
	-- put here the message that is displayed to the player when he kill all the required monsters.
	udg_Complete_Quest_Message = "|cFF999999Come back for you reward.|r"
	-- put here the message that is displayed to the player when he complete the mission and get your reward.
	udg_End_Quest_Message = "|cff00ff00Quest completed!|r"
	udg_Quest_DescriptionR_End = "Come back for reward."
	-- don't mess
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Number_Total_Quest
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_Quest_Index[GetForLoopIndexA()] = 100 * GetForLoopIndexA()
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	ConditionalTriggerExecute(gg_trg_Setup_Quests_1_to_10)
	ConditionalTriggerExecute(gg_trg_Setup_Quests_11_to_20)
	ConditionalTriggerExecute(gg_trg_Setup_Quests_QMarks)
end

--===========================================================================
function InitTrig_Setup_System()
	gg_trg_Setup_System = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Setup_System, 2.00)
	TriggerAddAction(gg_trg_Setup_System, Trig_Setup_SystemActions)
end

--===========================================================================
-- Trigger: Setup Quests QMarks
--===========================================================================
function Trig_Setup_Quests_QMarksActions()
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02I_0246, "war3mapImported\\QuestYellow0.mdx")
	udg_Q_Mark[udg_Quest_Index[1]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[4]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02A_0101, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02D_0001, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[8]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02C_0245, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[10]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h005_0030, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[11]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02B_0480, "war3mapImported\\QuestYellow0_Portrait.mdx")
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h029_0757, "war3mapImported\\QuestYellow0_Portrait.mdx")
end

--===========================================================================
function InitTrig_Setup_Quests_QMarks()
	gg_trg_Setup_Quests_QMarks = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_QMarks)
	TriggerAddAction(gg_trg_Setup_Quests_QMarks, Trig_Setup_Quests_QMarksActions)
end

--===========================================================================
-- Trigger: Setup Quests 1 to 10
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Setup_Quests_1_to_10Actions()
	-- ---------------------------------------------- Quest 1 --------------------------------------------------
	udg_Quest_Number = 1
	-- choose the item that represents the quest in NPC.
	-- insert here the quest name.
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	-- put here the description that will appear in the menu of quests.
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF4FAD00Part 1|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Forest wolves|r."
	-- put here the path of the icon that will be used in the quest within the f9 menu.
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	-- insert here the name that will appear on the creep count.
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Forest wolves|r"
	-- Objective Options
	-- define the kind of creep who should be killed.
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n001")
	-- and here the amount.
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	-- Reward Options
	-- the amount of reward in gold
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 100
	-- the amount of reward in Lumber
	udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]] = 0
	-- the amount of reward in Experience.
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 100
	-- Reward Items Options
	-- items will reward this quest?
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = false
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	-- if the items they possess loads set here.
	-- if you have no loads, leave the value at 0.
	udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]] = 0
	-- ---------------------------------------------- Quest 2 --------------------------------------------------
	udg_Quest_Number = 2
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFFF9040Part 2|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Old wolves|r."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Old wolves|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n005")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 2 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 150
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 150
	-- ---------------------------------------------- Quest 3 --------------------------------------------------
	udg_Quest_Number = 3
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Wolfern|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Wolfern|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n004")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 150
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00C")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00D")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I008")
	-- ---------------------------------------------- Quest 4 --------------------------------------------------
	udg_Quest_Number = 4
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF4FAD00Part 1|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Get |cFFC22700blood of|r |cffffcc00Beorn|r."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Beorns|r |cFF999999(blood)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n009")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 250
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00K")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00I")
	-- ---------------------------------------------- Quest 5 --------------------------------------------------
	udg_Quest_Number = 5
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFFF9040Part 2|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Enchant 3 |cffffcc00Evil beorns|r."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Beorns|r |cFF999999(tried to enchant)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = GetUnitTypeId(nil)
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 3
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 350
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00A")
	-- ---------------------------------------------- Quest 6 --------------------------------------------------
	udg_Quest_Number = 6
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5-10th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill: |cffffcc00Bernaoz|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Bernaoz|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00G")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 250
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00K")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I015")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01L")
	udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]] = FourCC("I02C")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01P")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01P")
	-- ---------------------------------------------- Quest 7 --------------------------------------------------
	udg_Quest_Number = 7
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02A_0101
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 30
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Spider Queen"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (10th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cFF4D4464Amatista|r |Cff999999Black Queen|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNSpider.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFF4D4464Amatista|r |Cff999999Black Queen|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00E")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 550
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 1550
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00J")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00L")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01O")
	udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]] = FourCC("I00L")
	-- ---------------------------------------------- Quest 8 --------------------------------------------------
	udg_Quest_Number = 8
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02D_0001
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 30
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Spiders venom"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF999999Repeatable|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cFFffcc00Poisonous spiders|r, and get their venom."
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNCorrosiveBreath.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFFffcc00Poisonous spiders|r |cFF999999(Venom Sacs)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00D")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 3 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 450
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 1200
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02E")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02F")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01M")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01N")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I020")
	-- ---------------------------------------------- Quest 9 --------------------------------------------------
	udg_Quest_Number = 9
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02A_0101
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 40
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Battle plans"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Set items|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Talk to Eydirsgul"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNScout.blp"
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 1100
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 5500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02B")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02M")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I028")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I027")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02O")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I021")
	-- ---------------------------------------------- Quest 10 --------------------------------------------------
	udg_Quest_Number = 10
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02C_0245
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 35
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Mystery energy"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF999999Repeatable|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill: |cffffcc00Sowuh|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Sowuh|r |cFF999999(Blighted Core)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n006")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 650
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 2500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01S")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02R")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02T")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02V")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01T")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I025")
end

--===========================================================================
function InitTrig_Setup_Quests_1_to_10()
	gg_trg_Setup_Quests_1_to_10 = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_1_to_10)
	TriggerAddAction(gg_trg_Setup_Quests_1_to_10, Trig_Setup_Quests_1_to_10Actions)
end

--===========================================================================
-- Trigger: Setup Quests 11 to 20
--
-- By: Felipe Gormadoc
--===========================================================================
function Trig_Setup_Quests_11_to_20Actions()
	-- ---------------------------------------------- Quest 11 --------------------------------------------------
	udg_Quest_Number = 11
	-- choose the item that represents the quest in NPC.
	-- insert here the quest name.
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h005_0030
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 35
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Mystery rage"
	-- put here the description that will appear in the menu of quests.
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF999999Repeatable|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill: |cFFffcc00Wild Owls|r"
	-- put here the path of the icon that will be used in the quest within the f9 menu.
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp"
	-- insert here the name that will appear on the creep count.
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFFffcc00Wild Owls|r |cFF999999(Tainted Feathers)|r"
	-- Objective Options
	-- define the kind of creep who should be killed.
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n003")
	-- and here the amount.
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 8 + udg_PlayersCount
	-- Reward Options
	-- the amount of reward in gold
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 650
	-- the amount of reward in Lumber
	udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]] = 0
	-- the amount of reward in Experience.
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 2500
	-- Reward Items Options
	-- items will reward this quest?
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I022")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01A")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02W")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02Q")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02X")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02S")
	-- if the items they possess loads set here.
	-- if you have no loads, leave the value at 0.
	udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]] = 0
end

--===========================================================================
function InitTrig_Setup_Quests_11_to_20()
	gg_trg_Setup_Quests_11_to_20 = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_11_to_20)
	TriggerAddAction(gg_trg_Setup_Quests_11_to_20, Trig_Setup_Quests_11_to_20Actions)
end


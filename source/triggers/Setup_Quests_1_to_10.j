function Trig_Setup_Quests_1_to_10Actions takes nothing returns nothing
    // ---------------------------------------------- Quest 1 --------------------------------------------------
    set udg_Quest_Number=1
    // choose the item that represents the quest in NPC.
    // insert here the quest name.
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02I_0246
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=20
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Wolves"
    // put here the description that will appear in the menu of quests.
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFF4FAD00Part 1|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill |cffffcc00Forest wolves|r."
    // put here the path of the icon that will be used in the quest within the f9 menu.
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
    // insert here the name that will appear on the creep count.
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Forest wolves|r"
    // Objective Options
    // define the kind of creep who should be killed.
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n001'
    // and here the amount.
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=( 5 + udg_PlayersCount )
    // Reward Options
    // the amount of reward in gold
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=100
    // the amount of reward in Lumber
    set udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]]=0
    // the amount of reward in Experience.
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=100
    // Reward Items Options
    // items will reward this quest?
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=false
    // Choose a maximum of 6 items for the quest reward.
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]=GetItemTypeId(null)
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]=GetItemTypeId(null)
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]=GetItemTypeId(null)
    set udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]]=GetItemTypeId(null)
    set udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]]=GetItemTypeId(null)
    set udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]]=GetItemTypeId(null)
    // if the items they possess loads set here.
    // if you have no loads, leave the value at 0.
    set udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]]=0
    // ---------------------------------------------- Quest 2 --------------------------------------------------
    set udg_Quest_Number=2
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02I_0246
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=20
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Wolves"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFFFF9040Part 2|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill |cffffcc00Old wolves|r."
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Old wolves|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n005'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=( 2 + udg_PlayersCount )
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=150
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=150
    // ---------------------------------------------- Quest 3 --------------------------------------------------
    set udg_Quest_Number=3
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=20
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02I_0246
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Wolves"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFFC22700Raid|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill |cffffcc00Wolfern|r"
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Wolfern|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n004'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=1
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=150
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=200
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I00C'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I00D'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I008'
    // ---------------------------------------------- Quest 4 --------------------------------------------------
    set udg_Quest_Number=4
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h01Q_0026
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=20
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Wild Forest"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFF4FAD00Part 1|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Get |cFFC22700blood of|r |cffffcc00Beorn|r."
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Beorns|r |cFF999999(blood)|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n009'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=( 5 + udg_PlayersCount )
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=200
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=250
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I00K'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I00I'
    // ---------------------------------------------- Quest 5 --------------------------------------------------
    set udg_Quest_Number=5
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h01Q_0026
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=20
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Wild Forest"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFFFF9040Part 2|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Enchant 3 |cffffcc00Evil beorns|r."
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Beorns|r |cFF999999(tried to enchant)|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]=GetUnitTypeId(null)
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=3
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=200
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=350
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I00A'
    // ---------------------------------------------- Quest 6 --------------------------------------------------
    set udg_Quest_Number=6
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h01Q_0026
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=20
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Wild Forest"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5-10th Level)|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFFC22700Raid|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill: |cffffcc00Bernaoz|r"
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Bernaoz|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n00G'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=1
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=250
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=500
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I00K'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I015'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I01L'
    set udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]]='I02C'
    set udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]]='I01P'
    set udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]]='I01P'
    // ---------------------------------------------- Quest 7 --------------------------------------------------
    set udg_Quest_Number=7
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02A_0101
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=30
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Spider Queen"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (10th Level)|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFFC22700Raid|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill |cFF4D4464Amatista|r |Cff999999Black Queen|r"
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNSpider.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cFF4D4464Amatista|r |Cff999999Black Queen|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n00E'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=1
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=550
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=1550
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I00J'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I00L'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I01O'
    set udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]]='I00L'
    // ---------------------------------------------- Quest 8 --------------------------------------------------
    set udg_Quest_Number=8
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02D_0001
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=30
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Spiders venom"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFF999999Repeatable|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill |cFFffcc00Poisonous spiders|r, and get their venom."
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNCorrosiveBreath.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cFFffcc00Poisonous spiders|r |cFF999999(Venom Sacs)|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n00D'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=( 3 + udg_PlayersCount )
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=450
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=1200
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I02E'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I02F'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I01M'
    set udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]]='I01N'
    set udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]]='I020'
    // ---------------------------------------------- Quest 9 --------------------------------------------------
    set udg_Quest_Number=9
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02A_0101
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=40
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Battle plans"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Set items|r" )
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Talk to Eydirsgul"
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFFC22700Raid|r"
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNScout.blp"
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=1100
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=5500
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I02B'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I02M'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I028'
    set udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]]='I027'
    set udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]]='I02O'
    set udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]]='I021'
    // ---------------------------------------------- Quest 10 --------------------------------------------------
    set udg_Quest_Number=10
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h02C_0245
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=35
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Mystery energy"
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFF999999Repeatable|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill: |cffffcc00Sowuh|r"
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp"
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cffffcc00Sowuh|r |cFF999999(Blighted Core)|r"
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n006'
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=( 5 + udg_PlayersCount )
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=650
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=2500
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    // Choose a maximum of 6 items for the quest reward.
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I01S'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I02R'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I02T'
    set udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]]='I02V'
    set udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]]='I01T'
    set udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]]='I025'
endfunction

function InitTrig_Setup_Quests_1_to_10 takes nothing returns nothing
    set gg_trg_Setup_Quests_1_to_10=CreateTrigger()
    call DisableTrigger(gg_trg_Setup_Quests_1_to_10)
    call TriggerAddAction(gg_trg_Setup_Quests_1_to_10, function Trig_Setup_Quests_1_to_10Actions)
endfunction

function Trig_Setup_Quests_11_to_20Actions takes nothing returns nothing
    // ---------------------------------------------- Quest 11 --------------------------------------------------
    set udg_Quest_Number=11
    // choose the item that represents the quest in NPC.
    // insert here the quest name.
    set udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]]=gg_unit_h005_0030
    set udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]]=35
    set udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]]="Mystery rage"
    // put here the description that will appear in the menu of quests.
    set udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]]=( "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Recepies|r" )
    set udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]]="|cFF999999Repeatable|r"
    set udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]]="Kill: |cFFffcc00Wild Owls|r"
    // put here the path of the icon that will be used in the quest within the f9 menu.
    set udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]]="ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp"
    // insert here the name that will appear on the creep count.
    set udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]]="|cFFffcc00Wild Owls|r |cFF999999(Tainted Feathers)|r"
    // Objective Options
    // define the kind of creep who should be killed.
    set udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]]='n003'
    // and here the amount.
    set udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]]=( 8 + udg_PlayersCount )
    // Reward Options
    // the amount of reward in gold
    set udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]]=650
    // the amount of reward in Lumber
    set udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]]=0
    // the amount of reward in Experience.
    set udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]]=2500
    // Reward Items Options
    // items will reward this quest?
    set udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]]=true
    // Choose a maximum of 6 items for the quest reward.
    set udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]]='I022'
    set udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]]='I01A'
    set udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]]='I02W'
    set udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]]='I02Q'
    set udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]]='I02X'
    set udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]]='I02S'
    // if the items they possess loads set here.
    // if you have no loads, leave the value at 0.
    set udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]]=0
    set udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]]=0
endfunction

function InitTrig_Setup_Quests_11_to_20 takes nothing returns nothing
    set gg_trg_Setup_Quests_11_to_20=CreateTrigger()
    call DisableTrigger(gg_trg_Setup_Quests_11_to_20)
    call TriggerAddAction(gg_trg_Setup_Quests_11_to_20, function Trig_Setup_Quests_11_to_20Actions)
endfunction

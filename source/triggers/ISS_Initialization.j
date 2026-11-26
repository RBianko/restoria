function Trig_ISS_InitializationActions takes nothing returns nothing
    set udg_No_Ability='AUan'
    call InitHashtableBJ()
    set udg_ISS_Hashtable=bj_lastCreatedHashtable
    set udg_No_Ability=0
    // BANDITS
    set udg_ISS_Param_Tooltip='A04Z'
    set udg_ISS_Param_Buff_Array[0]='B01I'
    set udg_ISS_Param_Buff_Array[1]='B01K'
    set udg_ISS_Param_Buff_Array[2]='B01J'
    set udg_ISS_Param_Ability_Array[0]=udg_No_Ability
    set udg_ISS_Param_Ability_Array[1]='A02V'
    set udg_ISS_Param_Ability_Array[2]='A03L'
    set udg_ISS_Param_Ability_Number=2
    set udg_ISS_Param_Item_Type_Array[0]='I027'
    set udg_ISS_Param_Item_Type_Array[1]='I028'
    set udg_ISS_Param_Item_Type_Array[2]='I026'
    set udg_ISS_Param_Item_Type_Number=2
    call TriggerExecute(udg_ISS_Trigger_Create_Set)
    // SAGES
    set udg_ISS_Param_Tooltip='A02G'
    set udg_ISS_Param_Buff_Array[0]='B01L'
    set udg_ISS_Param_Buff_Array[1]='B01M'
    set udg_ISS_Param_Buff_Array[2]='B01N'
    set udg_ISS_Param_Ability_Array[0]=udg_No_Ability
    set udg_ISS_Param_Ability_Array[1]='A00G'
    set udg_ISS_Param_Ability_Array[2]='A00L'
    set udg_ISS_Param_Ability_Number=2
    set udg_ISS_Param_Item_Type_Array[0]='I02M'
    set udg_ISS_Param_Item_Type_Array[1]='I02N'
    set udg_ISS_Param_Item_Type_Array[2]='I02O'
    set udg_ISS_Param_Item_Type_Number=2
    call TriggerExecute(udg_ISS_Trigger_Create_Set)
    // WARLORDS
    set udg_ISS_Param_Tooltip='A054'
    set udg_ISS_Param_Buff_Array[0]='B01H'
    set udg_ISS_Param_Buff_Array[1]='B01P'
    set udg_ISS_Param_Buff_Array[2]='B01O'
    set udg_ISS_Param_Ability_Array[0]=udg_No_Ability
    set udg_ISS_Param_Ability_Array[1]='A00X'
    set udg_ISS_Param_Ability_Array[2]='A03R'
    set udg_ISS_Param_Ability_Number=2
    set udg_ISS_Param_Item_Type_Array[0]='I01E'
    set udg_ISS_Param_Item_Type_Array[1]='I02B'
    set udg_ISS_Param_Item_Type_Array[2]='I021'
    set udg_ISS_Param_Item_Type_Number=2
    call TriggerExecute(udg_ISS_Trigger_Create_Set)
    // HUNTRESS
    set udg_ISS_Param_Tooltip='A058'
    set udg_ISS_Param_Buff_Array[0]='B01Q'
    set udg_ISS_Param_Buff_Array[1]='B01R'
    set udg_ISS_Param_Buff_Array[2]='B01S'
    set udg_ISS_Param_Ability_Array[0]=udg_No_Ability
    set udg_ISS_Param_Ability_Array[1]='A02V'
    set udg_ISS_Param_Ability_Array[2]='A05C'
    set udg_ISS_Param_Ability_Number=2
    set udg_ISS_Param_Item_Type_Array[0]='I01Q'
    set udg_ISS_Param_Item_Type_Array[1]='I024'
    set udg_ISS_Param_Item_Type_Array[2]='I01R'
    set udg_ISS_Param_Item_Type_Number=2
    call TriggerExecute(udg_ISS_Trigger_Create_Set)
endfunction

function InitTrig_ISS_Initialization takes nothing returns nothing
    set gg_trg_ISS_Initialization=CreateTrigger()
    call TriggerAddAction(gg_trg_ISS_Initialization, function Trig_ISS_InitializationActions)
endfunction

function InitTrig_ISS_System takes nothing returns nothing
    local trigger t1= CreateTrigger()
    local trigger t2= CreateTrigger()
    local integer index= 0
    local player p
    
    set udg_ISS_Param_Index=0
    
    call TriggerAddCondition(t1, Filter(function ISS_Add_Stack))
    call TriggerAddCondition(t2, Filter(function ISS_Remove_Stack))
    
    loop
        exitwhen index == bj_MAX_PLAYER_SLOTS
        set p=Player(index)
        call TriggerRegisterPlayerUnitEvent(t1, p, EVENT_PLAYER_UNIT_PICKUP_ITEM, null)
        call TriggerRegisterPlayerUnitEvent(t2, p, EVENT_PLAYER_UNIT_DROP_ITEM, null)
        set index=index + 1
    endloop
    
    set udg_ISS_Trigger_Create_Set=CreateTrigger()
    call TriggerAddCondition(udg_ISS_Trigger_Create_Set, Filter(function ISS_Create_Set))
    call TriggerAddAction(udg_ISS_Trigger_Create_Set, function ISS_Create_Set)
endfunction

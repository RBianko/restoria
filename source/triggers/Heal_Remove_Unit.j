function Trig_Heal_Remove_UnitConditions takes nothing returns boolean
    return ( ( udg_heal_inSys[udg_UDex] == true ) )
endfunction

function Trig_Heal_Remove_UnitActions takes nothing returns nothing
    set udg_heal_inSys[udg_UDex]=false
    set udg_heal_count=( udg_heal_count - 1 )
    set udg_heal_indices[udg_heal_indexRef[udg_UDex]]=udg_heal_indices[udg_heal_count]
    set udg_heal_indexRef[udg_heal_indices[udg_heal_count]]=udg_heal_indexRef[udg_UDex]
    if ( ( udg_heal_count == 0 ) ) then
        call DisableTrigger(gg_trg_Heal_Check_Loop)
    else
    endif
endfunction

function InitTrig_Heal_Remove_Unit takes nothing returns nothing
    set gg_trg_Heal_Remove_Unit=CreateTrigger()
    call TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 0.50)
    call TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 1.00)
    call TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 3.00)
    call TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_UnitIndexEvent", EQUAL, 2.00)
    call TriggerAddCondition(gg_trg_Heal_Remove_Unit, Condition(function Trig_Heal_Remove_UnitConditions))
    call TriggerAddAction(gg_trg_Heal_Remove_Unit, function Trig_Heal_Remove_UnitActions)
endfunction

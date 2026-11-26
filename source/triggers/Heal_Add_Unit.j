function Trig_Heal_Add_UnitConditions takes nothing returns boolean
    return ( ( udg_heal_inSys[udg_UDex] == false ) and ( IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_MECHANICAL) == false ) and ( IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_MECHANICAL) == false ) and ( GetUnitDefaultMoveSpeed(udg_UDexUnits[udg_UDex]) != 0.00 ) )
endfunction

function Trig_Heal_Add_UnitActions takes nothing returns nothing
    if GetUnitAbilityLevel(udg_UDexUnits[udg_UDex], 'Aloc') > 0 then
    return
    endif
    set udg_heal_inSys[udg_UDex]=true
    set udg_heal_indices[udg_heal_count]=udg_UDex
    set udg_heal_indexRef[udg_UDex]=udg_heal_count
    set udg_heal_lastLife[udg_UDex]=GetUnitStateSwap(UNIT_STATE_LIFE, udg_UDexUnits[udg_UDex])
    set udg_regen_timeleft[udg_UDex]=udg_REGEN_EVENT_INTERVAL
    set udg_heal_count=( udg_heal_count + 1 )
    if ( ( udg_heal_count == 1 ) ) then
        call EnableTrigger(gg_trg_Heal_Check_Loop)
    else
    endif
endfunction

function InitTrig_Heal_Add_Unit takes nothing returns nothing
    set gg_trg_Heal_Add_Unit=CreateTrigger()
    call TriggerRegisterVariableEvent(gg_trg_Heal_Add_Unit, "udg_UnitIndexEvent", EQUAL, 1.00)
    call TriggerRegisterVariableEvent(gg_trg_Heal_Add_Unit, "udg_DeathEvent", EQUAL, 2.00)
    call TriggerAddCondition(gg_trg_Heal_Add_Unit, Condition(function Trig_Heal_Add_UnitConditions))
    call TriggerAddAction(gg_trg_Heal_Add_Unit, function Trig_Heal_Add_UnitActions)
endfunction

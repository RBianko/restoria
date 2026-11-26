function Trig_onHealPowerConditions takes nothing returns boolean
    return ( ( LoadReal(YDHT, GetItemTypeId(GetManipulatedItem()), 0x8AD50ED0) > 0.00 ) )
endfunction

function Trig_onHealPowerActions takes nothing returns nothing
    local integer ydl_localvar_step= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
 set ydl_localvar_step=ydl_localvar_step + 3
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
 call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
    call YDTRIGGER_SET_unit(YDLOC , GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step , 0xC303079D , GetTriggerUnit())
    call SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF, GetItemTypeId(GetManipulatedItem()))
    call SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D, LoadReal(YDHT, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF), 0x8AD50ED0))
    call SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0))
    if ( ( ( EVENT_PLAYER_UNIT_PICKUP_ITEM == GetTriggerEventId() ) == true ) ) then
        call SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0, ( ( LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) ) + ( LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D) ) ))
    else
        call SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0, ( ( LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) ) - ( LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D) ) ))
    endif
    call FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
endfunction

function InitTrig_onHealPower takes nothing returns nothing
    set gg_trg_onHealPower=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_onHealPower, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_onHealPower, EVENT_PLAYER_UNIT_DROP_ITEM)
    call TriggerAddCondition(gg_trg_onHealPower, Condition(function Trig_onHealPowerConditions))
    call TriggerAddAction(gg_trg_onHealPower, function Trig_onHealPowerActions)
endfunction

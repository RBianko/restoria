function Trig_AzusConditions takes nothing returns boolean
    return ( ( GetItemTypeId(GetManipulatedItem()) == 'I00E' ) )
endfunction

function Trig_AzusActions takes nothing returns nothing
    set udg_AzusBuff=true
    call DisplayTextToForce(GetPlayersAll(), "TRIGSTR_2628")
endfunction

function InitTrig_Azus takes nothing returns nothing
    set gg_trg_Azus=CreateTrigger()
    call TriggerRegisterUnitEvent(gg_trg_Azus, gg_unit_h01P_0028, EVENT_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Azus, Condition(function Trig_AzusConditions))
    call TriggerAddAction(gg_trg_Azus, function Trig_AzusActions)
endfunction

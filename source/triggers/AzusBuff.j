function Trig_AzusBuffConditions takes nothing returns boolean
    return ( ( GetItemTypeId(GetManipulatedItem()) == 'I005' ) )
endfunction

function Trig_AzusBuffActions takes nothing returns nothing
    if ( ( udg_AzusBuff == true ) and ( RectContainsUnit(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_h01P_0028), 300.00, 300.00), GetManipulatingUnit()) == true ) ) then
        call IssueTargetOrder(gg_unit_h01P_0028, "innerfire", GetTriggerUnit())
    else
    endif
endfunction

function InitTrig_AzusBuff takes nothing returns nothing
    set gg_trg_AzusBuff=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_AzusBuff, EVENT_PLAYER_UNIT_USE_ITEM)
    call TriggerAddCondition(gg_trg_AzusBuff, Condition(function Trig_AzusBuffConditions))
    call TriggerAddAction(gg_trg_AzusBuff, function Trig_AzusBuffActions)
endfunction

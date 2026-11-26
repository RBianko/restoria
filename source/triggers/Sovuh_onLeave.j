function Trig_Sovuh_onLeaveConditions takes nothing returns boolean
    return ( ( IsUnitType(GetLeavingUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetLeavingUnit()) != 'U002' ) and ( GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER ) )
endfunction

function Trig_Sovuh_onLeaveActions takes nothing returns nothing
    call ConditionalTriggerExecute(gg_trg_Sovuh_EVADE)
endfunction

function InitTrig_Sovuh_onLeave takes nothing returns nothing
    set gg_trg_Sovuh_onLeave=CreateTrigger()
    call YDWETriggerRegisterLeaveRectSimpleNull(gg_trg_Sovuh_onLeave , gg_rct_SovuhArea)
    call TriggerAddCondition(gg_trg_Sovuh_onLeave, Condition(function Trig_Sovuh_onLeaveConditions))
    call TriggerAddAction(gg_trg_Sovuh_onLeave, function Trig_Sovuh_onLeaveActions)
endfunction

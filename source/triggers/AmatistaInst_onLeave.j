function Trig_AmatistaInst_onLeaveConditions takes nothing returns boolean
    return ( ( IsUnitType(GetLeavingUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetLeavingUnit()) != 'U002' ) and ( GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER ) )
endfunction

function Trig_AmatistaInst_onLeaveActions takes nothing returns nothing
    call TriggerExecute(gg_trg_AmatistaInst_EVADE)
endfunction

function InitTrig_AmatistaInst_onLeave takes nothing returns nothing
    set gg_trg_AmatistaInst_onLeave=CreateTrigger()
    call YDWETriggerRegisterLeaveRectSimpleNull(gg_trg_AmatistaInst_onLeave , gg_rct_AmatistaArea)
    call TriggerAddCondition(gg_trg_AmatistaInst_onLeave, Condition(function Trig_AmatistaInst_onLeaveConditions))
    call TriggerAddAction(gg_trg_AmatistaInst_onLeave, function Trig_AmatistaInst_onLeaveActions)
endfunction

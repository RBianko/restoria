function Trig_SovuhInstEnterConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetEnteringUnit()) != 'U002' ) )
endfunction

function Trig_SovuhInstEnterActions takes nothing returns nothing
    call SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_SovuhIn))
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetTriggerUnit()), GetUnitLoc(GetEnteringUnit()), 0)
endfunction

function InitTrig_SovuhInstEnter takes nothing returns nothing
    set gg_trg_SovuhInstEnter=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhInstEnter , gg_rct_SovuhEnter)
    call TriggerAddCondition(gg_trg_SovuhInstEnter, Condition(function Trig_SovuhInstEnterConditions))
    call TriggerAddAction(gg_trg_SovuhInstEnter, function Trig_SovuhInstEnterActions)
endfunction

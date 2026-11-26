function Trig_SovuhInstLeaveConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetEnteringUnit()) != 'U002' ) )
endfunction

function Trig_SovuhInstLeaveActions takes nothing returns nothing
    call SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_HeroSpawn1stVillage))
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0)
endfunction

function InitTrig_SovuhInstLeave takes nothing returns nothing
    set gg_trg_SovuhInstLeave=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhInstLeave , gg_rct_SovuhLeave)
    call TriggerAddCondition(gg_trg_SovuhInstLeave, Condition(function Trig_SovuhInstLeaveConditions))
    call TriggerAddAction(gg_trg_SovuhInstLeave, function Trig_SovuhInstLeaveActions)
endfunction

function Trig_AmatistaInstEnterConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetEnteringUnit()) != 'U002' ) )
endfunction

function Trig_AmatistaInstEnterActions takes nothing returns nothing
    call SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct_AmatistaEntrase))
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0)
    set udg_BossPPL[1]=( udg_BossPPL[1] + 1 )
    if ( ( udg_BossPPL[1] == 1 ) ) then
        call SetUnitLifeBJ(gg_unit_n00E_0787, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n00E_0787))
        call ConditionalTriggerExecute(gg_trg_AmatistaBegin)
    else
    endif
endfunction

function InitTrig_AmatistaInstEnter takes nothing returns nothing
    set gg_trg_AmatistaInstEnter=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_AmatistaInstEnter , gg_rct_AmatistaEnter)
    call TriggerAddCondition(gg_trg_AmatistaInstEnter, Condition(function Trig_AmatistaInstEnterConditions))
    call TriggerAddAction(gg_trg_AmatistaInstEnter, function Trig_AmatistaInstEnterActions)
endfunction

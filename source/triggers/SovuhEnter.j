function Trig_SovuhEnterConditions takes nothing returns boolean
    return ( ( IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true ) and ( GetUnitTypeId(GetEnteringUnit()) != 'U002' ) )
endfunction

function Trig_SovuhEnterActions takes nothing returns nothing
    call SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________097))
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
    set udg_BossPPL[2]=( udg_BossPPL[2] + 1 )
    if ( ( udg_BossPPL[2] == 1 ) ) then
        call SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n008_0180))
        call ConditionalTriggerExecute(gg_trg_SovuhBegin)
    else
    endif
endfunction

function InitTrig_SovuhEnter takes nothing returns nothing
    set gg_trg_SovuhEnter=CreateTrigger()
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_SovuhEnter , gg_rct_Sovuh1)
    call TriggerAddCondition(gg_trg_SovuhEnter, Condition(function Trig_SovuhEnterConditions))
    call TriggerAddAction(gg_trg_SovuhEnter, function Trig_SovuhEnterActions)
endfunction

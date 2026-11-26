function Trig_Amatista_goToCenterConditions takes nothing returns boolean
    return ( ( GetEnteringUnit() == gg_unit_n00E_0787 ) )
endfunction

function Trig_Amatista_goToCenterFunc004002002 takes nothing returns boolean
    return ( ( IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true ) )
endfunction

function Trig_Amatista_goToCenterActions takes nothing returns nothing
    call DisableTrigger(GetTriggeringTrigger())
    call UnitRemoveBuffBJ('B01A', gg_unit_n00E_0787)
    set udg_AmatistaShakleGroup=YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea , Condition(function Trig_Amatista_goToCenterFunc004002002))
    set udg_AmatistaShakleUnit[1]=GroupPickRandomUnit(udg_AmatistaShakleGroup)
    call GroupRemoveUnitSimple(udg_AmatistaShakleUnit[1], udg_AmatistaShakleGroup)
    call IssueTargetOrder(gg_unit_n00E_0787, "ensnare", udg_AmatistaShakleUnit[1])
endfunction

function InitTrig_Amatista_goToCenter takes nothing returns nothing
    set gg_trg_Amatista_goToCenter=CreateTrigger()
    call DisableTrigger(gg_trg_Amatista_goToCenter)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_goToCenter , gg_rct_Amatista_center)
    call TriggerAddCondition(gg_trg_Amatista_goToCenter, Condition(function Trig_Amatista_goToCenterConditions))
    call TriggerAddAction(gg_trg_Amatista_goToCenter, function Trig_Amatista_goToCenterActions)
endfunction

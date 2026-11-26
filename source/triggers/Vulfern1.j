function Trig_Vulfern1Conditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetAttackedUnitBJ()) == 'n004' ) )
endfunction

function Trig_Vulfern1Actions takes nothing returns nothing
    call IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
    call IssueTargetOrder(GetTriggerUnit(), "attack", GroupPickRandomUnit((YDWEGetUnitsInRangeOfLocMatchingNull(((512 )*1.0) , ( GetUnitLoc(GetTriggerUnit())) , null)))) // INLINED!!
endfunction

function InitTrig_Vulfern1 takes nothing returns nothing
    set gg_trg_Vulfern1=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Vulfern1, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_Vulfern1, Condition(function Trig_Vulfern1Conditions))
    call TriggerAddAction(gg_trg_Vulfern1, function Trig_Vulfern1Actions)
endfunction

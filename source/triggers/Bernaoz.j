function Trig_BernaozConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetAttackedUnitBJ()) == 'n00G' ) )
endfunction

function Trig_BernaozActions takes nothing returns nothing
    call IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
endfunction

function InitTrig_Bernaoz takes nothing returns nothing
    set gg_trg_Bernaoz=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_Bernaoz, Condition(function Trig_BernaozConditions))
    call TriggerAddAction(gg_trg_Bernaoz, function Trig_BernaozActions)
endfunction

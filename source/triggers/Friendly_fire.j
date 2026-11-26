function Trig_Friendly_fireConditions takes nothing returns boolean
    return ( ( IsPlayerAlly(GetOwningPlayer(GetAttacker()), GetOwningPlayer(GetAttackedUnitBJ())) == true ) )
endfunction

function Trig_Friendly_fireActions takes nothing returns nothing
    call IssueImmediateOrder(GetAttacker(), "stop")
endfunction

function InitTrig_Friendly_fire takes nothing returns nothing
    set gg_trg_Friendly_fire=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Friendly_fire, EVENT_PLAYER_UNIT_ATTACKED)
    call TriggerAddCondition(gg_trg_Friendly_fire, Condition(function Trig_Friendly_fireConditions))
    call TriggerAddAction(gg_trg_Friendly_fire, function Trig_Friendly_fireActions)
endfunction

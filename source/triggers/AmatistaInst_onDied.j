function Trig_AmatistaInst_onDiedConditions takes nothing returns boolean
    return ( ( IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == true ) and ( RectContainsUnit(gg_rct_AmatistaArea, GetDyingUnit()) == true ) and ( GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER ) )
endfunction

function Trig_AmatistaInst_onDiedActions takes nothing returns nothing
    call TriggerExecute(gg_trg_AmatistaInst_EVADE)
endfunction

function InitTrig_AmatistaInst_onDied takes nothing returns nothing
    set gg_trg_AmatistaInst_onDied=CreateTrigger()
    call DisableTrigger(gg_trg_AmatistaInst_onDied)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_AmatistaInst_onDied, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_AmatistaInst_onDied, Condition(function Trig_AmatistaInst_onDiedConditions))
    call TriggerAddAction(gg_trg_AmatistaInst_onDied, function Trig_AmatistaInst_onDiedActions)
endfunction

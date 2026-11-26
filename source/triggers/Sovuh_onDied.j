function Trig_Sovuh_onDiedConditions takes nothing returns boolean
    return ( ( IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == true ) and ( RectContainsUnit(gg_rct_SovuhArea, GetDyingUnit()) == true ) and ( GetPlayerController(GetOwningPlayer(GetTriggerUnit())) == MAP_CONTROL_USER ) )
endfunction

function Trig_Sovuh_onDiedActions takes nothing returns nothing
    call ConditionalTriggerExecute(gg_trg_Sovuh_EVADE)
endfunction

function InitTrig_Sovuh_onDied takes nothing returns nothing
    set gg_trg_Sovuh_onDied=CreateTrigger()
    call DisableTrigger(gg_trg_Sovuh_onDied)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Sovuh_onDied, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_Sovuh_onDied, Condition(function Trig_Sovuh_onDiedConditions))
    call TriggerAddAction(gg_trg_Sovuh_onDied, function Trig_Sovuh_onDiedActions)
endfunction

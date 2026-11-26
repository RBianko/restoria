function Trig_Respmob_deadConditions takes nothing returns boolean
    return ( ( GetUnitUserData(GetDyingUnit()) > 0 ) )
endfunction

function Trig_Respmob_deadActions takes nothing returns nothing
    set udg_Respmob_baza_timer_life[GetUnitUserData(GetDyingUnit())]=( udg_Respmob_gametime + udg_Respmob_baza_timelife[GetUnitUserData(GetDyingUnit())] )
endfunction

function InitTrig_Respmob_dead takes nothing returns nothing
    set gg_trg_Respmob_dead=CreateTrigger()
    call DisableTrigger(gg_trg_Respmob_dead)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Respmob_dead, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_Respmob_dead, Condition(function Trig_Respmob_deadConditions))
    call TriggerAddAction(gg_trg_Respmob_dead, function Trig_Respmob_deadActions)
endfunction

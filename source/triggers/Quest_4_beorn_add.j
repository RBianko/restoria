function Trig_Quest_4_beorn_addConditions takes nothing returns boolean
    return ( ( ( udg_Quest_Part[udg_Quest_Index[4]] == 1 ) and ( GetUnitTypeId(GetDyingUnit()) == udg_Type_Creeps[udg_Quest_Index[4]] ) ) )
endfunction

function Trig_Quest_4_beorn_addActions takes nothing returns nothing
    call AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
    call TriggerSleepAction(0.10)
    call AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
    call TriggerSleepAction(0.10)
    call AddSpecialEffectTargetUnitBJ("chest", GetDyingUnit(), "Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl")
    call TriggerSleepAction(0.10)
endfunction

function InitTrig_Quest_4_beorn_add takes nothing returns nothing
    set gg_trg_Quest_4_beorn_add=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_4_beorn_add, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_Quest_4_beorn_add, Condition(function Trig_Quest_4_beorn_addConditions))
    call TriggerAddAction(gg_trg_Quest_4_beorn_add, function Trig_Quest_4_beorn_addActions)
endfunction

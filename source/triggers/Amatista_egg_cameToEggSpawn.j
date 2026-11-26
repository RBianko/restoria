function Trig_Amatista_egg_cameToEggSpawnConditions takes nothing returns boolean
    return ( ( GetEnteringUnit() == gg_unit_n00E_0787 ) and ( RectContainsLoc(udg_AmatistaGoTo, GetUnitLoc(GetTriggerUnit())) == true ) )
endfunction

function Trig_Amatista_egg_cameToEggSpawnActions takes nothing returns nothing
    call UnitRemoveAbility(GetTriggerUnit(), 'A040')
    call UnitRemoveBuffs(GetTriggerUnit(), true, false)
    call DisableTrigger(GetTriggeringTrigger())
    call DisableTrigger(gg_trg_Amatista_egg_goToLoop)
    call IssueImmediateOrder(gg_unit_n00E_0787, "holdposition")
    call SetUnitAnimation(GetEnteringUnit(), "spell")
    call TriggerSleepAction(0.15)
    call ConditionalTriggerExecute(gg_trg_Amatista_egg_create)
    call TriggerSleepAction(0.15)
    call EnableTrigger(gg_trg_Amatista_goToCenter)
    call IssuePointOrderLoc(gg_unit_n00E_0787, "move", GetRectCenter(gg_rct_Amatista_center))
endfunction

function InitTrig_Amatista_egg_cameToEggSpawn takes nothing returns nothing
    set gg_trg_Amatista_egg_cameToEggSpawn=CreateTrigger()
    call DisableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn , gg_rct_Amatista_spawnEgg2)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn , gg_rct_Amatista_spawnEgg3)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn , gg_rct_Amatista_spawnEgg1)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Amatista_egg_cameToEggSpawn , gg_rct_Amatista_spawnEgg4)
    call TriggerAddCondition(gg_trg_Amatista_egg_cameToEggSpawn, Condition(function Trig_Amatista_egg_cameToEggSpawnConditions))
    call TriggerAddAction(gg_trg_Amatista_egg_cameToEggSpawn, function Trig_Amatista_egg_cameToEggSpawnActions)
endfunction

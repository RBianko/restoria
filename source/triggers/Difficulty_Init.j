function Trig_Difficulty_InitActions takes nothing returns nothing
    call UnitAddAbilityBJ('A04F', gg_unit_nina_0795)
    call UnitAddAbilityBJ('A04V', gg_unit_nina_0795)
    call ConditionalTriggerExecute(gg_trg_Difficulty_Set)
endfunction

function InitTrig_Difficulty_Init takes nothing returns nothing
    set gg_trg_Difficulty_Init=CreateTrigger()
    call TriggerRegisterTimerEventSingle(gg_trg_Difficulty_Init, 1.00)
    call TriggerAddAction(gg_trg_Difficulty_Init, function Trig_Difficulty_InitActions)
endfunction

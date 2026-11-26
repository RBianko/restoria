function Trig_Heal_ConfigurationActions takes nothing returns nothing
    // Configurable
    set udg_HEAL_THRESHOLD=5.00
    set udg_HEAL_CHECK_INTERVAL=0.05
    // With these current values, a unit with 100 HP regen/sec. could constantly fire off the heal event.
    //  
    call StartTimerBJ(udg_heal_timer, true, udg_HEAL_CHECK_INTERVAL)
    //  
    set udg_REGEN_STRENGTH_VALUE=0.05
    set udg_REGEN_THRESHOLD=5.00
    set udg_REGEN_EVENT_INTERVAL=1.00
endfunction

function InitTrig_Heal_Configuration takes nothing returns nothing
    set gg_trg_Heal_Configuration=CreateTrigger()
    call TriggerAddAction(gg_trg_Heal_Configuration, function Trig_Heal_ConfigurationActions)
endfunction

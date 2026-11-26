function Trig_Heal_Adjust_On_DamageActions takes nothing returns nothing
    set udg_NextHealTarget=udg_DamageEventTarget
    set udg_heal_check=true
    call TriggerExecute(gg_trg_Heal_Unit)
endfunction

function InitTrig_Heal_Adjust_On_Damage takes nothing returns nothing
    set gg_trg_Heal_Adjust_On_Damage=CreateTrigger()
    call DisableTrigger(gg_trg_Heal_Adjust_On_Damage)
    call TriggerRegisterVariableEvent(gg_trg_Heal_Adjust_On_Damage, "udg_DamageEvent", EQUAL, 1.00)
    call TriggerAddAction(gg_trg_Heal_Adjust_On_Damage, function Trig_Heal_Adjust_On_DamageActions)
endfunction

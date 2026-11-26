function Trig_Heal_Adjust_After_DamageActions takes nothing returns nothing
    if ( ( udg_DamageEventAmount > 0.00 ) ) then
        set udg_TempInteger=GetUnitUserData(udg_DamageEventTarget)
        set udg_heal_lastLife[udg_TempInteger]=( GetUnitStateSwap(UNIT_STATE_LIFE, udg_DamageEventTarget) - ( udg_heal_regen[udg_TempInteger] * ( TimerGetElapsed(udg_heal_timer) / udg_HEAL_CHECK_INTERVAL ) ) )
    else
        set udg_NextHealTarget=udg_DamageEventTarget
        set udg_heal_check=true
        call TriggerExecute(gg_trg_Heal_Unit)
    endif
endfunction

function InitTrig_Heal_Adjust_After_Damage takes nothing returns nothing
    set gg_trg_Heal_Adjust_After_Damage=CreateTrigger()
    call DisableTrigger(gg_trg_Heal_Adjust_After_Damage)
    call TriggerRegisterVariableEvent(gg_trg_Heal_Adjust_After_Damage, "udg_AfterDamageEvent", EQUAL, 1.00)
    call TriggerAddAction(gg_trg_Heal_Adjust_After_Damage, function Trig_Heal_Adjust_After_DamageActions)
endfunction

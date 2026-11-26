function Trig_On_HealActions takes nothing returns nothing
    call CreateTextTagUnitBJ(( "+" + I2S(R2I(( udg_heal_amount + 0.50 ))) ), udg_heal_target, 0.00, 11.00, 5.00, 100.00, 10.00, 0)
    call SetTextTagPos(bj_lastCreatedTextTag, GetUnitX(udg_heal_target) - 32.00, GetUnitY(udg_heal_target), GetRandomReal(- 32.00, 10.00))
    call SetTextTagVelocityBJ(GetLastCreatedTextTag(), GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
    call SetTextTagPermanent(GetLastCreatedTextTag(), false)
    call SetTextTagLifespan(GetLastCreatedTextTag(), 2.70)
    call SetTextTagFadepoint(GetLastCreatedTextTag(), 1.10)
endfunction

function InitTrig_On_Heal takes nothing returns nothing
    set gg_trg_On_Heal=CreateTrigger()
    call TriggerRegisterVariableEvent(gg_trg_On_Heal, "udg_HealEvent", EQUAL, 1.00)
    call TriggerRegisterVariableEvent(gg_trg_On_Heal, "udg_HealEvent", EQUAL, 0.50)
    call TriggerAddAction(gg_trg_On_Heal, function Trig_On_HealActions)
endfunction

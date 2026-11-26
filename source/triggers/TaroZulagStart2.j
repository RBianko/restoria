function Trig_TaroZulagStart2Actions takes nothing returns nothing
    call CreateTextTagUnitBJ(( ( "|cFF5A8A10А теперь, решающий бой! " ) + ( "|cFFD70000УНИЧТОЖИТЬ!" ) ), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
    set udg_TempFloatingText=GetLastCreatedTextTag()
    call SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
    call SetTextTagPermanent(udg_TempFloatingText, false)
    call SetTextTagLifespan(udg_TempFloatingText, 5.00)
    call SetTextTagFadepoint(udg_TempFloatingText, 4.00)
    call DisableTrigger(GetTriggeringTrigger())
    call ConditionalTriggerExecute(gg_trg_TaroAddsGo)
endfunction

function InitTrig_TaroZulagStart2 takes nothing returns nothing
    set gg_trg_TaroZulagStart2=CreateTrigger()
    call TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart2, gg_unit_n00N_0152, LESS_THAN, 850.00)
    call TriggerAddAction(gg_trg_TaroZulagStart2, function Trig_TaroZulagStart2Actions)
endfunction

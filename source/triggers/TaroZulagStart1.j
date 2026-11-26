function Trig_TaroZulagStart1Actions takes nothing returns nothing
    call CreateTextTagUnitBJ(( ( "|cFF5A8A10Вы все еще здесь?! " ) + ( "|cFFD70000В АТАКУ!" ) ), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
    set udg_TempFloatingText=GetLastCreatedTextTag()
    call SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
    call SetTextTagPermanent(udg_TempFloatingText, false)
    call SetTextTagLifespan(udg_TempFloatingText, 5.00)
    call SetTextTagFadepoint(udg_TempFloatingText, 4.00)
    call DisableTrigger(GetTriggeringTrigger())
    call ConditionalTriggerExecute(gg_trg_TaroAddsGo)
endfunction

function InitTrig_TaroZulagStart1 takes nothing returns nothing
    set gg_trg_TaroZulagStart1=CreateTrigger()
    call TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart1, gg_unit_n00N_0152, LESS_THAN, 1750.00)
    call TriggerAddAction(gg_trg_TaroZulagStart1, function Trig_TaroZulagStart1Actions)
endfunction

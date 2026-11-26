function Trig_TaroZulagDeadConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetDyingUnit()) == 'n00N' ) )
endfunction

function Trig_TaroZulagDeadActions takes nothing returns nothing
    call CreateTextTagUnitBJ(( ( "|cFF5A8A10Этого не может быть!.." ) + ( "|cFFD70000 " ) ), GetDyingUnit(), 0, 10, 100.00, 100, 100.00, 0)
    set udg_TempFloatingText=GetLastCreatedTextTag()
    call SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
    call SetTextTagPermanent(udg_TempFloatingText, false)
    call SetTextTagLifespan(udg_TempFloatingText, 5.00)
    call SetTextTagFadepoint(udg_TempFloatingText, 4.00)
    call EnableTrigger(gg_trg_OpenGates)
endfunction

function InitTrig_TaroZulagDead takes nothing returns nothing
    set gg_trg_TaroZulagDead=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_TaroZulagDead, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_TaroZulagDead, Condition(function Trig_TaroZulagDeadConditions))
    call TriggerAddAction(gg_trg_TaroZulagDead, function Trig_TaroZulagDeadActions)
endfunction

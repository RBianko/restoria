function Trig_VulfernConditions takes nothing returns boolean
    return ( ( GetSpellAbilityId() == 'A02S' ) )
endfunction

function Trig_VulfernActions takes nothing returns nothing
    call SetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit(), GetRandomInt(1, 3))
    call IssueImmediateOrderById(GetSpellAbilityUnit(), 852164)
endfunction

function InitTrig_Vulfern takes nothing returns nothing
    set gg_trg_Vulfern=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Vulfern, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_Vulfern, Condition(function Trig_VulfernConditions))
    call TriggerAddAction(gg_trg_Vulfern, function Trig_VulfernActions)
endfunction

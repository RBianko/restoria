function Trig_AmatistaShakleConditions takes nothing returns boolean
    return ( ( GetSpellAbilityUnit() == gg_unit_n00E_0787 ) and ( GetSpellAbilityId() == 'A03Z' ) )
endfunction

function Trig_AmatistaShakleActions takes nothing returns nothing
    set udg_AmatistaShakle=udg_BossPPL[1]
    set bj_forLoopAIndex=2
    set bj_forLoopAIndexEnd=4
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call CreateNUnitsAtLoc(1, 'h01T', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetUnitLoc(GetSpellAbilityUnit()), bj_UNIT_FACING)
        set udg_DummuUnit=GetLastCreatedUnit()
        call UnitAddAbilityBJ('A03Z', udg_DummuUnit)
        set udg_AmatistaShakleUnit[GetForLoopIndexA()]=GroupPickRandomUnit(udg_AmatistaShakleGroup)
        call IssueTargetOrder(udg_DummuUnit, "ensnare", udg_AmatistaShakleUnit[GetForLoopIndexA()])
        call GroupRemoveUnitSimple(udg_AmatistaShakleUnit[GetForLoopIndexA()], udg_AmatistaShakleGroup)
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_AmatistaShakle takes nothing returns nothing
    set gg_trg_AmatistaShakle=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_AmatistaShakle, EVENT_PLAYER_UNIT_SPELL_EFFECT)
    call TriggerAddCondition(gg_trg_AmatistaShakle, Condition(function Trig_AmatistaShakleConditions))
    call TriggerAddAction(gg_trg_AmatistaShakle, function Trig_AmatistaShakleActions)
endfunction

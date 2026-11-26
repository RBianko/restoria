function Trig_AmatistaPoisonConditions takes nothing returns boolean
    return ( ( udg_BossPPL[1] >= 1 ) )
endfunction

function Trig_AmatistaPoisonFunc001004001001002 takes nothing returns boolean
    return ( ( IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true ) )
endfunction

function Trig_AmatistaPoisonActions takes nothing returns nothing
    call CreateNUnitsAtLoc(1, 'h01T', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetUnitLoc(GroupPickRandomUnit(YDWEGetUnitsInRectMatchingNull(gg_rct_AmatistaArea , Condition(function Trig_AmatistaPoisonFunc001004001001002)))), bj_UNIT_FACING)
    set udg_DummuUnit1=GetLastCreatedUnit()
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Items\\OrbVenom\\OrbVenomSpecialArt.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Other\\AcidBomb\\BottleImpact.mdl")
    set udg_AmatistaEffect[3]=bj_lastCreatedEffect
    call AddSpecialEffectLocBJ(GetUnitLoc(udg_DummuUnit1), "Abilities\\Spells\\Human\\slow\\slowtarget.mdl")
    set udg_AmatistaEffect[4]=bj_lastCreatedEffect
    call UnitAddAbilityBJ('A042', udg_DummuUnit1)
    call IssueImmediateOrder(udg_DummuUnit1, "immolation")
    call TriggerSleepAction(5.00)
    call RemoveUnit(udg_DummuUnit1)
    call DestroyEffect(udg_AmatistaEffect[3])
    call DestroyEffect(udg_AmatistaEffect[4])
endfunction

function InitTrig_AmatistaPoison takes nothing returns nothing
    set gg_trg_AmatistaPoison=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_AmatistaPoison, 9.00)
    call TriggerAddCondition(gg_trg_AmatistaPoison, Condition(function Trig_AmatistaPoisonConditions))
    call TriggerAddAction(gg_trg_AmatistaPoison, function Trig_AmatistaPoisonActions)
endfunction

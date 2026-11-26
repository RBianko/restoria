function Trig_NecromsSpellFunc006001001002 takes nothing returns boolean
    return ( ( GetUnitTypeId(GetFilterUnit()) == 'h01M' ) )
endfunction

function Trig_NecromsSpellActions takes nothing returns nothing
    call SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
    call SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
    call SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
    call SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
    call TriggerSleepAction(GetRandomReal(0.10, 1))
    call SetUnitAnimation(GroupPickRandomUnit(YDWEGetUnitsOfPlayerMatchingNull(Player(PLAYER_NEUTRAL_PASSIVE) , Condition(function Trig_NecromsSpellFunc006001001002))), "spell attack")
    call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________029), "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call TriggerSleepAction(0.80)
    call SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
    call SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
    call SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
    call SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
endfunction

function InitTrig_NecromsSpell takes nothing returns nothing
    set gg_trg_NecromsSpell=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_NecromsSpell, 2.10)
    call TriggerAddAction(gg_trg_NecromsSpell, function Trig_NecromsSpellActions)
endfunction

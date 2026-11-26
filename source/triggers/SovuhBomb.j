function Trig_SovuhBombConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetDyingUnit()) == 'n00X' ) )
endfunction

function Trig_SovuhBombActions takes nothing returns nothing
    call AddSpecialEffectLocBJ(GetUnitLoc(GetDyingUnit()), "Units\\NightElf\\Wisp\\WispExplode.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_SovuhBomb takes nothing returns nothing
    set gg_trg_SovuhBomb=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhBomb, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_SovuhBomb, Condition(function Trig_SovuhBombConditions))
    call TriggerAddAction(gg_trg_SovuhBomb, function Trig_SovuhBombActions)
endfunction

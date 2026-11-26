function Trig_SovuhSkillsSovaKillConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetDyingUnit()) == 'n00L' ) )
endfunction

function Trig_SovuhSkillsSovaKillActions takes nothing returns nothing
    call SetUnitLifeBJ(gg_unit_n008_0180, ( GetUnitStateSwap(UNIT_STATE_LIFE, gg_unit_n008_0180) - 150.00 ))
    call AddSpecialEffectTargetUnitBJ("chest", gg_unit_n008_0180, "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
endfunction

function InitTrig_SovuhSkillsSovaKill takes nothing returns nothing
    set gg_trg_SovuhSkillsSovaKill=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhSkillsSovaKill, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_SovuhSkillsSovaKill, Condition(function Trig_SovuhSkillsSovaKillConditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSovaKill, function Trig_SovuhSkillsSovaKillActions)
endfunction

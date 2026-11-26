function Trig_SovuhSkillsSovaLoopConditions takes nothing returns boolean
    return ( ( udg_BossPhase[2] >= 1 ) )
endfunction

function Trig_SovuhSkillsSovaLoopActions takes nothing returns nothing
    call CreateNUnitsAtLoc(1, 'n00L', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRandomLocInRect(gg_rct________________096), bj_UNIT_FACING)
    set udg_SovuhSova=GetLastCreatedUnit()
    call SetUnitLifeBJ(udg_SovuhSova, ( 400.00 + ( I2R(udg_BossPPL[2]) * 200.00 ) ))
    call AddSpecialEffectTargetUnitBJ("origin", GetLastCreatedUnit(), "Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
    call IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851986, GetRectCenter(gg_rct________________091))
endfunction

function InitTrig_SovuhSkillsSovaLoop takes nothing returns nothing
    set gg_trg_SovuhSkillsSovaLoop=CreateTrigger()
    call DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
    call TriggerRegisterTimerEventPeriodic(gg_trg_SovuhSkillsSovaLoop, 35.00)
    call TriggerAddCondition(gg_trg_SovuhSkillsSovaLoop, Condition(function Trig_SovuhSkillsSovaLoopConditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSovaLoop, function Trig_SovuhSkillsSovaLoopActions)
endfunction

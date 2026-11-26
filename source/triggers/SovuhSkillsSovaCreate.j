function Trig_SovuhSkillsSovaCreateConditions takes nothing returns boolean
    return ( ( udg_BossPhase[2] >= 1 ) )
endfunction

function Trig_SovuhSkillsSovaCreateActions takes nothing returns nothing
    call DisableTrigger(GetTriggeringTrigger())
    call DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
    call AddSpecialEffectTargetUnitBJ("chest", udg_SovuhSova, "Abilities\\Spells\\Orc\\Purge\\PurgeBuffTarget.mdl")
    call RemoveUnit(udg_SovuhSova)
    call AddSpecialEffectTargetUnitBJ("chest", gg_unit_n008_0180, "Abilities\\Spells\\Human\\Avatar\\AvatarCaster.mdl")
    call SetUnitLifeBJ(gg_unit_n008_0180, ( GetUnitStateSwap(UNIT_STATE_LIFE, gg_unit_n008_0180) + 500.00 ))
    set udg_RandomNumber=GetRandomInt(1, 2)
    if ( ( udg_RandomNumber == 1 ) ) then
        call CreateNUnitsAtLoc(1, 'n00W', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
        call AddSpecialEffectTargetUnitBJ("chest", GetLastCreatedUnit(), "Abilities\\Spells\\Demon\\DemonBoltImpact\\DemonBoltImpact.mdl")
    else
        call CreateNUnitsAtLoc(1, 'n00Y', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
        call AddSpecialEffectTargetUnitBJ("chest", GetLastCreatedUnit(), "Abilities\\Spells\\Items\\AIlb\\AIlbSpecialArt.mdl")
    endif
endfunction

function InitTrig_SovuhSkillsSovaCreate takes nothing returns nothing
    set gg_trg_SovuhSkillsSovaCreate=CreateTrigger()
    call TriggerAddCondition(gg_trg_SovuhSkillsSovaCreate, Condition(function Trig_SovuhSkillsSovaCreateConditions))
    call TriggerAddAction(gg_trg_SovuhSkillsSovaCreate, function Trig_SovuhSkillsSovaCreateActions)
endfunction

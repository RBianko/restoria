function Trig_SovuhSkillsUltimate1Conditions takes nothing returns boolean
    return ( ( ( ( GetUnitTypeId(GetDyingUnit()) == 'n00Y' ) or ( GetUnitTypeId(GetDyingUnit()) == 'n00W' ) ) or ( ( GetUnitTypeId(GetDyingUnit()) == 'n006' ) or ( GetUnitTypeId(GetDyingUnit()) == 'n003' ) ) ) )
endfunction

function Trig_SovuhSkillsUltimate1Actions takes nothing returns nothing
    set udg_SovuhCount=( udg_SovuhCount + 1 )
    if ( ( udg_SovuhCount == 5 ) ) then
        call DisableTrigger(GetTriggeringTrigger())
        call EnableTrigger(gg_trg_SovuhSkillsTPLoop)
        call UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n008_0180)
        call SetUnitInvulnerable(gg_unit_n008_0180, false)
        call IssueImmediateOrder(gg_unit_n008_0180, "stop")
        call UnitRemoveAbilityBJ('A02T', gg_unit_n008_0180)
    else
    endif
endfunction

function InitTrig_SovuhSkillsUltimate1 takes nothing returns nothing
    set gg_trg_SovuhSkillsUltimate1=CreateTrigger()
    call DisableTrigger(gg_trg_SovuhSkillsUltimate1)
    call TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhSkillsUltimate1, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_SovuhSkillsUltimate1, Condition(function Trig_SovuhSkillsUltimate1Conditions))
    call TriggerAddAction(gg_trg_SovuhSkillsUltimate1, function Trig_SovuhSkillsUltimate1Actions)
endfunction

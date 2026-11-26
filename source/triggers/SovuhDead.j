function Trig_SovuhDeadConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetDyingUnit()) == 'n008' ) )
endfunction

function Trig_SovuhDeadFunc008A takes nothing returns nothing
    if ( ( ( GetUnitTypeId(GetEnumUnit()) == 'n006' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n003' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n00W' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n00Y' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n00X' ) ) ) then
        call KillUnit(GetEnumUnit())
    else
    endif
endfunction

function Trig_SovuhDeadActions takes nothing returns nothing
    call DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
    call DisableTrigger(gg_trg_SovuhEnter)
    call DisableTrigger(gg_trg_SovuhInstEnter)
    call DisableTrigger(gg_trg_SovuhSkillsTPLoop)
    set udg_BossPhase[2]=4
    call KillUnit(udg_SovuhSova)
    call SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_RED)
    call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((gg_rct_SovuhArea) , null)), function Trig_SovuhDeadFunc008A) // INLINED!!
endfunction

function InitTrig_SovuhDead takes nothing returns nothing
    set gg_trg_SovuhDead=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_SovuhDead, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_SovuhDead, Condition(function Trig_SovuhDeadConditions))
    call TriggerAddAction(gg_trg_SovuhDead, function Trig_SovuhDeadActions)
endfunction

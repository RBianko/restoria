function Trig_Sovuh_EVADEFunc003Func016A takes nothing returns nothing
    if ( ( ( GetUnitTypeId(GetEnumUnit()) == 'n006' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n003' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n00W' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n00Y' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n00X' ) ) ) then
        call RemoveUnit(GetEnumUnit())
    else
    endif
endfunction

function Trig_Sovuh_EVADEActions takes nothing returns nothing
    call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "Sovuh EVADE")
    set udg_BossPPL[2]=( udg_BossPPL[2] - 1 )
    if ( ( udg_BossPPL[2] == 0 ) ) then
        call SetUnitLifeBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n008_0180))
        call SetUnitManaBJ(gg_unit_n008_0180, GetUnitStateSwap(UNIT_STATE_MAX_MANA, gg_unit_n008_0180))
        call SetUnitPositionLoc(gg_unit_n008_0180, GetRectCenter(gg_rct_SovuhResp))
        set udg_BossPhase[2]=0
        set udg_SovuhCount=0
        call DisableTrigger(gg_trg_SovuhSkillsSovaLoop)
        call DisableTrigger(gg_trg_SovuhSkillsTPLoop)
        call DisableTrigger(gg_trg_SovuhSkillsSovaEnd)
        call EnableTrigger(gg_trg_SovuhSkillsUltimate)
        call KillUnit(udg_SovuhSova)
        call UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n008_0180)
        call SetUnitInvulnerable(gg_unit_n008_0180, false)
        call IssueImmediateOrder(gg_unit_n008_0180, "stop")
        call UnitRemoveAbilityBJ('A02T', gg_unit_n008_0180)
        call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((gg_rct_SovuhArea) , null)), function Trig_Sovuh_EVADEFunc003Func016A) // INLINED!!
    else
    endif
endfunction

function InitTrig_Sovuh_EVADE takes nothing returns nothing
    set gg_trg_Sovuh_EVADE=CreateTrigger()
    call TriggerAddAction(gg_trg_Sovuh_EVADE, function Trig_Sovuh_EVADEActions)
endfunction

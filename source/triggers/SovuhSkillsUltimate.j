function Trig_SovuhSkillsUltimateActions takes nothing returns nothing
    call DisableTrigger(GetTriggeringTrigger())
    call DisableTrigger(gg_trg_SovuhSkillsTPLoop)
    call SetUnitPositionLocFacingBJ(gg_unit_n008_0180, GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
    call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________096), "Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl")
    call CreateNUnitsAtLoc(1, 'h01T', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________096), bj_UNIT_FACING)
    call UnitAddAbilityBJ('AHbn', GetLastCreatedUnit())
    call IssueTargetOrderById(GetLastCreatedUnit(), 852486, gg_unit_n008_0180)
    call RemoveUnit(GetLastCreatedUnit())
    call SetUnitInvulnerable(gg_unit_n008_0180, true)
    call UnitAddAbilityBJ('A02T', gg_unit_n008_0180)
    call IssueImmediateOrder(GetTriggerUnit(), "starfall")
    set udg_SovuhCount=0
    call EnableTrigger(gg_trg_SovuhSkillsUltimate1)
    set udg_RandomNumber=GetRandomInt(1, 2)
    if ( ( udg_PlayerNumber == 1 ) ) then
        if ( ( udg_BossPhase[2] >= 1 ) ) then
            call CreateNUnitsAtLoc(1, 'n006', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________091), bj_UNIT_FACING)
            call TriggerSleepAction(5.00)
            if ( ( udg_BossPhase[2] >= 1 ) ) then
                call CreateNUnitsAtLoc(1, 'n003', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________092), bj_UNIT_FACING)
                call TriggerSleepAction(5.00)
                if ( ( udg_BossPhase[2] >= 1 ) ) then
                    call CreateNUnitsAtLoc(1, 'n006', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________093), bj_UNIT_FACING)
                    call TriggerSleepAction(5.00)
                    if ( ( udg_BossPhase[2] >= 1 ) ) then
                        call CreateNUnitsAtLoc(1, 'n00W', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________094), bj_UNIT_FACING)
                        call TriggerSleepAction(5.00)
                        if ( ( udg_BossPhase[2] >= 1 ) ) then
                            call CreateNUnitsAtLoc(1, 'n00Y', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________095), bj_UNIT_FACING)
                        else
                        endif
                    else
                    endif
                else
                endif
            else
            endif
        else
        endif
    else
        if ( ( udg_BossPhase[2] >= 1 ) ) then
            call CreateNUnitsAtLoc(1, 'n003', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________091), bj_UNIT_FACING)
            call TriggerSleepAction(5.00)
            if ( ( udg_BossPhase[2] >= 1 ) ) then
                call CreateNUnitsAtLoc(1, 'n006', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________092), bj_UNIT_FACING)
                call TriggerSleepAction(5.00)
                if ( ( udg_BossPhase[2] >= 1 ) ) then
                    call CreateNUnitsAtLoc(1, 'n003', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________093), bj_UNIT_FACING)
                    call TriggerSleepAction(5.00)
                    if ( ( udg_BossPhase[2] >= 1 ) ) then
                        call CreateNUnitsAtLoc(1, 'n00Y', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________094), bj_UNIT_FACING)
                        call TriggerSleepAction(5.00)
                        if ( ( udg_BossPhase[2] >= 1 ) ) then
                            call CreateNUnitsAtLoc(1, 'n00W', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________095), bj_UNIT_FACING)
                        else
                        endif
                    else
                    endif
                else
                endif
            else
            endif
        else
        endif
    endif
endfunction

function InitTrig_SovuhSkillsUltimate takes nothing returns nothing
    set gg_trg_SovuhSkillsUltimate=CreateTrigger()
    call TriggerRegisterUnitLifeEvent(gg_trg_SovuhSkillsUltimate, gg_unit_n008_0180, LESS_THAN, 1000.00)
    call TriggerAddAction(gg_trg_SovuhSkillsUltimate, function Trig_SovuhSkillsUltimateActions)
endfunction

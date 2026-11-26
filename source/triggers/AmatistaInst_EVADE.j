function Trig_AmatistaInst_EVADEFunc003Func015A takes nothing returns nothing
    if ( ( ( GetUnitTypeId(GetEnumUnit()) == 'n014' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n015' ) ) ) then
        call RemoveUnit(GetEnumUnit())
    else
    endif
endfunction

function Trig_AmatistaInst_EVADEActions takes nothing returns nothing
    call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "AmatistaInst EVADE")
    set udg_BossPPL[1]=( udg_BossPPL[1] - 1 )
    if ( ( udg_BossPPL[1] == 0 ) ) then
        call DisableTrigger(gg_trg_Amatista_egg_goToLoop)
        call DisableTrigger(gg_trg_Amatista_egg_cameToEggSpawn)
        call SetUnitPositionLoc(gg_unit_n00E_0787, GetRectCenter(gg_rct________________064))
        call IssueImmediateOrder(gg_unit_n00E_0787, "stop")
        call SetUnitLifeBJ(gg_unit_n00E_0787, GetUnitStateSwap(UNIT_STATE_MAX_LIFE, gg_unit_n00E_0787))
        set udg_BossPhase[1]=0
        call KillUnit(udg_AmatistaEgg)
        set udg_AmatistaGoTo=null
        set udg_AmatistaEgg=null
        set udg_AmatistaLSUnit=null
        call DestroyEffect(udg_AmatistaEffect[1])
        call UnitRemoveBuffsBJ(bj_REMOVEBUFFS_ALL, gg_unit_n00E_0787)
        call SetUnitInvulnerable(gg_unit_n00E_0787, false)
        call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((gg_rct_AmatistaArea) , null)), function Trig_AmatistaInst_EVADEFunc003Func015A) // INLINED!!
    else
    endif
endfunction

function InitTrig_AmatistaInst_EVADE takes nothing returns nothing
    set gg_trg_AmatistaInst_EVADE=CreateTrigger()
    call TriggerAddAction(gg_trg_AmatistaInst_EVADE, function Trig_AmatistaInst_EVADEActions)
endfunction

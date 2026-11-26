function Trig_AmatistaDeadFunc007A takes nothing returns nothing
    if ( ( ( GetUnitTypeId(GetEnumUnit()) == 'n014' ) or ( GetUnitTypeId(GetEnumUnit()) == 'n015' ) ) ) then
        call KillUnit(GetEnumUnit())
    else
    endif
endfunction

function Trig_AmatistaDeadActions takes nothing returns nothing
    call DisableTrigger(gg_trg_AmatistaInstEnter)
    call DisableTrigger(gg_trg_AmatistaPoison)
    call KillUnit(udg_AmatistaEgg)
    call DestroyEffect(udg_AmatistaEffect[2])
    set udg_BossPhase[1]=4
    call SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_RED)
    call ForGroupBJ((YDWEGetUnitsInRectMatchingNull((gg_rct_AmatistaArea) , null)), function Trig_AmatistaDeadFunc007A) // INLINED!!
endfunction

function InitTrig_AmatistaDead takes nothing returns nothing
    set gg_trg_AmatistaDead=CreateTrigger()
    call TriggerRegisterUnitEvent(gg_trg_AmatistaDead, gg_unit_n00E_0787, EVENT_UNIT_DEATH)
    call TriggerAddAction(gg_trg_AmatistaDead, function Trig_AmatistaDeadActions)
endfunction

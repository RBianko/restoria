function Trig_Resb_RB_LisenerActions takes nothing returns nothing
    if ( ( GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[1] ) ) then
        call StartTimerBJ(CreateTimer(), false, 240.00)
        set udg_RB_Resp_Timer[1]=GetLastCreatedTimerBJ()
    else
    endif
    if ( ( GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[2] ) ) then
        call StartTimerBJ(CreateTimer(), false, 240.00)
        set udg_RB_Resp_Timer[2]=GetLastCreatedTimerBJ()
    else
    endif
    if ( ( GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[3] ) ) then
        call StartTimerBJ(CreateTimer(), false, 240.00)
        set udg_RB_Resp_Timer[3]=GetLastCreatedTimerBJ()
    else
    endif
endfunction

function InitTrig_Resb_RB_Lisener takes nothing returns nothing
    set gg_trg_Resb_RB_Lisener=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Resb_RB_Lisener, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(gg_trg_Resb_RB_Lisener, function Trig_Resb_RB_LisenerActions)
endfunction

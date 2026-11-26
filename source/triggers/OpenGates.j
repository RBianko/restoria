function Trig_OpenGatesActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=6
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetItemTypeId(UnitItemInSlotBJ(GetEnteringUnit(), GetForLoopIndexA())) == 'I019' ) ) then
            call ModifyGateBJ(bj_GATEOPERATION_OPEN, gg_dest_B004_12312)
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_OpenGates takes nothing returns nothing
    set gg_trg_OpenGates=CreateTrigger()
    call DisableTrigger(gg_trg_OpenGates)
    call YDWETriggerRegisterEnterRectSimpleNull(gg_trg_OpenGates , gg_rct_5lvlinst_enter)
    call TriggerAddAction(gg_trg_OpenGates, function Trig_OpenGatesActions)
endfunction

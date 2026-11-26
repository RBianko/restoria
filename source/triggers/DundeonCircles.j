function Trig_DundeonCirclesActions takes nothing returns nothing
    call SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_GREEN)
    call SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_GREEN)
endfunction

function InitTrig_DundeonCircles takes nothing returns nothing
    set gg_trg_DundeonCircles=CreateTrigger()
    call TriggerAddAction(gg_trg_DundeonCircles, function Trig_DundeonCirclesActions)
endfunction

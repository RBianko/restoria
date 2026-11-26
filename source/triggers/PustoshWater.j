function Trig_PustoshWaterActions takes nothing returns nothing
    call SetWaterBaseColorBJ(55.00, 85.00, 65.00, 0)
endfunction

function InitTrig_PustoshWater takes nothing returns nothing
    set gg_trg_PustoshWater=CreateTrigger()
    call TriggerAddAction(gg_trg_PustoshWater, function Trig_PustoshWaterActions)
endfunction

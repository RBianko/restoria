function Trig_SecretAddActions takes nothing returns nothing
    call SetUnitInvulnerable(gg_unit_n00F_0106, true)
endfunction

function InitTrig_SecretAdd takes nothing returns nothing
    set gg_trg_SecretAdd=CreateTrigger()
    call TriggerAddAction(gg_trg_SecretAdd, function Trig_SecretAddActions)
endfunction

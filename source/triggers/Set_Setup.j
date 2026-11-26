function Trig_Set_SetupFunc001A takes nothing returns nothing
    call SetPlayerAbilityAvailableBJ(false, 'A04Z', GetEnumPlayer())
    call SetPlayerAbilityAvailableBJ(false, 'A02G', GetEnumPlayer())
    call SetPlayerAbilityAvailableBJ(false, 'A054', GetEnumPlayer())
    call SetPlayerAbilityAvailableBJ(false, 'A058', GetEnumPlayer())
endfunction

function Trig_Set_SetupActions takes nothing returns nothing
    call ForForce(GetPlayersAll(), function Trig_Set_SetupFunc001A)
endfunction

function InitTrig_Set_Setup takes nothing returns nothing
    set gg_trg_Set_Setup=CreateTrigger()
    call TriggerAddAction(gg_trg_Set_Setup, function Trig_Set_SetupActions)
endfunction

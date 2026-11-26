function Trig_Respmob_gametimeActions takes nothing returns nothing
    set udg_Respmob_gametime=( udg_Respmob_gametime + udg_Respmob_chastota )
    if ( ( udg_Respmob_trigger_boolean == false ) ) then
        call ConditionalTriggerExecute(gg_trg_Respmob_units_life)
    else
    endif
endfunction

function InitTrig_Respmob_gametime takes nothing returns nothing
    set gg_trg_Respmob_gametime=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_gametime, function Trig_Respmob_gametimeActions)
endfunction

function Trig_Respmob_units_lifeFunc002Func001Func002A takes nothing returns nothing
    if ( ( IsLocationVisibleToPlayer(udg_Respmob_baza_location[udg_Respmob_A], GetEnumPlayer()) == true ) ) then
        set udg_Respmob_boolen_life=false
    else
    endif
endfunction

function Trig_Respmob_units_lifeActions takes nothing returns nothing
    set udg_Respmob_trigger_boolean=true
    set udg_Respmob_A=1
    loop
        exitwhen udg_Respmob_A > udg_Respmob_avto_unit_int
        if ( ( udg_Respmob_baza_timer_life[udg_Respmob_A] > 0.00 ) and ( udg_Respmob_gametime >= udg_Respmob_baza_timer_life[udg_Respmob_A] ) ) then
            set udg_Respmob_boolen_life=true
            call ForForce(udg_Respmob_pleer_game_group, function Trig_Respmob_units_lifeFunc002Func001Func002A)
            if ( ( udg_Respmob_boolen_life == true ) ) then
                call ConditionalTriggerExecute(gg_trg_Respmob_life)
            else
            endif
            call TriggerSleepAction(0.10)
        else
        endif
        set udg_Respmob_A=udg_Respmob_A + 1
    endloop
    set udg_Respmob_trigger_boolean=false
endfunction

function InitTrig_Respmob_units_life takes nothing returns nothing
    set gg_trg_Respmob_units_life=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_units_life, function Trig_Respmob_units_lifeActions)
endfunction

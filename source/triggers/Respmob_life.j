function Trig_Respmob_lifeActions takes nothing returns nothing
    call RemoveUnit(udg_Respmob_baza_unit[udg_Respmob_A])
    call CreateNUnitsAtLoc(1, udg_Respmob_baza_type[udg_Respmob_A], udg_Respmob_baza_pleer[udg_Respmob_A], udg_Respmob_baza_location[udg_Respmob_A], udg_Respmob_baza_angle[udg_Respmob_A])
    set udg_Respmob_baza_unit[udg_Respmob_A]=GetLastCreatedUnit()
    call SetUnitUserData(GetLastCreatedUnit(), udg_Respmob_A)
    set udg_Respmob_baza_timer_life[udg_Respmob_A]=0.00
endfunction

function InitTrig_Respmob_life takes nothing returns nothing
    set gg_trg_Respmob_life=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_life, function Trig_Respmob_lifeActions)
endfunction

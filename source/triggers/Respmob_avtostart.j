function Trig_Respmob_avtostartFunc002Func001A takes nothing returns nothing
    if ( ( GetUnitTypeId(GetEnumUnit()) != 'n004' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00G' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00E' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n008' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00I' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00N' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00Y' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00W' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00X' ) and ( GetUnitTypeId(GetEnumUnit()) != 'e002' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n010' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n00Z' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n011' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n012' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n013' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n014' ) and ( GetUnitTypeId(GetEnumUnit()) != 'n015' ) ) then
        set udg_Respmob_avto_unit_int=( udg_Respmob_avto_unit_int + 1 )
        call SetUnitUserData(GetEnumUnit(), udg_Respmob_avto_unit_int)
        set udg_Respmob_baza_angle[udg_Respmob_avto_unit_int]=GetUnitFacing(GetEnumUnit())
        set udg_Respmob_baza_location[udg_Respmob_avto_unit_int]=GetUnitLoc(GetEnumUnit())
        set udg_Respmob_baza_pleer[udg_Respmob_avto_unit_int]=GetOwningPlayer(GetEnumUnit())
        set udg_Respmob_baza_timelife[udg_Respmob_avto_unit_int]=( udg_Respmob_time + ( I2R(GetUnitLevel(GetEnumUnit())) * udg_Respmob_time_level ) )
        set udg_Respmob_baza_timer_life[udg_Respmob_avto_unit_int]=0.00
        set udg_Respmob_baza_type[udg_Respmob_avto_unit_int]=GetUnitTypeId(GetEnumUnit())
        set udg_Respmob_baza_unit[udg_Respmob_avto_unit_int]=GetEnumUnit()
    else
    endif
endfunction

function Trig_Respmob_avtostartActions takes nothing returns nothing
    set udg_Respmob_A=1
    loop
        exitwhen udg_Respmob_A > udg_Respmob_pleer_game_int
        call ForceAddPlayerSimple(udg_Respmob_pleer_game[udg_Respmob_A], udg_Respmob_pleer_game_group)
        set udg_Respmob_A=udg_Respmob_A + 1
    endloop
    set udg_Respmob_A=1
    loop
        exitwhen udg_Respmob_A > udg_Respmob_pleer_resp_int
        call ForGroupBJ((YDWEGetUnitsOfPlayerMatchingNull((udg_Respmob_pleer_resp[udg_Respmob_A]) , null)), function Trig_Respmob_avtostartFunc002Func001A) // INLINED!!
        set udg_Respmob_A=udg_Respmob_A + 1
    endloop
endfunction

function InitTrig_Respmob_avtostart takes nothing returns nothing
    set gg_trg_Respmob_avtostart=CreateTrigger()
    call TriggerAddAction(gg_trg_Respmob_avtostart, function Trig_Respmob_avtostartActions)
endfunction

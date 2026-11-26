function Trig_TrophyActions takes nothing returns nothing
    if ( ( ( GetUnitTypeId(GetDyingUnit()) == 'n00G' ) and ( udg_Quest_Part[udg_Quest_Index[6]] == 0 ) ) ) then
        call CreateItemLoc('I02K', GetUnitLoc(GetDyingUnit()))
    else
        if ( ( ( GetUnitTypeId(GetDyingUnit()) == 'n00E' ) and ( udg_Quest_Part[udg_Quest_Index[7]] == 0 ) ) ) then
            call CreateItemLoc('I02J', GetUnitLoc(GetDyingUnit()))
        else
            if ( ( ( GetUnitTypeId(GetDyingUnit()) == 'n004' ) and ( udg_Quest_Part[udg_Quest_Index[3]] == 0 ) ) ) then
                call CreateItemLoc('I02L', GetUnitLoc(GetDyingUnit()))
            else
            endif
        endif
    endif
endfunction

function InitTrig_Trophy takes nothing returns nothing
    set gg_trg_Trophy=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Trophy, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(gg_trg_Trophy, function Trig_TrophyActions)
endfunction

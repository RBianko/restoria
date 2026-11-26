function Trig_IDBInitActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=udg_IDB_Count
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[GetForLoopIndexA()] ) ) then
            call DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3842")
            call DisplayTimedTextToForce(GetPlayersAll(), 30.00, ( "|cffffcc00Congratulations!" + ( " You killed: " + ( udg_IDB_BossName[GetForLoopIndexA()] + " |cffffcc00!|r" ) ) ))
            call DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3888")
            call DisplayTimedTextToForce(GetPlayersAll(), 30, "TRIGSTR_3764")
            set udg_IDB_Place=GetUnitLoc(GetDyingUnit())
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance1[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item1[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance2[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item2[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance3[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item3[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance4[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item4[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance5[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item5[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance6[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item6[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance7[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item7[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance8[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item8[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance9[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item9[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_IDB_Chance10[GetForLoopIndexA()] ) ) then
                call CreateItemLoc(udg_IDB_Item10[GetForLoopIndexA()], udg_IDB_Place)
                call DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
            else
            endif
            call DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3889")
            call RemoveLocation(udg_IDB_Place)
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_IDBInit takes nothing returns nothing
    set gg_trg_IDBInit=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_IDBInit, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(gg_trg_IDBInit, function Trig_IDBInitActions)
endfunction

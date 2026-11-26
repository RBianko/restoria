function Trig_IDInitActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=udg_ID_Count
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetUnitTypeId(GetDyingUnit()) == udg_ID_Mob[GetForLoopIndexA()] ) ) then
            set udg_ID_Place=GetUnitLoc(GetDyingUnit())
            set udg_ID_Random=GetRandomInt(1, 100)
            if ( ( udg_ID_Random <= udg_ID_Chance1[GetForLoopIndexA()] ) ) then
                call AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
                call DestroyEffect(bj_lastCreatedEffect)
                call CreateItemLoc(udg_ID_Item1[GetForLoopIndexA()], udg_ID_Place)
                call RemoveLocation(udg_ID_Place)
            else
                set udg_ID_Random=GetRandomInt(1, 100)
                if ( ( udg_ID_Random <= udg_ID_Chance2[GetForLoopIndexA()] ) ) then
                    call AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
                    call DestroyEffect(bj_lastCreatedEffect)
                    call CreateItemLoc(udg_ID_Item2[GetForLoopIndexA()], udg_ID_Place)
                    call RemoveLocation(udg_ID_Place)
                else
                    set udg_ID_Random=GetRandomInt(1, 100)
                    if ( ( udg_ID_Random <= udg_ID_Chance3[GetForLoopIndexA()] ) ) then
                        call AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
                        call DestroyEffect(bj_lastCreatedEffect)
                        call CreateItemLoc(udg_ID_Item3[GetForLoopIndexA()], udg_ID_Place)
                        call RemoveLocation(udg_ID_Place)
                    else
                        set udg_ID_Random=GetRandomInt(1, 100)
                        if ( ( udg_ID_Random <= udg_ID_Chance4[GetForLoopIndexA()] ) ) then
                            call AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
                            call DestroyEffect(bj_lastCreatedEffect)
                            call CreateItemLoc(udg_ID_Item4[GetForLoopIndexA()], udg_ID_Place)
                            call RemoveLocation(udg_ID_Place)
                        else
                            set udg_ID_Random=GetRandomInt(1, 100)
                            if ( ( udg_ID_Random <= udg_ID_Chance5[GetForLoopIndexA()] ) ) then
                                call AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
                                call DestroyEffect(bj_lastCreatedEffect)
                                call CreateItemLoc(udg_ID_Item5[GetForLoopIndexA()], udg_ID_Place)
                                call RemoveLocation(udg_ID_Place)
                            else
                            endif
                        endif
                    endif
                endif
            endif
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_IDInit takes nothing returns nothing
    set gg_trg_IDInit=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_IDInit, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddAction(gg_trg_IDInit, function Trig_IDInitActions)
endfunction

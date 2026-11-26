function Trig_Amatista_egg_spawnSpidersActions takes nothing returns nothing
    call TriggerSleepAction(GetRandomReal(9.00, 13.00))
    if ( ( IsUnitAliveBJ(udg_AmatistaEgg) == true ) and ( udg_BossPhase[1] >= 1 ) ) then
        call AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
        call CreateNUnitsAtLoc(1, 'n014', Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
        call TriggerSleepAction(1.00)
        if ( ( IsUnitAliveBJ(udg_AmatistaEgg) == true ) and ( udg_BossPhase[1] >= 1 ) ) then
            call AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
            call CreateNUnitsAtLoc(1, 'n015', Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
            call TriggerSleepAction(1.00)
            if ( ( IsUnitAliveBJ(udg_AmatistaEgg) == true ) and ( udg_BossPhase[1] >= 1 ) ) then
                call AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
                call CreateNUnitsAtLoc(1, 'n014', Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
                call TriggerSleepAction(1.00)
                if ( ( IsUnitAliveBJ(udg_AmatistaEgg) == true ) and ( udg_BossPhase[1] >= 1 ) ) then
                    call AddSpecialEffectLocBJ(udg_AmatistaEggSpawn, "Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl")
                    call CreateNUnitsAtLoc(1, 'n015', Player(PLAYER_NEUTRAL_AGGRESSIVE), udg_AmatistaEggSpawn, bj_UNIT_FACING)
                    call KillUnit(udg_AmatistaEgg)
                else
                endif
            else
            endif
        else
        endif
    else
    endif
endfunction

function InitTrig_Amatista_egg_spawnSpiders takes nothing returns nothing
    set gg_trg_Amatista_egg_spawnSpiders=CreateTrigger()
    call TriggerAddAction(gg_trg_Amatista_egg_spawnSpiders, function Trig_Amatista_egg_spawnSpidersActions)
endfunction

function Trig_Amatista_egg_createConditions takes nothing returns boolean
    return ( ( udg_BossPhase[1] == 2 ) )
endfunction

function Trig_Amatista_egg_createActions takes nothing returns nothing
    call CreateNUnitsAtLoc(1, 'e002', Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(udg_AmatistaGoTo), bj_UNIT_FACING)
    set udg_AmatistaEgg=GetLastCreatedUnit()
    set udg_AmatistaEggSpawn=GetUnitLoc(udg_AmatistaEgg)
    call SetUnitLifeBJ(udg_AmatistaEgg, ( 350.00 + ( I2R(udg_BossPPL[1]) * 200.00 ) ))
    call ConditionalTriggerExecute(gg_trg_Amatista_egg_spawnSpiders)
    call AddSpecialEffectLocBJ(GetRectCenter(udg_AmatistaGoTo), "Abilities\\Spells\\Undead\\Web\\WebTarget.mdl")
    set udg_AmatistaEffect[2]=bj_lastCreatedEffect
    call EnableTrigger(gg_trg_Amatista_egg_died)
endfunction

function InitTrig_Amatista_egg_create takes nothing returns nothing
    set gg_trg_Amatista_egg_create=CreateTrigger()
    call TriggerAddCondition(gg_trg_Amatista_egg_create, Condition(function Trig_Amatista_egg_createConditions))
    call TriggerAddAction(gg_trg_Amatista_egg_create, function Trig_Amatista_egg_createActions)
endfunction

function Trig_RespawnConditions takes nothing returns boolean
    return ( ( GetDyingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))] ) )
endfunction

function Trig_RespawnActions takes nothing returns nothing
    call StartTimerBJ(udg_ReviveHeroSeconds[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], false, 10.00)
    call CreateTimerDialogBJ(GetLastCreatedTimerBJ(), GetPlayerName(GetOwningPlayer(GetDyingUnit())))
    set udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]=GetLastCreatedTimerDialogBJ()
    call TimerDialogDisplayForPlayerBJ(true, udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], GetOwningPlayer(GetDyingUnit()))
    call TriggerSleepAction(10.00)
    call DestroyTimerDialog(udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))])
    call ReviveHeroLoc(GetDyingUnit(), GetRectCenter(gg_rct_HeroSpawn1stVillage), true)
    call PanCameraToTimedLocForPlayer(GetOwningPlayer(GetDyingUnit()), GetUnitLoc(GetDyingUnit()), 1.00)
    call SelectUnitForPlayerSingle(GetDyingUnit(), GetOwningPlayer(GetDyingUnit()))
    call AddSpecialEffectTargetUnitBJ("origin", GetDyingUnit(), "Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl")
    call DestroyEffect(bj_lastCreatedEffect)
endfunction

function InitTrig_Respawn takes nothing returns nothing
    set gg_trg_Respawn=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Respawn, EVENT_PLAYER_UNIT_DEATH)
    call TriggerAddCondition(gg_trg_Respawn, Condition(function Trig_RespawnConditions))
    call TriggerAddAction(gg_trg_Respawn, function Trig_RespawnActions)
endfunction

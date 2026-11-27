--===========================================================================
-- Trigger: Respawn
--===========================================================================
function Trig_RespawnConditions()
	return GetDyingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_RespawnActions()
	StartTimerBJ(udg_ReviveHeroSeconds[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], false, 10.00)
	CreateTimerDialogBJ(GetLastCreatedTimerBJ(), GetPlayerName(GetOwningPlayer(GetDyingUnit())))
	udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))] = GetLastCreatedTimerDialogBJ()
	TimerDialogDisplayForPlayerBJ(true, udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))], GetOwningPlayer(GetDyingUnit()))
	TriggerSleepAction(10.00)
	DestroyTimerDialog(udg_DeathTimer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))])
	ReviveHeroLoc(GetDyingUnit(), GetRectCenter(gg_rct_HeroSpawn1stVillage), true)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetDyingUnit()), GetUnitLoc(GetDyingUnit()), 1.00)
	SelectUnitForPlayerSingle(GetDyingUnit(), GetOwningPlayer(GetDyingUnit()))
	AddSpecialEffectTargetUnitBJ("origin", GetDyingUnit(), "Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Respawn()
	gg_trg_Respawn = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respawn, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respawn, Condition(Trig_RespawnConditions))
	TriggerAddAction(gg_trg_Respawn, Trig_RespawnActions)
end


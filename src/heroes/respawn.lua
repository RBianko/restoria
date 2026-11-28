-- Trigger: Respawn
function Trig_RespawnConditions()
	return GetDyingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_RespawnActions()
	local hero = GetDyingUnit()
	local owner = GetOwningPlayer(hero)
	local i = GetConvertedPlayerId(owner)
	StartTimerBJ(udg_ReviveHeroSeconds[i], false, 10.00)
	udg_DeathTimer[i] = CreateTimerDialogBJ(GetLastCreatedTimerBJ(), GetPlayerName(owner))
	TimerDialogDisplayForPlayerBJ(true, udg_DeathTimer[i], owner)
	TriggerSleepAction(10.00)
	DestroyTimerDialog(udg_DeathTimer[i])
	ReviveHero(hero, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage), true)
	if GetLocalPlayer() == owner then
		PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 1.00)
	end
	SelectUnitForPlayerSingle(hero, owner)
	DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl", hero, "origin"))
end

function InitTrig_Respawn()
	gg_trg_Respawn = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respawn, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respawn, Condition(Trig_RespawnConditions))
	TriggerAddAction(gg_trg_Respawn, Trig_RespawnActions)
end

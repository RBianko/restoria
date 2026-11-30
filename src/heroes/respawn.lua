Respawn = {}

do
	local deaths = {}

	-- A revive that came first (Resurrection) ends the pending respawn: its dialog goes at once, the sleep returns quietly.
	function Respawn.revived(hero)
		local i = GetConvertedPlayerId(GetOwningPlayer(hero))
		local death = deaths[i]
		if death == nil or death.hero ~= hero or death.done then
			return
		end
		death.done = true
		DestroyTimerDialog(death.dialog)
		PauseTimer(death.timer)
	end

	local function inside(r, x, y)
		return r ~= nil and x >= GetRectMinX(r) and x <= GetRectMaxX(r) and y >= GetRectMinY(r) and y <= GetRectMaxY(r)
	end

	-- A hero who dies inside a zone rect revives at that zone's spawn; a zone with a missing rect is skipped.
	function Respawn.spawnRect(x, y)
		if gg_rct_GravewatchRespawn ~= nil and (inside(gg_rct_DeadlyWay, x, y) or inside(gg_rct_DeadlyWaySouth, x, y)) then
			return gg_rct_GravewatchRespawn
		end
		return gg_rct_HeroSpawn1stVillage
	end

	function Respawn.pending(hero)
		local death = deaths[GetConvertedPlayerId(GetOwningPlayer(hero))]
		return death ~= nil and death.hero == hero and not death.done
	end

	function Trig_RespawnConditions()
		return GetDyingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
	end

	function Trig_RespawnActions()
		local hero = GetDyingUnit()
		local owner = GetOwningPlayer(hero)
		local i = GetConvertedPlayerId(owner)
		local spawn = Respawn.spawnRect(GetUnitX(hero), GetUnitY(hero))
		StartTimerBJ(udg_ReviveHeroSeconds[i], false, 10.00)
		udg_DeathTimer[i] = CreateTimerDialogBJ(GetLastCreatedTimerBJ(), GetPlayerName(owner))
		TimerDialogDisplayForPlayerBJ(true, udg_DeathTimer[i], owner)
		local death = {hero = hero, dialog = udg_DeathTimer[i], timer = udg_ReviveHeroSeconds[i]}
		deaths[i] = death
		TriggerSleepAction(10.00)
		if death.done or deaths[i] ~= death then
			return
		end
		death.done = true
		DestroyTimerDialog(death.dialog)
		if UnitAlive(hero) then
			return
		end
		ReviveHero(hero, GetRectCenterX(spawn), GetRectCenterY(spawn), true)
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
end

--===========================================================================
-- Trigger: roll
--===========================================================================
function Trig_rollActions()
	DisplayTextToForce(GetPlayersAll(), ((udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. GetPlayerName(GetTriggerPlayer())) .. "|r rolled |cffffcc00") .. (I2S(GetRandomInt(1, 100)) .. " / 100.|r"))
end

--===========================================================================
function InitTrig_roll()
	gg_trg_roll = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(0), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(1), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(2), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(3), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(4), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(5), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(6), "-roll", true)
	TriggerAddAction(gg_trg_roll, Trig_rollActions)
end

--===========================================================================
-- Trigger: delete item
--===========================================================================
function Trig_delete_itemFunc001Func002A()
	UnitRemoveItemFromSlotSwapped(S2I(SubStringBJ(GetEventPlayerChatString(), 3, 4)), GetEnumUnit())
	RemoveItem(GetLastRemovedItem())
end

function Trig_delete_itemActions()
	if SubStringBJ(GetEventPlayerChatString(), 2, 3) == "d" then
		ForGroupBJ(YDWEGetUnitsSelectedAllNull(GetTriggerPlayer()), Trig_delete_itemFunc001Func002A)
		DestroyGroup(bj_lastCreatedGroup)
	end
end

--===========================================================================
function InitTrig_delete_item()
	gg_trg_delete_item = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(6), "-", false)
	TriggerAddAction(gg_trg_delete_item, Trig_delete_itemActions)
end

--===========================================================================
-- Trigger: clear
--===========================================================================
function Trig_clearActions()
	ClearTextMessagesBJ(YDWEGetPlayersByMapControlNull(GetPlayerController(GetTriggerPlayer())))
end

--===========================================================================
function InitTrig_clear()
	gg_trg_clear = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(0), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(1), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(2), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(3), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(4), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(5), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(6), "-clear", true)
	TriggerAddAction(gg_trg_clear, Trig_clearActions)
end

--===========================================================================
-- Trigger: zoom
--===========================================================================
function Trig_zoomActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5, 1000)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B, 2500)
	if SubStringBJ(GetEventPlayerChatString(), 2, 4) == "zm" then
		SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, 2200.00, 1.00)
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  2200")
			DestroyForce(udg_TempForce)
		end
	end
	if SubStringBJ(GetEventPlayerChatString(), 2, 6) == "zoom " then
		if (S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) >= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5)) and (S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) <= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B)) then
			SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, S2R(SubStringBJ(GetEventPlayerChatString(), 7, 11)), 1.00)
			if udg_VKSetup[4] >= 1 then
				udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
				DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  " .. SubStringBJ(GetEventPlayerChatString(), 7, 11))
				DestroyForce(udg_TempForce)
			end
		else
			if S2I(SubStringBJ(GetEventPlayerChatString(), 7, 8)) == 1 then
				ResetToGameCameraForPlayer(GetTriggerPlayer(), 1.00)
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  default")
					DestroyForce(udg_TempForce)
				end
			else
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  not valid distance")
					DestroyForce(udg_TempForce)
				end
			end
		end
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_zoom()
	gg_trg_zoom = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(6), "-", false)
	TriggerAddAction(gg_trg_zoom, Trig_zoomActions)
end

--===========================================================================
-- Trigger: time loop
--===========================================================================
function Trig_time_loopActions()
	udg_TimeOfGame = udg_TimeOfGame + 1
end

--===========================================================================
function InitTrig_time_loop()
	gg_trg_time_loop = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_time_loop, 60.00)
	TriggerAddAction(gg_trg_time_loop, Trig_time_loopActions)
end

--===========================================================================
-- Trigger: time
--===========================================================================
function Trig_timeConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 5) == "time"
end

function Trig_timeActions()
	DisplayTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), "You played: " .. ("|cffffcc00" .. (I2S(udg_TimeOfGame) .. "|r minutes.")))
end

--===========================================================================
function InitTrig_time()
	gg_trg_time = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(6), "-", false)
	TriggerAddCondition(gg_trg_time, Condition(Trig_timeConditions))
	TriggerAddAction(gg_trg_time, Trig_timeActions)
end

--===========================================================================
-- Trigger: gameinfo
--===========================================================================
function Trig_gameinfoConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 9) == "gameinfo"
end

function Trig_gameinfoActions()
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4818")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4831")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4832")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4833")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4834")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4835")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4836")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4837")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4838")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4839")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4840")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "TRIGSTR_4841")
end

--===========================================================================
function InitTrig_gameinfo()
	gg_trg_gameinfo = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(6), "-", false)
	TriggerAddCondition(gg_trg_gameinfo, Condition(Trig_gameinfoConditions))
	TriggerAddAction(gg_trg_gameinfo, Trig_gameinfoActions)
end

--===========================================================================
-- Trigger: siucide
--===========================================================================
function Trig_siucideConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 8) == "suicide"
end

function Trig_siucideActions()
	KillUnit(udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())])
end

--===========================================================================
function InitTrig_siucide()
	gg_trg_siucide = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(6), "-", false)
	TriggerAddCondition(gg_trg_siucide, Condition(Trig_siucideConditions))
	TriggerAddAction(gg_trg_siucide, Trig_siucideActions)
end


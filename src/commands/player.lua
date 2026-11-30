-- Trigger: roll
function Trig_rollActions()
	DisplayTextToForce(GetPlayersAll(), ((udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. GetPlayerName(GetTriggerPlayer())) .. "|r rolled |cffffcc00") .. (I2S(GetRandomInt(1, 100)) .. " / 100.|r"))
end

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

-- Trigger: delete item
function Trig_delete_itemActions()
	local command = GetEventPlayerChatString()
	local slot = S2I(SubString(command, 2, 3))
	if StringLength(command) ~= 3 or SubString(command, 1, 2) ~= "d" or slot < 1 or slot > bj_MAX_INVENTORY then
		return
	end
	local p = GetTriggerPlayer()
	local selected = CreateGroup()
	GroupEnumUnitsSelected(selected, p, nil)
	ForGroup(selected, function()
		local u = GetEnumUnit()
		local it = UnitItemInSlot(u, slot - 1)
		if GetOwningPlayer(u) == p and it ~= nil then
			RemoveItem(it)
		end
	end)
	DestroyGroup(selected)
end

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

-- Trigger: clear
function Trig_clearActions()
	if GetLocalPlayer() == GetTriggerPlayer() then
		ClearTextMessages()
	end
end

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

-- Trigger: zoom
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

-- Trigger: time loop
function Trig_time_loopActions()
	udg_TimeOfGame = udg_TimeOfGame + 1
end

function InitTrig_time_loop()
	gg_trg_time_loop = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_time_loop, 60.00)
	TriggerAddAction(gg_trg_time_loop, Trig_time_loopActions)
end

-- Trigger: time
function Trig_timeConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 5) == "time"
end

function Trig_timeActions()
	DisplayTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), "You played: " .. ("|cffffcc00" .. (I2S(udg_TimeOfGame) .. "|r minutes.")))
end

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

-- Trigger: gameinfo
function Trig_gameinfoConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 9) == "gameinfo"
end

function Trig_gameinfoActions()
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Gold and Experience are distributed to all heroes in the area of 900 from a killed enemy.")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Experience gained = ((Random number between 2 and 5) + ((Enemy Max HP + Enemy Max Mp) / 15) + (Enemy Level)) x Experience Rating) x Experience Rating")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Experience rating = 0.93 + 0.07 for each player.")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Experience is only given for enemies with a difference of 5 levels.\nFor each Level difference between hero and enemy, experience is reduced by 10%.")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Gold is given for each enemy killed according to the following fomula:")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "For enemies from 1 to 10 Level - (Random number from 1 to 2) + (Enemy Level / 2)\nFor enemies from 11 to 20 Level - (Random number from 2 to 3) + (Enemy Level / 2)\nFor enemies between 21 and 30 Level - (Random number between 3 and 5) + (Enemy Level / 2)\nFor enemies between 31 and 40 Level - (Random number between 5 and 7) + (Enemy Level / 2)")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Gold for Gold Coins - (Random number between 10 and 15) + (Hero Level x 2)")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cff999999Enemy statistics is also based on Players count: damage and attack speed is adjusted.|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
end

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

-- Trigger: siucide
function Trig_siucideConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 8) == "suicide"
end

function Trig_siucideActions()
	KillUnit(udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())])
end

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

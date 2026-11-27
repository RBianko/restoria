--===========================================================================
-- Trigger: Unit Event
--===========================================================================
function Trig_Unit_EventActions()
	--  
	-- Functionality credits go to Nestharus (for vJass UnitEvent) and grim001 (for AutoEvents)
	--  
	if udg_DEvAbility == 0 then
		--  
		-- Copy Death Event Ability from Object Editor, then set DEvAbility to it as follows
		--  
		udg_DEvAbility = FourCC("A002")
		--  
		ExecuteFunc("InitDeathEvent")
	end
	if udg_UnitIndexEvent == 1.00 then
		UnitAddAbilityBJ(udg_DEvAbility, udg_UDexUnits[udg_UDex])
		UnitMakeAbilityPermanent(udg_UDexUnits[udg_UDex], true, udg_DEvAbility)
		UnitAddAbilityBJ(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex])
		udg_DEvBlock[udg_UDex] = true
		udg_IsUnitAlive[udg_UDex] = true
		ExecuteFunc("DEvCheckDeathProxy")
	else
		udg_IsUnitAlive[udg_UDex] = false
		udg_IsUnitReincarnating[udg_UDex] = false
		udg_DEvRemoved[udg_UDex] = false
		if udg_CargoTransportUnit[udg_UDex] ~= nil then
			ExecuteFunc("CEvFireUnload")
		end
		if udg_CargoTransportGroup[udg_UDex] ~= nil then
			DestroyGroup(udg_CargoTransportGroup[udg_UDex])
			udg_CargoTransportGroup[udg_UDex] = nil
		end
	end
end

function CEvFireUnload()
	GroupRemoveUnitSimple(udg_UDexUnits[udg_UDex], udg_CargoTransportGroup[GetUnitUserData(udg_CargoTransportUnit[udg_UDex])])
	if udg_CEvSpecial[udg_UDex] == true then
		udg_CEvSpecial[udg_UDex] = false
		udg_CEvNext[udg_CEvPrev[udg_UDex]] = udg_CEvNext[udg_UDex]
		udg_CEvPrev[udg_CEvNext[udg_UDex]] = udg_CEvPrev[udg_UDex]
		udg_CEvPrev[udg_UDex] = 0
		if udg_CEvNext[0] == 0 then
			PauseTimerBJ(true, udg_CEvUnloadTimer)
		end
	end
	udg_CEvBlock[udg_UDex] = true
	udg_CargoEvent = 0.00
	udg_CargoEvent = 2.00
	udg_CargoEvent = 0.00
	udg_CEvBlock[udg_UDex] = false
	if (not IsUnitLoaded(udg_UDexUnits[udg_UDex]) or IsUnitType(udg_CargoTransportUnit[udg_UDex], UNIT_TYPE_DEAD)) or (GetUnitTypeId(udg_CargoTransportUnit[udg_UDex]) == 0) then
		udg_CargoTransportUnit[udg_UDex] = nil
	end
end

function DEvOnDeath()
	local pdex = udg_UDex
	udg_UDex = GetUnitUserData(GetTriggerUnit())
	if udg_UDex ~= 0 then
		udg_IsUnitAlive[udg_UDex] = false
		udg_DeathEvent = 0.00
		udg_DeathEvent = 1.00
		udg_DeathEvent = 0.00
		if udg_CargoTransportUnit[udg_UDex] ~= nil then
			CEvFireUnload()
		end
	end
	udg_UDex = pdex
	return false
end

function DEvCheckDeath()
	udg_UDex = udg_DEvList[0]
	udg_DEvList[0] = 0
	while true do
		if udg_UDex == 0 then break end
		if udg_DEvBlock[udg_UDex] == true then
			udg_DEvBlock[udg_UDex] = false
		else
			if udg_IsUnitAlive[udg_UDex] == true then
				udg_IsUnitAlive[udg_UDex] = false
				udg_IsUnitReincarnating[udg_UDex] = true
				udg_DeathEvent = 0.50
				udg_DeathEvent = 0.00
			end
		end
		udg_UDex = udg_DEvList[udg_UDex]
	end
end

function DEvCheckDeathProxy()
	if udg_DEvList[0] == 0 then
		TimerStart(udg_DEvTimer, 0, false, DEvCheckDeath)
	end
	udg_DEvList[udg_UDex] = udg_DEvList[0]
	udg_DEvList[0] = udg_UDex
end

function DEvOnOrder()
	local pdex = udg_UDex
	udg_UDex = GetUnitUserData(GetFilterUnit())
	if udg_UDex ~= 0 then
		if GetUnitAbilityLevelSwapped(udg_DEvAbility, udg_UDexUnits[udg_UDex]) == 0 then
			if udg_DEvRemoved[udg_UDex] == false then
				udg_DEvRemoved[udg_UDex] = true
				udg_DeathEvent = 0.00
				udg_DeathEvent = 3.00
				udg_DeathEvent = 0.00
			end
		else
			if udg_IsUnitAlive[udg_UDex] == false then
				udg_IsUnitAlive[udg_UDex] = true
				udg_DeathEvent = 0.00
				udg_DeathEvent = 2.00
				udg_DeathEvent = 0.00
				udg_IsUnitReincarnating[udg_UDex] = false
			else
				if IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_DEAD) then
					if udg_DEvBlock[udg_UDex] == true then
						udg_IsUnitAlive[udg_UDex] = false
						udg_DeathEvent = 0.00
						udg_DeathEvent = 1.00
						udg_DeathEvent = 0.00
					else
						if (udg_CEvSpecial[udg_UDex] == true) and (IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_HERO) == true) then
						else
							DEvCheckDeathProxy()
						end
					end
				else
					if GetUnitAbilityLevelSwapped(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex]) == 0 then
						UnitAddAbilityBJ(udg_DEvAbilityTemp, udg_UDexUnits[udg_UDex])
						udg_UnitTypeEvent = 0.00
						udg_UnitTypeEvent = 1.00
						udg_UnitTypeEvent = 0.00
					end
				end
			end
		end
		if (((udg_CargoTransportUnit[udg_UDex] ~= nil) and not udg_CEvBlock[udg_UDex]) and not IsUnitLoaded(udg_UDexUnits[udg_UDex])) or IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_DEAD) then
			CEvFireUnload()
		end
	end
	udg_UDex = pdex
	return false
end

function CEvUnloadChecker()
	udg_UDex = udg_CEvNext[0]
	while true do
		if udg_UDex == 0 then break end
		if IsUnitLoadedBJ(udg_UDexUnits[udg_UDex]) == false then
			CEvFireUnload()
		end
		udg_UDex = udg_CEvNext[udg_UDex]
	end
end

function CEvStartChecker()
	if udg_CEvNext[0] == 0 then
		TimerStart(udg_CEvUnloadTimer, 0.03125, true, CEvUnloadChecker)
	end
	udg_CEvSpecial[udg_UDex] = true
	udg_CEvPrev[udg_CEvNext[0]] = udg_UDex
	udg_CEvNext[udg_UDex] = udg_CEvNext[0]
	udg_CEvNext[0] = udg_UDex
end

function CEvOnLoad()
	local pdex = udg_UDex
	local l__udg_TempInteger = 0
	udg_UDex = GetUnitUserData(GetTriggerUnit())
	if udg_UDex ~= 0 then
		if udg_CargoTransportUnit[udg_UDex] ~= nil then
			CEvFireUnload()
		end
		if udg_IsUnitAlive[udg_UDex] == false then
			CEvStartChecker()
		end
		udg_CargoTransportUnit[udg_UDex] = GetTransportUnitBJ()
		l__udg_TempInteger = GetUnitUserData(udg_CargoTransportUnit[udg_UDex])
		if udg_CargoTransportGroup[l__udg_TempInteger] == nil then
			udg_CargoTransportGroup[l__udg_TempInteger] = CreateGroup()
		end
		GroupAddUnitSimple(udg_UDexUnits[udg_UDex], udg_CargoTransportGroup[l__udg_TempInteger])
		udg_CargoEvent = 0.00
		udg_CargoEvent = 1.00
		udg_CargoEvent = 0.00
	end
	udg_UDex = pdex
	return false
end

function CEvOnPause()
	local pdex = udg_UDex
	udg_UDex = GetUnitUserData(GetFilterUnit())
	if ((IsUnitPausedBJ(udg_UDexUnits[udg_UDex]) == true) and (udg_CargoTransportUnit[udg_UDex] ~= nil)) and (udg_CEvSpecial[udg_UDex] == false) then
		CEvStartChecker()
	end
	udg_UDex = pdex
	return false
end

function InitDeathEvent()
	local i = 15
	local p = nil
	local d = CreateTrigger()
	local l = CreateTrigger()
	local t = GetTriggeringTrigger()
	local o = Filter(DEvOnOrder)
	local u = Filter(CEvOnPause)
	TriggerAddCondition(d, Filter(DEvOnDeath))
	TriggerAddCondition(l, Filter(CEvOnLoad))
	while true do
		p = Player(i)
		SetPlayerAbilityAvailable(p, udg_DEvAbility, false)
		SetPlayerAbilityAvailable(p, udg_DEvAbilityTemp, false)
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, o)
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, u)
		TriggerRegisterPlayerUnitEvent(d, p, EVENT_PLAYER_UNIT_DEATH, nil)
		TriggerRegisterPlayerUnitEvent(l, p, EVENT_PLAYER_UNIT_LOADED, nil)
		if i == 0 then break end
		i = i - 1
	end
	d = nil
	l = nil
	o = nil
	p = nil
	t = nil
	u = nil
	DestroyGroup(udg_CargoTransportGroup[0])
	udg_CargoTransportGroup[0] = nil
end

--===========================================================================
function InitTrig_Unit_Event()
	gg_trg_Unit_Event = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Unit_Event, "udg_UnitIndexEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_Unit_Event, "udg_UnitIndexEvent", EQUAL, 2.00)
	TriggerAddAction(gg_trg_Unit_Event, Trig_Unit_EventActions)
end


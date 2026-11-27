EVENT_UNIT_INDEX = 0
EVENT_UNIT_DEINDEX = 1
UnitDex__IndexTrig = {}
UnitDex__Index = 0
UnitDex__E = -1
UnitDex__FilterEnter = nil
s__UnitDex_Enabled = true
s__UnitDex_LastIndex = 0
s__UnitDex_Initialized = false
s__UnitDex_Unit = {}
s__UnitDex_Count = 0
s__UnitDex_List = __jarray(0)
s__UnitDex_DETECT_LEAVE_ABILITY = FourCC("A04T")
s__UnitDex_ALLOW_DEBUGGING = true
s__UnitDex_Counter = 0
st__UnitDex_Remove = nil
--Generated method caller for UnitDex.Remove
function sc__UnitDex_Remove(u, runEvents)
	f__arg_unit1 = u
	f__arg_boolean1 = runEvents
	TriggerEvaluate(st__UnitDex_Remove)
	return f__result_boolean
end

function GetUnitId(whichUnit)
	return GetUnitUserData(whichUnit)
end

function GetUnitById(index)
	return s__UnitDex_Unit[index]
end

function GetIndexedUnit()
	return s__UnitDex_Unit[s__UnitDex_LastIndex]
end

function GetIndexedUnitId()
	return s__UnitDex_LastIndex
end

function IsUnitIndexed(u)
	return s__UnitDex_Unit[GetUnitUserData(u)] ~= nil
end

function UnitDexEnable(flag)
	s__UnitDex_Enabled = flag
end

function IsIndexingEnabled()
	return s__UnitDex_Enabled
end

function RegisterUnitIndexEvent(func, eventtype)
	return TriggerAddCondition(UnitDex__IndexTrig[eventtype], func)
end

function RemoveUnitIndexEvent(c, eventtype)
	TriggerRemoveCondition(UnitDex__IndexTrig[eventtype], c)
end

function TriggerRegisterUnitIndexEvent(t, eventtype)
	TriggerRegisterVariableEvent(t, "UnitDex__E", EQUAL, eventtype)
end

function OnUnitIndex(func)
	return TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_INDEX], Filter(func))
end

function OnUnitDeindex(func)
	return TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(func))
end

function UnitDexRemove(u, runEvents)
	return sc__UnitDex_Remove(u, runEvents)
end

--Implemented from module UnitDex__UnitDexConfig:
-- The raw code of the leave detection ability.
-- Allow debug messages (debug mode must also be on)
-- Uncomment the lines below to define a filter for units being indexed
--Implemented from module UnitDex__UnitDexCore:
function s__UnitDex_Remove(u, runEvents)
	local i = 0
	if s__UnitDex_Unit[GetUnitUserData(u)] ~= nil then
		i = GetUnitUserData(u)
		s__UnitDex_List[i] = UnitDex__Index
		UnitDex__Index = i
		GroupRemoveUnit(s__UnitDex_Group, u)
		SetUnitUserData(u, 0)
		if runEvents then
			s__UnitDex_LastIndex = i
			UnitDex__E = EVENT_UNIT_DEINDEX
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX])
			UnitDex__E = -1
		end
		s__UnitDex_Unit[i] = nil
		s__UnitDex_Count = s__UnitDex_Count - 1
		return true
	end
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onGameStart()
	local i = 0
	local ENUM_GROUP = CreateGroup()
	-- Index preplaced units
	while true do
		GroupEnumUnitsOfPlayer(ENUM_GROUP, Player(i), UnitDex__FilterEnter)
		i = i + 1
		if i == bj_MAX_PLAYER_SLOTS then break end
	end
	DestroyGroup(ENUM_GROUP)
	ENUM_GROUP = nil
	-- run init triggers
	i = 1
	while true do
		if i > s__UnitDex_Counter then break end
		s__UnitDex_LastIndex = i
		TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_INDEX])
		UnitDex__E = EVENT_UNIT_INDEX
		UnitDex__E = -1
		i = i + 1
	end
	s__UnitDex_LastIndex = s__UnitDex_Counter
	s__UnitDex_Initialized = true
	UnitDex__FilterEnter = nil
	DestroyTimer(GetExpiredTimer())
end

function s__UnitDex_UnitDex__UnitDexCore___onEnter()
	local u = GetFilterUnit()
	local i = GetUnitUserData(u)
	local t = UnitDex__Index
	if (i == 0) and s__UnitDex_Enabled then
		-- If a filter was defined pass the unit through it.
		-- Handle debugging
		-- Add to group of indexed units
		GroupAddUnit(s__UnitDex_Group, u)
		-- Give unit the leave detection ability
		UnitAddAbility(u, s__UnitDex_DETECT_LEAVE_ABILITY)
		UnitMakeAbilityPermanent(u, true, s__UnitDex_DETECT_LEAVE_ABILITY)
		-- Allocate index
		if UnitDex__Index ~= 0 then
			UnitDex__Index = s__UnitDex_List[t]
		else
			s__UnitDex_Counter = s__UnitDex_Counter + 1
			t = s__UnitDex_Counter
		end
		s__UnitDex_List[t] = -1
		s__UnitDex_LastIndex = t
		s__UnitDex_Unit[t] = u
		s__UnitDex_Count = s__UnitDex_Count + 1
		-- Store the index
		SetUnitUserData(u, t)
		if s__UnitDex_Initialized then
			-- Execute custom events registered with RegisterUnitIndexEvent
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_INDEX])
			-- Handle TriggerRegisterUnitIndexEvent
			UnitDex__E = EVENT_UNIT_INDEX
			-- Reset so the event can occur again
			UnitDex__E = -1
		end
	end
	u = nil
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onLeave()
	local u = nil
	local i = 0
	-- Check if order is undefend.
	if s__UnitDex_Enabled and (GetIssuedOrderId() == 852056) then
		u = GetTriggerUnit()
		-- If unit was killed (not removed) then don't continue
		if GetUnitAbilityLevel(u, s__UnitDex_DETECT_LEAVE_ABILITY) ~= 0 then
			u = nil
			return false
		end
		i = GetUnitUserData(u)
		-- If unit has been indexed then deindex it
		if ((i > 0) and (i <= s__UnitDex_Counter)) and (u == s__UnitDex_Unit[i]) then
			-- Recycle the index
			s__UnitDex_List[i] = UnitDex__Index
			UnitDex__Index = i
			s__UnitDex_LastIndex = i
			-- Remove to group of indexed units
			GroupRemoveUnit(s__UnitDex_Group, u)
			-- Execute custom events without any associated triggers
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX])
			-- Handle TriggerRegisterUnitIndexEvent
			UnitDex__E = EVENT_UNIT_DEINDEX
			-- Remove entry
			SetUnitUserData(u, 0)
			s__UnitDex_Unit[i] = nil
			-- Decrement unit count
			s__UnitDex_Count = s__UnitDex_Count - 1
			-- Reset so the event can occur again
			UnitDex__E = -1
		end
		u = nil
	end
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onInit()
	local t = CreateTrigger()
	local i = 0
	local p = nil
	local u = nil
	local reg = CreateRegion()
	local world = GetWorldBounds()
	UnitDex__FilterEnter = Filter(s__UnitDex_UnitDex__UnitDexCore___onEnter)
	-- Begin to index units when they enter the map
	RegionAddRect(reg, world)
	TriggerRegisterEnterRegion(CreateTrigger(), reg, UnitDex__FilterEnter)
	RemoveRect(world)
	world = nil
	TriggerAddCondition(t, Filter(s__UnitDex_UnitDex__UnitDexCore___onLeave))
	UnitDex__IndexTrig[EVENT_UNIT_INDEX] = CreateTrigger()
	UnitDex__IndexTrig[EVENT_UNIT_DEINDEX] = CreateTrigger()
	while true do
		p = Player(i)
		-- Detect "undefend"
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, nil)
		-- Hide the detect ability from players
		SetPlayerAbilityAvailable(p, s__UnitDex_DETECT_LEAVE_ABILITY, false)
		i = i + 1
		if i == bj_MAX_PLAYER_SLOTS then break end
	end
	TimerStart(CreateTimer(), 0, false, s__UnitDex_UnitDex__UnitDexCore___onGameStart)
end

function UnitDex__CreateHandles()
	s__UnitDex_Group = CreateGroup()
end

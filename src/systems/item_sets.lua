--===========================================================================
-- Trigger: Set Setup
--===========================================================================
function Trig_Set_SetupFunc001A()
	SetPlayerAbilityAvailableBJ(false, FourCC("A04Z"), GetEnumPlayer())
	SetPlayerAbilityAvailableBJ(false, FourCC("A02G"), GetEnumPlayer())
	SetPlayerAbilityAvailableBJ(false, FourCC("A054"), GetEnumPlayer())
	SetPlayerAbilityAvailableBJ(false, FourCC("A058"), GetEnumPlayer())
end

function Trig_Set_SetupActions()
	ForForce(GetPlayersAll(), Trig_Set_SetupFunc001A)
end

--===========================================================================
function InitTrig_Set_Setup()
	gg_trg_Set_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Set_Setup, Trig_Set_SetupActions)
end

--===========================================================================
-- Trigger: ISS Initialization
--===========================================================================
function Trig_ISS_InitializationActions()
	udg_No_Ability = FourCC("AUan")
	InitHashtableBJ()
	udg_ISS_Hashtable = bj_lastCreatedHashtable
	udg_No_Ability = 0
	-- BANDITS
	udg_ISS_Param_Tooltip = FourCC("A04Z")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01I")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01K")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01J")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A02V")
	udg_ISS_Param_Ability_Array[2] = FourCC("A03L")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I027")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I028")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I026")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
	-- SAGES
	udg_ISS_Param_Tooltip = FourCC("A02G")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01L")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01M")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01N")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A00G")
	udg_ISS_Param_Ability_Array[2] = FourCC("A00L")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I02M")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I02N")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I02O")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
	-- WARLORDS
	udg_ISS_Param_Tooltip = FourCC("A054")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01H")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01P")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01O")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A00X")
	udg_ISS_Param_Ability_Array[2] = FourCC("A03R")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I01E")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I02B")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I021")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
	-- HUNTRESS
	udg_ISS_Param_Tooltip = FourCC("A058")
	udg_ISS_Param_Buff_Array[0] = FourCC("B01Q")
	udg_ISS_Param_Buff_Array[1] = FourCC("B01R")
	udg_ISS_Param_Buff_Array[2] = FourCC("B01S")
	udg_ISS_Param_Ability_Array[0] = udg_No_Ability
	udg_ISS_Param_Ability_Array[1] = FourCC("A02V")
	udg_ISS_Param_Ability_Array[2] = FourCC("A05C")
	udg_ISS_Param_Ability_Number = 2
	udg_ISS_Param_Item_Type_Array[0] = FourCC("I01Q")
	udg_ISS_Param_Item_Type_Array[1] = FourCC("I024")
	udg_ISS_Param_Item_Type_Array[2] = FourCC("I01R")
	udg_ISS_Param_Item_Type_Number = 2
	TriggerExecute(udg_ISS_Trigger_Create_Set)
end

--===========================================================================
function InitTrig_ISS_Initialization()
	gg_trg_ISS_Initialization = CreateTrigger()
	TriggerAddAction(gg_trg_ISS_Initialization, Trig_ISS_InitializationActions)
end

--===========================================================================
-- Trigger: ISS System
--===========================================================================
--TESH.scrollpos=89
--TESH.alwaysfold=0
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  Wietlol's Item Set System 1.4 01/04/2015
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Description:
--      This system is made to create item sets.
--      You must configure the item sets that you want them to be and the system will do the rest.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  How to install:
--      1. Copy or create all variables that are used in this map into your map.
--      2. Copy all triggers from the Item Set System (ISS) category and paste it into your map.
--      3. Create and register some items and abilities.
--      4. Enjoy your Item Set System.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Feature list:
--      This system can make item sets... thats it :)
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Variable explaination:
--////////////////////////
--      Map Initialization:
--      - ISS_Trigger_Create_Set         - trigger
--          This is the function that saves item-types and abilities to an item set.
--          
--      - ISS_Hashtable                 - hashtable
--          This is the hashtable that is used to save the data of the item sets.
--          
--      - No_Ability                    - ability (integer in JASS)
--          This is a null-variable. It is used to set ability variables back to null/0
--      
--////////////////////////
--      Parameters:
--      - ISS_Param_Index               - integer
--          This is a unique code for each item set.
--          Under this integer, the data of the item set is saved.
--          
--      - ISS_Param_Ability_Array[]     - ability[] (integer array in JASS)
--          This is an array of the abilities that an item set gives to the unit.
--          
--      - ISS_Param_Ability_Number      - integer
--          This is the amount of abilities that an item set has.
--          
--      - ISS_Param_Buff_Array[]        - buff[] (integer array in JASS)
--          This is an array of the buffs for instant replacing of the buff.
--          It uses ISS_Param_Ability_Number as well for the amount.
--          
--      - ISS_Param_Item_Type_Array[]   - item-type[] (itemtype array in JASS)
--          This is an array of all the items that an item set has.
--          
--      - ISS_Param_Item_Type_Number    - integer
--          This is the amount of item-types that an item set has.
--          
--      - ISS_Param_Tooltip             - ability (integer in JASS)
--          This is the ability that makes the toolip buff for the unit.
--          
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Changelog:
--      1.4 - 01/04/2015 - Buff Configuration Version.
--          Fixed double-buff-bug by adding buff removal and buff configuration.
--          Now automatically creates index numbers.
--          Fixed a few leaks and optimized code a bit.
--          Added condition to triggers for people who want to use TriggerEvaluate() instead of TriggerExecute().
--          
--      1.3 - 03/02/2015 - Update on review of IcemanBo, Edo494 and Mythic.
--          Merged the Save_Set and Save_Ability triggers to one Create_Set trigger.
--          Function names are smaller.
--          Local variable leaks removed.
--          
--      1.2 - 28/01/2015 - Update of reworked system.
--          Now all code is inside one trigger.
--          Functions can be called using global variables.
--          
--      1.1 - First official release on the Hive.
--          
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--  Known bugs:
--      - None
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  This code is handling item sets on units.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--This function adds a stack of an item set.
function ISS_Add_Stack()
	local u = nil
	local unitId = 0
	local index = LoadInteger(udg_ISS_Hashtable, GetItemTypeId(GetManipulatedItem()), 0)
	local level = 0
	local abilityId = 0
	local buffId = 0
	local tooltip = 0
	--The item is not attached to an item set.
	if index == 0 then
		return false
	end
	u = GetManipulatingUnit()
	unitId = GetHandleId(u)
	level = LoadInteger(udg_ISS_Hashtable, unitId, index)
	abilityId = LoadInteger(udg_ISS_Hashtable, index, (level * 2) + 1)
	buffId = LoadInteger(udg_ISS_Hashtable, index, level * 2)
	tooltip = LoadInteger(udg_ISS_Hashtable, index, 0)
	SaveInteger(udg_ISS_Hashtable, unitId, index, level + 1)
	UnitRemoveAbility(u, buffId)
	--Increase the level of the tooltip
	if GetUnitAbilityLevel(u, tooltip) > 0 then
		SetUnitAbilityLevel(u, tooltip, level + 1)
	else
		UnitAddAbility(u, tooltip)
	end
	--Increase the level of the effect.
	if abilityId ~= 0 then
		if GetUnitAbilityLevel(u, abilityId) > 0 then
			IncUnitAbilityLevel(u, abilityId)
		else
			UnitAddAbility(u, abilityId)
		end
	end
	u = nil
	return false
end

--This function removes a stack of an item set.
function ISS_Remove_Stack()
	local u = nil
	local unitId = 0
	local index = LoadInteger(udg_ISS_Hashtable, GetItemTypeId(GetManipulatedItem()), 0)
	local level = 0
	local abilityId = 0
	local buffId = 0
	local tooltip = 0
	--The item is not attached to an item set.
	if index == 0 then
		return false
	end
	u = GetManipulatingUnit()
	unitId = GetHandleId(u)
	level = LoadInteger(udg_ISS_Hashtable, unitId, index) - 1
	abilityId = LoadInteger(udg_ISS_Hashtable, index, (level * 2) + 1)
	buffId = LoadInteger(udg_ISS_Hashtable, index, (level * 2) + 2)
	tooltip = LoadInteger(udg_ISS_Hashtable, index, 0)
	SaveInteger(udg_ISS_Hashtable, unitId, index, level)
	UnitRemoveAbility(u, buffId)
	--Decrease the level of the tooltip.
	if GetUnitAbilityLevel(u, tooltip) > 1 then
		SetUnitAbilityLevel(u, tooltip, level)
	else
		UnitRemoveAbility(u, tooltip)
	end
	--Decrease the level of the effect.
	if abilityId ~= 0 then
		if GetUnitAbilityLevel(u, abilityId) > 1 then
			DecUnitAbilityLevel(u, abilityId)
		else
			UnitRemoveAbility(u, abilityId)
		end
	end
	u = nil
	return false
end

--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  This code is the function that this system has.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--This function saves the item-types and abilities on an item set.
function ISS_Create_Set()
	--Requires:
	--  - ISS_Item_Type[]
	--  - ISS_Item_Type_Number
	--  - ISS_Ability[]
	--  - ISS_Ability_Number
	--  - ISS_Tooltip[]
	local i = 0
	local index = 0
	udg_ISS_Param_Index = udg_ISS_Param_Index + 1
	SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, 0, udg_ISS_Param_Tooltip)
	while true do
		if i > udg_ISS_Param_Item_Type_Number then break end
		SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Item_Type_Array[i], 0, udg_ISS_Param_Index)
		i = i + 1
	end
	i = 0
	while true do
		if i > (udg_ISS_Param_Ability_Number * 2) then break end
		SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, i + 1, udg_ISS_Param_Ability_Array[index])
		SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, i + 2, udg_ISS_Param_Buff_Array[index])
		i = i + 2
		index = index + 1
	end
	return false
end

--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  This code is the initialization of the system and it's functions.
--
--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--This is the initial function.
function InitTrig_ISS_System()
	local t1 = CreateTrigger()
	local t2 = CreateTrigger()
	local index = 0
	local p = nil
	udg_ISS_Param_Index = 0
	TriggerAddCondition(t1, Filter(ISS_Add_Stack))
	TriggerAddCondition(t2, Filter(ISS_Remove_Stack))
	while true do
		if index == bj_MAX_PLAYER_SLOTS then break end
		p = Player(index)
		TriggerRegisterPlayerUnitEvent(t1, p, EVENT_PLAYER_UNIT_PICKUP_ITEM, nil)
		TriggerRegisterPlayerUnitEvent(t2, p, EVENT_PLAYER_UNIT_DROP_ITEM, nil)
		index = index + 1
	end
	udg_ISS_Trigger_Create_Set = CreateTrigger()
	TriggerAddCondition(udg_ISS_Trigger_Create_Set, Filter(ISS_Create_Set))
	TriggerAddAction(udg_ISS_Trigger_Create_Set, ISS_Create_Set)
end

--///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
--
--  End of the gg_trg_ISS_System trigger.
--

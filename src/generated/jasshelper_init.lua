
-- Rect
-- Constants
-- Abilities
-- Buffs
-- Максимальный множитель бонуса (увеличение на 1, умножит текущий макс бонус на 2)
-- Короч 24 это предел чтобы ничего не багнулось, при этом для некоторых статов лимиты еще ниже
--
--
--Struct method generated initializers/callers:
--Functions for BigArrays:
function sa__Bag_getCurrentBag()
	f__result_integer = s__Bag_getCurrentBag(f__arg_unit1)
	return true
end

function sa__Bag_setCurrentBag()
	f__result_boolean = s__Bag_setCurrentBag(f__arg_unit1, f__arg_integer1)
	return true
end

function sa__UnitInventory_getFreeSlot()
	f__result_integer = s__UnitInventory_getFreeSlot(f__arg_unit1)
	return true
end

function sa__UnitInventory_getItemSlot()
	f__result_integer = s__UnitInventory_getItemSlot(f__arg_unit1, f__arg_item1)
	return true
end

function sa__UnitInventory_stackItem()
	f__result_boolean = s__UnitInventory_stackItem(f__arg_unit1, f__arg_item1)
	return true
end

function sa__UnitInventory__set_drop_enabled()
	local flag = f__arg_boolean1
	Inventory__drop_enabled_p = flag
	return true
end

function sa__InventoryData_isItemOwned()
	f__result_boolean = HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(f__arg_item1))
	return true
end

function sa__InventoryData_getItemVector()
	f__result_integer = LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(f__arg_item1))
	return true
end

function sa__InventoryData_removeItem()
	f__result_boolean = s__InventoryData_removeItem(f__arg_this, f__arg_item1)
	return true
end

function sa__UnitDex_Remove()
	f__result_boolean = s__UnitDex_Remove(f__arg_unit1, f__arg_boolean1)
	return true
end

function sa___prototype22_TimerUtils__init()
	local i = 0
	local o = -1
	local oops = false
	if TimerUtils__didinit then
		return true
	else
		TimerUtils__didinit = true
	end
	TimerUtils__ht = InitHashtable()
	while true do
		if i == TimerUtils__QUANTITY then break end
		s__TimerUtils__tT[i] = CreateTimer()
		SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[i]), TimerUtils__HELD)
		i = i + 1
	end
	TimerUtils__tN = TimerUtils__QUANTITY
	return true
end

function jasshelper__initstructs2429794140()
	st__Bag_getCurrentBag = CreateTrigger()
	TriggerAddCondition(st__Bag_getCurrentBag, Condition(sa__Bag_getCurrentBag))
	st__Bag_setCurrentBag = CreateTrigger()
	TriggerAddCondition(st__Bag_setCurrentBag, Condition(sa__Bag_setCurrentBag))
	st__UnitInventory_getFreeSlot = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_getFreeSlot, Condition(sa__UnitInventory_getFreeSlot))
	st__UnitInventory_getItemSlot = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_getItemSlot, Condition(sa__UnitInventory_getItemSlot))
	st__UnitInventory_stackItem = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_stackItem, Condition(sa__UnitInventory_stackItem))
	st__UnitInventory__set_drop_enabled = CreateTrigger()
	TriggerAddCondition(st__UnitInventory__set_drop_enabled, Condition(sa__UnitInventory__set_drop_enabled))
	st__InventoryData_isItemOwned = CreateTrigger()
	TriggerAddCondition(st__InventoryData_isItemOwned, Condition(sa__InventoryData_isItemOwned))
	st__InventoryData_getItemVector = CreateTrigger()
	TriggerAddCondition(st__InventoryData_getItemVector, Condition(sa__InventoryData_getItemVector))
	st__InventoryData_removeItem = CreateTrigger()
	TriggerAddCondition(st__InventoryData_removeItem, Condition(sa__InventoryData_removeItem))
	st__UnitDex_Remove = CreateTrigger()
	TriggerAddCondition(st__UnitDex_Remove, Condition(sa__UnitDex_Remove))
	st___prototype22[1] = CreateTrigger()
	TriggerAddAction(st___prototype22[1], sa___prototype22_TimerUtils__init)
	TriggerAddCondition(st___prototype22[1], Condition(sa___prototype22_TimerUtils__init))
	ExecuteFunc("s__User_PlayerUtils__PlayerUtilsInit___onInit")
	ExecuteFunc("s__UnitDex_UnitDex__UnitDexCore___onInit")
	ExecuteFunc("s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit")
	ExecuteFunc("s__IntegerVector_Alloc___onInit")
	ExecuteFunc("s__ItemSplit_Inventory__Init_T___onInit")
	ExecuteFunc("s__ItemSplit_ItemSplitConfig___onInit")
	ExecuteFunc("s__ItemStack_Inventory__Init_T___onInit")
	ExecuteFunc("s__ItemStack_ItemStackConfig___onInit")
	ExecuteFunc("s__ItemVector_Alloc___onInit")
	ExecuteFunc("s__InventoryData_Inventory__Init_T___onInit")
	ExecuteFunc("s__OrderType_onInit")
	ExecuteFunc("s__Inventory_onInit")
	ExecuteFunc("s__UnitInventory_onInit")
	ExecuteFunc("s__Bag_onInit")
	ExecuteFunc("s__FullInventory_onInit")
end


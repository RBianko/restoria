PK_CV = InitHashtable()
PK_Stable = InitHashtable()
PK_LocalPlayer = nil
l__library_init = nil
-- constant
si__User = 2
-- constant
s__User_NULL = 15
s__User_handle = {}
s__User_id = __jarray(0)
s__User_next = __jarray(0)
s__User_prev = __jarray(0)
s__User_originalName = __jarray("")
s__User_isPlaying = __jarray(false)
s__User_first = 0
s__User_last = 0
s__User_Local = nil
s__User_LocalId = 0
s__User_AmountPlaying = 0
s__User_Color = {}
s__User_ENUM_GROUP = CreateGroup()
s__User_PlayingPlayer = __jarray(0)
s__User_PlayingPlayerIndex = __jarray(0)
-- constant
si__Table__dex = 3
-- constant
si__Table__handles = 4
-- constant
si__Table__agents = 5
-- constant
si__Table__reals = 6
-- constant
si__Table__booleans = 7
-- constant
si__Table__strings = 8
-- constant
si__Table__integers = 9
-- constant
si__Table__players = 10
-- constant
si__Table__widgets = 11
-- constant
si__Table__destructables = 12
-- constant
si__Table__items = 13
-- constant
si__Table__units = 14
-- constant
si__Table__abilitys = 15
-- constant
si__Table__timers = 16
-- constant
si__Table__triggers = 17
-- constant
si__Table__triggerconditions = 18
-- constant
si__Table__triggeractions = 19
-- constant
si__Table__events = 20
-- constant
si__Table__forces = 21
-- constant
si__Table__groups = 22
-- constant
si__Table__locations = 23
-- constant
si__Table__rects = 24
-- constant
si__Table__boolexprs = 25
-- constant
si__Table__sounds = 26
-- constant
si__Table__effects = 27
-- constant
si__Table__unitpools = 28
-- constant
si__Table__itempools = 29
-- constant
si__Table__quests = 30
-- constant
si__Table__questitems = 31
-- constant
si__Table__defeatconditions = 32
-- constant
si__Table__timerdialogs = 33
-- constant
si__Table__leaderboards = 34
-- constant
si__Table__multiboards = 35
-- constant
si__Table__multiboarditems = 36
-- constant
si__Table__trackables = 37
-- constant
si__Table__dialogs = 38
-- constant
si__Table__buttons = 39
-- constant
si__Table__texttags = 40
-- constant
si__Table__lightnings = 41
-- constant
si__Table__images = 42
-- constant
si__Table__ubersplats = 43
-- constant
si__Table__regions = 44
-- constant
si__Table__fogstates = 45
-- constant
si__Table__fogmodifiers = 46
-- constant
si__Table__hashtables = 47
-- constant
si__Table = 48
-- constant
si__TableArray = 49
s__TableArray_tempTable = 0
s__TableArray_tempEnd = 0
-- constant
si__UnitDex = 50
s__UnitDex_Enabled = true
s__UnitDex_LastIndex = 0
s__UnitDex_Initialized = false
s__UnitDex_Group = CreateGroup()
s__UnitDex_Unit = {}
s__UnitDex_Count = 0
s__UnitDex_List = __jarray(0)
-- constant
s__UnitDex_DETECT_LEAVE_ABILITY = FourCC("A04T")
-- constant
s__UnitDex_ALLOW_DEBUGGING = true
s__UnitDex_Counter = 0
-- constant
si__OrderType = 51
-- constant
s__OrderType_INSTANT = 1
-- constant
s__OrderType_QUEUE = 2
-- constant
s__OrderType_UNIT_TARGET = 3
-- constant
s__OrderType_POINT_TARGET = 4
-- constant
s__OrderType_UNIT_POINT_TARGET = 5
s__OrderType_Data = __jarray(0)
-- constant
si__RegisterNativeEvent__NativeEvent = 52
s__RegisterNativeEvent__NativeEvent_table = 0
-- constant
si__IntegerVector = 53
s__IntegerVector_table = __jarray(0)
s__IntegerVector_length = __jarray(0)
s__IntegerVector_Alloc___recycler = __jarray(0)
-- constant
si__ItemSplit = 54
s__ItemSplit_table = 0
-- constant
si__ItemStack = 55
s__ItemStack_table = 0
-- constant
s__ItemStack_DEFAULT_STACK_LIMIT = 25
-- constant
si__ItemVector = 56
s__ItemVector_table = __jarray(0)
s__ItemVector_length = __jarray(0)
s__ItemVector_Alloc___recycler = __jarray(0)
-- constant
si__InventoryData = 57
si__InventoryData_F = 0
si__InventoryData_I = 0
si__InventoryData_V = __jarray(0)
s__InventoryData_item = __jarray(0)
s__InventoryData_inventory = __jarray(0)
s__InventoryData_table = 0
-- constant
si__InventoryVector = 58
s__InventoryVector_parent = __jarray(0)
-- constant
si__Inventory = 59
s__Inventory_inventory = __jarray(0)
s__Inventory_vectorPos = __jarray(0)
-- constant
s__Inventory_GROUP = CreateGroup()
-- constant
s__Inventory_Handler = CreateTrigger()
s__Inventory_Unit = nil
s__Inventory_InitialCharges = 0
s__Inventory_InitialItem = nil
s__Inventory_InitialItemId = 0
-- constant
si__UnitInventory = 60
-- constant
si__Bag = 61
-- constant
s__Bag_ABILITY_ID = FourCC("A04Y")
-- constant
s__Bag_Handler = CreateTrigger()
s__Bag_Unit = nil
-- constant
s__Bag_SLOT_OFFSET = 852002
-- constant
si__FullInventory = 62
-- constant
s__FullInventory_PICKUP_RANGE = 120.
s__FullInventory_whichUnit = {}
s__FullInventory_whichItem = {}
s__FullInventory_x = __jarray(0.0)
s__FullInventory_y = __jarray(0.0)
s__FullInventory_clock = {}
-- constant
s__FullInventory_Handler = CreateTrigger()
s__FullInventory_Unit = nil
-- constant
s__FullInventory_INTERVAL = 0.1
-- constant
s__FullInventory_GROUP = CreateGroup()
s__FullInventory_cancel_enabled_p = true
s__FullInventory_dirtyTrick = __jarray(false)
s__PK_CSS_MinMax = __jarray(0)
s__TimerUtils__data = __jarray(0)
s__TimerUtils__tT = {}
st__UnitDex_Remove = nil
st__InventoryData_isItemOwned = nil
st__InventoryData_getItemVector = nil
st__InventoryData_removeItem = nil
st__UnitInventory_getFreeSlot = nil
st__UnitInventory_getItemSlot = nil
st__UnitInventory_stackItem = nil
st__UnitInventory__set_drop_enabled = nil
st__Bag_getCurrentBag = nil
st__Bag_setCurrentBag = nil
st___prototype22 = {}
f__arg_unit1 = nil
f__arg_boolean1 = false
f__arg_item1 = nil
f__arg_integer1 = 0
f__arg_this = 0
f__result_boolean = false
f__result_integer = 0
-- native UnitAlive(id) returns boolean
-- native GetUnitGoldCost(unitid) returns integer
-- native GetUnitWoodCost(unitid) returns integer
-- native GetUnitBuildTime(unitid) returns integer
-- native GetUnitCountDone(unitid) returns integer
--Generated method caller for Bag.getCurrentBag
function sc__Bag_getCurrentBag(u)
	f__arg_unit1 = u
	TriggerEvaluate(st__Bag_getCurrentBag)
	return f__result_integer
end

--Generated method caller for Bag.setCurrentBag
function sc__Bag_setCurrentBag(u, whichBag)
	f__arg_unit1 = u
	f__arg_integer1 = whichBag
	TriggerEvaluate(st__Bag_setCurrentBag)
	return f__result_boolean
end

--Generated method caller for UnitInventory.getFreeSlot
function sc__UnitInventory_getFreeSlot(u)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

--Generated method caller for UnitInventory.getItemSlot
function sc__UnitInventory_getItemSlot(u, it)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == it then
			return i
		end
		i = i + 1
	end
	return -1
end

--Generated method caller for UnitInventory.stackItem
function sc__UnitInventory_stackItem(u, it)
	f__arg_unit1 = u
	f__arg_item1 = it
	TriggerEvaluate(st__UnitInventory_stackItem)
	return f__result_boolean
end

--Generated method caller for UnitInventory._set_drop_enabled
function sc__UnitInventory__set_drop_enabled(flag)
	Inventory__drop_enabled_p = flag
end

--Generated method caller for InventoryData.isItemOwned
function sc__InventoryData_isItemOwned(it)
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_isItemOwned)
	return f__result_boolean
end

--Generated method caller for InventoryData.getItemVector
function sc__InventoryData_getItemVector(it)
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_getItemVector)
	return f__result_integer
end

--Generated method caller for InventoryData.removeItem
function sc__InventoryData_removeItem(this, it)
	f__arg_this = this
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_removeItem)
	return f__result_boolean
end

--Generated allocator of InventoryData
function s__InventoryData__allocate()
	local this = si__InventoryData_F
	if this ~= 0 then
		si__InventoryData_F = si__InventoryData_V[this]
	else
		si__InventoryData_I = si__InventoryData_I + 1
		this = si__InventoryData_I
	end
	if this > 8190 then
		return 0
	end
	si__InventoryData_V[this] = -1
	return this
end

--Generated destructor of InventoryData
function s__InventoryData_deallocate(this)
	if this == nil then
		return
	elseif si__InventoryData_V[this] ~= -1 then
		return
	end
	si__InventoryData_V[this] = si__InventoryData_F
	si__InventoryData_F = this
end

--Generated method caller for UnitDex.Remove
function sc__UnitDex_Remove(u, runEvents)
	f__arg_unit1 = u
	f__arg_boolean1 = runEvents
	TriggerEvaluate(st__UnitDex_Remove)
	return f__result_boolean
end

function sc___prototype22_execute(i)
	TriggerExecute(st___prototype22[i])
end

function sc___prototype22_evaluate(i)
	TriggerEvaluate(st___prototype22[i])
end


Inventory__pickup_enabled_p = true
Inventory__drop_enabled_p = true
Inventory__order_enabled_p = true
s__ItemSplit_table = 0
s__ItemStack_table = 0
s__ItemStack_DEFAULT_STACK_LIMIT = 25
s__ItemVector_table = __jarray(0)
s__ItemVector_length = __jarray(0)
s__ItemVector_Alloc___recycler = __jarray(0)
si__InventoryData_F = 0
si__InventoryData_I = 0
si__InventoryData_V = __jarray(0)
s__InventoryData_item = __jarray(0)
s__InventoryData_inventory = __jarray(0)
s__InventoryData_table = 0
s__InventoryVector_parent = __jarray(0)
s__Inventory_inventory = __jarray(0)
s__Inventory_vectorPos = __jarray(0)
s__Inventory_Unit = nil
s__Inventory_InitialCharges = 0
s__Inventory_InitialItem = nil
s__Inventory_InitialItemId = 0
st__InventoryData_isItemOwned = nil
st__InventoryData_getItemVector = nil
st__InventoryData_removeItem = nil
st__UnitInventory_getFreeSlot = nil
st__UnitInventory_getItemSlot = nil
st__UnitInventory_stackItem = nil
st__UnitInventory__set_drop_enabled = nil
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

--  --- API --- 
-- ==== End API ====      
-- _g suffix means global, not struct specific
-- _p suffix means private, to avoid name collision in case there is something (same) public
-- fast init, so stack/split modules work
function s__ItemSplit_SetSplitAmount(itemType, amount)
	SaveInteger(Table__ht, s__ItemSplit_table, itemType, amount)
end

function s__ItemSplit__staticgetindex(itemType)
	if HaveSavedInteger(Table__ht, s__ItemSplit_table, itemType) then
		return LoadInteger(Table__ht, s__ItemSplit_table, itemType)
	else
		return 1
	end
end

function s__ItemSplit_exists(itemType)
	return HaveSavedInteger(Table__ht, s__ItemSplit_table, itemType)
end

--Implemented from module Inventory__Init_T:
function s__ItemSplit_Inventory__Init_T___onInit()
	s__ItemSplit_table = s__Table_create()
end

--Implemented from module ItemSplitConfig:
function s__ItemSplit_ItemSplitConfig___onInit()
	-- Example for big healing potion:
	--call SetSplitAmount('pghe', 2)
end

function s__ItemStack_SetStackLimit(itemType, limit)
	SaveInteger(Table__ht, s__ItemStack_table, itemType, limit)
end

function s__ItemStack__staticgetindex(itemType)
	if HaveSavedInteger(Table__ht, s__ItemStack_table, itemType) then
		return LoadInteger(Table__ht, s__ItemStack_table, itemType)
	else
		return s__ItemStack_DEFAULT_STACK_LIMIT
	end
end

function s__ItemStack_exists(itemType)
	return HaveSavedInteger(Table__ht, s__ItemStack_table, itemType)
end

--Implemented from module Inventory__Init_T:
function s__ItemStack_Inventory__Init_T___onInit()
	s__ItemStack_table = s__Table_create()
end

--Implemented from module ItemStackConfig:
function s__ItemStack_ItemStackConfig___onInit()
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I018"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I017"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I566"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I567"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I568"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I569"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I56A"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I56B"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I020"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I5E2"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I5E3"), 5)
end

function s__ItemStack_isStackable(it)
	return (GetItemCharges(it) > 0) and (GetItemCharges(it) < s__ItemStack__staticgetindex(GetItemTypeId(it)))
end

function s__ItemStack_mayStack(holder, held, incoming)
	return Items.mayStack(GetOwningPlayer(holder), held, incoming)
end

-- return if item was fully stacked.
function s__ItemStack_stackItems(oldItem, newItem, holder)
	local max = 0
	local charges_old = 0
	local charges_new = GetItemCharges(newItem)
	if ((not s__ItemStack_isStackable(oldItem) or (charges_new < 1)) or (GetItemTypeId(oldItem) ~= GetItemTypeId(newItem))) or (oldItem == nil) or not s__ItemStack_mayStack(holder, oldItem, newItem) then
		return false
	end
	max = s__ItemStack__staticgetindex(GetItemTypeId(oldItem))
	charges_old = GetItemCharges(oldItem)
	Items.stacked(oldItem, newItem)
	if (charges_old + charges_new) > max then
		-- charges is too big, stack only partialy
		SetItemCharges(newItem, charges_new - (max - charges_old))
		SetItemCharges(oldItem, max)
		return false
	else
		-- items can completly stack, we can remove one
		SetItemCharges(oldItem, charges_old + charges_new)
		-- clean from inventory
		if sc__InventoryData_isItemOwned(newItem) then
			sc__InventoryData_removeItem(sc__InventoryData_getItemVector(newItem), newItem)
		end
		Inventory__drop_enabled_p = false
		RemoveItem(newItem)
		Inventory__drop_enabled_p = true
		return true
	end
end

--textmacro instance: DEFINE_VECTOR("", "ItemVector", "item")
--Implemented from module Alloc:
function s__ItemVector_allocate()
	local this = s__ItemVector_Alloc___recycler[0]
	if s__ItemVector_Alloc___recycler[this] == 0 then
		s__ItemVector_Alloc___recycler[0] = this + 1
	else
		s__ItemVector_Alloc___recycler[0] = s__ItemVector_Alloc___recycler[this]
	end
	return this
end

function s__ItemVector_deallocate(this)
	s__ItemVector_Alloc___recycler[this] = s__ItemVector_Alloc___recycler[0]
	s__ItemVector_Alloc___recycler[0] = this
end

function s__ItemVector_Alloc___onInit()
	s__ItemVector_Alloc___recycler[0] = 1
end

function s__ItemVector_seT(this, index, value)
	RemoveSavedHandle(Table__ht, s__ItemVector_table[this], index)
	SaveItemHandle(Table__ht, s__ItemVector_table[this], index, value)
end

function s__ItemVector_get(this, index)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], index)
end

function s__ItemVector_assert_pos(this, pos, f)
	return (pos >= 0) and (pos < s__ItemVector_length[this])
end

function s__ItemVector_assert_range(this, pos, f)
	return (pos >= 0) and (pos <= s__ItemVector_length[this])
end

function s__ItemVector__getindex(this, index)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], index)
end

function s__ItemVector__setindex(this, index, value)
	s__ItemVector_seT(this, index, value)
end

function s__ItemVector_create()
	local this = s__ItemVector_allocate()
	s__ItemVector_table[this] = s__Table_create()
	s__ItemVector_length[this] = 0
	return this
end

function s__ItemVector_empty(this)
	return s__ItemVector_length[this] == 0
end

function s__ItemVector_size(this)
	return s__ItemVector_length[this]
end

function s__ItemVector__staticgetindex(vec)
	local this = s__ItemVector_create()
	while true do
		if s__ItemVector_length[this] >= s__ItemVector_length[vec] then break end
		s__ItemVector_seT(this, s__ItemVector_length[this], LoadItemHandle(Table__ht, s__ItemVector_table[vec], s__ItemVector_length[this]))
		s__ItemVector_length[this] = s__ItemVector_length[this] + 1
	end
	return this
end

function s__ItemVector_clear(this)
	s__ItemVector_length[this] = 0
	FlushChildHashtable(Table__ht, s__ItemVector_table[this])
end

function s__ItemVector_destroy(this)
	s__ItemVector_clear(this)
	s__Table_destroy(s__ItemVector_table[this])
	s__ItemVector_table[this] = 0
	s__ItemVector_deallocate(this)
end

function s__ItemVector_front(this)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], 0)
end

function s__ItemVector_back(this)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], s__ItemVector_length[this] - 1)
end

function s__ItemVector_data(this)
	return s__ItemVector_table[this]
end

function s__ItemVector_push(this, value)
	s__ItemVector_seT(this, s__ItemVector_length[this], value)
	s__ItemVector_length[this] = s__ItemVector_length[this] + 1
	return this
end

function s__ItemVector_pop(this)
	if s__ItemVector_length[this] > 0 then
		s__ItemVector_length[this] = s__ItemVector_length[this] - 1
		RemoveSavedHandle(Table__ht, s__ItemVector_table[this], s__ItemVector_length[this])
		RemoveSavedReal(Table__ht, s__ItemVector_table[this], 0)
	end
	return this
end

function s__ItemVector_assign(this, count, value)
	if count > 0 then
		s__ItemVector_clear(this)
		while true do
			if s__ItemVector_length[this] >= count then break end
			s__ItemVector_push(this, value)
		end
	end
	return this
end

function s__ItemVector_insert(this, pos, count, value)
	local i = 0
	if s__ItemVector_assert_range(this, pos, "insert") then
		if count > 0 then
			s__ItemVector_length[this] = s__ItemVector_length[this] + count
			i = s__ItemVector_length[this] - 1
			while true do
				if i < (pos + count) then break end
				s__ItemVector_seT(this, i, LoadItemHandle(Table__ht, s__ItemVector_table[this], i - count))
				i = i - 1
			end
			i = 0
			while true do
				if i >= count then break end
				s__ItemVector_seT(this, pos + i, value)
				i = i + 1
			end
		end
	end
	return this
end

function s__ItemVector_erase(this, pos, count)
	if s__ItemVector_assert_pos(this, pos, "erase") then
		if count > 0 then
			if (pos + count) > s__ItemVector_length[this] then
				count = s__ItemVector_length[this] - pos
			end
			pos = pos + count
			while true do
				if pos >= s__ItemVector_length[this] then break end
				s__ItemVector_seT(this, pos - count, LoadItemHandle(Table__ht, s__ItemVector_table[this], pos))
				pos = pos + 1
			end
			while true do
				if count <= 0 then break end
				s__ItemVector_pop(this)
				count = count - 1
			end
		end
	end
	return this
end

--end of: DEFINE_VECTOR("", "ItemVector", "item")
--Implemented from module Inventory__Init_T:
function s__InventoryData_Inventory__Init_T___onInit()
	s__InventoryData_table = s__Table_create()
end

-- just the read the unit later, by it's id
function s__InventoryData__set_Inventory(this, i)
	s__InventoryData_inventory[this] = i
	if s__InventoryData_item[this] == 0 then
		s__InventoryData_item[this] = s__ItemVector_create()
	end
end

-- we create empty slots
function s__InventoryData_init(this, size)
	local max = s__ItemVector_length[s__InventoryData_item[this]]
	while true do
		if max > size then break end
		s__ItemVector_push(s__InventoryData_item[this], nil)
		max = max + 1
	end
end

function s__InventoryData_isItemOwned(it)
	return HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it))
end

function s__InventoryData_hasItem(this, it)
	return LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it)) == this
end

function s__InventoryData_getItemVector(it)
	return LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it))
end

-- find item slot
function s__InventoryData_getItemSlot(this, it)
	if s__InventoryData_hasItem(this, it) then
		return LoadInteger(Table__ht, s__InventoryData_table, -GetHandleId(it))
	end
	return -1
end

-- find any free slot
function s__InventoryData_getFreeSlot(this)
	local max = s__ItemVector_length[s__InventoryData_item[this]] - 1
	local i = 0
	while true do
		if i > max then break end
		if LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

-- find slot with same item type that is stackable
function s__InventoryData_getItemStackableSlot(this, it)
	local max = 0
	local i = 0
	local iType = 0
	if ((it == nil) or (GetItemTypeId(it) == 0)) or (GetItemCharges(it) < 1) then
		return -1
	end
	max = s__ItemVector_length[s__InventoryData_item[this]] - 1
	i = 0
	iType = GetItemTypeId(it)
	while true do
		if i > max then break end
		if ((iType == GetItemTypeId(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))) and s__ItemStack_isStackable(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))) and (it ~= LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i)) and s__ItemStack_mayStack(s__UnitDex_Unit[s__InventoryData_inventory[this]], LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i), it) then
			return i
		end
		i = i + 1
	end
	return -1
end

-- stack item until it's used up
function s__InventoryData_stackItem(this, it)
	local slot = 0
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return false
	end
	while true do
		slot = s__InventoryData_getItemStackableSlot(this, it)
		if slot == -1 then break end
		s__ItemStack_stackItems(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot), it, s__UnitDex_Unit[s__InventoryData_inventory[this]])
		if GetItemTypeId(it) == 0 then
			return true
		end
	end
	return false
end

-- adds item at specific slot
function s__InventoryData_addItemAtSlot(this, it, slot)
	if (slot >= s__ItemVector_length[s__InventoryData_item[this]]) or (slot < 0) then
		return false
	end
	if LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot) ~= nil then
		sc__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot))
	end
	s__ItemVector_seT(s__InventoryData_item[this], slot, it)
	-- link data to item
	if it ~= nil then
		SaveInteger(Table__ht, s__InventoryData_table, GetHandleId(it), this)
		SaveInteger(Table__ht, s__InventoryData_table, -GetHandleId(it), slot)
		-- always hide added items
		SetItemVisible(it, false)
	end
	return true
end

-- adds item at empty slot
function s__InventoryData_addItem(this, it)
	local slot = s__InventoryData_getFreeSlot(this)
	if slot ~= -1 then
		return s__InventoryData_addItemAtSlot(this, it, slot)
	end
	return false
end

function s__InventoryData_removeItem(this, it)
	local handleId = 0
	local u = nil
	if (GetItemTypeId(it) == 0) or (it == nil) then
		return false
	end
	if s__InventoryData_hasItem(this, it) then
		handleId = GetHandleId(it)
		if not IsItemOwned(it) then
			-- only move items that are somewhere on map,
			-- else they will be dropped
			u = s__UnitDex_Unit[s__InventoryData_inventory[this]]
			SetItemVisible(it, true)
			SetItemPosition(it, GetUnitX(u), GetUnitY(u))
			u = nil
		end
		s__ItemVector_seT(s__InventoryData_item[this], LoadInteger(Table__ht, s__InventoryData_table, -handleId), nil)
		-- unlink data from item
		RemoveSavedInteger(Table__ht, s__InventoryData_table, handleId)
		RemoveSavedInteger(Table__ht, s__InventoryData_table, -handleId)
		return true
	end
	return false
end

function s__InventoryData_switchItems(this, slot1, slot2)
	local it1 = nil
	local it2 = nil
	if (((slot1 >= s__ItemVector_length[s__InventoryData_item[this]]) or (slot1 < 0)) or (slot2 >= s__ItemVector_length[s__InventoryData_item[this]])) or (slot2 < 0) then
		return false
	end
	it1 = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot1)
	it2 = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot2)
	s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot1))
	s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot2))
	s__InventoryData_addItemAtSlot(this, it2, slot1)
	s__InventoryData_addItemAtSlot(this, it1, slot2)
	it1 = nil
	it2 = nil
	return true
end

-- removes all items from an inventory
function s__InventoryData_flush(this)
	local i = s__ItemVector_length[s__InventoryData_item[this]] - 1
	while true do
		if i < 0 then break end
		s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))
		i = i - 1
	end
end

--textmacro instance: DEFINE_STRUCT_VECTOR("", "InventoryVector", "InventoryData")
function s__InventoryVector__getindex(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[this]], index)
end

function s__InventoryVector_front(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[this]], 0)
end

function s__InventoryVector_back(this)
	return s__IntegerVector_back(s__InventoryVector_parent[this])
end

function s__InventoryVector_create()
	local this = s__IntegerVector_create()
	s__InventoryVector_parent[this] = this
	return this
end

--end of: DEFINE_STRUCT_VECTOR("", "InventoryVector", "InventoryData")
function s__Inventory_register(bx)
	return TriggerAddCondition(s__Inventory_Handler, bx)
end

function s__Inventory_unregister(tc)
	TriggerRemoveCondition(s__Inventory_Handler, tc)
end

function s__Inventory_getInventoryAmount(this)
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		return s__IntegerVector_length[s__InventoryVector_parent[s__Inventory_inventory[this]]] - 1
	else
		return 0
	end
end

function s__Inventory_hasFreeSlot(this)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			if s__InventoryData_getFreeSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)) ~= -1 then
				return true
			end
			i = i - 1
		end
	end
	return false
end

-- if item is in any inventory
function s__Inventory_hasItem(this, it)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			if s__InventoryData_hasItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
				return true
			end
			i = i - 1
		end
	end
	return false
end

-- has any inventory a stackable item
function s__Inventory_hasStackableItem(this, it)
	local i = 0
	if not IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) or (GetItemCharges(it) < 1) then
		return false
	end
	i = s__Inventory_getInventoryAmount(this)
	while true do
		if i < 0 then break end
		if s__InventoryData_getItemStackableSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) ~= -1 then
			return true
		end
		i = i - 1
	end
	return false
end

-- stack item with any other items in any inventory
function s__Inventory_stackItem(this, it)
	local i = 0
	local max = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = 0
		max = s__Inventory_getInventoryAmount(this)
		while true do
			if i > max then break end
			if s__InventoryData_stackItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
				return true
			else
				i = i + 1
			end
		end
	end
	return false
end

function s__Inventory_addItem(this, it)
	local max = 0
	local i = 0
	local slot = 0
	local u = s__UnitDex_Unit[this]
	s__Inventory_Unit = u
	s__Inventory_InitialItem = it
	s__Inventory_InitialItemId = GetItemTypeId(it)
	s__Inventory_InitialCharges = GetItemCharges(it)
	if s__Inventory_InitialCharges > 0 then
		-- try to stack with items in current inventory
		if sc__UnitInventory_stackItem(u, it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
		-- try to stack with items in any inventory
		if s__Inventory_stackItem(this, it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
	end
	-- item didn't stack -- try to find a free slot
	if UnitHasItem(u, it) then
		slot = sc__UnitInventory_getItemSlot(u, it)
		-- A unit without bags may hold a reused vector id: writing there would put the item into another unit's bag.
		if IsUnitInGroup(u, s__Inventory_GROUP) then
			s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), it, slot)
		end
		TriggerEvaluate(s__Inventory_Handler)
		u = nil
		return true
	else
		slot = sc__UnitInventory_getFreeSlot(u)
		if slot ~= -1 then
			if IsUnitInGroup(u, s__Inventory_GROUP) then
				s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), it, slot)
			end
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
	end
	-- find free slot in any inventory
	i = 0
	max = s__Inventory_getInventoryAmount(this)
	while IsUnitInGroup(u, s__Inventory_GROUP) do
		if i > max then break end
		if s__InventoryData_addItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
		i = i + 1
	end
	if (GetItemTypeId(it) ~= 0) and (s__Inventory_InitialCharges ~= GetItemCharges(it)) then
		-- if this runs item was partialy added
		TriggerEvaluate(s__Inventory_Handler)
	else
		-- item was not added at all
	end
	u = nil
	return false
end

-- just adds a new inventory to the vector
-- "_p" because there is also such a public method to add x inventories
function s__Inventory_addInventory_p(this)
	local ID = s__InventoryData__allocate()
	s__InventoryData__set_Inventory(ID, this)
	s__IntegerVector_push(s__InventoryVector_parent[s__Inventory_inventory[this]], ID)
end

function s__Inventory_removeInventory(this, whichInventory)
	if (whichInventory < 1) or (whichInventory > s__Inventory_getInventoryAmount(this)) then
		return false
	end
	s__InventoryData_flush(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], whichInventory))
	s__ItemVector_destroy(s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], whichInventory)])
	s__IntegerVector_erase(s__InventoryVector_parent[s__Inventory_inventory[this]], whichInventory, 1)
	-- fix current inventory position
	if whichInventory == s__Inventory_vectorPos[this] then
		s__Inventory_vectorPos[this] = s__Inventory_vectorPos[this] - 1
	end
	return true
end

-- clears unit from all inventories
function s__Inventory_flush(this)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			s__InventoryData_flush(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i))
			s__ItemVector_destroy(s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)])
			i = i - 1
		end
		s__IntegerVector_destroy(s__InventoryVector_parent[s__Inventory_inventory[this]])
		GroupRemoveUnit(s__Inventory_GROUP, s__UnitDex_Unit[this])
		s__Inventory_inventory[this] = 0
		s__Inventory_vectorPos[this] = 0
		return true
	else
		return false
	end
end

function s__Inventory_apply(this)
	s__Inventory_inventory[this] = s__InventoryVector_create()
	-- immediatly create an inventory, so the
	-- current inventory can be applied
	s__Inventory_addInventory_p(this)
	s__Inventory_vectorPos[this] = 0
	GroupAddUnit(s__Inventory_GROUP, s__UnitDex_Unit[this])
end

function s__Inventory_setInventoryAmount(this, amount)
	local size = 0
	if GetUnitTypeId(s__UnitDex_Unit[this]) == 0 then
		return false
	end
	if amount < 1 then
		return s__Inventory_flush(this)
	end
	if not IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		s__Inventory_apply(this)
	end
	size = s__Inventory_getInventoryAmount(this)
	if size == amount then
		return true
	end
	if amount > size then
		-- add inventories
		while true do
			if size >= amount then break end
			s__Inventory_addInventory_p(this)
			size = size + 1
		end
	else
		-- amount < size
		-- remove inventories
		while true do
			if size <= amount then break end
			s__Inventory_removeInventory(this, size)
			size = size - 1
		end
	end
	return true
end

function s__Inventory_addInventory(this, amount)
	return s__Inventory_setInventoryAmount(this, s__Inventory_getInventoryAmount(this) + amount)
end

function s__Inventory__staticgetindex(u)
	return GetUnitUserData(u)
end

function s__Inventory_onDeindex()
	return s__Inventory_flush(s__UnitDex_LastIndex)
end

function s__Inventory_onInit()
	TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(s__Inventory_onDeindex))
end

-- finds an other item than "it" in current inventory to stack with
function s__UnitInventory_getItemStackableSlot(u, it)
	local i = 0
	local max = 0
	local iType = 0
	local temp = nil
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return -1
	end
	max = UnitInventorySize(u)
	i = 0
	iType = GetItemTypeId(it)
	while true do
		if i >= max then break end
		temp = UnitItemInSlot(u, i)
		if ((GetItemTypeId(temp) == iType) and (it ~= temp)) and s__ItemStack_isStackable(temp) and s__ItemStack_mayStack(u, temp, it) then
			temp = nil
			return i
		end
		i = i + 1
	end
	temp = nil
	return -1
end

function s__UnitInventory_getFreeSlot(u)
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

function s__UnitInventory_getItemSlot(u, it)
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

-- tries to stack the item with current inventory until it's used up
function s__UnitInventory_stackItem(u, it)
	local slot = 0
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return false
	end
	while true do
		slot = s__UnitInventory_getItemStackableSlot(u, it)
		if slot == -1 then break end
		s__ItemStack_stackItems(UnitItemInSlot(u, slot), it, u)
		if GetItemTypeId(it) == 0 then
			return true
		end
	end
	return false
end

function s__UnitInventory_convertoToInventoryOrderId(orderId)
	return orderId - 852002
end

function s__UnitInventory__set_order_enabled(flag)
	Inventory__order_enabled_p = flag
end

-- just to save some redundancy -- used to clean next function
function s__UnitInventory_onOrder()
	local itemOrigin = nil
	local itemTarget = nil
	local slot = 0
	local charges = 0
	local stackCharges = 0
	local itemType = 0
	local slotTarget = 0
	local slotOrigin = 0
	local u = nil
	local this = 0
	local max = 0
	local i = 0
	if Inventory__order_enabled_p then
		itemOrigin = GetOrderTargetItem()
		itemType = GetItemTypeId(itemOrigin)
		slotTarget = GetIssuedOrderId() - 852002
		u = GetTriggerUnit()
		this = GetUnitUserData(u)
		if (slotTarget > -1) and (slotTarget < 6) then
			--  get slot of item that is moved.
			slotOrigin = 0
			while true do
				if UnitItemInSlot(u, slotOrigin) == itemOrigin then break end
				slotOrigin = slotOrigin + 1
				-- JASS relied on the op limit to kill this loop when the item is not carried; Lua would hang.
				if slotOrigin >= bj_MAX_INVENTORY then return end
			end
			charges = GetItemCharges(itemOrigin)
			-- potential split
			if slotOrigin == slotTarget then
				if charges > 1 then
					-- split
					-- we first abstractly try to split the item,
					-- so we can stack the split amount with other items
					-- without even creating a new item
					stackCharges = s__ItemSplit__staticgetindex(itemType)
					if GetItemCharges(itemOrigin) <= stackCharges then
						stackCharges = 1
					end
					SetItemCharges(itemOrigin, charges - stackCharges)
					-- try stack with current inventory
					while true do
						slot = s__UnitInventory_getItemStackableSlot(u, itemOrigin)
						if slot == -1 then break end
						itemTarget = UnitItemInSlot(u, slot)
						Items.stacked(itemTarget, itemOrigin)
						max = s__ItemStack__staticgetindex(GetItemTypeId(itemTarget))
						if max >= (GetItemCharges(itemTarget) + stackCharges) then
							SetItemCharges(itemTarget, GetItemCharges(itemTarget) + stackCharges)
							--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
							u = nil
							itemTarget = nil
							itemOrigin = nil
							return
							--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
						else
							stackCharges = stackCharges - (max - GetItemCharges(itemTarget))
							SetItemCharges(itemTarget, max)
						end
					end
					-- try stack with any inventory
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						i = 0
						while true do
							if i > s__Inventory_getInventoryAmount(this) then break end
							while true do
								slot = s__InventoryData_getItemStackableSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), itemOrigin)
								if slot == -1 then break end
								itemTarget = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)]], slot)
								Items.stacked(itemTarget, itemOrigin)
								max = s__ItemStack__staticgetindex(GetItemTypeId(itemTarget))
								if max >= (GetItemCharges(itemTarget) + stackCharges) then
									SetItemCharges(itemTarget, GetItemCharges(itemTarget) + stackCharges)
									--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
									u = nil
									itemTarget = nil
									itemOrigin = nil
									return
									--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
								else
									stackCharges = stackCharges - (max - GetItemCharges(itemTarget))
									SetItemCharges(itemTarget, max)
								end
							end
							i = i + 1
						end
					end
					-- Item didn't stack, or did stack only partialy.
					-- We create the rest of the split and try to find a free slot
					itemTarget = CreateItem(itemType, GetUnitX(u), GetUnitY(u))
					SetItemCharges(itemTarget, stackCharges)
					Items.bind(itemTarget, Items.ownerOf(itemOrigin))
					-- in current incentory
					slot = s__UnitInventory_getFreeSlot(u)
					if slot ~= -1 then
						Inventory__pickup_enabled_p = false
						UnitAddItem(u, itemTarget)
						Inventory__pickup_enabled_p = true
						if IsUnitInGroup(u, s__Inventory_GROUP) then
							s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), itemTarget, slot)
						end
						--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
						u = nil
						itemTarget = nil
						itemOrigin = nil
						return
						--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
					end
					-- find free slot in any inventory
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						i = 0
						max = s__Inventory_getInventoryAmount(this)
						while true do
							if i > max then break end
							if s__InventoryData_addItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), itemTarget) then
								--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
								u = nil
								itemTarget = nil
								itemOrigin = nil
								return
								--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
							end
							i = i + 1
						end
					end
					-- if this runs, the split was dropped at unit's position
				else
					-- not splitable, do nothing
				end
			else
				-- order was on other slot, try to strack
				-- The engine still moves the dragged item after a full merge, so the bag mirror follows it either way.
				s__ItemStack_stackItems(itemOrigin, UnitItemInSlot(u, slotTarget), u)
				if IsUnitInGroup(u, s__Inventory_GROUP) then
					Inventory__drop_enabled_p = false
					s__InventoryData_switchItems(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), slotOrigin, slotTarget)
					Inventory__drop_enabled_p = true
				end
			end
		end
		--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
		u = nil
		itemTarget = nil
		itemOrigin = nil
		return
		--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
	end
end

function s__UnitInventory__set_pickUp_enabled(flag)
	Inventory__pickup_enabled_p = flag
end

function s__UnitInventory_onPickup()
	if Inventory__pickup_enabled_p then
		s__Inventory_addItem(GetUnitUserData(GetTriggerUnit()), GetManipulatedItem())
	end
end

function s__UnitInventory__set_drop_enabled(flag)
	Inventory__drop_enabled_p = flag
end

-- clean from inventory
function s__UnitInventory_onDrop()
	local it = nil
	if Inventory__drop_enabled_p then
		if IsUnitInGroup(GetTriggerUnit(), s__Inventory_GROUP) then
			it = GetManipulatedItem()
			if HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it)) then
				s__InventoryData_removeItem(LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it)), it)
			end
			it = nil
		end
	end
end

function s__UnitInventory_onInit()
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, s__UnitInventory_onOrder)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_PICKUP_ITEM, s__UnitInventory_onPickup)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DROP_ITEM, s__UnitInventory_onDrop)
end

function Inventory__CreateHandles()
	s__Inventory_GROUP = CreateGroup()
	s__Inventory_Handler = CreateTrigger()
end

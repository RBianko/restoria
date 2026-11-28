s__Bag_ABILITY_ID = FourCC("A04Y")
s__Bag_Unit = nil
s__Bag_SLOT_OFFSET = 852002
st__Bag_getCurrentBag = nil
st__Bag_setCurrentBag = nil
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

--  --- API --- 
-- ==== End API ====
function s__Bag_register(bx)
	return TriggerAddCondition(s__Bag_Handler, bx)
end

function s__Bag_unregister(tc)
	TriggerRemoveCondition(s__Bag_Handler, tc)
end

function s__Bag_getBagAmount(u)
	return s__Inventory_getInventoryAmount(GetUnitUserData(u))
end

function s__Bag_setBagAmount(u, amount)
	local this = 0
	local size = s__Inventory_getInventoryAmount(GetUnitUserData(u))
	local i = 0
	local initCurrentBag = false
	if amount == size then
		return true
	end
	this = GetUnitUserData(u)
	initCurrentBag = false
	if amount < 1 then
		if size < 1 then
			return true
		end
		-- Remove all bags from unit
		if sc__Bag_getCurrentBag(u) ~= 0 then
			sc__Bag_setCurrentBag(u, 0)
			s__Bag_Unit = u
			TriggerEvaluate(s__Bag_Handler)
		end
		UnitRemoveAbility(u, s__Bag_ABILITY_ID)
		return s__Inventory_flush(GetUnitUserData(u))
	end
	if size > 0 then
		-- Remove some bags from unit
		if amount < size then
			if amount < sc__Bag_getCurrentBag(u) then
				sc__Bag_setCurrentBag(u, amount)
				s__Bag_Unit = u
				TriggerEvaluate(s__Bag_Handler)
			end
			while true do
				if amount >= size then break end
				s__Inventory_removeInventory(GetUnitUserData(u), size)
				size = size - 1
			end
		end
	else
		initCurrentBag = UnitAddAbility(u, s__Bag_ABILITY_ID)
	end
	s__Inventory_setInventoryAmount(GetUnitUserData(u), amount)
	while true do
		if size > amount then break end
		s__InventoryData_init(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], size), 5)
		size = size + 1
	end
	if initCurrentBag then
		-- apply current inventory to first bag
		size = UnitInventorySize(u)
		while true do
			if size < 0 then break end
			s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], 0), UnitItemInSlot(u, size), size)
			size = size - 1
		end
	end
	return true
end

function s__Bag_addBag(u, amount)
	s__Bag_setBagAmount(u, s__Inventory_getInventoryAmount(GetUnitUserData(u)) + amount)
end

function s__Bag_openInventory(u, vectorPos)
	local this = GetUnitUserData(u)
	local i = s__ItemVector_length[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], vectorPos)]] - 1
	local it = nil
	Inventory__pickup_enabled_p = false
	Inventory__order_enabled_p = false
	while true do
		if i < 0 then break end
		it = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], vectorPos)]], i)
		if it ~= nil then
			SetItemVisible(it, true)
			UnitAddItem(u, it)
			-- For safety, move item to wanted slot
			IssueTargetOrderById(u, s__Bag_SLOT_OFFSET + i, it)
		end
		it = nil
		i = i - 1
	end
	Inventory__pickup_enabled_p = true
	Inventory__order_enabled_p = true
	it = nil
end

function s__Bag_dropCurrentInventory(u)
	local i = UnitInventorySize(u)
	local it = nil
	Inventory__drop_enabled_p = false
	while true do
		if i < 0 then break end
		it = UnitItemInSlot(u, i)
		if it ~= nil then
			UnitRemoveItem(u, it)
			SetItemVisible(it, false)
		end
		i = i - 1
	end
	Inventory__drop_enabled_p = true
end

function s__Bag_getCurrentBag(u)
	if s__Inventory_getInventoryAmount(GetUnitUserData(u)) == 0 then
		return -1
	else
		return s__Inventory_vectorPos[GetUnitUserData(u)]
	end
end

function s__Bag_setCurrentBag(u, whichBag)
	if ((s__Inventory_getInventoryAmount(GetUnitUserData(u)) == 0) or not UnitAlive(u)) or (whichBag > s__Inventory_getInventoryAmount(GetUnitUserData(u))) then
		return false
	end
	if whichBag == s__Bag_getCurrentBag(u) then
		return true
	end
	Items.whileSwitchingBags(u, function()
		s__Bag_dropCurrentInventory(u)
		s__Inventory_vectorPos[GetUnitUserData(u)] = whichBag
		s__Bag_openInventory(u, whichBag)
	end)
	return true
end

function s__Bag_onCast()
	local u = nil
	if GetSpellAbilityId() == s__Bag_ABILITY_ID then
		u = GetTriggerUnit()
		if s__Bag_getCurrentBag(u) == s__Inventory_getInventoryAmount(GetUnitUserData(u)) then
			-- open 1st bag
			s__Bag_setCurrentBag(u, 0)
		else
			-- open next bag
			s__Bag_setCurrentBag(u, s__Bag_getCurrentBag(u) + 1)
		end
		s__Bag_Unit = u
		TriggerEvaluate(s__Bag_Handler)
	end
	u = nil
end

function s__Bag_removeBag(u, whichBag)
	return s__Inventory_removeInventory(GetUnitUserData(u), whichBag)
end

function s__Bag_getItem(u, whichBag, whichSlot)
	return LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag)]], whichSlot)
end

function s__Bag_removeItem(u, whichBag, it)
	return s__InventoryData_removeItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag), it)
end

function s__Bag_setItem(u, it, whichBag, whichSlot)
	return s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag), it, whichSlot)
end

function s__Bag_onInit()
	--call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, function thistype.onCast)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, s__Bag_onCast)
end

function Bag__CreateHandles()
	s__Bag_Handler = CreateTrigger()
end

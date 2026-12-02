s__FullInventory_PICKUP_RANGE = 120.
s__FullInventory_whichUnit = {}
s__FullInventory_whichItem = {}
s__FullInventory_x = __jarray(0.0)
s__FullInventory_y = __jarray(0.0)
s__FullInventory_clock = {}
s__FullInventory_Unit = nil
s__FullInventory_INTERVAL = 0.1
s__FullInventory_cancel_enabled_p = true
s__FullInventory_dirtyTrick = __jarray(false)

--  API -- You can registder code that runs when a unit tries to add an item to a full inventory.
-- ==== End API ====      
-- set this to something close to the value inside your gameplay constants
-- ============================================================== //
function s__FullInventory_register(bx)
	return TriggerAddCondition(s__FullInventory_Handler, bx)
end

function s__FullInventory_unregister(tc)
	TriggerRemoveCondition(s__FullInventory_Handler, tc)
end

function s__FullInventory_destroy(this)
	if IsUnitInGroup(s__FullInventory_whichUnit[this], s__FullInventory_GROUP) then
		GroupRemoveUnit(s__FullInventory_GROUP, s__FullInventory_whichUnit[this])
		ReleaseTimer(s__FullInventory_clock[this])
		s__FullInventory_whichItem[this] = nil
		s__FullInventory_whichUnit[this] = nil
	end
end

-- check if item is still available to be picked up
function s__FullInventory_itemValidate(it)
	return ((GetItemTypeId(it) ~= 0) and IsItemVisible(it)) and not IsItemOwned(it)
end

-- callback perodicly checks distance from unit and item, and then adds to inventory
function s__FullInventory_callback()
	local this = LoadInteger(TimerUtils__ht, 0, GetHandleId(GetExpiredTimer()))
	if s__FullInventory_itemValidate(s__FullInventory_whichItem[this]) then
		if IsUnitInRangeXY(s__FullInventory_whichUnit[this], s__FullInventory_x[this], s__FullInventory_y[this], s__FullInventory_PICKUP_RANGE) then
			-- double check with the current x/y of the item, to ensure the item wasn't moved somewhere else, however
			if IsUnitInRangeXY(s__FullInventory_whichUnit[this], GetItemX(s__FullInventory_whichItem[this]), GetItemY(s__FullInventory_whichItem[this]), s__FullInventory_PICKUP_RANGE + 1) and Items.admitsToBag(s__FullInventory_whichUnit[this], s__FullInventory_whichItem[this]) then
				s__Inventory_addItem(GetUnitUserData(s__FullInventory_whichUnit[this]), s__FullInventory_whichItem[this])
			end
			s__FullInventory_cancel_enabled_p = false
			IssueImmediateOrderById(s__FullInventory_whichUnit[this], ORDER_stop)
			s__FullInventory_cancel_enabled_p = true
			s__FullInventory_destroy(this)
		end
	else
		s__FullInventory_cancel_enabled_p = false
		IssueImmediateOrderById(s__FullInventory_whichUnit[this], ORDER_stop)
		s__FullInventory_cancel_enabled_p = true
		s__FullInventory_destroy(this)
	end
end

-- start periodic callback
function s__FullInventory_create(u, it)
	local this = GetUnitUserData(u)
	s__FullInventory_whichUnit[this] = u
	s__FullInventory_whichItem[this] = it
	s__FullInventory_x[this] = GetItemX(it)
	s__FullInventory_y[this] = GetItemY(it)
	s__FullInventory_cancel_enabled_p = false
	IssuePointOrderById(u, ORDER_move, s__FullInventory_x[this], s__FullInventory_y[this])
	s__FullInventory_cancel_enabled_p = true
	if not IsUnitInGroup(u, s__FullInventory_GROUP) then
		s__FullInventory_clock[this] = NewTimerEx(this)
		TimerStart(s__FullInventory_clock[this], s__FullInventory_INTERVAL, true, s__FullInventory_callback)
		GroupAddUnit(s__FullInventory_GROUP, u)
	end
	return this
end

-- kein patrol, no
function s__FullInventory_isMoveOrder(orderId)
	return (orderId == ORDER_smart) or (orderId == ORDER_move) or (orderId == ORDER_getitem)
end

-- onTargetOrder actually
function s__FullInventory_onOrder()
	local u = GetTriggerUnit()
	local it = GetOrderTargetItem()
	if ((it ~= nil) and s__FullInventory_isMoveOrder(GetIssuedOrderId())) and (s__UnitInventory_getFreeSlot(u) == -1) then
		-- order was on item, and inventory is full
		if it ~= s__FullInventory_whichItem[GetUnitUserData(u)] then
			if IsUnitInGroup(u, s__Inventory_GROUP) then
				if s__Inventory_hasFreeSlot(GetUnitUserData(u)) or s__Inventory_hasStackableItem(GetUnitUserData(u), it) then
					-- start callback
					s__FullInventory_create(u, it)
				else
					s__FullInventory_Unit = u
					TriggerEvaluate(s__FullInventory_Handler)
				end
			elseif s__UnitInventory_getItemStackableSlot(u, it) ~= -1 then
				-- start callback
				s__FullInventory_create(u, it)
			else
				s__FullInventory_Unit = u
				TriggerEvaluate(s__FullInventory_Handler)
			end
		else
			-- targeted same item, do nothing
			-- actually we must order unit to move again,
			-- because by default it would stop, as it received a move order on an item with having ful inventory
			s__FullInventory_cancel_enabled_p = false
			IssuePointOrderById(u, ORDER_move, GetItemX(it), GetItemY(it))
			s__FullInventory_cancel_enabled_p = true
		end
	elseif IsUnitInGroup(u, s__FullInventory_GROUP) then
		-- targeted something different, stop callback
		s__FullInventory_destroy(GetUnitUserData(u))
	end
	u = nil
	it = nil
end

function s__FullInventory_onCancel()
	local u = GetTriggerUnit()
	local orderId = GetIssuedOrderId()
	local this = 0
	if (IsUnitInGroup(u, s__FullInventory_GROUP) and s__FullInventory_cancel_enabled_p) and (s__OrderType_Data[orderId - OrderType__OFFSET] ~= s__OrderType_INSTANT) then
		this = GetUnitUserData(u)
		if s__OrderType_Data[orderId - OrderType__OFFSET] == s__OrderType_QUEUE then
			s__FullInventory_dirtyTrick[this] = true
		elseif ((not s__FullInventory_dirtyTrick[this] or not (orderId == ORDER_move)) or not (GetOrderPointX() == s__FullInventory_x[this])) or (not (GetOrderPointY() == s__FullInventory_y[this]) and s__FullInventory_itemValidate(s__FullInventory_whichItem[this])) then
			s__FullInventory_dirtyTrick[this] = false
			s__FullInventory_destroy(this)
		end
	end
	u = nil
end

function s__FullInventory_onDeindex()
	if IsUnitInGroup(s__UnitDex_Unit[s__UnitDex_LastIndex], s__FullInventory_GROUP) then
		s__FullInventory_destroy(GetUnitUserData(s__UnitDex_Unit[s__UnitDex_LastIndex]))
	end
	return false
end

function s__FullInventory_onInit()
	--call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, function thistype.onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, s__FullInventory_onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_ORDER, s__FullInventory_onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, s__FullInventory_onCancel)
	TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(s__FullInventory_onDeindex))
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, s__FullInventory_onOrder)
end

function FullInventory__CreateHandles()
	s__FullInventory_Handler = CreateTrigger()
	s__FullInventory_GROUP = CreateGroup()
end

--***************************************************************************
--*
--*  Unit Item Tables
--*
--***************************************************************************
function Unit000025_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 70)
		RandomDistAddItem(-1, 30)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 1
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 2
		RandomDistReset()
		RandomDistAddItem(FourCC("I001"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000041_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I00S"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000155_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 1
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 75)
		RandomDistAddItem(-1, 25)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 2
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 3
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 4
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 25)
		RandomDistAddItem(-1, 75)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 5
		RandomDistReset()
		RandomDistAddItem(FourCC("I019"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000166_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 1
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 2
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
		-- Item set 3
		RandomDistReset()
		RandomDistAddItem(FourCC("I029"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000180_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("modt"), 1)
		RandomDistAddItem(-1, 99)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000499_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("kymn"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000513_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I002"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end


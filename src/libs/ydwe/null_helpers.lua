--library AAAYDWEGetForceOfPlayerNull:
function YDWEGetForceOfPlayerNull(whichPlayer)
	local f = CreateForce()
	ForceAddPlayer(f, whichPlayer)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetForceOfPlayerNull ends
--library AAAYDWEGetInventoryIndexOfItemTypeBJNull:
function YDWEGetInventoryIndexOfItemTypeBJNull(whichUnit, itemId)
	local index = 0
	if itemId ~= 0 then
		while true do
			if GetItemTypeId(UnitItemInSlot(whichUnit, index)) == itemId then
				return index + 1
			end
			index = index + 1
			if index >= bj_MAX_INVENTORY then break end
		end
	end
	return 0
end

--library AAAYDWEGetInventoryIndexOfItemTypeBJNull ends
--library AAAYDWEGetItemOfTypeFromUnitBJNull:
function YDWEGetItemOfTypeFromUnitBJNull(whichUnit, itemId)
	local index = 0
	while true do
		yd_NullTempItem = UnitItemInSlot(whichUnit, index)
		if GetItemTypeId(yd_NullTempItem) == itemId then
			return yd_NullTempItem
		end
		index = index + 1
		if index >= bj_MAX_INVENTORY then break end
	end
	return nil
end

--library AAAYDWEGetItemOfTypeFromUnitBJNull ends
--library AAAYDWEGetPlayersAlliesNull:
function YDWEGetPlayersAlliesNull(whichPlayer)
	local f = CreateForce()
	ForceEnumAllies(f, whichPlayer, nil)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetPlayersAlliesNull ends
--library AAAYDWEGetPlayersByMapControlNull:
function YDWEGetPlayersByMapControlNull(whichControl)
	local f = CreateForce()
	local playerIndex = 0
	local indexPlayer = nil
	playerIndex = 0
	while true do
		indexPlayer = Player(playerIndex)
		if GetPlayerController(indexPlayer) == whichControl then
			ForceAddPlayer(f, indexPlayer)
		end
		playerIndex = playerIndex + 1
		if playerIndex == bj_MAX_PLAYER_SLOTS then break end
	end
	indexPlayer = nil
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetPlayersByMapControlNull ends
--library AAAYDWEGetPlayersMatchingNull:
function YDWEGetPlayersMatchingNull(filter)
	local f = CreateForce()
	ForceEnumPlayers(f, filter)
	DestroyBoolExpr(filter)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

--library AAAYDWEGetPlayersMatchingNull ends
--library AAAYDWEGetUnitsInRangeOfLocMatchingNull:
function YDWEGetUnitsInRangeOfLocMatchingNull(radius, whichLocation, filter)
	local g = CreateGroup()
	GroupEnumUnitsInRangeOfLoc(g, whichLocation, radius, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsInRangeOfLocMatchingNull ends
--library AAAYDWEGetUnitsInRectMatchingNull:
function YDWEGetUnitsInRectMatchingNull(r, filter)
	local g = CreateGroup()
	GroupEnumUnitsInRect(g, r, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsInRectMatchingNull ends
--library AAAYDWEGetUnitsOfPlayerMatchingNull:
function YDWEGetUnitsOfPlayerMatchingNull(whichPlayer, filter)
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, whichPlayer, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsOfPlayerMatchingNull ends
--library AAAYDWEGetUnitsSelectedAllNull:
function YDWEGetUnitsSelectedAllNull(whichPlayer)
	local g = CreateGroup()
	SyncSelections()
	GroupEnumUnitsSelected(g, whichPlayer, nil)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

--library AAAYDWEGetUnitsSelectedAllNull ends
--library AAAYDWEMultiboardSetItemStyleBJNull:
function YDWEMultiboardSetItemStyleBJNull(mb, col, row, showValue, showIcon)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemStyle(mbitem, showValue, showIcon)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

--library AAAYDWEMultiboardSetItemStyleBJNull ends
--library AAAYDWEMultiboardSetItemValueBJNull:
function YDWEMultiboardSetItemValueBJNull(mb, col, row, val)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemValue(mbitem, val)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

--library AAAYDWEMultiboardSetItemValueBJNull ends
--library AAAYDWEMultiboardSetItemWidthBJNull:
function YDWEMultiboardSetItemWidthBJNull(mb, col, row, width)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemWidth(mbitem, width / 100.0)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

--library AAAYDWEMultiboardSetItemWidthBJNull ends
--library AAAYDWETriggerRegisterEnterRectSimpleNull:
function YDWETriggerRegisterEnterRectSimpleNull(trig, r)
	local rHid = GetHandleId(r)
	yd_NullTempRegion = LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == nil then
		yd_NullTempRegion = CreateRegion()
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		RegionAddRect(yd_NullTempRegion, r)
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	end
	return TriggerRegisterEnterRegion(trig, yd_NullTempRegion, nil)
end

--library AAAYDWETriggerRegisterEnterRectSimpleNull ends
--library AAAYDWETriggerRegisterLeaveRectSimpleNull:
function YDWETriggerRegisterLeaveRectSimpleNull(trig, r)
	local rHid = GetHandleId(r)
	yd_NullTempRegion = LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == nil then
		yd_NullTempRegion = CreateRegion()
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		RegionAddRect(yd_NullTempRegion, r)
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	end
	return TriggerRegisterLeaveRegion(trig, yd_NullTempRegion, nil)
end

--library AAAYDWETriggerRegisterLeaveRectSimpleNull ends

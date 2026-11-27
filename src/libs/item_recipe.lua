ItemRecipe_ItemTypes = __jarray(0)
ItemRecipe_ItemTypesAmount = 0

function GetItemAmount(u, i)
	-- function GetItemAmount takes unit, item type returns integer amount
	-- this function is used to get the amount of an item that a unit has
	-- example:
	-- Say a unit has 3 potions in it's inventory. One potion with 1 stack, and the other two potions with 2 stacks.
	-- so:
	--Potion 1:1
	--Potion 2:2
	--Potion 3:2
	-- 1+2+2=5
	-- it takes all that and adds it up to make 5. The unit has 5 potions.
	--(Note: Items with 0 stacks count as 1)
	local R = 0
	local I = 0
	local ic = 0
	local t = nil
	while true do
		if I > 5 then break end
		I = I + 1
		t = UnitItemInSlot(u, I - 1)
		if GetItemTypeId(t) == i then
			ic = GetItemCharges(t)
			if ic == 0 then
				R = R + 1
			else
				R = R + ic
			end
		end
	end
	t = nil
	return R
end

function RemoveItemAmount(u, i, a)
	-- function RemoveItemAmount takes unit, item type, amount removed returns nothing
	-- this will remove any amount of an item from a unit's inventory.
	-- if a unit has 5 potions and you remove 2, you will have 3 remaining.
	local I = 0
	local R = a
	local ic = 0
	local t = nil
	while true do
		if (I > 5) or (R < 1) then break end
		I = I + 1
		t = UnitItemInSlot(u, I - 1)
		if GetItemTypeId(t) == i then
			ic = GetItemCharges(t)
			if ic == 0 then
				R = R - 1
				RemoveItem(t)
			elseif ic < R then
				R = R - ic
				RemoveItem(t)
			else
				SetItemCharges(t, ic - R)
				if (ic - R) == 0 then
					RemoveItem(t)
				end
				R = 0
			end
		end
	end
	t = nil
end

function GetItemTypes(u)
	--This function will get all the item types a unit has in it's inventory and will return the amount (ItemTypesAmount)
	--It also saves the item type in a array that you can loop through (ItemTypes[])
	--If a unit has two of the same item the function will ignore the other item
	local I = 0
	local i = 0
	local t = nil
	local it = 0
	ItemRecipe_ItemTypesAmount = 0
	while true do
		if I > 5 then break end
		I = I + 1
		t = UnitItemInSlot(u, I - 1)
		it = GetItemTypeId(t)
		ItemRecipe_ItemTypes[I] = 0
		i = I
		while true do
			if i < 1 then break end
			i = i - 1
			if it == ItemRecipe_ItemTypes[i] then
				i = -1
			end
		end
		if i ~= -1 then
			ItemRecipe_ItemTypesAmount = ItemRecipe_ItemTypesAmount + 1
			ItemRecipe_ItemTypes[ItemRecipe_ItemTypesAmount] = it
		end
	end
	t = nil
end

function ItemRecipe__Pickup()
	local u = GetTriggerUnit()
	local i = 0
	local ii = 0
	local iii = 0
	local ig = 0
	local ti = 0
	GetItemTypes(u)
	while true do
		i = i + 1
		if udg_Recipe_ItemAmount_1[i] == 0 then break end
		ig = 1
		if udg_Recipe_ItemAmount_2[i] > 0 then
			ig = 2
			if udg_Recipe_ItemAmount_3[i] > 0 then
				ig = 3
				if udg_Recipe_ItemAmount_4[i] > 0 then
					ig = 4
					if udg_Recipe_ItemAmount_5[i] > 0 then
						ig = 5
						if udg_Recipe_ItemAmount_6[i] > 0 then
							ig = 6
						end
					end
				end
			end
		end
		iii = 0
		ii = 0
		if ItemRecipe_ItemTypesAmount >= ig then
			while true do
				ii = ii + 1
				if ii > ItemRecipe_ItemTypesAmount then break end
				ti = GetItemAmount(u, ItemRecipe_ItemTypes[ii])
				if (udg_Recipe_ItemType_1[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_1[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_2[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_2[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_3[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_3[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_4[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_4[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_5[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_5[i]) then
					iii = iii + 1
				elseif (udg_Recipe_ItemType_6[i] == ItemRecipe_ItemTypes[ii]) and (ti >= udg_Recipe_ItemAmount_6[i]) then
					iii = iii + 1
				end
			end
		end
		if iii >= ig then
			RemoveItemAmount(u, udg_Recipe_ItemType_1[i], udg_Recipe_ItemAmount_1[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_2[i], udg_Recipe_ItemAmount_2[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_3[i], udg_Recipe_ItemAmount_3[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_4[i], udg_Recipe_ItemAmount_4[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_5[i], udg_Recipe_ItemAmount_5[i])
			RemoveItemAmount(u, udg_Recipe_ItemType_6[i], udg_Recipe_ItemAmount_6[i])
			udg_IB_Item = CreateItem(udg_Recipe_ItemMade[i], 0, 0)
			UnitAddItem(u, udg_IB_Item)
			DestroyEffect(AddSpecialEffectTarget(udg_Recipe_Effect, u, "origin"))
			udg_IB_Key = GetHandleId(udg_IB_Item)
			udg_IB_IsOwned = true
			udg_IB_PlayerOwned = GetOwningPlayer(GetTriggerUnit())
			SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
			SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
		end
	end
	u = nil
end

function ItemRecipe__init()
	local t = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(t, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	-- Don't even be like "OH YOU HAVE A BJ!!!! 1/5"
	-- This is a friendly bj that only gets fired once :p
	TriggerAddAction(t, ItemRecipe__Pickup)
	t = nil
end

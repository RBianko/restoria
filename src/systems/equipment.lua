--===========================================================================
-- Trigger: Bound Setup
--
-- Default melee game initialization for all players
--===========================================================================
function Trig_Bound_SetupActions()
	-- IB_FloatingTextLifeTime sets the duration of the Floating Text
	-- IB_FloatingTextLifeTimeFade sets the fading duration of the Floating Text, it is suggested this value should be half the IB_FloatingTextLifeTime value
	-- IB_FloatingTextSpeed sets the speed of the Floating Text
	-- IB_WarningMessage sets the message that would appear for the Floating Text, you should leave a space at end of the message
	-- ----------
	-- DATA CONFIGURABLES
	udg_IB_FloatingTextLifeTime = 3.00
	udg_IB_FloatingTextLifeTimeFade = 1.50
	udg_IB_FloatingTextSpeed = 32.00
	-- END OF DATA CONFIGURABLES
	-- ----------
	-- MISC CONFIGURABLES
	udg_MessageColor = "|cffffcc00"
	udg_IB_WarningMessage = "This item *bound* to: "
	-- END OF MISC CONFIGURABLES
	-- ----------
	udg_IB_Hashtable = InitHashtable()
	udg_PlayerColor[1] = "|CFFFF0303"
	udg_PlayerColor[2] = "|CFF0042FF"
	udg_PlayerColor[3] = "|CFF1CB619"
	udg_PlayerColor[4] = "|CFF540081"
	udg_PlayerColor[5] = "|CFFFFFF01"
	udg_PlayerColor[6] = "|CFFFE8A0E"
	udg_PlayerColor[7] = "|CFF20C000"
	udg_PlayerColor[8] = "|CFFE55BB0"
	udg_PlayerColor[9] = "|CFF959697"
	udg_PlayerColor[10] = "|CFF7EBFF1"
	udg_PlayerColor[11] = "|CFF106246"
	udg_PlayerColor[12] = "|CFF4E2A04"
end

--===========================================================================
function InitTrig_Bound_Setup()
	gg_trg_Bound_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Bound_Setup, Trig_Bound_SetupActions)
end

--===========================================================================
-- Trigger: Bound onPickup
--===========================================================================
function Trig_Bound_onPickupActions()
	udg_IB_Item = GetManipulatedItem()
	udg_IB_Key = GetHandleId(udg_IB_Item)
	if HaveSavedBoolean(udg_IB_Hashtable, udg_IB_Key, 0) then
		udg_IB_PlayerOwned = LoadPlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1)
		if GetTriggerPlayer() == udg_IB_PlayerOwned then
		else
			udg_TempPlayerGroup = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			UnitRemoveItemSwapped(udg_IB_Item, GetTriggerUnit())
			CreateTextTagUnitBJ((udg_MessageColor .. udg_IB_WarningMessage) .. (udg_PlayerColor[GetConvertedPlayerId(udg_IB_PlayerOwned)] .. (GetPlayerName(udg_IB_PlayerOwned) .. "|r")), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
			udg_TempFloatingText = GetLastCreatedTextTag()
			SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
			SetTextTagPermanent(udg_TempFloatingText, false)
			SetTextTagLifespan(udg_TempFloatingText, udg_IB_FloatingTextLifeTime)
			SetTextTagFadepoint(udg_TempFloatingText, udg_IB_FloatingTextLifeTimeFade)
			DestroyForce(udg_TempPlayerGroup)
		end
	end
end

--===========================================================================
function InitTrig_Bound_onPickup()
	gg_trg_Bound_onPickup = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bound_onPickup, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddAction(gg_trg_Bound_onPickup, Trig_Bound_onPickupActions)
end

--===========================================================================
-- Trigger: Bound onShopBuy
--===========================================================================
function Trig_Bound_onShopBuyActions()
	udg_IB_Item = GetSoldItem()
	udg_IB_Key = GetHandleId(udg_IB_Item)
	udg_IB_IsOwned = true
	udg_IB_PlayerOwned = GetOwningPlayer(GetBuyingUnit())
	SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
	SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
end

--===========================================================================
function InitTrig_Bound_onShopBuy()
	gg_trg_Bound_onShopBuy = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bound_onShopBuy, EVENT_PLAYER_UNIT_SELL_ITEM)
	TriggerAddAction(gg_trg_Bound_onShopBuy, Trig_Bound_onShopBuyActions)
end

--===========================================================================
-- Trigger: Item Lvl
--===========================================================================
function Trig_Item_LvlActions()
	udg_ItemLevel = R2I(GetItemLifeBJ(GetManipulatedItem()))
	if GetHeroLevel(GetTriggerUnit()) >= udg_ItemLevel then
	else
		udg_TempPlayerGroup = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
		UnitRemoveItemSwapped(GetManipulatedItem(), GetTriggerUnit())
		CreateTextTagUnitBJ((udg_MessageColor .. "Required Level: ") .. ("|cFFD70000" .. I2S(udg_ItemLevel)), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
		udg_TempFloatingText = GetLastCreatedTextTag()
		SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
		SetTextTagPermanent(udg_TempFloatingText, false)
		SetTextTagLifespan(udg_TempFloatingText, udg_IB_FloatingTextLifeTime)
		SetTextTagFadepoint(udg_TempFloatingText, udg_IB_FloatingTextLifeTimeFade)
		DestroyForce(udg_TempPlayerGroup)
	end
end

--===========================================================================
function InitTrig_Item_Lvl()
	gg_trg_Item_Lvl = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Item_Lvl, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddAction(gg_trg_Item_Lvl, Trig_Item_LvlActions)
end

--===========================================================================
-- Trigger: Items Classes
--
-- 0 уровень предмета, постоянные - шлем
--  1 уровень предмета, постоянные - броня
--  2 уровень предмета, постоянные - сапоги
--  0 уровень предмета, имеющие заряды - плащ/крылья
--  1 уровень предмета, имеющие заряды - одноручное оружие (правая рука)
--  2 уровень предмета, имеющие заряды - щит (левая рука)
--  3 уровень предмета, имеющие заряды - двуручное оружие
--  0 уровень предмета, усиливающие - перчатки
--  1 уровень предмета, усиливающие - кольцо
--  2 уровень предмета, усиливающие - амулет
--  3 уровень предмета, усиливающие - пояс
--===========================================================================
function Trig_Items_ClassesConditions()
	return GetManipulatingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetManipulatingUnit()))]
end

function Trig_Items_ClassesActions()
	udg_Items_Integer_1 = 0
	udg_Items_Integer_2 = 0
	udg_Items_Integer_3 = 0
	udg_Items_Variable_1 = 1
	udg_Items_Variable_2 = 1
	udg_Items_Variable_3 = 1
	if (GetItemLevel(GetManipulatedItem()) == 0) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT) then
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 6
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT) then
				udg_Items_Integer_1 = udg_Items_Integer_1 + 1
			end
			udg_Items_Variable_1 = udg_Items_Variable_1 + 1
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		if udg_Items_Integer_1 >= 2 then
			UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
			DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2774")
		end
	else
		if (GetItemLevel(GetManipulatedItem()) == 1) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT) then
			bj_forLoopAIndex = 1
			bj_forLoopAIndexEnd = 6
			while true do
				if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
				if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT) then
					udg_Items_Integer_1 = udg_Items_Integer_1 + 1
				end
				udg_Items_Variable_1 = udg_Items_Variable_1 + 1
				bj_forLoopAIndex = bj_forLoopAIndex + 1
			end
			if udg_Items_Integer_1 >= 2 then
				UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
				DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2773")
			end
		else
			if (GetItemLevel(GetManipulatedItem()) == 2) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT) then
				bj_forLoopAIndex = 1
				bj_forLoopAIndexEnd = 6
				while true do
					if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
					if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT) then
						udg_Items_Integer_1 = udg_Items_Integer_1 + 1
					end
					udg_Items_Variable_1 = udg_Items_Variable_1 + 1
					bj_forLoopAIndex = bj_forLoopAIndex + 1
				end
				if udg_Items_Integer_1 >= 2 then
					UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
					DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2772")
				end
			else
				if (GetItemLevel(GetManipulatedItem()) == 1) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
					bj_forLoopAIndex = 1
					bj_forLoopAIndexEnd = 6
					while true do
						if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
						if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
							udg_Items_Integer_1 = udg_Items_Integer_1 + 1
						end
						udg_Items_Variable_1 = udg_Items_Variable_1 + 1
						if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED) then
							udg_Items_Integer_2 = udg_Items_Integer_2 + 1
						end
						udg_Items_Variable_2 = udg_Items_Variable_2 + 1
						if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED) then
							udg_Items_Integer_3 = udg_Items_Integer_3 + 1
						end
						udg_Items_Variable_3 = udg_Items_Variable_3 + 1
						bj_forLoopAIndex = bj_forLoopAIndex + 1
					end
					if udg_Items_Integer_1 >= 3 then
						UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
						DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2771")
					else
						if udg_Items_Integer_2 >= 1 then
							UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
							DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2770")
						else
							if (udg_Items_Integer_1 >= 2) and (udg_Items_Integer_3 >= 1) then
								UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
								DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2769")
							end
						end
					end
				else
					if (GetItemLevel(GetManipulatedItem()) == 3) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
						bj_forLoopAIndex = 1
						bj_forLoopAIndexEnd = 6
						while true do
							if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
							if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
								udg_Items_Integer_1 = udg_Items_Integer_1 + 1
							end
							udg_Items_Variable_1 = udg_Items_Variable_1 + 1
							if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED) then
								udg_Items_Integer_2 = udg_Items_Integer_2 + 1
							end
							udg_Items_Variable_2 = udg_Items_Variable_2 + 1
							if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED) then
								udg_Items_Integer_3 = udg_Items_Integer_3 + 1
							end
							udg_Items_Variable_3 = udg_Items_Variable_3 + 1
							bj_forLoopAIndex = bj_forLoopAIndex + 1
						end
						if udg_Items_Integer_1 >= 2 then
							UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
							DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2768")
						else
							if udg_Items_Integer_2 >= 1 then
								UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
								DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2767")
							else
								if udg_Items_Integer_3 >= 1 then
									UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
									DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2766")
								end
							end
						end
					else
						if (GetItemLevel(GetManipulatedItem()) == 2) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
							bj_forLoopAIndex = 1
							bj_forLoopAIndexEnd = 6
							while true do
								if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
								if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
									udg_Items_Integer_1 = udg_Items_Integer_1 + 1
								end
								udg_Items_Variable_1 = udg_Items_Variable_1 + 1
								if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED) then
									udg_Items_Integer_2 = udg_Items_Integer_2 + 1
								end
								udg_Items_Variable_2 = udg_Items_Variable_2 + 1
								if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED) then
									udg_Items_Integer_3 = udg_Items_Integer_3 + 1
								end
								udg_Items_Variable_3 = udg_Items_Variable_3 + 1
								bj_forLoopAIndex = bj_forLoopAIndex + 1
							end
							if udg_Items_Integer_1 >= 2 then
								UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
								DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2765")
							else
								if udg_Items_Integer_2 >= 2 then
									UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
									DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2764")
								else
									if udg_Items_Integer_3 >= 1 then
										UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
										DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2763")
									end
								end
							end
						else
							if (GetItemLevel(GetManipulatedItem()) == 0) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
								bj_forLoopAIndex = 1
								bj_forLoopAIndexEnd = 6
								while true do
									if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
									if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
										udg_Items_Integer_1 = udg_Items_Integer_1 + 1
									end
									udg_Items_Variable_1 = udg_Items_Variable_1 + 1
									bj_forLoopAIndex = bj_forLoopAIndex + 1
								end
								if udg_Items_Integer_1 >= 2 then
									UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
									DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2762")
								end
							else
								if (GetItemLevel(GetManipulatedItem()) == 1) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
									bj_forLoopAIndex = 1
									bj_forLoopAIndexEnd = 6
									while true do
										if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
										if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
											udg_Items_Integer_1 = udg_Items_Integer_1 + 1
										end
										udg_Items_Variable_1 = udg_Items_Variable_1 + 1
										bj_forLoopAIndex = bj_forLoopAIndex + 1
									end
									if udg_Items_Integer_1 >= 3 then
										UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
										DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2761")
									end
								else
									if (GetItemLevel(GetManipulatedItem()) == 2) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
										bj_forLoopAIndex = 1
										bj_forLoopAIndexEnd = 6
										while true do
											if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
											if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
												udg_Items_Integer_1 = udg_Items_Integer_1 + 1
											end
											udg_Items_Variable_1 = udg_Items_Variable_1 + 1
											bj_forLoopAIndex = bj_forLoopAIndex + 1
										end
										if udg_Items_Integer_1 >= 2 then
											UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
											DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2760")
										end
									else
										if (GetItemLevel(GetManipulatedItem()) == 3) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP) then
											bj_forLoopAIndex = 1
											bj_forLoopAIndexEnd = 6
											while true do
												if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
												if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 3) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP) then
													udg_Items_Integer_1 = udg_Items_Integer_1 + 1
												end
												udg_Items_Variable_1 = udg_Items_Variable_1 + 1
												bj_forLoopAIndex = bj_forLoopAIndex + 1
											end
											if udg_Items_Integer_1 >= 2 then
												UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
												DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2759")
											end
										else
											if (GetItemLevel(GetManipulatedItem()) == 0) and (GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED) then
												bj_forLoopAIndex = 1
												bj_forLoopAIndexEnd = 6
												while true do
													if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
													if (GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0) and (GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED) then
														udg_Items_Integer_1 = udg_Items_Integer_1 + 1
													end
													udg_Items_Variable_1 = udg_Items_Variable_1 + 1
													bj_forLoopAIndex = bj_forLoopAIndex + 1
												end
												if udg_Items_Integer_1 >= 2 then
													UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
													DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2758")
												end
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
end

--===========================================================================
function InitTrig_Items_Classes()
	gg_trg_Items_Classes = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Items_Classes, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Items_Classes, Condition(Trig_Items_ClassesConditions))
	TriggerAddAction(gg_trg_Items_Classes, Trig_Items_ClassesActions)
end

--===========================================================================
-- Trigger: Items Hero Classes
--===========================================================================
function Trig_Items_Hero_ClassesActions()
	udg_ItemHeroClassCount = 1
	-- -------------------------
	-- Новичок
	udg_ItemHero[1] = FourCC("H00G")
	udg_ItemHeroName[1] = "Druid"
	udg_ItemHeroClass[1] = FourCC("I013")
	-- -------------------------
	-- -------------------------
	-- -------------------------
end

--===========================================================================
function InitTrig_Items_Hero_Classes()
	gg_trg_Items_Hero_Classes = CreateTrigger()
	TriggerAddAction(gg_trg_Items_Hero_Classes, Trig_Items_Hero_ClassesActions)
end

--===========================================================================
-- Trigger: Items Hero Classes Get
--===========================================================================
function Trig_Items_Hero_Classes_GetConditions()
	return GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002")
end

function Trig_Items_Hero_Classes_GetFunc002Func001Func001Func001001001()
	return GetFilterPlayer() == GetOwningPlayer(GetTriggerUnit())
end

function Trig_Items_Hero_Classes_GetActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_ItemHeroClassCount
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetItemTypeId(GetManipulatedItem()) == udg_ItemHeroClass[GetForLoopIndexA()] then
			if GetUnitTypeId(GetManipulatingUnit()) == udg_ItemHero[GetForLoopIndexA()] then
			else
				DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(Trig_Items_Hero_Classes_GetFunc002Func001Func001Func001001001)), "This item can only be equipped by " .. ("|cffffcc00" .. udg_ItemHeroName[1]))
				UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Items_Hero_Classes_Get()
	gg_trg_Items_Hero_Classes_Get = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Items_Hero_Classes_Get, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Items_Hero_Classes_Get, Condition(Trig_Items_Hero_Classes_GetConditions))
	TriggerAddAction(gg_trg_Items_Hero_Classes_Get, Trig_Items_Hero_Classes_GetActions)
end


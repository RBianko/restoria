--TESH.alwaysfold=0
-- Trigger: Trophy
--===========================================================================
function Trig_TrophyActions()
	if (GetUnitTypeId(GetDyingUnit()) == FourCC("n00G")) and (udg_Quest_Part[udg_Quest_Index[6]] == 0) then
		CreateItemLoc(FourCC("I02K"), GetUnitLoc(GetDyingUnit()))
	else
		if (GetUnitTypeId(GetDyingUnit()) == FourCC("n00E")) and (udg_Quest_Part[udg_Quest_Index[7]] == 0) then
			CreateItemLoc(FourCC("I02J"), GetUnitLoc(GetDyingUnit()))
		else
			if (GetUnitTypeId(GetDyingUnit()) == FourCC("n004")) and (udg_Quest_Part[udg_Quest_Index[3]] == 0) then
				CreateItemLoc(FourCC("I02L"), GetUnitLoc(GetDyingUnit()))
			end
		end
	end
end

--===========================================================================
function InitTrig_Trophy()
	gg_trg_Trophy = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Trophy, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Trophy, Trig_TrophyActions)
end

--===========================================================================
-- Trigger: IDBSetup
--===========================================================================
function Trig_IDBSetupActions()
	udg_IDB_Count = 5
	-- 1
	udg_IDB_Boss[1] = FourCC("n004")
	udg_IDB_BossName[1] = "|cFF5B5B5EWolfern|r"
	udg_IDB_Item1[1] = FourCC("I02A")
	udg_IDB_Chance1[1] = 15
	udg_IDB_Item2[1] = FourCC("I00K")
	udg_IDB_Chance2[1] = 55
	udg_IDB_Item3[1] = FourCC("I02U")
	udg_IDB_Chance3[1] = 45
	udg_IDB_Item4[1] = FourCC("I020")
	udg_IDB_Chance4[1] = 35
	udg_IDB_Item5[1] = FourCC("I00Y")
	udg_IDB_Chance5[1] = 2
	udg_IDB_Item6[1] = FourCC("I01H")
	udg_IDB_Chance6[1] = 85
	udg_IDB_Item7[1] = FourCC("I01F")
	udg_IDB_Chance7[1] = 85
	udg_IDB_Item8[1] = FourCC("I01J")
	udg_IDB_Chance8[1] = 35
	-- 2
	udg_IDB_Boss[2] = FourCC("n00G")
	udg_IDB_BossName[2] = "|cFF4F4F2BBernaoz|r"
	udg_IDB_Item1[2] = FourCC("I012")
	udg_IDB_Chance1[2] = 25
	udg_IDB_Item2[2] = FourCC("I00B")
	udg_IDB_Chance2[2] = 45
	udg_IDB_Item3[2] = FourCC("I00L")
	udg_IDB_Chance3[2] = 45
	udg_IDB_Item4[2] = FourCC("I01M")
	udg_IDB_Chance4[2] = 65
	udg_IDB_Item5[2] = FourCC("I020")
	udg_IDB_Chance5[2] = 65
	udg_IDB_Item6[2] = FourCC("I00S")
	udg_IDB_Chance6[2] = 50
	udg_IDB_Item7[2] = FourCC("I004")
	udg_IDB_Chance7[2] = 50
	udg_IDB_Item8[2] = FourCC("I00W")
	udg_IDB_Chance8[2] = 50
	udg_IDB_Item9[2] = FourCC("I01J")
	udg_IDB_Chance9[2] = 85
	udg_IDB_Item10[2] = FourCC("I01K")
	udg_IDB_Chance10[2] = 35
	-- 3
	udg_IDB_Boss[3] = FourCC("n00N")
	udg_IDB_BossName[3] = "|cFF5A8A10Taro'zulag|r"
	udg_IDB_Item1[3] = FourCC("I01M")
	udg_IDB_Chance1[3] = 35
	udg_IDB_Item2[3] = FourCC("I01N")
	udg_IDB_Chance2[3] = 35
	udg_IDB_Item3[3] = FourCC("I02C")
	udg_IDB_Chance3[3] = 30
	udg_IDB_Item4[3] = FourCC("I01P")
	udg_IDB_Chance4[3] = 40
	udg_IDB_Item5[3] = FourCC("I01J")
	udg_IDB_Chance5[3] = 75
	udg_IDB_Item6[3] = FourCC("I01I")
	udg_IDB_Chance6[3] = 75
	udg_IDB_Item7[3] = FourCC("I00U")
	udg_IDB_Chance7[3] = 50
	udg_IDB_Item8[3] = FourCC("I00V")
	udg_IDB_Chance8[3] = 50
	udg_IDB_Item9[3] = FourCC("I003")
	udg_IDB_Chance9[3] = 50
	udg_IDB_Item10[3] = FourCC("I020")
	udg_IDB_Chance10[3] = 47
	-- 4
	udg_IDB_Boss[4] = FourCC("n00E")
	udg_IDB_BossName[4] = "|cFF4D4464Amatista|r"
	udg_IDB_Item1[4] = FourCC("I02G")
	udg_IDB_Chance1[4] = 35
	udg_IDB_Item2[4] = FourCC("I02H")
	udg_IDB_Chance2[4] = 35
	udg_IDB_Item3[4] = FourCC("I020")
	udg_IDB_Chance3[4] = 45
	udg_IDB_Item4[4] = FourCC("I025")
	udg_IDB_Chance4[4] = 25
	udg_IDB_Item5[4] = FourCC("I02Q")
	udg_IDB_Chance5[4] = 25
	udg_IDB_Item6[4] = FourCC("I022")
	udg_IDB_Chance6[4] = 25
	udg_IDB_Item7[4] = FourCC("I02P")
	udg_IDB_Chance7[4] = 20
	udg_IDB_Item8[4] = FourCC("I02I")
	udg_IDB_Chance8[4] = 35
	udg_IDB_Item9[4] = FourCC("I020")
	udg_IDB_Chance9[4] = 25
	udg_IDB_Item10[4] = FourCC("I02R")
	udg_IDB_Chance10[4] = 25
	-- 5
	udg_IDB_Boss[5] = FourCC("n008")
	udg_IDB_BossName[5] = "|cFFFF9040Noaru|r"
	udg_IDB_Item1[5] = FourCC("I027")
	udg_IDB_Chance1[5] = 25
	udg_IDB_Item2[5] = FourCC("I02M")
	udg_IDB_Chance2[5] = 25
	udg_IDB_Item3[5] = FourCC("I01E")
	udg_IDB_Chance3[5] = 25
	udg_IDB_Item4[5] = FourCC("I01Q")
	udg_IDB_Chance4[5] = 25
	udg_IDB_Item5[5] = FourCC("I024")
	udg_IDB_Chance5[5] = 25
	udg_IDB_Item6[5] = FourCC("I02O")
	udg_IDB_Chance6[5] = 25
	udg_IDB_Item7[5] = FourCC("I026")
	udg_IDB_Chance7[5] = 25
	udg_IDB_Item8[5] = FourCC("I028")
	udg_IDB_Chance8[5] = 25
	udg_IDB_Item9[5] = FourCC("I007")
	udg_IDB_Chance9[5] = 25
	udg_IDB_Item10[5] = FourCC("I013")
	udg_IDB_Chance10[5] = 20
end

--===========================================================================
function InitTrig_IDBSetup()
	gg_trg_IDBSetup = CreateTrigger()
	TriggerAddAction(gg_trg_IDBSetup, Trig_IDBSetupActions)
end

--===========================================================================
-- Trigger: IDBInit
--===========================================================================
function Trig_IDBInitActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_IDB_Count
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[GetForLoopIndexA()] then
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3842")
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00Congratulations!" .. (" You killed: " .. (udg_IDB_BossName[GetForLoopIndexA()] .. " |cffffcc00!|r")))
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3888")
			DisplayTimedTextToForce(GetPlayersAll(), 30, "TRIGSTR_3764")
			udg_IDB_Place = GetUnitLoc(GetDyingUnit())
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance1[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item1[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance2[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item2[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance3[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item3[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance4[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item4[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance5[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item5[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance6[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item6[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance7[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item7[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance8[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item8[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance9[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item9[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_IDB_Chance10[GetForLoopIndexA()] then
				CreateItemLoc(udg_IDB_Item10[GetForLoopIndexA()], udg_IDB_Place)
				DisplayTimedTextToForce(GetPlayersAll(), 30, GetItemName(GetLastCreatedItem()))
			end
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "TRIGSTR_3889")
			RemoveLocation(udg_IDB_Place)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_IDBInit()
	gg_trg_IDBInit = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_IDBInit, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_IDBInit, Trig_IDBInitActions)
end

--===========================================================================
-- Trigger: IDSetup
--===========================================================================
function Trig_IDSetupActions()
	udg_ID_Count = 8
	-- 1
	udg_ID_Mob[1] = FourCC("n001")
	udg_ID_Item1[1] = FourCC("I01F")
	udg_ID_Chance1[1] = 5
	udg_ID_Item2[1] = FourCC("I00F")
	udg_ID_Chance2[1] = 5
	udg_ID_Item3[1] = FourCC("I00I")
	udg_ID_Chance3[2] = 5
	-- 2
	udg_ID_Mob[2] = FourCC("n002")
	udg_ID_Item1[2] = FourCC("I00C")
	udg_ID_Chance1[2] = 5
	udg_ID_Item2[2] = FourCC("I008")
	udg_ID_Chance2[2] = 5
	udg_ID_Item3[2] = FourCC("I00G")
	udg_ID_Chance3[2] = 5
	-- 3
	udg_ID_Mob[3] = FourCC("n005")
	udg_ID_Item1[3] = FourCC("I01F")
	udg_ID_Chance1[3] = 4
	udg_ID_Item2[3] = FourCC("I00A")
	udg_ID_Chance2[3] = 5
	udg_ID_Item3[3] = FourCC("I015")
	udg_ID_Chance3[3] = 5
	-- 4
	udg_ID_Mob[4] = FourCC("n009")
	udg_ID_Item1[4] = FourCC("I01F")
	udg_ID_Chance1[4] = 5
	udg_ID_Item2[4] = FourCC("I00H")
	udg_ID_Chance2[4] = 5
	udg_ID_Item3[4] = FourCC("I00D")
	udg_ID_Chance3[4] = 6
	-- 5
	udg_ID_Mob[5] = FourCC("n007")
	udg_ID_Item1[5] = FourCC("I01F")
	udg_ID_Chance1[5] = 10
	udg_ID_Item2[5] = FourCC("I00J")
	udg_ID_Chance2[5] = 5
	udg_ID_Item3[5] = FourCC("I02C")
	udg_ID_Chance3[5] = 5
	udg_ID_Item4[5] = FourCC("I01P")
	udg_ID_Chance4[5] = 5
	-- 6
	udg_ID_Mob[6] = FourCC("n00H")
	udg_ID_Item1[6] = FourCC("I01H")
	udg_ID_Chance1[6] = 5
	udg_ID_Item2[6] = FourCC("I018")
	udg_ID_Chance2[6] = 10
	udg_ID_Item3[6] = FourCC("I00B")
	udg_ID_Chance3[6] = 5
	udg_ID_Item4[6] = FourCC("I000")
	udg_ID_Chance4[6] = 5
	-- 7
	udg_ID_Mob[7] = FourCC("n00C")
	udg_ID_Item1[7] = FourCC("I02H")
	udg_ID_Chance1[7] = 5
	udg_ID_Item2[7] = FourCC("I01L")
	udg_ID_Chance2[7] = 5
	udg_ID_Item3[7] = FourCC("I00B")
	udg_ID_Chance3[7] = 5
	udg_ID_Item4[7] = FourCC("I000")
	udg_ID_Chance4[7] = 5
	-- 8
	udg_ID_Mob[8] = FourCC("n00D")
	udg_ID_Item1[8] = FourCC("I01O")
	udg_ID_Chance1[8] = 5
	udg_ID_Item2[8] = FourCC("I02G")
	udg_ID_Chance2[8] = 5
	udg_ID_Item3[8] = FourCC("I02E")
	udg_ID_Chance2[8] = 5
	udg_ID_Item4[8] = FourCC("I00L")
	udg_ID_Chance4[7] = 5
	-- 9
	udg_ID_Mob[9] = FourCC("n006")
	udg_ID_Item1[9] = FourCC("I02N")
	udg_ID_Chance1[9] = 5
	udg_ID_Item2[9] = FourCC("I024")
	udg_ID_Chance2[9] = 5
	udg_ID_Item3[9] = FourCC("I027")
	udg_ID_Chance2[9] = 5
	udg_ID_Item4[9] = FourCC("I01E")
	udg_ID_Chance4[9] = 5
	-- 10
	udg_ID_Mob[10] = FourCC("n003")
	udg_ID_Item1[10] = FourCC("I02O")
	udg_ID_Chance1[10] = 5
	udg_ID_Item2[10] = FourCC("I01Q")
	udg_ID_Chance2[10] = 5
	udg_ID_Item3[10] = FourCC("I021")
	udg_ID_Chance2[10] = 5
	udg_ID_Item4[10] = FourCC("I026")
	udg_ID_Chance4[10] = 5
end

--===========================================================================
function InitTrig_IDSetup()
	gg_trg_IDSetup = CreateTrigger()
	TriggerAddAction(gg_trg_IDSetup, Trig_IDSetupActions)
end

--===========================================================================
-- Trigger: IDInit
--===========================================================================
function Trig_IDInitActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_ID_Count
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetDyingUnit()) == udg_ID_Mob[GetForLoopIndexA()] then
			udg_ID_Place = GetUnitLoc(GetDyingUnit())
			udg_ID_Random = GetRandomInt(1, 100)
			if udg_ID_Random <= udg_ID_Chance1[GetForLoopIndexA()] then
				AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
				DestroyEffect(bj_lastCreatedEffect)
				CreateItemLoc(udg_ID_Item1[GetForLoopIndexA()], udg_ID_Place)
				RemoveLocation(udg_ID_Place)
			else
				udg_ID_Random = GetRandomInt(1, 100)
				if udg_ID_Random <= udg_ID_Chance2[GetForLoopIndexA()] then
					AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
					DestroyEffect(bj_lastCreatedEffect)
					CreateItemLoc(udg_ID_Item2[GetForLoopIndexA()], udg_ID_Place)
					RemoveLocation(udg_ID_Place)
				else
					udg_ID_Random = GetRandomInt(1, 100)
					if udg_ID_Random <= udg_ID_Chance3[GetForLoopIndexA()] then
						AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
						DestroyEffect(bj_lastCreatedEffect)
						CreateItemLoc(udg_ID_Item3[GetForLoopIndexA()], udg_ID_Place)
						RemoveLocation(udg_ID_Place)
					else
						udg_ID_Random = GetRandomInt(1, 100)
						if udg_ID_Random <= udg_ID_Chance4[GetForLoopIndexA()] then
							AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
							DestroyEffect(bj_lastCreatedEffect)
							CreateItemLoc(udg_ID_Item4[GetForLoopIndexA()], udg_ID_Place)
							RemoveLocation(udg_ID_Place)
						else
							udg_ID_Random = GetRandomInt(1, 100)
							if udg_ID_Random <= udg_ID_Chance5[GetForLoopIndexA()] then
								AddSpecialEffectLocBJ(udg_ID_Place, "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl")
								DestroyEffect(bj_lastCreatedEffect)
								CreateItemLoc(udg_ID_Item5[GetForLoopIndexA()], udg_ID_Place)
								RemoveLocation(udg_ID_Place)
							end
						end
					end
				end
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_IDInit()
	gg_trg_IDInit = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_IDInit, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_IDInit, Trig_IDInitActions)
end

--===========================================================================
-- Trigger: GoldCoin
--===========================================================================
function Trig_GoldCoinConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I029")
end

function Trig_GoldCoinActions()
	SetPlayerStateBJ(GetOwningPlayer(GetManipulatingUnit()), PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(GetOwningPlayer(GetManipulatingUnit()), PLAYER_STATE_RESOURCE_GOLD) + (GetRandomInt(10, 15) + (GetUnitLevel(GetManipulatingUnit()) * 2)))
end

--===========================================================================
function InitTrig_GoldCoin()
	gg_trg_GoldCoin = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_GoldCoin, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_GoldCoin, Condition(Trig_GoldCoinConditions))
	TriggerAddAction(gg_trg_GoldCoin, Trig_GoldCoinActions)
end


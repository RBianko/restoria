--===========================================================================
-- Trigger: Exp Init
--===========================================================================
function Trig_Exp_InitActions()
	-- The rate of experience gain can depend on the number of players in the game
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetPlayerController(ConvertedPlayer(GetForLoopIndexA())) == MAP_CONTROL_USER) then
			udg_PlayerNumber = udg_PlayerNumber + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	udg_ExpGain = 0.93 + (0.07 * I2R(udg_PlayerNumber))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4729")
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "|cffffcc00Experience Rate - " .. (R2S(udg_ExpGain * 100.00) .. "%"))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "TRIGSTR_4730")
end

--===========================================================================
function InitTrig_Exp_Init()
	gg_trg_Exp_Init = CreateTrigger()
	TriggerAddAction(gg_trg_Exp_Init, Trig_Exp_InitActions)
end

--===========================================================================
-- Trigger: Exp onDie Lisener
--===========================================================================
function Trig_Exp_onDie_LisenerConditions()
	return (((((((((((((((IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == false) and (GetOwningPlayer(GetDyingUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n00X"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n011"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n012"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n013"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n014"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n015"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("e002"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h024"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h027"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h028"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h026"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("h025"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("uplg"))) and (GetUnitTypeId(GetDyingUnit()) ~= FourCC("n00L"))
end

function Trig_Exp_onDie_LisenerFunc021002003()
	return (IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true) and ((IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and ((IsUnitAliveBJ(GetFilterUnit()) == true) and (IsUnitIllusionBJ(GetFilterUnit()) == false)))
end

function Trig_Exp_onDie_LisenerFunc027A()
	if GetUnitLevel(udg_TempUnit1) == GetUnitLevel(GetEnumUnit()) then
		udg_ExpPointR = udg_ExpPointR * 1.00
	else
		if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 1)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 1)) then
			udg_ExpPointR = udg_ExpPointR * 0.95
		else
			if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 2)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 2)) then
				udg_ExpPointR = udg_ExpPointR * 0.90
			else
				if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 3)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 3)) then
					udg_ExpPointR = udg_ExpPointR * 0.85
				else
					if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 4)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 4)) then
						udg_ExpPointR = udg_ExpPointR * 0.80
					else
						if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 5)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 5)) then
							udg_ExpPointR = udg_ExpPointR * 0.75
						else
							udg_ExpPointR = 0.00
						end
					end
				end
			end
		end
	end
	udg_TempInt = GetConvertedPlayerId(GetOwningPlayer(GetEnumUnit()))
	if GetUnitTypeId(GetEnumUnit()) ~= FourCC("U002") then
		udg_ExpGainINT2 = R2I(udg_ExpPointR)
		AdjustPlayerStateBJ(R2I(udg_Bounty), ConvertedPlayer(udg_TempInt), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_ExpGainINT2, GetEnumUnit(), true)
		if GetOwningPlayer(GetEnumUnit()) == GetLocalPlayer() then
			CreateTextTagLocBJ("|cFFFFC850+" .. (I2S(R2I(udg_Bounty)) .. " Gold"), udg_TempPoint[2], 0, 7.00, 100.00, 100.00, 100.00, 0)
			SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
			SetTextTagPermanent(GetLastCreatedTextTag(), false)
			SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
			SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
			CreateTextTagLocBJ("|cFF660C6A+" .. (I2S(udg_ExpGainINT2) .. " Exp"), udg_TempPoint[2], 50.00, 8.00, 100.00, 100.00, 100.00, 0)
			SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
			SetTextTagPermanent(GetLastCreatedTextTag(), false)
			SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
			SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
		end
	end
end

function Trig_Exp_onDie_LisenerActions()
	udg_TempUnit1 = GetDyingUnit()
	udg_TempPoint[2] = GetUnitLoc(udg_TempUnit1)
	-- Setting the gold gained by the kill.
	if (GetUnitLevel(udg_TempUnit1) > 0) and (GetUnitLevel(udg_TempUnit1) <= 10) then
		udg_Bounty = GetRandomReal(1.00, 2.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 2.00)
	else
		if (GetUnitLevel(udg_TempUnit1) > 10) and (GetUnitLevel(udg_TempUnit1) <= 20) then
			udg_Bounty = GetRandomReal(4.00, 5.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 1.80)
		else
			if (GetUnitLevel(udg_TempUnit1) > 20) and (GetUnitLevel(udg_TempUnit1) <= 30) then
				udg_Bounty = GetRandomReal(7.00, 9.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 1.60)
			else
				if (GetUnitLevel(udg_TempUnit1) > 30) and (GetUnitLevel(udg_TempUnit1) <= 40) then
					udg_Bounty = GetRandomReal(12.00, 15.00) + (I2R(GetUnitLevel(udg_TempUnit1)) / 1.40)
				else
					udg_Bounty = 0.00
					-- Aaaaand until you want
				end
			end
		end
	end
	udg_BountyExpGroup = YDWEGetUnitsInRangeOfLocMatchingNull(900.00, udg_TempPoint[2], Condition(Trig_Exp_onDie_LisenerFunc021002003))
	-- Setting the exp gained by the kill.
	udg_ExpPoint = GetRandomInt(R2I(GetUnitLevel(udg_TempUnit1) / 2), GetUnitLevel(udg_TempUnit1)) + ((R2I((R2I(GetUnitStateSwap(UNIT_STATE_MAX_LIFE, udg_TempUnit1)) + R2I(GetUnitStateSwap(UNIT_STATE_MAX_MANA, udg_TempUnit1))) / 15)) + (GetUnitLevel(udg_TempUnit1) * 2))
	udg_ExpPointR = I2R(udg_ExpPoint) * udg_ExpGain
	udg_ExpGainINT1 = R2I(udg_ExpPointR)
	-- Checks the level difference. If it's too big the hero don't get any exp points.
	ForGroupBJ(udg_BountyExpGroup, Trig_Exp_onDie_LisenerFunc027A)
	DestroyGroup(udg_BountyExpGroup)
	RemoveLocation(udg_TempPoint[2])
end

--===========================================================================
function InitTrig_Exp_onDie_Lisener()
	gg_trg_Exp_onDie_Lisener = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Exp_onDie_Lisener, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Exp_onDie_Lisener, Condition(Trig_Exp_onDie_LisenerConditions))
	TriggerAddAction(gg_trg_Exp_onDie_Lisener, Trig_Exp_onDie_LisenerActions)
end


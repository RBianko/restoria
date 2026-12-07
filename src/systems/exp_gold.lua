ExpGold = {}

do
	-- Bounty gold of a creep of level L in (previous upTo, upTo]: rand(low, high) + L / divisor; none above the last bracket.
	ExpGold.BOUNTY = {
		{upTo = 10, low = 1.00, high = 2.00, divisor = 2.00},
		{upTo = 20, low = 4.00, high = 5.00, divisor = 1.80},
		{upTo = 30, low = 7.00, high = 9.00, divisor = 1.60},
		{upTo = 40, low = 12.00, high = 15.00, divisor = 1.40},
		{upTo = 60, low = 16.00, high = 20.00, divisor = 1.30},
	}

	-- Neutral Aggressive types that give no XP and no gold: wisps, boss adds, chests, creep chain helpers.
	local excluded = {}

	function ExpGold.exclude(code)
		excluded[FourCC(code)] = true
	end

	function ExpGold.excluded(typeId)
		return excluded[typeId] == true
	end

	for _, code in ipairs({"n00X", "n011", "n012", "n013", "n014", "n015", "e002", "h024", "h027", "h028", "h026", "h025", "uplg", "n00L"}) do
		ExpGold.exclude(code)
	end

	function ExpGold.bounty(level, random)
		if level <= 0 then
			return 0.00
		end
		for i = 1, #ExpGold.BOUNTY do
			local b = ExpGold.BOUNTY[i]
			if level <= b.upTo then
				return random(b.low, b.high) + level / b.divisor
			end
		end
		return 0.00
	end

	local LEVEL_UP_EFFECT = "Abilities\\Spells\\Other\\Levelup\\LevelupCaster.mdl"

	-- Eye candy off: with it the engine floats its own XP text over the scripted "+N Exp" tag.
	function ExpGold.grant(hero, xp)
		local level = GetHeroLevel(hero)
		AddHeroXP(hero, xp, false)
		if GetHeroLevel(hero) > level then
			DestroyEffect(AddSpecialEffectTarget(LEVEL_UP_EFFECT, hero, "origin"))
		end
	end

	function ExpGold.floatTag(tag)
		SetTextTagVelocityBJ(tag, 80.00, 90)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 3.00)
		SetTextTagFadepoint(tag, 2.50)
	end

	function ExpGold.expText(xp)
		return "|cFF660C6A+" .. I2S(xp) .. " Exp"
	end

	function ExpGold.reward(hero, xp)
		ExpGold.grant(hero, xp)
		if GetOwningPlayer(hero) == GetLocalPlayer() then
			ExpGold.floatTag(CreateTextTagUnitBJ(ExpGold.expText(xp), hero, 50.00, 8.00, 100.00, 100.00, 100.00, 0))
		end
	end
end

-- Trigger: Exp Init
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
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, " ")
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "|cffffcc00Experience Rate - " .. (R2S(udg_ExpGain * 100.00) .. "%"))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "|cff999999for more info, use command: -gameinfo|r")
end

function InitTrig_Exp_Init()
	gg_trg_Exp_Init = CreateTrigger()
	TriggerAddAction(gg_trg_Exp_Init, Trig_Exp_InitActions)
end

-- Trigger: Exp onDie Lisener
function Trig_Exp_onDie_LisenerConditions()
	return IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == false and GetOwningPlayer(GetDyingUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and not ExpGold.excluded(GetUnitTypeId(GetDyingUnit()))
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
		ExpGold.grant(GetEnumUnit(), udg_ExpGainINT2)
		if GetOwningPlayer(GetEnumUnit()) == GetLocalPlayer() then
			ExpGold.floatTag(CreateTextTagLocBJ("|cFFFFC850+" .. (I2S(R2I(udg_Bounty)) .. " Gold"), udg_TempPoint[2], 0, 7.00, 100.00, 100.00, 100.00, 0))
			ExpGold.floatTag(CreateTextTagLocBJ(ExpGold.expText(udg_ExpGainINT2), udg_TempPoint[2], 50.00, 8.00, 100.00, 100.00, 100.00, 0))
		end
	end
end

-- Max mana these creeps had before mana left units without an active skill; the kill XP still counts it.
ExpGold.FORMER_MANA = {n001 = 15, n002 = 55, n005 = 65, n009 = 100, n00C = 55, n5C6 = 200}

function ExpGold.formerMana(typeId)
	return ExpGold.FORMER_MANA[string.pack(">I4", typeId)] or 0
end

function Trig_Exp_onDie_LisenerActions()
	udg_TempUnit1 = GetDyingUnit()
	udg_TempPoint[2] = GetUnitLoc(udg_TempUnit1)
	-- Setting the gold gained by the kill.
	udg_Bounty = ExpGold.bounty(GetUnitLevel(udg_TempUnit1), GetRandomReal)
	udg_BountyExpGroup = YDWEGetUnitsInRangeOfLocMatchingNull(900.00, udg_TempPoint[2], Condition(Trig_Exp_onDie_LisenerFunc021002003))
	-- Setting the exp gained by the kill.
	udg_ExpPoint = GetRandomInt(R2I(GetUnitLevel(udg_TempUnit1) / 2), GetUnitLevel(udg_TempUnit1)) + ((R2I((R2I(GetUnitStateSwap(UNIT_STATE_MAX_LIFE, udg_TempUnit1)) + R2I(GetUnitStateSwap(UNIT_STATE_MAX_MANA, udg_TempUnit1) + ExpGold.formerMana(GetUnitTypeId(udg_TempUnit1)))) / 15)) + (GetUnitLevel(udg_TempUnit1) * 2))
	udg_ExpPointR = I2R(udg_ExpPoint) * udg_ExpGain
	udg_ExpGainINT1 = R2I(udg_ExpPointR)
	-- Checks the level difference. If it's too big the hero don't get any exp points.
	ForGroupBJ(udg_BountyExpGroup, Trig_Exp_onDie_LisenerFunc027A)
	DestroyGroup(udg_BountyExpGroup)
	RemoveLocation(udg_TempPoint[2])
end

function InitTrig_Exp_onDie_Lisener()
	gg_trg_Exp_onDie_Lisener = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Exp_onDie_Lisener, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Exp_onDie_Lisener, Condition(Trig_Exp_onDie_LisenerConditions))
	TriggerAddAction(gg_trg_Exp_onDie_Lisener, Trig_Exp_onDie_LisenerActions)
end

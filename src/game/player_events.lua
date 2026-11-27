--===========================================================================
-- Trigger: Party
--===========================================================================
function Trig_PartyFunc001Func001A()
	if ((GetConvertedPlayerId(GetEnumPlayer()) ~= GetForLoopIndexA()) and (IsPlayerAlly(ConvertedPlayer(GetForLoopIndexA()), GetEnumPlayer()) == true)) and (DistanceBetweenPoints(GetUnitLoc(udg_HeroPlayer[GetForLoopIndexA()]), GetUnitLoc(udg_HeroPlayer[GetConvertedPlayerId(GetEnumPlayer())])) <= 2000.00) then
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_ADVANCED_CONTROL, true, GetEnumPlayer())
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_CONTROL, false, GetEnumPlayer())
	else
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_ADVANCED_CONTROL, false, GetEnumPlayer())
		SetPlayerAllianceBJ(ConvertedPlayer(GetForLoopIndexA()), ALLIANCE_SHARED_CONTROL, false, GetEnumPlayer())
	end
end

function Trig_PartyActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		ForForce(GetPlayersAll(), Trig_PartyFunc001Func001A)
		MultiboardDisplayBJ(true, udg_MultiboardPlayers)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Party()
	gg_trg_Party = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Party, 3.00)
	TriggerAddAction(gg_trg_Party, Trig_PartyActions)
end

--===========================================================================
-- Trigger: Friendly fire
--===========================================================================
function Trig_Friendly_fireConditions()
	return IsPlayerAlly(GetOwningPlayer(GetAttacker()), GetOwningPlayer(GetAttackedUnitBJ())) == true
end

function Trig_Friendly_fireActions()
	IssueImmediateOrder(GetAttacker(), "stop")
end

--===========================================================================
function InitTrig_Friendly_fire()
	gg_trg_Friendly_fire = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Friendly_fire, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Friendly_fire, Condition(Trig_Friendly_fireConditions))
	TriggerAddAction(gg_trg_Friendly_fire, Trig_Friendly_fireActions)
end

--===========================================================================
-- Trigger: Leave
--===========================================================================
function Trig_LeaveFunc003A()
	RemoveUnit(GetEnumUnit())
end

function Trig_LeaveActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, (udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. (GetPlayerName(GetTriggerPlayer()) .. "|r")) .. " left the game. |cff999999(game complexity will be adjusted)|r")
	udg_VKSetup[5] = udg_VKSetup[5] - 1
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_LeaveFunc003A)
	DestroyGroup(bj_lastCreatedGroup)
end

--===========================================================================
function InitTrig_Leave()
	gg_trg_Leave = CreateTrigger()
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(0))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(1))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(2))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(3))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(4))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(5))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(6))
	TriggerAddAction(gg_trg_Leave, Trig_LeaveActions)
end


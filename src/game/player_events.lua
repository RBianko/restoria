-- Trigger: Party
function Trig_PartyFunc001Func001A()
	local owner = ConvertedPlayer(GetForLoopIndexA())
	local other = GetEnumPlayer()
	local ownerHero = udg_HeroPlayer[GetForLoopIndexA()]
	local otherHero = udg_HeroPlayer[GetConvertedPlayerId(other)]
	local near = false
	if ownerHero ~= nil and otherHero ~= nil then
		local dx = GetUnitX(ownerHero) - GetUnitX(otherHero)
		local dy = GetUnitY(ownerHero) - GetUnitY(otherHero)
		near = dx * dx + dy * dy <= 2000.00 * 2000.00
	end
	local shared = GetConvertedPlayerId(other) ~= GetForLoopIndexA() and IsPlayerAlly(owner, other) and near
	SetPlayerAllianceBJ(owner, ALLIANCE_SHARED_ADVANCED_CONTROL, shared, other)
	SetPlayerAllianceBJ(owner, ALLIANCE_SHARED_CONTROL, false, other)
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

function InitTrig_Party()
	gg_trg_Party = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Party, 3.00)
	TriggerAddAction(gg_trg_Party, Trig_PartyActions)
end

-- Trigger: Friendly fire
function Trig_Friendly_fireConditions()
	return IsPlayerAlly(GetOwningPlayer(GetAttacker()), GetOwningPlayer(GetAttackedUnitBJ())) == true
end

function Trig_Friendly_fireActions()
	IssueImmediateOrder(GetAttacker(), "stop")
end

function InitTrig_Friendly_fire()
	gg_trg_Friendly_fire = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Friendly_fire, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Friendly_fire, Condition(Trig_Friendly_fireConditions))
	TriggerAddAction(gg_trg_Friendly_fire, Trig_Friendly_fireActions)
end

-- Trigger: Leave
function Trig_LeaveFunc003A()
	RemoveUnit(GetEnumUnit())
end

function Trig_LeaveActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, (udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. (GetPlayerName(GetTriggerPlayer()) .. "|r")) .. " left the game. |cff999999(game complexity will be adjusted)|r")
	udg_VKSetup[5] = udg_VKSetup[5] - 1
	local enumGroup = YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil)
	ForGroupBJ(enumGroup, Trig_LeaveFunc003A)
	DestroyGroup(enumGroup)
end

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

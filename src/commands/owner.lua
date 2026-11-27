--===========================================================================
-- Trigger: ORPGamer
--===========================================================================
function Trig_ORPGamerConditions()
	return GetPlayerName(GetTriggerPlayer()) == "ORPGamer"
end

function Trig_ORPGamerActions()
	udg_ORPGamer = GetTriggerPlayer()
	DisplayTextToForce(GetPlayersAll(), "TRIGSTR_3156")
	PK_TestCommandsActivate()
end

--===========================================================================
function InitTrig_ORPGamer()
	gg_trg_ORPGamer = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_ORPGamer, Player(0), "-aloha", true)
	TriggerAddCondition(gg_trg_ORPGamer, Condition(Trig_ORPGamerConditions))
	TriggerAddAction(gg_trg_ORPGamer, Trig_ORPGamerActions)
end

--===========================================================================
-- Trigger: Gold
--===========================================================================
function Trig_GoldConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_GoldActions()
	SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, 123123)
end

--===========================================================================
function InitTrig_Gold()
	gg_trg_Gold = CreateTrigger()
	DisableTrigger(gg_trg_Gold)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(0), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(1), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(2), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(3), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(4), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(5), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(6), "-gold", true)
	TriggerAddCondition(gg_trg_Gold, Condition(Trig_GoldConditions))
	TriggerAddAction(gg_trg_Gold, Trig_GoldActions)
end

--===========================================================================
-- Trigger: Heal
--===========================================================================
function Trig_HealConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_HealFunc002A()
	SetUnitLifeBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_LIFE, GetEnumUnit()))
	SetUnitManaBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_MANA, GetEnumUnit()))
end

function Trig_HealActions()
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_HealFunc002A)
	DestroyGroup(bj_lastCreatedGroup)
end

--===========================================================================
function InitTrig_Heal()
	gg_trg_Heal = CreateTrigger()
	DisableTrigger(gg_trg_Heal)
	TriggerRegisterPlayerEventEndCinematic(gg_trg_Heal, Player(0))
	TriggerAddCondition(gg_trg_Heal, Condition(Trig_HealConditions))
	TriggerAddAction(gg_trg_Heal, Trig_HealActions)
end

--===========================================================================
-- Trigger: ms
--===========================================================================
function Trig_msConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_msFunc001A()
	SetUnitMoveSpeed(GetEnumUnit(), 522.00)
end

function Trig_msActions()
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil), Trig_msFunc001A)
	DestroyGroup(bj_lastCreatedGroup)
end

--===========================================================================
function InitTrig_ms()
	gg_trg_ms = CreateTrigger()
	DisableTrigger(gg_trg_ms)
	TriggerRegisterPlayerChatEvent(gg_trg_ms, Player(0), "-ms", true)
	TriggerAddCondition(gg_trg_ms, Condition(Trig_msConditions))
	TriggerAddAction(gg_trg_ms, Trig_msActions)
end

--===========================================================================
-- Trigger: fog
--===========================================================================
function Trig_fogConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_fogActions()
	FogMaskEnableOff()
	FogEnableOff()
end

--===========================================================================
function InitTrig_fog()
	gg_trg_fog = CreateTrigger()
	DisableTrigger(gg_trg_fog)
	TriggerRegisterPlayerChatEvent(gg_trg_fog, Player(0), "-fog", true)
	TriggerAddCondition(gg_trg_fog, Condition(Trig_fogConditions))
	TriggerAddAction(gg_trg_fog, Trig_fogActions)
end

--===========================================================================
-- Trigger: foggy
--===========================================================================
function Trig_foggyConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_foggyActions()
	FogEnableOn()
	FogMaskEnableOn()
end

--===========================================================================
function InitTrig_foggy()
	gg_trg_foggy = CreateTrigger()
	DisableTrigger(gg_trg_foggy)
	TriggerRegisterPlayerChatEvent(gg_trg_foggy, Player(0), "-foggy", true)
	TriggerAddCondition(gg_trg_foggy, Condition(Trig_foggyConditions))
	TriggerAddAction(gg_trg_foggy, Trig_foggyActions)
end


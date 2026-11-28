-- The preplaced boss drops I019 from its generated drop table, which is destroyed after its first death.
local taroZulagRespawned = {}

Boss.define{
	id = "taro",
	type = "n00N",
	name = "|cFF5A8A10Taro'zulag|r",
	home = "gg_rct_Rect_040",
	facing = 290.00,
	respawn = 240.00,
	onRespawn = function(_, boss)
		gg_unit_n00N_0152 = boss
		TaroZulag_ArmPhases(boss)
	end,
}

-- Trigger: TaroZulagStart
function Trig_TaroZulagStartActions()
	CreateTextTagUnitBJ("|cFF5A8A10Ахахахах!! Давайте поиграем!!! " .. "|cFFD70000УБИТЬ ИХ!", GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_TaroAddsGo)
end

function InitTrig_TaroZulagStart()
	gg_trg_TaroZulagStart = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart, gg_unit_n00N_0152, LESS_THAN, TaroZulag_Phase1Threshold(gg_unit_n00N_0152))
	TriggerAddAction(gg_trg_TaroZulagStart, Trig_TaroZulagStartActions)
end

-- Trigger: TaroZulagStart1
function Trig_TaroZulagStart1Actions()
	CreateTextTagUnitBJ("|cFF5A8A10Вы все еще здесь?! " .. "|cFFD70000В АТАКУ!", GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_TaroAddsGo)
end

function InitTrig_TaroZulagStart1()
	gg_trg_TaroZulagStart1 = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart1, gg_unit_n00N_0152, LESS_THAN, 1750.00)
	TriggerAddAction(gg_trg_TaroZulagStart1, Trig_TaroZulagStart1Actions)
end

-- Trigger: TaroZulagStart2
function Trig_TaroZulagStart2Actions()
	CreateTextTagUnitBJ("|cFF5A8A10А теперь, решающий бой! " .. "|cFFD70000УНИЧТОЖИТЬ!", GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	DisableTrigger(GetTriggeringTrigger())
	ConditionalTriggerExecute(gg_trg_TaroAddsGo)
end

function InitTrig_TaroZulagStart2()
	gg_trg_TaroZulagStart2 = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart2, gg_unit_n00N_0152, LESS_THAN, 850.00)
	TriggerAddAction(gg_trg_TaroZulagStart2, Trig_TaroZulagStart2Actions)
end

-- Trigger: TaroZulagDead
function Trig_TaroZulagDeadConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00N")
end

function Trig_TaroZulagDeadActions()
	local boss = GetDyingUnit()
	if taroZulagRespawned[boss] then
		taroZulagRespawned[boss] = nil
		UnitDropItem(boss, FourCC("I019"))
	end
	CreateTextTagUnitBJ("|cFF5A8A10Этого не может быть!.." .. "|cFFD70000 ", GetDyingUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	EnableTrigger(gg_trg_OpenGates)
end

function InitTrig_TaroZulagDead()
	gg_trg_TaroZulagDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_TaroZulagDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_TaroZulagDead, Condition(Trig_TaroZulagDeadConditions))
	TriggerAddAction(gg_trg_TaroZulagDead, Trig_TaroZulagDeadActions)
end

-- Trigger: TaroAddsGo
function Trig_TaroAddsGoActions()
	local x, y = GetRectCenterX(gg_rct________________113), GetRectCenterY(gg_rct________________113)
	for _, addType in ipairs({"n010", "n00Z"}) do
		local add = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC(addType), x, y, bj_UNIT_FACING)
		IssuePointOrderById(add, 851990, GetUnitX(gg_unit_n00N_0152), GetUnitY(gg_unit_n00N_0152))
	end
end

function InitTrig_TaroAddsGo()
	gg_trg_TaroAddsGo = CreateTrigger()
	TriggerAddAction(gg_trg_TaroAddsGo, Trig_TaroAddsGoActions)
end

-- The original 2900 was above the boss's 2515 max HP, so phase 1 never fired.
function TaroZulag_Phase1Threshold(boss)
	return GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.90
end

-- Phase triggers listen to life events of one specific unit, so a respawned boss must be re-registered.
function TaroZulag_ArmPhases(boss)
	taroZulagRespawned[boss] = true
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart, boss, LESS_THAN, TaroZulag_Phase1Threshold(boss))
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart1, boss, LESS_THAN, 1750.00)
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart2, boss, LESS_THAN, 850.00)
	EnableTrigger(gg_trg_TaroZulagStart)
	EnableTrigger(gg_trg_TaroZulagStart1)
	EnableTrigger(gg_trg_TaroZulagStart2)
end

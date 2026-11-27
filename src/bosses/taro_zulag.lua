--===========================================================================
-- Trigger: TaroZulagStart
--===========================================================================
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

--===========================================================================
function InitTrig_TaroZulagStart()
	gg_trg_TaroZulagStart = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart, gg_unit_n00N_0152, LESS_THAN, 2900.00)
	TriggerAddAction(gg_trg_TaroZulagStart, Trig_TaroZulagStartActions)
end

--===========================================================================
-- Trigger: TaroZulagStart1
--===========================================================================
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

--===========================================================================
function InitTrig_TaroZulagStart1()
	gg_trg_TaroZulagStart1 = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart1, gg_unit_n00N_0152, LESS_THAN, 1750.00)
	TriggerAddAction(gg_trg_TaroZulagStart1, Trig_TaroZulagStart1Actions)
end

--===========================================================================
-- Trigger: TaroZulagStart2
--===========================================================================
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

--===========================================================================
function InitTrig_TaroZulagStart2()
	gg_trg_TaroZulagStart2 = CreateTrigger()
	TriggerRegisterUnitLifeEvent(gg_trg_TaroZulagStart2, gg_unit_n00N_0152, LESS_THAN, 850.00)
	TriggerAddAction(gg_trg_TaroZulagStart2, Trig_TaroZulagStart2Actions)
end

--===========================================================================
-- Trigger: TaroZulagDead
--===========================================================================
function Trig_TaroZulagDeadConditions()
	return GetUnitTypeId(GetDyingUnit()) == FourCC("n00N")
end

function Trig_TaroZulagDeadActions()
	CreateTextTagUnitBJ("|cFF5A8A10Этого не может быть!.." .. "|cFFD70000 ", GetDyingUnit(), 0, 10, 100.00, 100, 100.00, 0)
	udg_TempFloatingText = GetLastCreatedTextTag()
	SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
	SetTextTagPermanent(udg_TempFloatingText, false)
	SetTextTagLifespan(udg_TempFloatingText, 5.00)
	SetTextTagFadepoint(udg_TempFloatingText, 4.00)
	EnableTrigger(gg_trg_OpenGates)
end

--===========================================================================
function InitTrig_TaroZulagDead()
	gg_trg_TaroZulagDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_TaroZulagDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_TaroZulagDead, Condition(Trig_TaroZulagDeadConditions))
	TriggerAddAction(gg_trg_TaroZulagDead, Trig_TaroZulagDeadActions)
end

--===========================================================================
-- Trigger: TaroAddsGo
--===========================================================================
function Trig_TaroAddsGoActions()
	CreateNUnitsAtLoc(1, FourCC("n010"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________113), bj_UNIT_FACING)
	IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851990, GetUnitLoc(gg_unit_n00N_0152))
	CreateNUnitsAtLoc(1, FourCC("n00Z"), Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct________________113), bj_UNIT_FACING)
	IssuePointOrderByIdLoc(GetLastCreatedUnit(), 851990, GetUnitLoc(gg_unit_n00N_0152))
end

--===========================================================================
function InitTrig_TaroAddsGo()
	gg_trg_TaroAddsGo = CreateTrigger()
	TriggerAddAction(gg_trg_TaroAddsGo, Trig_TaroAddsGoActions)
end


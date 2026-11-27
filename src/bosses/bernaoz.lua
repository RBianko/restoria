--===========================================================================
-- Trigger: Bernaoz
--===========================================================================
function Trig_BernaozConditions()
	return GetUnitTypeId(GetAttackedUnitBJ()) == FourCC("n00G")
end

function Trig_BernaozActions()
	IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
end

--===========================================================================
function InitTrig_Bernaoz()
	gg_trg_Bernaoz = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Bernaoz, Condition(Trig_BernaozConditions))
	TriggerAddAction(gg_trg_Bernaoz, Trig_BernaozActions)
end

--===========================================================================
-- Trigger: Bernaoz2
--===========================================================================
function Trig_Bernaoz2Conditions()
	return GetSpellAbilityId() == FourCC("A03P")
end

function Trig_Bernaoz2Func003001()
	return TimerGetElapsed(udg_TimerGlobal[1]) == 0.00
end

function Trig_Bernaoz2Actions()
	UnitAddAbilityBJ(FourCC("A03Q"), GetSpellAbilityUnit())
	StartTimerBJ(udg_TimerGlobal[1], false, 9.00)
	while true do
		if TimerGetElapsed(udg_TimerGlobal[1]) == 0.00 then break end
		TriggerSleepAction(RMaxBJ(bj_WAIT_FOR_COND_MIN_INTERVAL, 1))
	end
	UnitRemoveAbilityBJ(FourCC("A03Q"), GetSpellAbilityUnit())
	DestroyTimer(udg_TimerGlobal[1])
end

--===========================================================================
function InitTrig_Bernaoz2()
	gg_trg_Bernaoz2 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Bernaoz2, Condition(Trig_Bernaoz2Conditions))
	TriggerAddAction(gg_trg_Bernaoz2, Trig_Bernaoz2Actions)
end


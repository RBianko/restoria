--===========================================================================
-- Trigger: Vulfern
--===========================================================================
function Trig_VulfernConditions()
	return GetSpellAbilityId() == FourCC("A02S")
end

function Trig_VulfernActions()
	SetUnitAbilityLevelSwapped(GetSpellAbilityId(), GetSpellAbilityUnit(), GetRandomInt(1, 3))
	IssueImmediateOrderById(GetSpellAbilityUnit(), 852164)
end

--===========================================================================
function InitTrig_Vulfern()
	gg_trg_Vulfern = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Vulfern, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Vulfern, Condition(Trig_VulfernConditions))
	TriggerAddAction(gg_trg_Vulfern, Trig_VulfernActions)
end

--===========================================================================
-- Trigger: Vulfern1
--===========================================================================
function Trig_Vulfern1Conditions()
	return GetUnitTypeId(GetAttackedUnitBJ()) == FourCC("n004")
end

function Trig_Vulfern1Actions()
	IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
	IssueTargetOrder(GetTriggerUnit(), "attack", GroupPickRandomUnit(YDWEGetUnitsInRangeOfLocMatchingNull(512 * 1.0, GetUnitLoc(GetTriggerUnit()), nil)))
end

--===========================================================================
function InitTrig_Vulfern1()
	gg_trg_Vulfern1 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Vulfern1, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Vulfern1, Condition(Trig_Vulfern1Conditions))
	TriggerAddAction(gg_trg_Vulfern1, Trig_Vulfern1Actions)
end


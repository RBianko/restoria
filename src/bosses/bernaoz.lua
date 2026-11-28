-- Trigger: Bernaoz
function Trig_BernaozConditions()
	return GetUnitTypeId(GetAttackedUnitBJ()) == FourCC("n00G")
end

function Trig_BernaozActions()
	IssueImmediateOrder(GetAttackedUnitBJ(), "berserk")
end

function InitTrig_Bernaoz()
	gg_trg_Bernaoz = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Bernaoz, Condition(Trig_BernaozConditions))
	TriggerAddAction(gg_trg_Bernaoz, Trig_BernaozActions)
end

-- Trigger: Bernaoz2
function Trig_Bernaoz2Conditions()
	return GetSpellAbilityId() == FourCC("A03P")
end

local BernaozAuraCasts = {}

function Trig_Bernaoz2Actions()
	local caster = GetSpellAbilityUnit()
	local cast = (BernaozAuraCasts[caster] or 0) + 1
	BernaozAuraCasts[caster] = cast
	UnitAddAbility(caster, FourCC("A03Q"))
	local expire = CreateTimer()
	TimerStart(expire, 9.00, false, function()
		if BernaozAuraCasts[caster] == cast then
			UnitRemoveAbility(caster, FourCC("A03Q"))
			BernaozAuraCasts[caster] = nil
		end
		DestroyTimer(expire)
	end)
end

function InitTrig_Bernaoz2()
	gg_trg_Bernaoz2 = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Bernaoz2, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Bernaoz2, Condition(Trig_Bernaoz2Conditions))
	TriggerAddAction(gg_trg_Bernaoz2, Trig_Bernaoz2Actions)
end

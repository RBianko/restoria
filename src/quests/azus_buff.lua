--===========================================================================
-- Trigger: Azus
--===========================================================================
function Trig_AzusConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I00E")
end

function Trig_AzusActions()
	udg_AzusBuff = true
	DisplayTextToForce(GetPlayersAll(), "TRIGSTR_2628")
end

--===========================================================================
function InitTrig_Azus()
	gg_trg_Azus = CreateTrigger()
	TriggerRegisterUnitEvent(gg_trg_Azus, gg_unit_h01P_0028, EVENT_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Azus, Condition(Trig_AzusConditions))
	TriggerAddAction(gg_trg_Azus, Trig_AzusActions)
end

--===========================================================================
-- Trigger: AzusBuff
--===========================================================================
function Trig_AzusBuffConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I005")
end

function Trig_AzusBuffActions()
	if (udg_AzusBuff == true) and (RectContainsUnit(RectFromCenterSizeBJ(GetUnitLoc(gg_unit_h01P_0028), 300.00, 300.00), GetManipulatingUnit()) == true) then
		IssueTargetOrder(gg_unit_h01P_0028, "innerfire", GetTriggerUnit())
	end
end

--===========================================================================
function InitTrig_AzusBuff()
	gg_trg_AzusBuff = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_AzusBuff, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_AzusBuff, Condition(Trig_AzusBuffConditions))
	TriggerAddAction(gg_trg_AzusBuff, Trig_AzusBuffActions)
end


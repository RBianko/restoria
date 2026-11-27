--===========================================================================
-- Trigger: SP_Init
--===========================================================================
function Trig_SP_InitActions()
	-- --------------------
	-- Spell Power
	SaveReal(YDHT, FourCC("I00H"), 0x7A49924C, 0.05)
	SaveReal(YDHT, FourCC("I000"), 0x7A49924C, 0.10)
	SaveReal(YDHT, FourCC("I031"), 0x7A49924C, 0.15)
	SaveReal(YDHT, FourCC("I02M"), 0x7A49924C, 0.20)
	-- --------------------
	-- --------------------
	-- Heal Power
	SaveReal(YDHT, FourCC("I00H"), 0x8AD50ED0, 0.05)
	SaveReal(YDHT, FourCC("I02G"), 0x8AD50ED0, 0.10)
	SaveReal(YDHT, FourCC("I00B"), 0x8AD50ED0, 0.10)
	-- --------------------
end

--===========================================================================
function InitTrig_SP_Init()
	gg_trg_SP_Init = CreateTrigger()
	TriggerAddAction(gg_trg_SP_Init, Trig_SP_InitActions)
end

--===========================================================================
-- Trigger: onSpellPower
--===========================================================================
function Trig_onSpellPowerConditions()
	return LoadReal(YDHT, GetItemTypeId(GetManipulatedItem()), 0x7A49924C) > 0.00
end

function Trig_onSpellPowerActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF, GetItemTypeId(GetManipulatedItem()))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D, LoadReal(YDHT, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF), 0x7A49924C))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C))
	if (EVENT_PLAYER_UNIT_PICKUP_ITEM == GetTriggerEventId()) == true then
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	else
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x7A49924C, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) - LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_onSpellPower()
	gg_trg_onSpellPower = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_onSpellPower, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerRegisterAnyUnitEventBJ(gg_trg_onSpellPower, EVENT_PLAYER_UNIT_DROP_ITEM)
	TriggerAddCondition(gg_trg_onSpellPower, Condition(Trig_onSpellPowerConditions))
	TriggerAddAction(gg_trg_onSpellPower, Trig_onSpellPowerActions)
end

--===========================================================================
-- Trigger: onHealPower
--===========================================================================
function Trig_onHealPowerConditions()
	return LoadReal(YDHT, GetItemTypeId(GetManipulatedItem()), 0x8AD50ED0) > 0.00
end

function Trig_onHealPowerActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF, GetItemTypeId(GetManipulatedItem()))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D, LoadReal(YDHT, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x90EDB6CF), 0x8AD50ED0))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915, LoadReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0))
	if (EVENT_PLAYER_UNIT_PICKUP_ITEM == GetTriggerEventId()) == true then
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	else
		SaveReal(YDHT, GetHandleId(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)), 0x8AD50ED0, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x89BBA915) - LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xF8123A9D))
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_onHealPower()
	gg_trg_onHealPower = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_onHealPower, EVENT_PLAYER_UNIT_PICKUP_ITEM)
	TriggerRegisterAnyUnitEventBJ(gg_trg_onHealPower, EVENT_PLAYER_UNIT_DROP_ITEM)
	TriggerAddCondition(gg_trg_onHealPower, Condition(Trig_onHealPowerConditions))
	TriggerAddAction(gg_trg_onHealPower, Trig_onHealPowerActions)
end


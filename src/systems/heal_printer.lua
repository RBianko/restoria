--===========================================================================
-- Trigger: Heal Configuration
--
-- - A unit's maximum regeneration should never exceed HEAL_THRESHOLD/HEAL_CHECK_INTERVAL
-- - To allow for higher regen, you'll need to increase HEAL_THRESHOLD or decrease HEAL_CHECK_INTERVAL
-- - If a unit exceeds REGEN_THRESHOLD regen per REGEN_EVENT_INTERVAL seconds, the event HealEvent Equal to 0.50 will fire every REGEN_EVENT_INTERVAL seconds until the regen slows.
-- - The system will try to ignore hero strength-based regeneration. Adjust the REGEN_STRENGTH_VALUE to the amount in your gameplay constants. WC3 default is 0.05.
-- - HERO_BASE_REGEN is the max base regen of a hero. Undead heros regen the fastest while on blight at 2.00HP/sec.
--===========================================================================
function Trig_Heal_ConfigurationActions()
	-- Configurable
	udg_HEAL_THRESHOLD = 5.00
	udg_HEAL_CHECK_INTERVAL = 0.05
	-- With these current values, a unit with 100 HP regen/sec. could constantly fire off the heal event.
	--  
	StartTimerBJ(udg_heal_timer, true, udg_HEAL_CHECK_INTERVAL)
	--  
	udg_REGEN_STRENGTH_VALUE = 0.05
	udg_REGEN_THRESHOLD = 5.00
	udg_REGEN_EVENT_INTERVAL = 1.00
end

--===========================================================================
function InitTrig_Heal_Configuration()
	gg_trg_Heal_Configuration = CreateTrigger()
	TriggerAddAction(gg_trg_Heal_Configuration, Trig_Heal_ConfigurationActions)
end

--===========================================================================
-- Trigger: Heal Check Loop
--
-- This trigger automatically runs events when units are healed. It cannot detect the source of the healing on its own.
--===========================================================================
function Trig_Heal_Check_LoopActions()
	udg_heal_exitwhen = udg_heal_count - 1
	udg_heal_integer = 0
	while true do
		if udg_heal_integer > udg_heal_exitwhen then break end
		udg_heal_integer = udg_heal_indices[udg_heal_integer]
		--  
		udg_heal_target = udg_UDexUnits[udg_heal_integer]
		udg_heal_life = GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target)
		udg_heal_diff = udg_heal_life - udg_heal_lastLife[udg_heal_integer]
		udg_heal_lastLife[udg_heal_integer] = udg_heal_life
		--  
		udg_heal_amount = udg_heal_diff - RMaxBJ(0.00, udg_heal_regen[udg_heal_integer])
		if udg_heal_amount >= udg_HEAL_THRESHOLD then
			udg_HealEvent = 1.00
			udg_HealEvent = 0.00
		else
			udg_heal_regen[udg_heal_integer] = (udg_heal_regen[udg_heal_integer] + udg_heal_diff) * 0.50
			-- The next section was added in version 1.1.0.0 to introduce regeneration events.
			udg_regen_buildup[udg_heal_integer] = udg_regen_buildup[udg_heal_integer] + udg_heal_diff
			udg_regen_timeleft[udg_heal_integer] = udg_regen_timeleft[udg_heal_integer] - udg_HEAL_CHECK_INTERVAL
			if udg_regen_timeleft[udg_heal_integer] <= 0.00 then
				-- Reset the regen event clock
				udg_regen_timeleft[udg_heal_integer] = udg_REGEN_EVENT_INTERVAL
				-- Analyze the amount regenerated in the past REGEN_CHECK_INTERVAL
				udg_heal_amount = udg_regen_buildup[udg_heal_integer]
				udg_regen_buildup[udg_heal_integer] = 0.00
				if IsUnitType(udg_heal_target, UNIT_TYPE_HERO) == true then
					-- Don't spam the event due to regeneration caused by hero attributes
					udg_heal_diff = udg_heal_amount - (I2R(GetHeroStatBJ(bj_HEROSTAT_STR, udg_heal_target, true)) * udg_REGEN_STRENGTH_VALUE)
				else
					udg_heal_diff = udg_heal_amount
				end
				if udg_heal_diff >= udg_REGEN_THRESHOLD then
					udg_HealEvent = 0.50
					udg_HealEvent = 0.00
				end
			end
		end
		--  
		udg_heal_integer = udg_heal_indexRef[udg_heal_integer]
		udg_heal_integer = udg_heal_integer + 1
	end
end

--===========================================================================
function InitTrig_Heal_Check_Loop()
	gg_trg_Heal_Check_Loop = CreateTrigger()
	DisableTrigger(gg_trg_Heal_Check_Loop)
	TriggerRegisterTimerExpireEvent(gg_trg_Heal_Check_Loop, udg_heal_timer)
	TriggerAddAction(gg_trg_Heal_Check_Loop, Trig_Heal_Check_LoopActions)
end

--===========================================================================
-- Trigger: Heal Add Unit
--
-- Add a unit to the system when it's created or is ressurrected/finishes reincarnating.
-- I have disallowed mechanical units, structures and locust units from being registered, though you can enable any of those if you want.
--===========================================================================
function Trig_Heal_Add_UnitConditions()
	return (((udg_heal_inSys[udg_UDex] == false) and (IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_MECHANICAL) == false)) and (IsUnitType(udg_UDexUnits[udg_UDex], UNIT_TYPE_MECHANICAL) == false)) and (GetUnitDefaultMoveSpeed(udg_UDexUnits[udg_UDex]) ~= 0.00)
end

function Trig_Heal_Add_UnitActions()
	if GetUnitAbilityLevel(udg_UDexUnits[udg_UDex], FourCC("Aloc")) > 0 then
		return
	end
	udg_heal_inSys[udg_UDex] = true
	udg_heal_indices[udg_heal_count] = udg_UDex
	udg_heal_indexRef[udg_UDex] = udg_heal_count
	udg_heal_lastLife[udg_UDex] = GetUnitStateSwap(UNIT_STATE_LIFE, udg_UDexUnits[udg_UDex])
	udg_regen_timeleft[udg_UDex] = udg_REGEN_EVENT_INTERVAL
	udg_heal_count = udg_heal_count + 1
	if udg_heal_count == 1 then
		EnableTrigger(gg_trg_Heal_Check_Loop)
	end
end

--===========================================================================
function InitTrig_Heal_Add_Unit()
	gg_trg_Heal_Add_Unit = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Heal_Add_Unit, "udg_UnitIndexEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_Heal_Add_Unit, "udg_DeathEvent", EQUAL, 2.00)
	TriggerAddCondition(gg_trg_Heal_Add_Unit, Condition(Trig_Heal_Add_UnitConditions))
	TriggerAddAction(gg_trg_Heal_Add_Unit, Trig_Heal_Add_UnitActions)
end

--===========================================================================
-- Trigger: Heal Remove Unit
--
-- Remove a unit when it starts reincarnating, dies or is removed from the game
--===========================================================================
function Trig_Heal_Remove_UnitConditions()
	return udg_heal_inSys[udg_UDex] == true
end

function Trig_Heal_Remove_UnitActions()
	udg_heal_inSys[udg_UDex] = false
	udg_heal_count = udg_heal_count - 1
	udg_heal_indices[udg_heal_indexRef[udg_UDex]] = udg_heal_indices[udg_heal_count]
	udg_heal_indexRef[udg_heal_indices[udg_heal_count]] = udg_heal_indexRef[udg_UDex]
	if udg_heal_count == 0 then
		DisableTrigger(gg_trg_Heal_Check_Loop)
	end
end

--===========================================================================
function InitTrig_Heal_Remove_Unit()
	gg_trg_Heal_Remove_Unit = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 0.50)
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_DeathEvent", EQUAL, 3.00)
	TriggerRegisterVariableEvent(gg_trg_Heal_Remove_Unit, "udg_UnitIndexEvent", EQUAL, 2.00)
	TriggerAddCondition(gg_trg_Heal_Remove_Unit, Condition(Trig_Heal_Remove_UnitConditions))
	TriggerAddAction(gg_trg_Heal_Remove_Unit, Trig_Heal_Remove_UnitActions)
end

--===========================================================================
-- Trigger: On Heal
--===========================================================================
function Trig_On_HealActions()
	CreateTextTagUnitBJ("+" .. I2S(R2I(udg_heal_amount + 0.50)), udg_heal_target, 0.00, 11.00, 5.00, 100.00, 10.00, 0)
	SetTextTagPos(bj_lastCreatedTextTag, GetUnitX(udg_heal_target) - 32.00, GetUnitY(udg_heal_target), GetRandomReal(-32.00, 10.00))
	SetTextTagVelocityBJ(GetLastCreatedTextTag(), GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
	SetTextTagPermanent(GetLastCreatedTextTag(), false)
	SetTextTagLifespan(GetLastCreatedTextTag(), 2.70)
	SetTextTagFadepoint(GetLastCreatedTextTag(), 1.10)
end

--===========================================================================
function InitTrig_On_Heal()
	gg_trg_On_Heal = CreateTrigger()
	TriggerRegisterVariableEvent(gg_trg_On_Heal, "udg_HealEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(gg_trg_On_Heal, "udg_HealEvent", EQUAL, 0.50)
	TriggerAddAction(gg_trg_On_Heal, Trig_On_HealActions)
end

--===========================================================================
-- Trigger: Heal Unit
--
-- Run this trigger, ignoring conditions, to trigger a heal. There are 3 variables to consider when healing a unit:
-- NextHealTarget = the unit being healed
-- NextHealSource = optional source of healing
-- NextHealAmount = how much the unit is to be healed
-- Alternatively, if you simply want to check if a unit has a pending heal that needs its event to fire, simply set NextHealTarget to the unit you want to check, set the heal_check boolean variable to True, then run this trigger.
--===========================================================================
function Trig_Heal_UnitActions()
	local id = udg_heal_integer
	local amount = udg_heal_amount
	local source = nil
	udg_heal_target = udg_NextHealTarget
	udg_heal_integer = GetUnitUserData(udg_heal_target)
	udg_heal_life = GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target)
	if udg_heal_check == true then
		udg_heal_check = false
		udg_heal_amount = (udg_heal_life - ((udg_heal_regen[udg_heal_integer] * TimerGetElapsed(udg_heal_timer)) / udg_HEAL_CHECK_INTERVAL)) - udg_heal_lastLife[udg_heal_integer]
		-- A potential heal still has to exceed HEAL_THRESHOLD
		udg_heal_diff = udg_HEAL_THRESHOLD
	else
		SetUnitLifeBJ(udg_heal_target, GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target) + udg_NextHealAmount)
		udg_heal_amount = GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target) - udg_heal_life
		-- If the heal ended up being less than 1.00, ignore the event
		udg_heal_diff = 1.00
	end
	-- Don't run the event if there was little to nothing to heal
	if udg_heal_amount >= udg_heal_diff then
		-- Don't let the event for this heal run more than once
		udg_heal_lastLife[udg_heal_integer] = udg_heal_lastLife[udg_heal_integer] + udg_heal_amount
		-- Set the source, if one was assigned
		source = udg_heal_source
		udg_heal_source = udg_NextHealSource
		-- Fire the event
		udg_HealEvent = 0.00
		udg_HealEvent = 1.00
		udg_HealEvent = 0.00
		-- Reset the source, if a previous one was assigned
		udg_heal_source = source
		source = nil
	end
	-- Reset variables to their previous states
	udg_heal_amount = amount
	udg_heal_integer = id
	udg_heal_target = udg_UDexUnits[udg_heal_integer]
	udg_NextHealAmount = 0.00
	udg_NextHealSource = nil
	udg_NextHealTarget = nil
end

--===========================================================================
function InitTrig_Heal_Unit()
	gg_trg_Heal_Unit = CreateTrigger()
	TriggerAddAction(gg_trg_Heal_Unit, Trig_Heal_UnitActions)
end

--===========================================================================
-- Trigger: Heal Adjust On Damage
--
-- When a unit takes damage, check if it has any unnaccounted-for pending heals.
--===========================================================================
function Trig_Heal_Adjust_On_DamageActions()
	udg_NextHealTarget = udg_DamageEventTarget
	udg_heal_check = true
	TriggerExecute(gg_trg_Heal_Unit)
end

--===========================================================================
function InitTrig_Heal_Adjust_On_Damage()
	gg_trg_Heal_Adjust_On_Damage = CreateTrigger()
	DisableTrigger(gg_trg_Heal_Adjust_On_Damage)
	TriggerRegisterVariableEvent(gg_trg_Heal_Adjust_On_Damage, "udg_DamageEvent", EQUAL, 1.00)
	TriggerAddAction(gg_trg_Heal_Adjust_On_Damage, Trig_Heal_Adjust_On_DamageActions)
end

--===========================================================================
-- Trigger: Heal Adjust After Damage
--
-- When the damage has been dealt, update the unit's life in the system so that if it is healed between now and its next heal the event will fire properly.
--===========================================================================
function Trig_Heal_Adjust_After_DamageActions()
	if udg_DamageEventAmount > 0.00 then
		udg_TempInteger = GetUnitUserData(udg_DamageEventTarget)
		udg_heal_lastLife[udg_TempInteger] = GetUnitStateSwap(UNIT_STATE_LIFE, udg_DamageEventTarget) - (udg_heal_regen[udg_TempInteger] * (TimerGetElapsed(udg_heal_timer) / udg_HEAL_CHECK_INTERVAL))
	else
		udg_NextHealTarget = udg_DamageEventTarget
		udg_heal_check = true
		TriggerExecute(gg_trg_Heal_Unit)
	end
end

--===========================================================================
function InitTrig_Heal_Adjust_After_Damage()
	gg_trg_Heal_Adjust_After_Damage = CreateTrigger()
	DisableTrigger(gg_trg_Heal_Adjust_After_Damage)
	TriggerRegisterVariableEvent(gg_trg_Heal_Adjust_After_Damage, "udg_AfterDamageEvent", EQUAL, 1.00)
	TriggerAddAction(gg_trg_Heal_Adjust_After_Damage, Trig_Heal_Adjust_After_DamageActions)
end


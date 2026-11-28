-- Unit custom value belongs to UnitDex; this engine's own unit index is kept here, keyed by unit.
PKG_DE_IndexOf = {}
PK_DamageEventTrigger = nil
PK_AfterDamageEventTrigger = nil
AAxPKDamageEngine___DamageEventQueue = {}
AAxPKDamageEngine___DamageEventNumber = 0
AAxPKDamageEngine___AfterDamageEventQueue = {}
AAxPKDamageEngine___AfterDamageEventNumber = 0
PKG_DE_AntiRecursion = false
PKG_DE_StringHash = nil
PKG_DE_AfterDamageEvent = 0
PKG_DE_AMSAmount = __jarray(0.0)
PKG_DE_AOEDamageEvent = 0
PKG_DE_AOEString = ""
PKG_DE_ClearDamageEvent = nil
PKG_DE_DAMAGE_FACTOR_BRACERS = 0
PKG_DE_DAMAGE_FACTOR_ELUNES = 0
PKG_DE_DAMAGE_FACTOR_ETHEREAL = 0
PKG_DE_DamageBlockingAbility = 0
PKG_DE_DamageEvent = 0
PKG_DE_DamageEventAmount = 0
PKG_DE_DamageEventAOE = 0
PKG_DE_DamageEventAOEGroup = nil
PKG_DE_DamageEventLevel = 0
PKG_DE_DamageEventOverride = false
PKG_DE_DamageEventPrevAmt = 0
PKG_DE_DamageEventSource = nil
PKG_DE_DamageEventsWasted = 0
PKG_DE_DamageEventTarget = nil
PKG_DE_DamageEventTrigger = nil
PKG_DE_DamageEventType = 0
PKG_DE_DamageModifierEvent = 0
PKG_DE_DamageTypeBlocked = 0
PKG_DE_DamageTypeCriticalStrike = 0
PKG_DE_DamageTypeExplosive = 0
PKG_DE_DamageTypeHeal = 0
PKG_DE_DamageTypeReduced = 0
PKG_DE_DmgEvBracers = 0
PKG_DE_DmgEvMana = 0
PKG_DE_DmgEvManaMult = 0
PKG_DE_DmgEvMSlvl = 0
PKG_DE_DmgEvRecursionN = 0
PKG_DE_DmgEvRunning = false
PKG_DE_DmgEvStarted = false
PKG_DE_DmgEvTimer = nil
PKG_DE_DmgEvTrig = nil
PKG_DE_EnhancedDamageTarget = nil
PKG_DE_HideDamageFrom = __jarray(false)
PKG_DE_IsDamageSpell = false
PKG_DE_LastDamageHP = 0
PKG_DE_LastDmgPrevAmount = __jarray(0.0)
PKG_DE_LastDmgPrevType = __jarray(0)
PKG_DE_LastDmgSource = {}
PKG_DE_LastDmgTarget = {}
PKG_DE_LastDmgValue = __jarray(0.0)
PKG_DE_LastDmgWasSpell = __jarray(false)
PKG_DE_NextDamageOverride = false
PKG_DE_NextDamageType = 0
PKG_DE_SpellDamageAbility = 0
PKG_DE_UDex = 0
PKG_DE_UDexGen = 0
PKG_DE_UDexNext = __jarray(0)
PKG_DE_UDexPrev = __jarray(0)
PKG_DE_UDexRecycle = 0
PKG_DE_UDexUnits = {}
PKG_DE_UDexWasted = 0
PKG_DE_UMovNext = __jarray(0)
PKG_DE_UMovPrev = __jarray(0)
PKG_DE_UnitDamageRegistered = __jarray(false)
PKG_DE_UnitIndexerEnabled = false
PKG_DE_UnitIndexEvent = 0
PKG_DE_UnitIndexLock = __jarray(0)
PKG_DE_UnitMoving = __jarray(false)
PKG_DE_UnitMovingEvent = 0
PKG_DE_UnitMovingX = __jarray(0.0)
PKG_DE_UnitMovingY = __jarray(0.0)

--/////////////////////////////////////////
function PK_DE_SetEventDamage(dmg)
	PKG_DE_DamageEventAmount = dmg
end

-- JASS StringHash(null) is 0; the Lua native throws on nil, and PKG_DE_StringHash is nil outside a damage event.
function PK_DE_HashOf(s)
	if s == nil then
		return 0
	end
	return StringHash(s)
end

function PK_DE_SetEventDamageType(dmgType)
	PKG_DE_StringHash = dmgType
	PKG_DE_NextDamageType = PK_DE_HashOf(PKG_DE_StringHash)
end

function PK_DE_DamageTarget(source, target, dmg, dmgType, aType, wType, antiRecursion)
	local damageType = nil
	local savedStringHash = ""
	local savedDamage = 0.0
	if PKG_DE_AntiRecursion then
		return
	end
	-- Сохраняем значения первого эвента.
	-- Это нужно чтобы после того как новый урон дойдет до конца, восстановить все данные старого урона и корректно завершить их расчеты
	savedStringHash = PKG_DE_StringHash
	savedDamage = PKG_DE_DamageEventAmount
	--print("какой тип сохранил " + savedStringHash)
	--
	PKG_DE_StringHash = dmgType
	PKG_DE_NextDamageType = PK_DE_HashOf(PKG_DE_StringHash)
	if aType == ATTACK_TYPE_NORMAL then
		damageType = DAMAGE_TYPE_MAGIC
	else
		damageType = DAMAGE_TYPE_NORMAL
	end
	-- Запрещаем рекурсию, больше урон не нанесется пока событие нового урона не дойдет до конца
	PKG_DE_AntiRecursion = antiRecursion
	UnitDamageTarget(source, target, dmg, false, false, aType, damageType, wType)
	-- Восстанавливаем значения первого эвента
	PKG_DE_StringHash = savedStringHash
	PKG_DE_NextDamageType = PK_DE_HashOf(PKG_DE_StringHash)
	--print("какой тип восстановил " + savedStringHash)
	PKG_DE_DamageEventAmount = savedDamage
	damageType = nil
end

--/////////////////////////////////////////
function ClearUnitIndex()
	if GetUnitTypeId(PKG_DE_UDexUnits[PKG_DE_UDex]) == 0 then
		PKG_DE_UnitIndexLock[PKG_DE_UDex] = PKG_DE_UnitIndexLock[PKG_DE_UDex] - 1
		if PKG_DE_UnitIndexLock[PKG_DE_UDex] == 0 then
			PKG_DE_UDexNext[PKG_DE_UDexPrev[PKG_DE_UDex]] = PKG_DE_UDexNext[PKG_DE_UDex]
			PKG_DE_UDexPrev[PKG_DE_UDexNext[PKG_DE_UDex]] = PKG_DE_UDexPrev[PKG_DE_UDex]
			PKG_DE_UDexPrev[PKG_DE_UDex] = 0
			PKG_DE_UnitIndexEvent = 0.00
			PKG_DE_UnitIndexEvent = 2.00
			PKG_DE_UnitIndexEvent = 0.00
			PKG_DE_IndexOf[PKG_DE_UDexUnits[PKG_DE_UDex]] = nil
			PKG_DE_UDexUnits[PKG_DE_UDex] = nil
			PKG_DE_UDexNext[PKG_DE_UDex] = PKG_DE_UDexRecycle
			PKG_DE_UDexRecycle = PKG_DE_UDex
		end
	end
end

function IndexUnit()
	local pdex = PKG_DE_UDex
	local ndex = 0
	-- -
	-- You can customize the following block - if conditions are false the (Matching unit) won't be indexed.
	-- -
	if (PKG_DE_UnitIndexerEnabled == true) and (PKG_DE_IndexOf[GetFilterUnit()] == nil) then
		PKG_DE_UDexWasted = PKG_DE_UDexWasted + 1
		if PKG_DE_UDexWasted == 32 then
			PKG_DE_UDexWasted = 0
			PKG_DE_UDex = PKG_DE_UDexNext[0]
			while true do
				if PKG_DE_UDex == 0 then break end
				ndex = PKG_DE_UDexNext[PKG_DE_UDex]
				ClearUnitIndex()
				PKG_DE_UDex = ndex
			end
		end
		if PKG_DE_UDexRecycle == 0 then
			PKG_DE_UDex = PKG_DE_UDexGen + 1
			PKG_DE_UDexGen = PKG_DE_UDex
		else
			PKG_DE_UDex = PKG_DE_UDexRecycle
			PKG_DE_UDexRecycle = PKG_DE_UDexNext[PKG_DE_UDex]
		end
		PKG_DE_UDexUnits[PKG_DE_UDex] = GetFilterUnit()
		PKG_DE_IndexOf[PKG_DE_UDexUnits[PKG_DE_UDex]] = PKG_DE_UDex
		PKG_DE_UDexPrev[PKG_DE_UDexNext[0]] = PKG_DE_UDex
		PKG_DE_UDexNext[PKG_DE_UDex] = PKG_DE_UDexNext[0]
		PKG_DE_UDexNext[0] = PKG_DE_UDex
		PKG_DE_UnitIndexLock[PKG_DE_UDex] = 1
		PKG_DE_UnitIndexEvent = 0.00
		PKG_DE_UnitIndexEvent = 1.00
		PKG_DE_UnitIndexEvent = 0.00
		PKG_DE_UDex = pdex
	end
	return false
end

-- Config
-- Damage Engine
-- Damage Engine lets you detect, amplify, block or nullify damage. It even
-- lets you detect if the damage was physical or from a spell. Just reference
-- DamageEventAmount/Source/Target or the boolean IsDamageSpell, to get the
-- necessary damage event data.
--
-- - Detect damage: use the event "DamageEvent Equal to 1.00"
-- - To change damage before it's dealt: use the event "DamageModifierEvent Equal to 1.00"
-- - Detect damage after it was applied, use the event "AfterDamageEvent Equal to 1.00"
-- - Detect spell damage: use the condition "IsDamageSpell Equal to True"
-- - Detect zero-damage: use the event "DamageEvent Equal to 2.00" (an AfterDamageEvent will not fire for this)
--
-- You can specify the DamageEventType before dealing triggered damage. To prevent an already-improbable error, I recommend running the trigger "ClearDamageEvent (Checking Conditions)" after dealing triggered damage from within a damage event:
-- - Set NextDamageType = DamageTypeWhatever
-- - Unit - Cause...
-- - Trigger - Run ClearDamageEvent (Checking Conditions)
--
-- You can modify the DamageEventAmount and the DamageEventType from a "DamageModifierEvent Equal to 1.00" trigger.
-- - If the amount is modified to negative, it will count as a heal.
-- - If the amount is set to 0, no damage will be dealt.
--
-- If you need to reference the original in-game damage, use the variable "DamageEventPrevAmt".
-- 
-- Programming note about "integer i" and "PKG_DE_DmgEvRecursionN": integer i
-- ranges from -1 upwards. "PKG_DE_DmgEvRecursionN" ranges from 0 upwards.
-- "integer i" is always 1 less than "PKG_DE_DmgEvRecursionN"
-- 
function DmgEvResetVars()
	local i = PKG_DE_DmgEvRecursionN - 2
	PKG_DE_DmgEvRecursionN = i + 1
	if i >= 0 then
		PKG_DE_DamageEventPrevAmt = PKG_DE_LastDmgPrevAmount[i]
		PKG_DE_DamageEventAmount = PKG_DE_LastDmgValue[i]
		PKG_DE_DamageEventSource = PKG_DE_LastDmgSource[i]
		PKG_DE_DamageEventTarget = PKG_DE_LastDmgTarget[i]
		PKG_DE_IsDamageSpell = PKG_DE_LastDmgWasSpell[i]
		PKG_DE_DamageEventType = PKG_DE_LastDmgPrevType[i]
	end
end

function CheckDamagedLifeEvent(clear)
	if clear then
		PKG_DE_NextDamageOverride = false
		PKG_DE_NextDamageType = 0
		PKG_DE_StringHash = nil
	end
	if PKG_DE_DmgEvTrig ~= nil then
		DestroyTrigger(PKG_DE_DmgEvTrig)
		PKG_DE_DmgEvTrig = nil
		if PKG_DE_IsDamageSpell then
			SetWidgetLife(PKG_DE_DamageEventTarget, RMaxBJ(PKG_DE_LastDamageHP, 0.41))
			if PKG_DE_LastDamageHP <= 0.405 then
				if PKG_DE_DamageEventType < 0 then
					SetUnitExploded(PKG_DE_DamageEventTarget, true)
				end
				--Kill the unit
				DisableTrigger(PKG_DE_DamageEventTrigger)
				UnitDamageTarget(PKG_DE_DamageEventSource, PKG_DE_DamageEventTarget, -999, false, false, nil, DAMAGE_TYPE_UNIVERSAL, nil)
				EnableTrigger(PKG_DE_DamageEventTrigger)
			end
		elseif GetUnitAbilityLevel(PKG_DE_DamageEventTarget, PKG_DE_DamageBlockingAbility) > 0 then
			UnitRemoveAbility(PKG_DE_DamageEventTarget, PKG_DE_DamageBlockingAbility)
			SetWidgetLife(PKG_DE_DamageEventTarget, PKG_DE_LastDamageHP)
		end
		if (PKG_DE_DamageEventAmount ~= 0.00) and not PKG_DE_HideDamageFrom[PKG_DE_IndexOf[PKG_DE_DamageEventSource] or 0] then
			PKG_DE_AfterDamageEvent = 0.00
			PKG_DE_AfterDamageEvent = 1.00
			PKG_DE_AfterDamageEvent = 0.00
		end
		DmgEvResetVars()
	end
end

function DmgEvOnAOEEnd()
	if PKG_DE_DamageEventAOE > 1 then
		PKG_DE_AOEDamageEvent = 0.00
		PKG_DE_AOEDamageEvent = 1.00
		PKG_DE_AOEDamageEvent = 0.00
		PKG_DE_DamageEventAOE = 1
	end
	PKG_DE_DamageEventLevel = 1
	PKG_DE_EnhancedDamageTarget = nil
	GroupClear(PKG_DE_DamageEventAOEGroup)
end

function DmgEvOnExpire()
	PKG_DE_DmgEvStarted = false
	CheckDamagedLifeEvent(true)
	--Reset things so they don't perpetuate for AoE/Level target detection
	DmgEvOnAOEEnd()
	PKG_DE_DamageEventTarget = nil
	PKG_DE_DamageEventSource = nil
end

function PreCheckDamagedLifeEvent()
	CheckDamagedLifeEvent(true)
	return false
end

function OnUnitDamage()
	local override = PKG_DE_DamageEventOverride
	local i = 0
	local e = PKG_DE_DamageEventLevel
	local a = PKG_DE_DamageEventAOE
	local s = ""
	local prevAmount = 0.0
	local life = 0.0
	local prevLife = 0.0
	local u = nil
	local f = nil
	CheckDamagedLifeEvent(false)
	i = PKG_DE_DmgEvRecursionN - 1
	if i < 0 then
		--Added 25 July 2017 to detect AOE damage or multiple single-target damage
		u = PKG_DE_DamageEventTarget
		f = PKG_DE_DamageEventSource
	elseif i < 16 then
		PKG_DE_LastDmgPrevAmount[i] = PKG_DE_DamageEventPrevAmt
		PKG_DE_LastDmgValue[i] = PKG_DE_DamageEventAmount
		PKG_DE_LastDmgSource[i] = PKG_DE_DamageEventSource
		PKG_DE_LastDmgTarget[i] = PKG_DE_DamageEventTarget
		PKG_DE_LastDmgWasSpell[i] = PKG_DE_IsDamageSpell
		PKG_DE_LastDmgPrevType[i] = PKG_DE_DamageEventType
	else
		s = "WARNING: Recursion error when dealing damage! Make sure when you deal damage from within a DamageEvent trigger, do it like this:\n\n"
		s = s .. "Trigger - Turn off (This Trigger)\n"
		s = s .. "Unit - Cause...\n"
		s = s .. "Trigger - Turn on (This Trigger)"
		--Delete the next couple of lines to disable the in-game recursion crash warnings
		ClearTextMessages()
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0.00, 0.00, 999.00, s)
		return false
	end
	PKG_DE_DmgEvRecursionN = i + 2
	prevAmount = GetEventDamage()
	PKG_DE_DamageEventTarget = GetTriggerUnit()
	PKG_DE_DamageEventSource = GetEventDamageSource()
	PKG_DE_DamageEventAmount = prevAmount
	PKG_DE_DamageEventType = PKG_DE_NextDamageType
	PKG_DE_NextDamageType = 0
	PKG_DE_DamageEventOverride = PKG_DE_NextDamageOverride
	PKG_DE_NextDamageOverride = false
	if i < 0 then
		--Added 25 July 2017 to detect AOE damage or multiple single-target damage
		if PKG_DE_DamageEventType == 0 then
			if f == PKG_DE_DamageEventSource then
				--Source has damaged more than once
				if IsUnitInGroup(PKG_DE_DamageEventTarget, PKG_DE_DamageEventAOEGroup) then
					--Added 5 August 2017 to improve tracking of enhanced damage against, say, Pulverize
					PKG_DE_DamageEventLevel = PKG_DE_DamageEventLevel + 1
					PKG_DE_EnhancedDamageTarget = PKG_DE_DamageEventTarget
				else
					--Multiple targets hit by this source - flag as AOE
					PKG_DE_DamageEventAOE = PKG_DE_DamageEventAOE + 1
				end
			else
				--New damage source - unflag everything
				u = PKG_DE_DamageEventSource
				PKG_DE_DamageEventSource = f
				DmgEvOnAOEEnd()
				PKG_DE_DamageEventSource = u
			end
			GroupAddUnit(PKG_DE_DamageEventAOEGroup, PKG_DE_DamageEventTarget)
		end
		if not PKG_DE_DmgEvStarted then
			PKG_DE_DmgEvStarted = true
			TimerStart(PKG_DE_DmgEvTimer, 0.00, false, DmgEvOnExpire)
		end
	end
	if prevAmount == 0.00 then
		if not PKG_DE_HideDamageFrom[PKG_DE_IndexOf[PKG_DE_DamageEventSource] or 0] then
			PKG_DE_DamageEventPrevAmt = 0.00
			PKG_DE_DamageEvent = 0.00
			PKG_DE_DamageEvent = 2.00
			PKG_DE_DamageEvent = 0.00
		end
		DmgEvResetVars()
	else
		u = PKG_DE_DamageEventTarget
		PKG_DE_IsDamageSpell = prevAmount < 0.00
		if PKG_DE_IsDamageSpell then
			prevAmount = -PKG_DE_DamageEventAmount
			life = 1.00
			if IsUnitType(u, UNIT_TYPE_ETHEREAL) and not IsUnitType(u, UNIT_TYPE_HERO) then
				life = life * PKG_DE_DAMAGE_FACTOR_ETHEREAL
			end
			if GetUnitAbilityLevel(u, FourCC("Aegr")) > 0 then
				life = life * PKG_DE_DAMAGE_FACTOR_ELUNES
			end
			if (PKG_DE_DmgEvBracers ~= 0) and IsUnitType(u, UNIT_TYPE_HERO) then
				--Inline of UnitHasItemOfTypeBJ without the potential handle ID leak.
				i = 6
				while true do
					i = i - 1
					if GetItemTypeId(UnitItemInSlot(u, i)) == PKG_DE_DmgEvBracers then
						life = life * PKG_DE_DAMAGE_FACTOR_BRACERS
						if true then break end
					end
					if i == 0 then break end
				end
			end
			PKG_DE_DamageEventAmount = prevAmount * life
		end
		PKG_DE_DamageEventPrevAmt = prevAmount
		PKG_DE_DamageModifierEvent = 0.00
		if not PKG_DE_DamageEventOverride then
			PKG_DE_DamageModifierEvent = 1.00
			if not PKG_DE_DamageEventOverride then
				PKG_DE_DamageModifierEvent = 2.00
				PKG_DE_DamageModifierEvent = 3.00
			end
		end
		PKG_DE_DamageEventOverride = override
		if PKG_DE_DamageEventAmount > 0.00 then
			PKG_DE_DamageModifierEvent = 4.00
		end
		PKG_DE_DamageModifierEvent = 0.00
		if not PKG_DE_HideDamageFrom[PKG_DE_IndexOf[PKG_DE_DamageEventSource] or 0] then
			PKG_DE_DamageEvent = 0.00
			PKG_DE_DamageEvent = 1.00
			PKG_DE_DamageEvent = 0.00
		end
		CheckDamagedLifeEvent(true)
		--All events have run and the damage amount is finalized.
		life = GetWidgetLife(u)
		PKG_DE_DmgEvTrig = CreateTrigger()
		TriggerAddCondition(PKG_DE_DmgEvTrig, Filter(PreCheckDamagedLifeEvent))
		if not PKG_DE_IsDamageSpell then
			if PKG_DE_DamageEventAmount ~= prevAmount then
				life = (life + prevAmount) - PKG_DE_DamageEventAmount
				if GetUnitState(u, UNIT_STATE_MAX_LIFE) < life then
					PKG_DE_LastDamageHP = life - prevAmount
					UnitAddAbility(u, PKG_DE_DamageBlockingAbility)
				end
				SetWidgetLife(u, RMaxBJ(life, 0.42))
			end
			TriggerRegisterUnitStateEvent(PKG_DE_DmgEvTrig, u, UNIT_STATE_LIFE, LESS_THAN, RMaxBJ(0.41, life - (prevAmount / 2.00)))
		else
			PKG_DE_LastDamageHP = GetUnitState(u, UNIT_STATE_MAX_LIFE)
			prevLife = life
			if (life + (prevAmount * 0.75)) > PKG_DE_LastDamageHP then
				life = RMaxBJ(PKG_DE_LastDamageHP - (prevAmount / 2.00), 1.00)
				SetWidgetLife(u, life)
				life = (life + PKG_DE_LastDamageHP) / 2.00
			else
				life = life + (prevAmount * 0.50)
			end
			PKG_DE_LastDamageHP = prevLife - (prevAmount - (prevAmount - PKG_DE_DamageEventAmount))
			TriggerRegisterUnitStateEvent(PKG_DE_DmgEvTrig, u, UNIT_STATE_LIFE, GREATER_THAN, life)
		end
	end
	u = nil
	f = nil
	return false
end

function CreateDmgEvTrg()
	PKG_DE_DamageEventTrigger = CreateTrigger()
	TriggerAddCondition(PKG_DE_DamageEventTrigger, Filter(OnUnitDamage))
end

function SetupDmgEv()
	local i = PKG_DE_UDex
	local u = nil
	if PKG_DE_UnitIndexEvent == 1.00 then
		u = PKG_DE_UDexUnits[i]
		if GetUnitAbilityLevel(u, FourCC("Aloc")) == 0 then
			PKG_DE_UnitDamageRegistered[i] = true
			TriggerRegisterUnitEvent(PKG_DE_DamageEventTrigger, u, EVENT_UNIT_DAMAGED)
			UnitAddAbility(u, PKG_DE_SpellDamageAbility)
			UnitMakeAbilityPermanent(u, true, PKG_DE_SpellDamageAbility)
		end
		u = nil
	else
		PKG_DE_HideDamageFrom[i] = false
		if PKG_DE_UnitDamageRegistered[i] then
			PKG_DE_UnitDamageRegistered[i] = false
			PKG_DE_DamageEventsWasted = PKG_DE_DamageEventsWasted + 1
			if PKG_DE_DamageEventsWasted == 32 then
				PKG_DE_DamageEventsWasted = 0
				--Rebuild the mass EVENT_UNIT_DAMAGED trigger:
				DestroyTrigger(PKG_DE_DamageEventTrigger)
				CreateDmgEvTrg()
				i = PKG_DE_UDexNext[0]
				while true do
					if i == 0 then break end
					if PKG_DE_UnitDamageRegistered[i] then
						TriggerRegisterUnitEvent(PKG_DE_DamageEventTrigger, PKG_DE_UDexUnits[i], EVENT_UNIT_DAMAGED)
					end
					i = PKG_DE_UDexNext[i]
				end
			end
		end
	end
	return false
end

--//////////////////////
function PK_DamageEventTrigActions()
	local i = 0
	while true do
		if i >= AAxPKDamageEngine___DamageEventNumber then break end
		if ((AAxPKDamageEngine___DamageEventQueue[i] ~= nil) and IsTriggerEnabled(AAxPKDamageEngine___DamageEventQueue[i])) and TriggerEvaluate(AAxPKDamageEngine___DamageEventQueue[i]) then
			TriggerExecute(AAxPKDamageEngine___DamageEventQueue[i])
		end
		i = i + 1
	end
	PKG_DE_AntiRecursion = false
end

function PK_AfterDamageEventTrigActions()
	local i = 0
	while true do
		if i >= AAxPKDamageEngine___AfterDamageEventNumber then break end
		if ((AAxPKDamageEngine___AfterDamageEventQueue[i] ~= nil) and IsTriggerEnabled(AAxPKDamageEngine___AfterDamageEventQueue[i])) and TriggerEvaluate(AAxPKDamageEngine___AfterDamageEventQueue[i]) then
			TriggerExecute(AAxPKDamageEngine___AfterDamageEventQueue[i])
		end
		i = i + 1
	end
end

function InitTrig_Damage_Engine()
	local u = CreateUnit(Player(bj_PLAYER_NEUTRAL_EXTRA), FourCC("uloc"), 0, 0, 0)
	local i = bj_MAX_PLAYERS
	--Create this trigger with UnitIndexEvents in order add and remove units
	--as they are created or removed.
	local t = CreateTrigger()
	TriggerRegisterVariableEvent(t, "PKG_DE_UnitIndexEvent", EQUAL, 1.00)
	TriggerRegisterVariableEvent(t, "PKG_DE_UnitIndexEvent", EQUAL, 2.00)
	TriggerAddCondition(t, Filter(SetupDmgEv))
	t = nil
	--Create trigger for storing all EVENT_UNIT_DAMAGED events.
	CreateDmgEvTrg()
	--Create GUI-friendly trigger for cleaning up after UnitDamageTarget.
	PKG_DE_ClearDamageEvent = CreateTrigger()
	TriggerAddCondition(PKG_DE_ClearDamageEvent, Filter(PreCheckDamagedLifeEvent))
	--Disable SpellDamageAbility for every player.
	while true do
		i = i - 1
		SetPlayerAbilityAvailable(Player(i), PKG_DE_SpellDamageAbility, false)
		if i == 0 then break end
	end
	--Preload abilities.
	UnitAddAbility(u, PKG_DE_DamageBlockingAbility)
	UnitAddAbility(u, PKG_DE_SpellDamageAbility)
	RemoveUnit(u)
	u = nil
end

function PK_DE_Config()
	-- -
	-- This trigger's conditions let you filter out units you don't want detection for.
	-- NOTE: By default, units with Locust will not pass the check.
	-- TIP: The unit is called UDexUnits[UDex] and its custom value is UDex
	-- -
	-- Copy the Cheat Death Ability from Object Editor into your map and set the following variable respectively:
	-- -
	PKG_DE_DamageBlockingAbility = FourCC("pa16")
	-- -
	-- Copy the Detect Spell Damage Ability from Object Editor into your map and set the following variable respectively:
	-- -
	PKG_DE_SpellDamageAbility = FourCC("pa17")
	-- -
	-- You can add extra classifications here if you want to differentiate between your triggered damage
	-- Use DamageTypeExplosive (or any negative value damage type) if you want a unit killed by that damage to explode
	-- -
	PKG_DE_DamageTypeExplosive = -1
	PKG_DE_DamageTypeCriticalStrike = 1
	PKG_DE_DamageTypeHeal = 2
	PKG_DE_DamageTypeReduced = 3
	PKG_DE_DamageTypeBlocked = 4
	-- -
	-- Leave the next Set statement disabled if you modified the Spell Damage Reduction item ability to 1.67 reduction
	-- Otherwise, if you removed that ability from Runed Bracers, you'll need to enable this line:
	-- -
	--set PKG_DE_DmgEvBracers = 'brac'
	-- -
	-- Set the damage multiplication factor (1.00 being unmodified, increasing in damage over 1.00 and at 0 damage with 0.00)
	-- NOTE. With the default values, Runed Bracers is reduces 33%, Elune's Grace reduces 20% and Ethereal increases 67%
	-- -
	PKG_DE_DAMAGE_FACTOR_BRACERS = 0.67
	PKG_DE_DAMAGE_FACTOR_ELUNES = 0.80
	PKG_DE_DAMAGE_FACTOR_ETHEREAL = 1.67
	-- -
	-- Added 25 July 2017 to allow detection of things like Bash or Pulverize or AOE spread
	-- -
	PKG_DE_DamageEventAOE = 1
	PKG_DE_DamageEventLevel = 1
	-- -
	-- Do not enable any of the following lines as they are simply variable declarations to make copying easier
	-- -
end

function PK_DE_DamageEvent(trg)
	local i = 0
	local b = nil
	local re = nil
	local t = nil
	local r = nil
	if trg == nil then
		b = nil
		re = nil
		t = nil
		r = nil
		return
	end
	--
	if AAxPKDamageEngine___DamageEventNumber == 0 then
		PK_DE_Config()
		InitTrig_Damage_Engine()
		PK_DamageEventTrigger = CreateTrigger()
		TriggerRegisterVariableEvent(PK_DamageEventTrigger, "PKG_DE_DamageModifierEvent", EQUAL, 1.00)
		TriggerAddAction(PK_DamageEventTrigger, PK_DamageEventTrigActions)
		--
		i = bj_MAX_PLAYER_SLOTS
		b = Filter(IndexUnit)
		re = CreateRegion()
		t = CreateTrigger()
		r = GetWorldBounds()
		RegionAddRect(re, r)
		TriggerRegisterEnterRegion(t, re, b)
		TriggerClearActions(t)
		TriggerAddAction(t, ClearUnitIndex)
		PKG_DE_UnitIndexerEnabled = true
		while true do
			i = i - 1
			GroupEnumUnitsOfPlayer(bj_lastCreatedGroup, Player(i), b)
			if i == 0 then break end
		end
		RemoveRect(r)
		re = nil
		r = nil
		t = nil
		b = nil
		PKG_DE_UnitIndexEvent = 3.00
		PKG_DE_UnitIndexEvent = 0.00
	end
	AAxPKDamageEngine___DamageEventQueue[AAxPKDamageEngine___DamageEventNumber] = trg
	AAxPKDamageEngine___DamageEventNumber = AAxPKDamageEngine___DamageEventNumber + 1
end

function PK_DE_AfterDamageEvent(trg)
	if trg == nil then
		return
	end
	--
	if AAxPKDamageEngine___AfterDamageEventNumber == 0 then
		PK_AfterDamageEventTrigger = CreateTrigger()
		TriggerRegisterVariableEvent(PK_AfterDamageEventTrigger, "PKG_DE_DamageEvent", EQUAL, 1.00)
		TriggerAddAction(PK_AfterDamageEventTrigger, PK_AfterDamageEventTrigActions)
	end
	AAxPKDamageEngine___AfterDamageEventQueue[AAxPKDamageEngine___AfterDamageEventNumber] = trg
	AAxPKDamageEngine___AfterDamageEventNumber = AAxPKDamageEngine___AfterDamageEventNumber + 1
end

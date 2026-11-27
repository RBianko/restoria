--===========================================================================
-- Trigger: Configuration
--
-- made by Freakazoid and adapted by Juliano
--===========================================================================
function Trig_ConfigurationActions()
	-- Configure the duration and size of the floating texts
	udg_Text_Duration = 2.00
	udg_TextSize_dmg = 7.50
	udg_TextSize_spells = 10.00
	-- -
	-- These are strings to make the floating texts use the matching players colors
	-- Neutral Hostile will be using white
	udg_PlayerColors[1] = "|c00FF0303"
	udg_PlayerColors[2] = "|c000042FF"
	udg_PlayerColors[3] = "|c001CE6B9"
	udg_PlayerColors[4] = "|c00540081"
	udg_PlayerColors[5] = "|c00FFFC01"
	udg_PlayerColors[6] = "|c00fEBA0E"
	udg_PlayerColors[7] = "|c0020C000"
	udg_PlayerColors[8] = "|c00E55BB0"
	udg_PlayerColors[9] = "|c00959697"
	udg_PlayerColors[10] = "|c007EBFF1"
	udg_PlayerColors[11] = "|c00106246"
	udg_PlayerColors[12] = "|c004E2A04"
end

--===========================================================================
function InitTrig_Configuration()
	gg_trg_Configuration = CreateTrigger()
	TriggerAddAction(gg_trg_Configuration, Trig_ConfigurationActions)
end

--===========================================================================
-- Trigger: Damage Event
--===========================================================================
function Trig_Damage_EventActions()
	PKG_DE_DamageEventAmount = PKG_DE_DamageEventAmount * 1.0
end

--===========================================================================
function InitTrig_Damage_Event()
	gg_trg_Damage_Event = CreateTrigger()
	PK_DE_DamageEvent(gg_trg_Damage_Event)
	TriggerAddAction(gg_trg_Damage_Event, Trig_Damage_EventActions)
end

--===========================================================================
-- Trigger: After Damage Event
--===========================================================================
function Trig_After_Damage_EventConditions()
	return PKG_DE_DamageEventAmount > 0.00
end

function Trig_After_Damage_EventActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, PKG_DE_DamageEventTarget)
	SaveStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52, I2S(R2I(PKG_DE_DamageEventAmount)))
	if PKG_DE_StringHash == udg_type_elemental then
		CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), 0.00, 11.00, 60.00, 60.00, 100.00, 0)
		SetTextTagPos(bj_lastCreatedTextTag, GetUnitX(PKG_DE_DamageEventTarget) - 32.00, GetUnitY(PKG_DE_DamageEventTarget), GetRandomReal(-32.00, 10.00))
		SetTextTagVelocityBJ(GetLastCreatedTextTag(), GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
		SetTextTagPermanent(GetLastCreatedTextTag(), false)
		SetTextTagLifespan(GetLastCreatedTextTag(), 2.70)
		SetTextTagFadepoint(GetLastCreatedTextTag(), 1.10)
	else
		if GetOwningPlayer(PKG_DE_DamageEventTarget) == Player(PLAYER_NEUTRAL_AGGRESSIVE) then
			CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), 0.00, udg_TextSize_dmg, 100.00, 30.00, 30.00, 0.00)
		else
			CreateTextTagUnitBJ(LoadStr(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x5F5D2B52), PKG_DE_DamageEventTarget, 0.00, udg_TextSize_dmg, 90.00, 90.00, 90.00, 0.00)
		end
		SetTextTagVelocityBJ(GetLastCreatedTextTag(), 100.00, 90.00)
		SetTextTagPermanent(GetLastCreatedTextTag(), false)
		SetTextTagLifespan(GetLastCreatedTextTag(), udg_Text_Duration)
		SetTextTagFadepoint(GetLastCreatedTextTag(), 0.65)
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_After_Damage_Event()
	gg_trg_After_Damage_Event = CreateTrigger()
	PK_DE_AfterDamageEvent(gg_trg_After_Damage_Event)
	TriggerAddCondition(gg_trg_After_Damage_Event, Condition(Trig_After_Damage_EventConditions))
	TriggerAddAction(gg_trg_After_Damage_Event, Trig_After_Damage_EventActions)
end


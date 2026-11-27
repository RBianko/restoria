--===========================================================================
-- Trigger: Update Hero Level Req
--===========================================================================
function Trig_Update_Hero_Level_ReqConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))
end

function Trig_Update_Hero_Level_ReqActions()
	SetPlayerTechResearchedSwap(FourCC("R000"), GetUnitLevel(GetTriggerUnit()), GetOwningPlayer(GetTriggerUnit()))
end

--===========================================================================
function InitTrig_Update_Hero_Level_Req()
	gg_trg_Update_Hero_Level_Req = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Update_Hero_Level_Req, EVENT_PLAYER_HERO_LEVEL)
	TriggerAddCondition(gg_trg_Update_Hero_Level_Req, Condition(Trig_Update_Hero_Level_ReqConditions))
	TriggerAddAction(gg_trg_Update_Hero_Level_Req, Trig_Update_Hero_Level_ReqActions)
end

--===========================================================================
-- Trigger: Level up spellbook used
--===========================================================================
function Trig_Level_up_spellbook_usedConditions()
	return ((IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and ((GetItemTypeId(GetManipulatedItem()) == FourCC("I02Y")) or (GetItemTypeId(GetManipulatedItem()) == FourCC("I035")))
end

function Trig_Level_up_spellbook_usedActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	if ((((((((((GetUnitTypeId(GetTriggerUnit()) == FourCC("H00J")) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00F"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00H"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00E"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00G"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00L"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00I"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00A"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00B"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00D"))) or (GetUnitTypeId(GetTriggerUnit()) == FourCC("H00C")) then
	else
		DisplayTimedTextToPlayer(GetOwningPlayer(GetTriggerUnit()), 0, 0, 30, "TRIGSTR_5634")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32, 1)
	if GetItemTypeId(GetManipulatedItem()) == FourCC("I035") then
		SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32, 2)
	end
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 0)
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = udg_SaveLoad_AbilityCount
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, udg_SaveLoad_Abilities[bj_forLoopAIndex])
		if GetUnitAbilityLevel(GetTriggerUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9)) == LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32) then
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9))
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) + 1)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) == 0 then
		DisplayTimedTextToPlayer(GetOwningPlayer(GetTriggerUnit()), 0, 0, 30, "TRIGSTR_5635")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	DialogClear(udg_LevelUpSkills_dialog)
	DialogSetMessage(udg_LevelUpSkills_dialog, "Select skill to upgrade - Level " .. I2S(LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB2CB6B32) + 1))
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) - 1
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		DialogAddButtonBJ(udg_LevelUpSkills_dialog, GetAbilityName(LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + GetForLoopIndexA())))
		udg_LevelUpSkills_dialogBtn[bj_forLoopAIndex] = GetLastCreatedButtonBJ()
		udg_LevelUpSkills_list[bj_forLoopAIndex] = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x8022AA29 + bj_forLoopAIndex)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	DialogAddButtonBJ(udg_LevelUpSkills_dialog, "TRIGSTR_5632")
	udg_LevelUpSkills_cancel = GetLastCreatedButtonBJ()
	DialogDisplayBJ(true, udg_LevelUpSkills_dialog, GetOwningPlayer(GetManipulatingUnit()))
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Level_up_spellbook_used()
	gg_trg_Level_up_spellbook_used = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Level_up_spellbook_used, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_Level_up_spellbook_used, Condition(Trig_Level_up_spellbook_usedConditions))
	TriggerAddAction(gg_trg_Level_up_spellbook_used, Trig_Level_up_spellbook_usedActions)
end

--===========================================================================
-- Trigger: Level up skill selected
--===========================================================================
function Trig_Level_up_skill_selectedFunc006001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Level_up_skill_selectedFunc006A()
	IncUnitAbilityLevel(GetEnumUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7), 0xA9CA4AD9))
	DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl", GetEnumUnit(), "origin"))
end

function Trig_Level_up_skill_selectedActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	DialogDisplayBJ(false, udg_LevelUpSkills_dialog, GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_LevelUpSkills_cancel then
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	YDTRIGGER_SET_button(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xED8CDF92, GetClickedButtonBJ())
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, FourCC("A02S"))
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if LoadButtonHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xED8CDF92) == udg_LevelUpSkills_dialogBtn[bj_forLoopAIndex] then
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA9CA4AD9, udg_LevelUpSkills_list[bj_forLoopAIndex])
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Level_up_skill_selectedFunc006001002)), Trig_Level_up_skill_selectedFunc006A)
	DestroyGroup(bj_lastCreatedGroup)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Level_up_skill_selected()
	gg_trg_Level_up_skill_selected = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Level_up_skill_selected, udg_LevelUpSkills_dialog)
	TriggerAddAction(gg_trg_Level_up_skill_selected, Trig_Level_up_skill_selectedActions)
end


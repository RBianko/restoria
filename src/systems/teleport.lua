--But you may use a few functions within the system to your pleasing >:D
-- Trigger: Teleport Init
--===========================================================================
function Trig_Teleport_InitActions()
	DialogClear(udg_TeleportDT[1])
	DialogClear(udg_TeleportDT[2])
	DialogClear(udg_TeleportDT[3])
	DialogClear(udg_TeleportDT[4])
	DialogSetMessage(udg_TeleportDT[1], "TRIGSTR_4390")
	DialogSetMessage(udg_TeleportDT[2], "TRIGSTR_4403")
	DialogSetMessage(udg_TeleportDT[3], "TRIGSTR_4775")
	DialogSetMessage(udg_TeleportDT[4], "TRIGSTR_5499")
	-- The Great Forst
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4391")
	udg_TeleportDbT1[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4392")
	udg_TeleportDbT1[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4395")
	udg_TeleportDbT1[3] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4394")
	udg_TeleportDbT1[4] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4396")
	udg_TeleportDbT1[5] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "TRIGSTR_4393")
	udg_TeleportDbT1[9] = GetLastCreatedButtonBJ()
	-- Middlestone
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_4404")
	udg_TeleportDbT2[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_5446")
	udg_TeleportDbT2[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_5498")
	udg_TeleportDbT2[3] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[2], "TRIGSTR_4405")
	udg_TeleportDbT2[9] = GetLastCreatedButtonBJ()
	-- Load Zone
	DialogAddButtonBJ(udg_TeleportDT[3], "TRIGSTR_4776")
	udg_TeleportDbT3[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], "TRIGSTR_4778")
	udg_TeleportDbT3[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], "TRIGSTR_4777")
	udg_TeleportDbT2[9] = GetLastCreatedButtonBJ()
	-- Ice Hills
	DialogAddButtonBJ(udg_TeleportDT[4], "TRIGSTR_5500")
	udg_TeleportDbT4[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[4], "TRIGSTR_5503")
	udg_TeleportDbT4[9] = GetLastCreatedButtonBJ()
end

--===========================================================================
function InitTrig_Teleport_Init()
	gg_trg_Teleport_Init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Teleport_Init, 0.00)
	TriggerAddAction(gg_trg_Teleport_Init, Trig_Teleport_InitActions)
end

--===========================================================================
-- Trigger: Teleport Great Forest dialog
--===========================================================================
function Trig_Teleport_Great_Forest_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Great_Forest_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[1], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_Great_Forest_dialog()
	gg_trg_Teleport_Great_Forest_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Great_Forest_dialog, gg_rct_TeleportT1)
	TriggerAddCondition(gg_trg_Teleport_Great_Forest_dialog, Condition(Trig_Teleport_Great_Forest_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Great_Forest_dialog, Trig_Teleport_Great_Forest_dialogActions)
end

--===========================================================================
-- Trigger: Teleport Great Forest move
--===========================================================================
function Trig_Teleport_Great_Forest_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t1))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc003Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc003Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc004Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc004Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t3))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc005Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc005Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1t4))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveFunc006Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Great_Forest_moveFunc006Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Great_Forest_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[1], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT1[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc002Func001001002)), Trig_Teleport_Great_Forest_moveFunc002Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[2] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc003Func001001002)), Trig_Teleport_Great_Forest_moveFunc003Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[3] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc004Func001001002)), Trig_Teleport_Great_Forest_moveFunc004Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[4] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc005Func001001002)), Trig_Teleport_Great_Forest_moveFunc005Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT1[5] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Great_Forest_moveFunc006Func001001002)), Trig_Teleport_Great_Forest_moveFunc006Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
end

--===========================================================================
function InitTrig_Teleport_Great_Forest_move()
	gg_trg_Teleport_Great_Forest_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Great_Forest_move, udg_TeleportDT[1])
	TriggerAddAction(gg_trg_Teleport_Great_Forest_move, Trig_Teleport_Great_Forest_moveActions)
end

--===========================================================================
-- Trigger: Teleport Middlestone dialog
--===========================================================================
function Trig_Teleport_Middlestone_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Middlestone_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[2], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_Middlestone_dialog()
	gg_trg_Teleport_Middlestone_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Middlestone_dialog, gg_rct_TeleportT2)
	TriggerAddCondition(gg_trg_Teleport_Middlestone_dialog, Condition(Trig_Teleport_Middlestone_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Middlestone_dialog, Trig_Teleport_Middlestone_dialogActions)
end

--===========================================================================
-- Trigger: Teleport Middlestone move
--===========================================================================
function Trig_Teleport_Middlestone_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Middlestone_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TP_bandits))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Middlestone_moveFunc003Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Middlestone_moveFunc003Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Middlestone_moveFunc004Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Middlestone_moveFunc004Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TP_iceHills))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Middlestone_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[2], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT2[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Middlestone_moveFunc002Func001001002)), Trig_Teleport_Middlestone_moveFunc002Func001A)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT2[2] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Middlestone_moveFunc003Func001001002)), Trig_Teleport_Middlestone_moveFunc003Func001A)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT2[3] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Middlestone_moveFunc004Func001001002)), Trig_Teleport_Middlestone_moveFunc004Func001A)
	end
end

--===========================================================================
function InitTrig_Teleport_Middlestone_move()
	gg_trg_Teleport_Middlestone_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Middlestone_move, udg_TeleportDT[2])
	TriggerAddAction(gg_trg_Teleport_Middlestone_move, Trig_Teleport_Middlestone_moveActions)
end

--===========================================================================
-- Trigger: Teleport Loading dialog
--===========================================================================
function Trig_Teleport_Loading_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Loading_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[3], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_Loading_dialog()
	gg_trg_Teleport_Loading_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_2)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_4)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_3)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_5)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_6)
	TriggerAddCondition(gg_trg_Teleport_Loading_dialog, Condition(Trig_Teleport_Loading_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Loading_dialog, Trig_Teleport_Loading_dialogActions)
end

--===========================================================================
-- Trigger: Teleport Loading move
--===========================================================================
function Trig_Teleport_Loading_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Loading_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT2T1))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Loading_moveFunc003Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_Loading_moveFunc003Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_Loading_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[3], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT3[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Loading_moveFunc002Func001001002)), Trig_Teleport_Loading_moveFunc002Func001A)
		DestroyGroup(bj_lastCreatedGroup)
		SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	end
	if GetClickedButtonBJ() == udg_TeleportDbT3[2] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_Loading_moveFunc003Func001001002)), Trig_Teleport_Loading_moveFunc003Func001A)
		DestroyGroup(bj_lastCreatedGroup)
		SetCameraFieldForPlayer(GetOwningPlayer(GetTriggerUnit()), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	end
end

--===========================================================================
function InitTrig_Teleport_Loading_move()
	gg_trg_Teleport_Loading_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Loading_move, udg_TeleportDT[3])
	TriggerAddAction(gg_trg_Teleport_Loading_move, Trig_Teleport_Loading_moveActions)
end

--===========================================================================
-- Trigger: Teleport IceHills dialog
--===========================================================================
function Trig_Teleport_IceHills_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_IceHills_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[4], GetOwningPlayer(GetEnteringUnit()))
end

--===========================================================================
function InitTrig_Teleport_IceHills_dialog()
	gg_trg_Teleport_IceHills_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_IceHills_dialog, gg_rct_Rect_083)
	TriggerAddCondition(gg_trg_Teleport_IceHills_dialog, Condition(Trig_Teleport_IceHills_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_IceHills_dialog, Trig_Teleport_IceHills_dialogActions)
end

--===========================================================================
-- Trigger: Teleport IceHills move
--===========================================================================
function Trig_Teleport_IceHills_moveFunc002Func001001002()
	return (IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetFilterUnit()) ~= FourCC("U002"))
end

function Trig_Teleport_IceHills_moveFunc002Func001A()
	SetUnitPositionLoc(GetEnumUnit(), GetRectCenter(gg_rct_TeleportT1T2))
	AddSpecialEffectTargetUnitBJ("origin", GetEnumUnit(), "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnumUnit()), GetUnitLoc(GetEnumUnit()), 0.10)
end

function Trig_Teleport_IceHills_moveActions()
	DialogDisplayBJ(false, udg_TeleportDT[4], GetTriggerPlayer())
	if GetClickedButtonBJ() == udg_TeleportDbT4[1] then
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), Condition(Trig_Teleport_IceHills_moveFunc002Func001001002)), Trig_Teleport_IceHills_moveFunc002Func001A)
		DestroyGroup(bj_lastCreatedGroup)
	end
end

--===========================================================================
function InitTrig_Teleport_IceHills_move()
	gg_trg_Teleport_IceHills_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_IceHills_move, udg_TeleportDT[4])
	TriggerAddAction(gg_trg_Teleport_IceHills_move, Trig_Teleport_IceHills_moveActions)
end


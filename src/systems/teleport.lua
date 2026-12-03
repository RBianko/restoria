--But you may use a few functions within the system to your pleasing >:D
function TeleportPlayerHeroes(p, r)
	local x, y = GetRectCenterX(r), GetRectCenterY(r)
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, p, nil)
	ForGroup(g, function()
		local u = GetEnumUnit()
		if IsUnitType(u, UNIT_TYPE_HERO) and GetUnitTypeId(u) ~= FourCC("U002") then
			SetUnitPosition(u, x, y)
			DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl", u, "origin"))
			if GetLocalPlayer() == p then
				PanCameraToTimed(GetUnitX(u), GetUnitY(u), 0.10)
			end
		end
	end)
	DestroyGroup(g)
end

local function teleportByButton(dialog, destinations)
	local p = GetTriggerPlayer()
	DialogDisplay(p, dialog, false)
	local clicked = GetClickedButton()
	for i = 1, #destinations do
		if clicked == destinations[i][1] then
			TeleportPlayerHeroes(p, destinations[i][2])
			return true
		end
	end
	return false
end

-- Trigger: Teleport Init
DEADLY_WAY_BUTTON = WorldZones.townButton("Deadway Camp")
ICY_HILLS_BUTTON = WorldZones.townButton("Icy Hills")
udg_TeleportDbT5 = {}

function Trig_Teleport_InitActions()
	local middlestone = WorldZones.townButton("Middlestone")
	local greatForest = WorldZones.townButton("The Great Forest")
	DialogClear(udg_TeleportDT[1])
	DialogClear(udg_TeleportDT[2])
	DialogClear(udg_TeleportDT[3])
	DialogClear(udg_TeleportDT[4])
	DialogSetMessage(udg_TeleportDT[1], "Great Forest")
	DialogSetMessage(udg_TeleportDT[2], "Middlestone")
	DialogSetMessage(udg_TeleportDT[3], "Teleport to World")
	DialogSetMessage(udg_TeleportDT[4], "Icy Hills")
	-- The Great Forst
	DialogAddButtonBJ(udg_TeleportDT[1], "Wolf Forest (5th level)")
	udg_TeleportDbT1[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Deep Forest (10th level)")
	udg_TeleportDbT1[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Poisonous Lands (15th level)")
	udg_TeleportDbT1[3] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Magic Grove (20th level)")
	udg_TeleportDbT1[4] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], middlestone)
	udg_TeleportDbT1[5] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Cancel")
	udg_TeleportDbT1[9] = GetLastCreatedButtonBJ()
	-- A zone's buttons appear once its gate is open; the dialogs are rebuilt then.
	local bandits, valley = Chain.isOpen("bandit_camps"), Chain.isOpen("frozen_valley")
	local deadlyWay = Chain.isOpen("the_deadly_way") and gg_rct_TP_deadlyWay ~= nil
	local frozenFields = valley and gg_rct_TP_frozen_fields ~= nil
	udg_TeleportDbT2[1], udg_TeleportDbT2[3], udg_TeleportDbT2[4] = nil, nil, nil
	udg_TeleportDbT4[2], udg_TeleportDbT4[3], udg_TeleportDbT5[2] = nil, nil, nil
	-- Middlestone
	if bandits then
		udg_TeleportDbT2[1] = DialogAddButton(udg_TeleportDT[2], "Bandit Camps (30th level)", 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[2], greatForest)
	udg_TeleportDbT2[2] = GetLastCreatedButtonBJ()
	if valley then
		udg_TeleportDbT2[3] = DialogAddButton(udg_TeleportDT[2], ICY_HILLS_BUTTON, 0)
	end
	if deadlyWay then
		udg_TeleportDbT2[4] = DialogAddButton(udg_TeleportDT[2], DEADLY_WAY_BUTTON, 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[2], "Cancel")
	udg_TeleportDbT2[9] = GetLastCreatedButtonBJ()
	-- Load Zone
	DialogAddButtonBJ(udg_TeleportDT[3], greatForest)
	udg_TeleportDbT3[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], middlestone)
	udg_TeleportDbT3[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], "Cancel")
	udg_TeleportDbT3[9] = GetLastCreatedButtonBJ()
	-- Icy Hills
	if frozenFields then
		udg_TeleportDbT4[3] = DialogAddButton(udg_TeleportDT[4], "Frozen Fields (40th level)", 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[4], middlestone)
	udg_TeleportDbT4[1] = GetLastCreatedButtonBJ()
	if deadlyWay then
		udg_TeleportDbT4[2] = DialogAddButton(udg_TeleportDT[4], DEADLY_WAY_BUTTON, 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[4], "Cancel")
	udg_TeleportDbT4[9] = GetLastCreatedButtonBJ()
	-- Deadway Camp
	DialogClear(udg_TeleportDT[5])
	DialogSetMessage(udg_TeleportDT[5], "Deadway Camp")
	udg_TeleportDbT5[1] = DialogAddButton(udg_TeleportDT[5], middlestone, 0)
	if valley then
		udg_TeleportDbT5[2] = DialogAddButton(udg_TeleportDT[5], ICY_HILLS_BUTTON, 0)
	end
	udg_TeleportDbT5[9] = DialogAddButton(udg_TeleportDT[5], "Cancel", 0)
end

function InitTrig_Teleport_Init()
	gg_trg_Teleport_Init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Teleport_Init, 0.00)
	TriggerAddAction(gg_trg_Teleport_Init, Trig_Teleport_InitActions)
end

-- Trigger: Teleport Great Forest dialog
function Trig_Teleport_Great_Forest_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Great_Forest_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[1], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_Great_Forest_dialog()
	gg_trg_Teleport_Great_Forest_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Great_Forest_dialog, gg_rct_TeleportT1)
	TriggerAddCondition(gg_trg_Teleport_Great_Forest_dialog, Condition(Trig_Teleport_Great_Forest_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Great_Forest_dialog, Trig_Teleport_Great_Forest_dialogActions)
end

-- Trigger: Teleport Great Forest move
function Trig_Teleport_Great_Forest_moveActions()
	teleportByButton(udg_TeleportDT[1], {
		{udg_TeleportDbT1[1], gg_rct_TeleportT1t1},
		{udg_TeleportDbT1[2], gg_rct_TeleportT1t2},
		{udg_TeleportDbT1[3], gg_rct_TeleportT1t3},
		{udg_TeleportDbT1[4], gg_rct_TeleportT1t4},
		{udg_TeleportDbT1[5], gg_rct_TeleportT1T2},
	})
end

function InitTrig_Teleport_Great_Forest_move()
	gg_trg_Teleport_Great_Forest_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Great_Forest_move, udg_TeleportDT[1])
	TriggerAddAction(gg_trg_Teleport_Great_Forest_move, Trig_Teleport_Great_Forest_moveActions)
end

-- Trigger: Teleport Middlestone dialog
function Trig_Teleport_Middlestone_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Middlestone_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[2], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_Middlestone_dialog()
	gg_trg_Teleport_Middlestone_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Middlestone_dialog, gg_rct_TeleportT2)
	TriggerAddCondition(gg_trg_Teleport_Middlestone_dialog, Condition(Trig_Teleport_Middlestone_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Middlestone_dialog, Trig_Teleport_Middlestone_dialogActions)
end

-- Trigger: Teleport Middlestone move
function Trig_Teleport_Middlestone_moveActions()
	teleportByButton(udg_TeleportDT[2], {
		{udg_TeleportDbT2[1], gg_rct_TP_bandits},
		{udg_TeleportDbT2[2], gg_rct_TeleportT2T1},
		{udg_TeleportDbT2[3], gg_rct_TP_iceHills},
		{udg_TeleportDbT2[4], gg_rct_TP_deadlyWay},
	})
end

function InitTrig_Teleport_Middlestone_move()
	gg_trg_Teleport_Middlestone_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Middlestone_move, udg_TeleportDT[2])
	TriggerAddAction(gg_trg_Teleport_Middlestone_move, Trig_Teleport_Middlestone_moveActions)
end

-- Trigger: Teleport Loading dialog
function Trig_Teleport_Loading_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Loading_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[3], GetOwningPlayer(GetEnteringUnit()))
end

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

-- Trigger: Teleport Loading move
function Trig_Teleport_Loading_moveActions()
	local moved = teleportByButton(udg_TeleportDT[3], {
		{udg_TeleportDbT3[1], gg_rct_TeleportT2T1},
		{udg_TeleportDbT3[2], gg_rct_TeleportT1T2},
	})
	if moved then
		SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	end
end

function InitTrig_Teleport_Loading_move()
	gg_trg_Teleport_Loading_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Loading_move, udg_TeleportDT[3])
	TriggerAddAction(gg_trg_Teleport_Loading_move, Trig_Teleport_Loading_moveActions)
end

-- Trigger: Teleport IceHills dialog
function Trig_Teleport_IceHills_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_IceHills_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[4], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_IceHills_dialog()
	gg_trg_Teleport_IceHills_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_IceHills_dialog, gg_rct_Rect_083)
	TriggerAddCondition(gg_trg_Teleport_IceHills_dialog, Condition(Trig_Teleport_IceHills_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_IceHills_dialog, Trig_Teleport_IceHills_dialogActions)
end

-- Trigger: Teleport IceHills move
function Trig_Teleport_IceHills_moveActions()
	teleportByButton(udg_TeleportDT[4], {
		{udg_TeleportDbT4[1], gg_rct_TeleportT1T2},
		{udg_TeleportDbT4[2], gg_rct_TP_deadlyWay},
		{udg_TeleportDbT4[3], gg_rct_TP_frozen_fields},
	})
end

function InitTrig_Teleport_IceHills_move()
	gg_trg_Teleport_IceHills_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_IceHills_move, udg_TeleportDT[4])
	TriggerAddAction(gg_trg_Teleport_IceHills_move, Trig_Teleport_IceHills_moveActions)
end

function Trig_Teleport_DeadlyWay_dialogActions()
	if GetEnteringUnit() ~= udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] then
		return
	end
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplay(GetOwningPlayer(GetEnteringUnit()), udg_TeleportDT[5], true)
end

function Trig_Teleport_DeadlyWay_moveActions()
	teleportByButton(udg_TeleportDT[5], {
		{udg_TeleportDbT5[1], gg_rct_TeleportT1T2},
		{udg_TeleportDbT5[2], gg_rct_TP_iceHills},
	})
end

-- Without the zone's rects (provisional placement) the enter trigger is skipped, so boot never depends on them.
function InitTrig_Teleport_DeadlyWay()
	gg_trg_Teleport_DeadlyWay_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_DeadlyWay_move, udg_TeleportDT[5])
	TriggerAddAction(gg_trg_Teleport_DeadlyWay_move, Trig_Teleport_DeadlyWay_moveActions)
	if gg_rct_DeadlyWayTeleport == nil then
		return
	end
	gg_trg_Teleport_DeadlyWay_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_DeadlyWay_dialog, gg_rct_DeadlyWayTeleport)
	TriggerAddAction(gg_trg_Teleport_DeadlyWay_dialog, Trig_Teleport_DeadlyWay_dialogActions)
end
--===========================================================================
-- Trigger: Proff 1 Setup
--===========================================================================
function Trig_Proff_1_SetupActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 0)
	-- --------------------
	-- Berserk
	udg_Proff_takeRect[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = gg_rct________________100
	udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("I001")
	udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H004")
	udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H00B")
	udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A012")
	udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A00V")
	udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A013")
	-- --------------------
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, 1)
	-- --------------------
	-- Shaman
	udg_Proff_takeRect[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = gg_rct________________102
	udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("I002")
	udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H004")
	udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("H00F")
	udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A00T")
	udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A01R")
	udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)] = FourCC("A017")
	-- --------------------
	udg_Proff_count = 2
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Proff_1_Setup()
	gg_trg_Proff_1_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Proff_1_Setup, Trig_Proff_1_SetupActions)
end

--===========================================================================
-- Trigger: Proff 1 Get
--===========================================================================
function Trig_Proff_1_GetConditions()
	return GetHeroLevel(GetEnteringUnit()) >= 10
end

function Trig_Proff_1_GetActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, -1)
	bj_forLoopAIndex = 0
	bj_forLoopAIndexEnd = udg_Proff_count
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if PK_DistanceBetween(GetWidgetX(GetTriggerUnit()), GetWidgetY(GetTriggerUnit()), GetRectCenterX(udg_Proff_takeRect[bj_forLoopAIndex]), GetRectCenterY(udg_Proff_takeRect[bj_forLoopAIndex])) <= 150.00 then
			SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820, bj_forLoopAIndex)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820) == -1 then
		DisplayTimedTextToPlayer(Player(0), 0, 0, 30, "TRIGSTR_5645")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	if (GetUnitTypeId(GetEnteringUnit()) == udg_Proff_unit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]) == true) then
	else
		DisplayTimedTextToPlayer(Player(0), 0, 0, 30, "TRIGSTR_5709")
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x571B6555, GetHeroXP(GetTriggerUnit()))
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), udg_Proff_reqItem[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)]))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		UnitRemoveItemFromSlotSwapped(bj_forLoopAIndex, GetEnteringUnit())
		YDTRIGGER_SET_item(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1769D332 + bj_forLoopAIndex, GetLastRemovedItem())
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	RemoveUnit(GetEnteringUnit())
	bj_lastCreatedUnit = CreateUnitAtLoc(GetOwningPlayer(GetTriggerUnit()), udg_Proff_newUnit[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)], GetUnitLoc(GetTriggerUnit()), GetUnitFacing(GetTriggerUnit()))
	UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill1[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
	UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill2[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
	UnitAddAbility(GetLastCreatedUnit(), udg_Proff_skill3[LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x25DAB820)])
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		UnitAddItem(GetLastCreatedUnit(), LoadItemHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x1769D332 + bj_forLoopAIndex))
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	AddHeroXP(GetLastCreatedUnit(), LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x571B6555), false)
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

--===========================================================================
function InitTrig_Proff_1_Get()
	gg_trg_Proff_1_Get = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff_1_Get, gg_rct________________100)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff_1_Get, gg_rct________________102)
	TriggerAddCondition(gg_trg_Proff_1_Get, Condition(Trig_Proff_1_GetConditions))
	TriggerAddAction(gg_trg_Proff_1_Get, Trig_Proff_1_GetActions)
end

--===========================================================================
-- Trigger: Proff1 Sham
--===========================================================================
function Trig_Proff1_ShamConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I002")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H004"))
end

function Trig_Proff1_ShamActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I002")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00F"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Sham()
	gg_trg_Proff1_Sham = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Sham)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Sham, gg_rct________________102)
	TriggerAddCondition(gg_trg_Proff1_Sham, Condition(Trig_Proff1_ShamConditions))
	TriggerAddAction(gg_trg_Proff1_Sham, Trig_Proff1_ShamActions)
end

--===========================================================================
-- Trigger: Proff1 DarkMag
--===========================================================================
function Trig_Proff1_DarkMagConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I003")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H001"))
end

function Trig_Proff1_DarkMagActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I003")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00J"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_DarkMag()
	gg_trg_Proff1_DarkMag = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_DarkMag)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_DarkMag, gg_rct________________103)
	TriggerAddCondition(gg_trg_Proff1_DarkMag, Condition(Trig_Proff1_DarkMagConditions))
	TriggerAddAction(gg_trg_Proff1_DarkMag, Trig_Proff1_DarkMagActions)
end

--===========================================================================
-- Trigger: Proff1 Knight
--===========================================================================
function Trig_Proff1_KnightConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I004")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H001"))
end

function Trig_Proff1_KnightActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I004")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00A"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Knight()
	gg_trg_Proff1_Knight = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Knight)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Knight, gg_rct________________100)
	TriggerAddCondition(gg_trg_Proff1_Knight, Condition(Trig_Proff1_KnightConditions))
	TriggerAddAction(gg_trg_Proff1_Knight, Trig_Proff1_KnightActions)
end

--===========================================================================
-- Trigger: Proff1 Volshenica
--===========================================================================
function Trig_Proff1_VolshenicaConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00Z")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_VolshenicaActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00Z")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00E"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Volshenica()
	gg_trg_Proff1_Volshenica = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Volshenica)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Volshenica, gg_rct________________104)
	TriggerAddCondition(gg_trg_Proff1_Volshenica, Condition(Trig_Proff1_VolshenicaConditions))
	TriggerAddAction(gg_trg_Proff1_Volshenica, Trig_Proff1_VolshenicaActions)
end

--===========================================================================
-- Trigger: Proff1 Gonec
--===========================================================================
function Trig_Proff1_GonecConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00W")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_GonecActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00W")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00C"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Gonec()
	gg_trg_Proff1_Gonec = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Gonec)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Gonec, gg_rct________________105)
	TriggerAddCondition(gg_trg_Proff1_Gonec, Condition(Trig_Proff1_GonecConditions))
	TriggerAddAction(gg_trg_Proff1_Gonec, Trig_Proff1_GonecActions)
end

--===========================================================================
-- Trigger: Proff1 Archer
--===========================================================================
function Trig_Proff1_ArcherConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00U")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_ArcherActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00U")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00I"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Archer()
	gg_trg_Proff1_Archer = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Archer)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Archer, gg_rct________________106)
	TriggerAddCondition(gg_trg_Proff1_Archer, Condition(Trig_Proff1_ArcherConditions))
	TriggerAddAction(gg_trg_Proff1_Archer, Trig_Proff1_ArcherActions)
end

--===========================================================================
-- Trigger: Proff1 CURSED
--===========================================================================
function Trig_Proff1_CURSEDConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00Y")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H00K"))
end

function Trig_Proff1_CURSEDActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00Y")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00L"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_CURSED()
	gg_trg_Proff1_CURSED = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_CURSED)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_CURSED, gg_rct________________107)
	TriggerAddCondition(gg_trg_Proff1_CURSED, Condition(Trig_Proff1_CURSEDConditions))
	TriggerAddAction(gg_trg_Proff1_CURSED, Trig_Proff1_CURSEDActions)
end

--===========================================================================
-- Trigger: Proff1 BDruid
--===========================================================================
function Trig_Proff1_BDruidConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00X")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H002"))
end

function Trig_Proff1_BDruidActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00X")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00D"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_BDruid()
	gg_trg_Proff1_BDruid = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_BDruid)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_BDruid, gg_rct________________108)
	TriggerAddCondition(gg_trg_Proff1_BDruid, Condition(Trig_Proff1_BDruidConditions))
	TriggerAddAction(gg_trg_Proff1_BDruid, Trig_Proff1_BDruidActions)
end

--===========================================================================
-- Trigger: Proff1 Mage
--===========================================================================
function Trig_Proff1_MageConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H002"))) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00V")) == true)
end

function Trig_Proff1_MageActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00V")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00H"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Mage()
	gg_trg_Proff1_Mage = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Mage)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Mage, gg_rct________________109)
	TriggerAddCondition(gg_trg_Proff1_Mage, Condition(Trig_Proff1_MageConditions))
	TriggerAddAction(gg_trg_Proff1_Mage, Trig_Proff1_MageActions)
end

--===========================================================================
-- Trigger: Proff1 Druid
--===========================================================================
function Trig_Proff1_DruidConditions()
	return ((GetHeroLevel(GetEnteringUnit()) >= 10) and (UnitHasItemOfTypeBJ(GetEnteringUnit(), FourCC("I00S")) == true)) and (GetUnitTypeId(GetEnteringUnit()) == FourCC("H002"))
end

function Trig_Proff1_DruidActions()
	udg_HeroExp = GetHeroXP(GetTriggerUnit())
	RemoveItem(GetItemOfTypeFromUnitBJ(GetEnteringUnit(), FourCC("I00S")))
	UnitRemoveItemFromSlotSwapped(1, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(2, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(3, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(4, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(5, GetEnteringUnit())
	UnitRemoveItemFromSlotSwapped(6, GetEnteringUnit())
	RemoveUnit(GetEnteringUnit())
	CreateNUnitsAtLocFacingLocBJ(1, FourCC("H00G"), GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetTriggerUnit()), GetUnitLoc(GetTriggerUnit()))
	udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))] = GetLastCreatedUnit()
	SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetOwningPlayer(GetTriggerUnit()))
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 100
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		AddHeroXPSwapped(R2I(udg_HeroExp / 100), GetLastCreatedUnit(), false)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	AddSpecialEffectTargetUnitBJ("overhead", GetLastCreatedUnit(), "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl")
	DestroyEffect(bj_lastCreatedEffect)
end

--===========================================================================
function InitTrig_Proff1_Druid()
	gg_trg_Proff1_Druid = CreateTrigger()
	DisableTrigger(gg_trg_Proff1_Druid)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Proff1_Druid, gg_rct________________111)
	TriggerAddCondition(gg_trg_Proff1_Druid, Condition(Trig_Proff1_DruidConditions))
	TriggerAddAction(gg_trg_Proff1_Druid, Trig_Proff1_DruidActions)
end


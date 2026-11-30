-- Trigger: RainInForest
function Trig_RainInForestActions()
	AddWeatherEffectSaveLast(gg_rct_RainInForest2, FourCC("RLlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	AddWeatherEffectSaveLast(gg_rct_RainInForest1, FourCC("RLlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	AddWeatherEffectSaveLast(gg_rct_DruEffect, FourCC("RAlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	SetMapMusicRandomBJ("music")
end

function InitTrig_RainInForest()
	gg_trg_RainInForest = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_RainInForest, 1.00)
	TriggerAddAction(gg_trg_RainInForest, Trig_RainInForestActions)
end

-- Trigger: PustoshWater
function Trig_PustoshWaterActions()
	SetWaterBaseColorBJ(55.00, 85.00, 65.00, 0)
end

function InitTrig_PustoshWater()
	gg_trg_PustoshWater = CreateTrigger()
	TriggerAddAction(gg_trg_PustoshWater, Trig_PustoshWaterActions)
end

-- Trigger: NecromsSpell
function Trig_NecromsSpellFunc006001001002()
	return GetUnitTypeId(GetFilterUnit()) == FourCC("h01M")
end

function Trig_NecromsSpellActions()
	SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
	TriggerSleepAction(GetRandomReal(0.10, 1))
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, Player(PLAYER_NEUTRAL_PASSIVE), Condition(Trig_NecromsSpellFunc006001001002))
	SetUnitAnimation(GroupPickRandomUnit(g), "spell attack")
	DestroyGroup(g)
	DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl", GetRectCenterX(gg_rct________________029), GetRectCenterY(gg_rct________________029)))
	TriggerSleepAction(0.80)
	SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
end

function InitTrig_NecromsSpell()
	gg_trg_NecromsSpell = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_NecromsSpell, 2.10)
	TriggerAddAction(gg_trg_NecromsSpell, Trig_NecromsSpellActions)
end

-- Trigger: TeleporterAnimation
function Trig_TeleporterAnimationActions()
	SetUnitAnimation(gg_unit_h021_0252, "spell attack")
	SetUnitAnimation(gg_unit_h021_0253, "spell attack")
	SetUnitAnimation(gg_unit_h021_0324, "spell attack")
	if gg_unit_h021_0884 ~= nil then
		SetUnitAnimation(gg_unit_h021_0884, "spell attack")
	end
end

function InitTrig_TeleporterAnimation()
	gg_trg_TeleporterAnimation = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_TeleporterAnimation, 1.17)
	TriggerAddAction(gg_trg_TeleporterAnimation, Trig_TeleporterAnimationActions)
end

-- Trigger: PetsStayNear
local function petStayNear(pet, owner, width, height)
	local x = GetRandomReal(GetUnitX(owner) - width * 0.5, GetUnitX(owner) + width * 0.5)
	local y = GetRandomReal(GetUnitY(owner) - height * 0.5, GetUnitY(owner) + height * 0.5)
	IssuePointOrder(pet, "move", x, y)
end

function Trig_PetsStayNearActions()
	petStayNear(gg_unit_nech_0746, gg_unit_n00U_0525, 150.00, 100.00)
	petStayNear(gg_unit_nfro_0524, gg_unit_n00S_0777, 150.00, 150.00)
	petStayNear(gg_unit_ndog_0521, gg_unit_n00Q_0775, 150.00, 150.00)
	petStayNear(gg_unit_nrac_0522, gg_unit_n00R_0776, 100.00, 150.00)
	petStayNear(gg_unit_nrac_0522, gg_unit_h02I_0246, 100.00, 150.00)
end

function InitTrig_PetsStayNear()
	gg_trg_PetsStayNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetsStayNear, 15.00)
	TriggerAddAction(gg_trg_PetsStayNear, Trig_PetsStayNearActions)
end

-- Trigger: SaveLoad Horse
function Trig_SaveLoad_HorseActions()
	SetUnitColor(gg_unit_h02J_0161, PLAYER_COLOR_RED)
	SetUnitColor(gg_unit_h02J_0254, PLAYER_COLOR_BLUE)
	SetUnitColor(gg_unit_h02J_0272, PLAYER_COLOR_CYAN)
	SetUnitColor(gg_unit_h02J_0462, PLAYER_COLOR_PURPLE)
	SetUnitColor(gg_unit_h02J_0750, PLAYER_COLOR_YELLOW)
	SetUnitColor(gg_unit_h02J_0753, PLAYER_COLOR_ORANGE)
	SetUnitColor(gg_unit_h02J_0759, PLAYER_COLOR_GREEN)
end

function InitTrig_SaveLoad_Horse()
	gg_trg_SaveLoad_Horse = CreateTrigger()
	TriggerAddAction(gg_trg_SaveLoad_Horse, Trig_SaveLoad_HorseActions)
end

-- Trigger: DundeonCircles
function Trig_DundeonCirclesActions()
	SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_GREEN)
	SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_GREEN)
end

function InitTrig_DundeonCircles()
	gg_trg_DundeonCircles = CreateTrigger()
	TriggerAddAction(gg_trg_DundeonCircles, Trig_DundeonCirclesActions)
end

--***************************************************************************
--*
--*  Main Initialization
--*
--***************************************************************************
--===========================================================================
function main()
	SetCameraBounds(-29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), -30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), -29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), -30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM))
	SetDayNightModels("Environment\\DNC\\DNCLordaeron\\DNCLordaeronTerrain\\DNCLordaeronTerrain.mdl", "Environment\\DNC\\DNCLordaeron\\DNCLordaeronUnit\\DNCLordaeronUnit.mdl")
	SetTerrainFogEx(0, 1550.0, 4250.0, 0.600, 0.824, 0.882, 0.824)
	SetWaterBaseColor(255, 255, 255, 255)
	NewSoundEnvironment("Default")
	SetAmbientDaySound("VillageDay")
	SetAmbientNightSound("VillageNight")
	SetMapMusic("Music", true, 0)
	CreateRegions()
	CreateAllDestructables()
	CreateAllItems()
	CreateAllUnits()
	InitBlizzard()
	ExecuteFunc("jasshelper__initstructs2429794140")
	ExecuteFunc("Ascii__onInit")
	ExecuteFunc("ItemRecipe__init")
	ExecuteFunc("TimerUtils__init")
	ExecuteFunc("YDTriggerSaveLoadSystem___Init")
	ExecuteFunc("PK_MapInit")
	InitGlobals()
	InitAtkDebugCommand()
	InitCustomTriggers()
	RunInitializationTriggers()
end


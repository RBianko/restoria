--***************************************************************************
--*
--*  Map Configuration
--*
--***************************************************************************
function config()
	SetMapName("TRIGSTR_000")
	SetMapDescription("TRIGSTR_4980")
	SetPlayers(9)
	SetTeams(9)
	SetGamePlacement(MAP_PLACEMENT_TEAMS_TOGETHER)
	DefineStartLocation(0, 28352.0, 28288.0)
	DefineStartLocation(1, 28352.0, 28288.0)
	DefineStartLocation(2, 28352.0, 28288.0)
	DefineStartLocation(3, 28352.0, 28288.0)
	DefineStartLocation(4, 28352.0, 28288.0)
	DefineStartLocation(5, 28352.0, 28288.0)
	DefineStartLocation(6, 28352.0, 28288.0)
	DefineStartLocation(7, 28352.0, 28288.0)
	DefineStartLocation(8, 28352.0, 28288.0)
	-- Player setup
	InitCustomPlayerSlots()
	InitCustomTeams()
	InitAllyPriorities()
end

--===========================================================================
-- Trigger: Respmob start
--===========================================================================
function Trig_Respmob_startActions()
	-- Время (в секундах), в течении которого воскрешается моб 0 уровня
	udg_Respmob_time = 25.00
	-- Время (в секундах), прибавляемое ко времени воскрешения моба за каждый его уровень
	udg_Respmob_time_level = 0.10
	-- Список игроков, мобы которых будут возрождаться
	ConditionalTriggerExecute(gg_trg_Respmob_start_resp_pleer)
	-- Список игроков, на глазах которых мобы не могут возрождаться
	ConditionalTriggerExecute(gg_trg_Respmob_start_game_pleer)
	-- Способность, которая не даёт юниту возможность возрождаться
	udg_Respmob_dont_spell = FourCC("ANcl")
	-- Нижеуказанное значение отвечает за частоту перепроверок информации о юнитах
	-- Высокое значение приводит к редкой проверке того, готов ли юнит к возрождению
	-- Но низкое значение требует больше внимания и чаще заставляет обдумывать иногда ненужные периоды
	-- Мы рекомендуем значения от 1.5 до 6.0 -))
	-- Если размер вашей карты большой и точность воскрешения юнита не так важна то используйте более высокое значение
	udg_Respmob_chastota = 5.00
	-- И некоторый код, логику которого знать не так важно ;-)
	ConditionalTriggerExecute(gg_trg_Respmob_avtostart)
	TriggerRegisterTimerEventPeriodic(gg_trg_Respmob_gametime, udg_Respmob_chastota)
	EnableTrigger(gg_trg_Respmob_dead)
end

--===========================================================================
function InitTrig_Respmob_start()
	gg_trg_Respmob_start = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start, Trig_Respmob_startActions)
end

--===========================================================================
-- Trigger: Respmob start resp pleer
--
-- Respmob_pleer_resp_int - количество игроков, юниты которых будут возрождаться
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
--===========================================================================
function Trig_Respmob_start_resp_pleerActions()
	-- Добавляем в список нейтрально-враждебного
	if true then
		udg_Respmob_pleer_resp_int = udg_Respmob_pleer_resp_int + 1
		udg_Respmob_pleer_resp[udg_Respmob_pleer_resp_int] = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	end
end

--===========================================================================
function InitTrig_Respmob_start_resp_pleer()
	gg_trg_Respmob_start_resp_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_resp_pleer, Trig_Respmob_start_resp_pleerActions)
end

--===========================================================================
-- Trigger: Respmob start game pleer
--
-- Respmob_pleer_game_int - количество игроков, юниты которых не должны видеть воскрешение юнитов
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
--===========================================================================
function Trig_Respmob_start_game_pleerFunc001Func001A()
	if GetPlayerController(GetEnumPlayer()) == MAP_CONTROL_USER then
		udg_Respmob_pleer_game_int = udg_Respmob_pleer_game_int + 1
		udg_Respmob_pleer_game[udg_Respmob_pleer_game_int] = GetEnumPlayer()
	end
end

function Trig_Respmob_start_game_pleerActions()
	if true then
		ForForce(YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER), Trig_Respmob_start_game_pleerFunc001Func001A)
	end
end

--===========================================================================
function InitTrig_Respmob_start_game_pleer()
	gg_trg_Respmob_start_game_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_game_pleer, Trig_Respmob_start_game_pleerActions)
end

--===========================================================================
-- Trigger: Respmob avtostart
--
-- Выберается каждый юнит из юнитов игроков, юниты которых способны на возрождение.
-- Если юнит не является владельцем способности, не позволяющей ему возрождаться - создаётся новый тип возрождаемого юнита а целочисленное значение выбранного юнита принимает роль индексации на его ячейку в системе.
--===========================================================================
function Trig_Respmob_avtostartFunc002Func001A()
	if ((((((((((((((((GetUnitTypeId(GetEnumUnit()) ~= FourCC("n004")) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00G"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00E"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n008"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00I"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00N"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00Y"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00W"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00X"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("e002"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n010"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n00Z"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n011"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n012"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n013"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n014"))) and (GetUnitTypeId(GetEnumUnit()) ~= FourCC("n015")) then
		udg_Respmob_avto_unit_int = udg_Respmob_avto_unit_int + 1
		SetUnitUserData(GetEnumUnit(), udg_Respmob_avto_unit_int)
		udg_Respmob_baza_angle[udg_Respmob_avto_unit_int] = GetUnitFacing(GetEnumUnit())
		udg_Respmob_baza_location[udg_Respmob_avto_unit_int] = GetUnitLoc(GetEnumUnit())
		udg_Respmob_baza_pleer[udg_Respmob_avto_unit_int] = GetOwningPlayer(GetEnumUnit())
		udg_Respmob_baza_timelife[udg_Respmob_avto_unit_int] = udg_Respmob_time + (I2R(GetUnitLevel(GetEnumUnit())) * udg_Respmob_time_level)
		udg_Respmob_baza_timer_life[udg_Respmob_avto_unit_int] = 0.00
		udg_Respmob_baza_type[udg_Respmob_avto_unit_int] = GetUnitTypeId(GetEnumUnit())
		udg_Respmob_baza_unit[udg_Respmob_avto_unit_int] = GetEnumUnit()
	end
end

function Trig_Respmob_avtostartActions()
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_pleer_game_int then break end
		ForceAddPlayerSimple(udg_Respmob_pleer_game[udg_Respmob_A], udg_Respmob_pleer_game_group)
		udg_Respmob_A = udg_Respmob_A + 1
	end
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_pleer_resp_int then break end
		ForGroupBJ(YDWEGetUnitsOfPlayerMatchingNull(udg_Respmob_pleer_resp[udg_Respmob_A], nil), Trig_Respmob_avtostartFunc002Func001A)
		udg_Respmob_A = udg_Respmob_A + 1
	end
end

--===========================================================================
function InitTrig_Respmob_avtostart()
	gg_trg_Respmob_avtostart = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_avtostart, Trig_Respmob_avtostartActions)
end

--===========================================================================
-- Trigger: Respmob units life
--===========================================================================
function Trig_Respmob_units_lifeFunc002Func001Func002A()
	if IsLocationVisibleToPlayer(udg_Respmob_baza_location[udg_Respmob_A], GetEnumPlayer()) == true then
		udg_Respmob_boolen_life = false
	end
end

function Trig_Respmob_units_lifeActions()
	udg_Respmob_trigger_boolean = true
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_avto_unit_int then break end
		if (udg_Respmob_baza_timer_life[udg_Respmob_A] > 0.00) and (udg_Respmob_gametime >= udg_Respmob_baza_timer_life[udg_Respmob_A]) then
			udg_Respmob_boolen_life = true
			ForForce(udg_Respmob_pleer_game_group, Trig_Respmob_units_lifeFunc002Func001Func002A)
			if udg_Respmob_boolen_life == true then
				ConditionalTriggerExecute(gg_trg_Respmob_life)
			end
			TriggerSleepAction(0.10)
		end
		udg_Respmob_A = udg_Respmob_A + 1
	end
	udg_Respmob_trigger_boolean = false
end

--===========================================================================
function InitTrig_Respmob_units_life()
	gg_trg_Respmob_units_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_units_life, Trig_Respmob_units_lifeActions)
end

--===========================================================================
-- Trigger: Respmob dead
--===========================================================================
function Trig_Respmob_deadConditions()
	return GetUnitUserData(GetDyingUnit()) > 0
end

function Trig_Respmob_deadActions()
	udg_Respmob_baza_timer_life[GetUnitUserData(GetDyingUnit())] = udg_Respmob_gametime + udg_Respmob_baza_timelife[GetUnitUserData(GetDyingUnit())]
end

--===========================================================================
function InitTrig_Respmob_dead()
	gg_trg_Respmob_dead = CreateTrigger()
	DisableTrigger(gg_trg_Respmob_dead)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respmob_dead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respmob_dead, Condition(Trig_Respmob_deadConditions))
	TriggerAddAction(gg_trg_Respmob_dead, Trig_Respmob_deadActions)
end

--===========================================================================
-- Trigger: Respmob life
--===========================================================================
function Trig_Respmob_lifeActions()
	RemoveUnit(udg_Respmob_baza_unit[udg_Respmob_A])
	CreateNUnitsAtLoc(1, udg_Respmob_baza_type[udg_Respmob_A], udg_Respmob_baza_pleer[udg_Respmob_A], udg_Respmob_baza_location[udg_Respmob_A], udg_Respmob_baza_angle[udg_Respmob_A])
	udg_Respmob_baza_unit[udg_Respmob_A] = GetLastCreatedUnit()
	SetUnitUserData(GetLastCreatedUnit(), udg_Respmob_A)
	udg_Respmob_baza_timer_life[udg_Respmob_A] = 0.00
end

--===========================================================================
function InitTrig_Respmob_life()
	gg_trg_Respmob_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_life, Trig_Respmob_lifeActions)
end

--===========================================================================
-- Trigger: Respmob gametime
--===========================================================================
function Trig_Respmob_gametimeActions()
	udg_Respmob_gametime = udg_Respmob_gametime + udg_Respmob_chastota
	if udg_Respmob_trigger_boolean == false then
		ConditionalTriggerExecute(gg_trg_Respmob_units_life)
	end
end

--===========================================================================
function InitTrig_Respmob_gametime()
	gg_trg_Respmob_gametime = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_gametime, Trig_Respmob_gametimeActions)
end

--===========================================================================
-- Trigger: Resb RB Lisener
--===========================================================================
function Trig_Resb_RB_LisenerActions()
	if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[1] then
		StartTimerBJ(CreateTimer(), false, 240.00)
		udg_RB_Resp_Timer[1] = GetLastCreatedTimerBJ()
	end
	if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[2] then
		StartTimerBJ(CreateTimer(), false, 240.00)
		udg_RB_Resp_Timer[2] = GetLastCreatedTimerBJ()
	end
	if GetUnitTypeId(GetDyingUnit()) == udg_IDB_Boss[3] then
		StartTimerBJ(CreateTimer(), false, 240.00)
		udg_RB_Resp_Timer[3] = GetLastCreatedTimerBJ()
	end
end

--===========================================================================
function InitTrig_Resb_RB_Lisener()
	gg_trg_Resb_RB_Lisener = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Resb_RB_Lisener, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Resb_RB_Lisener, Trig_Resb_RB_LisenerActions)
end

--===========================================================================
-- Trigger: Resp Wolfern
--===========================================================================
function Trig_Resp_WolfernActions()
	DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned:" .. (" " .. (udg_IDB_BossName[1] .. " |cffffcc00!|r")))
	CreateNUnitsAtLoc(1, udg_IDB_Boss[1], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_020), 90.00)
end

--===========================================================================
function InitTrig_Resp_Wolfern()
	gg_trg_Resp_Wolfern = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_Resp_Wolfern, udg_RB_Resp_Timer[1])
	TriggerAddAction(gg_trg_Resp_Wolfern, Trig_Resp_WolfernActions)
end

--===========================================================================
-- Trigger: Resp Bernaoz
--===========================================================================
function Trig_Resp_BernaozActions()
	DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned:" .. (" " .. (udg_IDB_BossName[2] .. " |cffffcc00!|r")))
	CreateNUnitsAtLoc(1, udg_IDB_Boss[2], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_039), 45.00)
end

--===========================================================================
function InitTrig_Resp_Bernaoz()
	gg_trg_Resp_Bernaoz = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_Resp_Bernaoz, udg_RB_Resp_Timer[2])
	TriggerAddAction(gg_trg_Resp_Bernaoz, Trig_Resp_BernaozActions)
end

--===========================================================================
-- Trigger: Resp Tarozulag
--===========================================================================
function Trig_Resp_TarozulagActions()
	DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned:" .. (" " .. (udg_IDB_BossName[3] .. " |cffffcc00!|r")))
	CreateNUnitsAtLoc(1, udg_IDB_Boss[3], Player(PLAYER_NEUTRAL_AGGRESSIVE), GetRectCenter(gg_rct_Rect_040), 290.00)
end

--===========================================================================
function InitTrig_Resp_Tarozulag()
	gg_trg_Resp_Tarozulag = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_Resp_Tarozulag, udg_RB_Resp_Timer[3])
	TriggerAddAction(gg_trg_Resp_Tarozulag, Trig_Resp_TarozulagActions)
end


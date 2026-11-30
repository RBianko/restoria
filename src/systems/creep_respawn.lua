-- Unit custom value belongs to UnitDex; respawn slots are kept here, keyed by unit.
CreepRespawnSlot = {}
CreepRespawn = {}

do
	local noSlot = {}

	function CreepRespawn.exclude(code)
		noSlot[FourCC(code)] = true
	end

	function CreepRespawn.excluded(typeId)
		return noSlot[typeId] == true
	end

	-- Bosses, boss adds and chests never get a slot of their own.
	for _, code in ipairs({"n004", "n00G", "n00E", "n008", "n00I", "n00N", "n00Y", "n00W", "n00X", "e002", "n010", "n00Z", "n011", "n012", "n013", "n014", "n015", "n000", "ndqp", "nsw3", "nfov", "n5G0"}) do
		CreepRespawn.exclude(code)
	end

	-- A creep chain helper (spawned by a creep's death, e.g. a bone pile): no slot of its own, no XP, no gold, no drop row.
	function CreepRespawn.helper(code)
		CreepRespawn.exclude(code)
		ExpGold.exclude(code)
		for i = 1, #((Drops and Drops.creeps) or {}) do
			assert(Drops.creeps[i].unit ~= code, "CreepRespawn.helper: " .. code .. " has a Drops row")
		end
	end

	function CreepRespawn.slotOf(unit)
		return CreepRespawnSlot[unit]
	end

	function CreepRespawn.died(unit, now)
		local slot = CreepRespawnSlot[unit]
		if slot ~= nil then
			udg_Respmob_baza_timer_life[slot] = now + udg_Respmob_baza_timelife[slot]
		end
		return slot
	end

	-- The slot follows a scripted chain (creep -> helper -> risen unit); its timer runs only once the last link is dead.
	function CreepRespawn.handOff(from, to)
		local slot = CreepRespawnSlot[from]
		if slot == nil or to == nil or CreepRespawnSlot[to] ~= nil then
			return nil
		end
		CreepRespawnSlot[from] = nil
		CreepRespawnSlot[to] = slot
		udg_Respmob_baza_unit[slot] = to
		udg_Respmob_baza_timer_life[slot] = 0.00
		Difficulty.removeCreep(from)
		Difficulty.addCreep(to)
		return slot
	end
end

-- Trigger: Respmob start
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

function InitTrig_Respmob_start()
	gg_trg_Respmob_start = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start, Trig_Respmob_startActions)
end

-- Trigger: Respmob start resp pleer
--
-- Respmob_pleer_resp_int - количество игроков, юниты которых будут возрождаться
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
function Trig_Respmob_start_resp_pleerActions()
	-- Добавляем в список нейтрально-враждебного
	if true then
		udg_Respmob_pleer_resp_int = udg_Respmob_pleer_resp_int + 1
		udg_Respmob_pleer_resp[udg_Respmob_pleer_resp_int] = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	end
end

function InitTrig_Respmob_start_resp_pleer()
	gg_trg_Respmob_start_resp_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_resp_pleer, Trig_Respmob_start_resp_pleerActions)
end

-- Trigger: Respmob start game pleer
--
-- Respmob_pleer_game_int - количество игроков, юниты которых не должны видеть воскрешение юнитов
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
function Trig_Respmob_start_game_pleerActions()
	for i = 0, bj_MAX_PLAYER_SLOTS - 1 do
		if GetPlayerController(Player(i)) == MAP_CONTROL_USER then
			udg_Respmob_pleer_game_int = udg_Respmob_pleer_game_int + 1
			udg_Respmob_pleer_game[udg_Respmob_pleer_game_int] = Player(i)
		end
	end
end

function InitTrig_Respmob_start_game_pleer()
	gg_trg_Respmob_start_game_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_game_pleer, Trig_Respmob_start_game_pleerActions)
end

-- Trigger: Respmob avtostart
--
-- Выберается каждый юнит из юнитов игроков, юниты которых способны на возрождение.
-- Если юнит не является владельцем способности, не позволяющей ему возрождаться - создаётся новый тип возрождаемого юнита а целочисленное значение выбранного юнита принимает роль индексации на его ячейку в системе.
function Trig_Respmob_avtostartFunc002Func001A()
	if not CreepRespawn.excluded(GetUnitTypeId(GetEnumUnit())) then
		udg_Respmob_avto_unit_int = udg_Respmob_avto_unit_int + 1
		CreepRespawnSlot[GetEnumUnit()] = udg_Respmob_avto_unit_int
		udg_Respmob_baza_angle[udg_Respmob_avto_unit_int] = GetUnitFacing(GetEnumUnit())
		udg_Respmob_baza_location[udg_Respmob_avto_unit_int] = GetUnitLoc(GetEnumUnit())
		udg_Respmob_baza_pleer[udg_Respmob_avto_unit_int] = GetOwningPlayer(GetEnumUnit())
		udg_Respmob_baza_timelife[udg_Respmob_avto_unit_int] = udg_Respmob_time + (I2R(GetUnitLevel(GetEnumUnit())) * udg_Respmob_time_level)
		udg_Respmob_baza_timer_life[udg_Respmob_avto_unit_int] = 0.00
		udg_Respmob_baza_type[udg_Respmob_avto_unit_int] = GetUnitTypeId(GetEnumUnit())
		udg_Respmob_baza_unit[udg_Respmob_avto_unit_int] = GetEnumUnit()
		Difficulty.addCreep(GetEnumUnit())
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
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, udg_Respmob_pleer_resp[udg_Respmob_A], nil)
		ForGroup(g, Trig_Respmob_avtostartFunc002Func001A)
		DestroyGroup(g)
		udg_Respmob_A = udg_Respmob_A + 1
	end
end

function InitTrig_Respmob_avtostart()
	gg_trg_Respmob_avtostart = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_avtostart, Trig_Respmob_avtostartActions)
end

-- Trigger: Respmob units life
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

function InitTrig_Respmob_units_life()
	gg_trg_Respmob_units_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_units_life, Trig_Respmob_units_lifeActions)
end

-- Trigger: Respmob dead
function Trig_Respmob_deadConditions()
	return CreepRespawnSlot[GetDyingUnit()] ~= nil
end

function Trig_Respmob_deadActions()
	CreepRespawn.died(GetDyingUnit(), udg_Respmob_gametime)
end

function InitTrig_Respmob_dead()
	gg_trg_Respmob_dead = CreateTrigger()
	DisableTrigger(gg_trg_Respmob_dead)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respmob_dead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respmob_dead, Condition(Trig_Respmob_deadConditions))
	TriggerAddAction(gg_trg_Respmob_dead, Trig_Respmob_deadActions)
end

-- Trigger: Respmob life
function Trig_Respmob_lifeActions()
	CreepRespawnSlot[udg_Respmob_baza_unit[udg_Respmob_A]] = nil
	Difficulty.removeCreep(udg_Respmob_baza_unit[udg_Respmob_A])
	RemoveUnit(udg_Respmob_baza_unit[udg_Respmob_A])
	CreateNUnitsAtLoc(1, udg_Respmob_baza_type[udg_Respmob_A], udg_Respmob_baza_pleer[udg_Respmob_A], udg_Respmob_baza_location[udg_Respmob_A], udg_Respmob_baza_angle[udg_Respmob_A])
	udg_Respmob_baza_unit[udg_Respmob_A] = GetLastCreatedUnit()
	CreepRespawnSlot[GetLastCreatedUnit()] = udg_Respmob_A
	Difficulty.addCreep(GetLastCreatedUnit())
	udg_Respmob_baza_timer_life[udg_Respmob_A] = 0.00
end

function InitTrig_Respmob_life()
	gg_trg_Respmob_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_life, Trig_Respmob_lifeActions)
end

-- Trigger: Respmob gametime
function Trig_Respmob_gametimeActions()
	udg_Respmob_gametime = udg_Respmob_gametime + udg_Respmob_chastota
	if udg_Respmob_trigger_boolean == false then
		ConditionalTriggerExecute(gg_trg_Respmob_units_life)
	end
end

function InitTrig_Respmob_gametime()
	gg_trg_Respmob_gametime = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_gametime, Trig_Respmob_gametimeActions)
end

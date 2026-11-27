PK_LocalPlayer = nil
PK_TestCommandsUnit = {}
PK_TestCommandsControl = __jarray(false)
PK_TestCommandsFog = {}
PK_TestCommandsFogState = __jarray(false)
Trg_PK_TestCommands = nil

function PK_AfterStart()
	local t = GetExpiredTimer()
	PK_LocalPlayer = GetLocalPlayer()
	PauseTimer(t)
	DestroyTimer(t)
	t = nil
end

function PK_MapInit()
	local t = CreateTimer()
	local i = 0
	local i2 = 0
	local u = nil
	local idx = __jarray(0) -- jass: integer array
	local trig = nil
	-- Установка мин и макс значений
	-- Первый индекс = бонусы
	-- Второй индекс 0 = мин 1 = макс 2 = Множитель. 3 = Сколько можно отнять (множитель).
	-- Armor
	s__PK_CSS_MinMax[(0 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(0 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(0 * 4) + 2] = 23
	s__PK_CSS_MinMax[(0 * 4) + 3] = 22
	-- Attack Speed
	s__PK_CSS_MinMax[(1 * 4) + 0] = 8192
	s__PK_CSS_MinMax[(1 * 4) + 1] = 8192
	s__PK_CSS_MinMax[(1 * 4) + 2] = 13
	s__PK_CSS_MinMax[(1 * 4) + 3] = 12
	-- Damage
	s__PK_CSS_MinMax[(2 * 4) + 0] = 1073741824
	s__PK_CSS_MinMax[(2 * 4) + 1] = 1073741824
	s__PK_CSS_MinMax[(2 * 4) + 2] = 30
	s__PK_CSS_MinMax[(2 * 4) + 3] = 29
	-- Agility
	s__PK_CSS_MinMax[(3 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(3 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(3 * 4) + 2] = 23
	s__PK_CSS_MinMax[(3 * 4) + 3] = 18
	-- Intelligence
	s__PK_CSS_MinMax[(4 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(4 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(4 * 4) + 2] = 23
	s__PK_CSS_MinMax[(4 * 4) + 3] = 18
	-- Strength
	s__PK_CSS_MinMax[(5 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(5 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(5 * 4) + 2] = 23
	s__PK_CSS_MinMax[(5 * 4) + 3] = 18
	-- Health Regen
	s__PK_CSS_MinMax[(6 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(6 * 4) + 1] = 33554432
	s__PK_CSS_MinMax[(6 * 4) + 2] = 25
	s__PK_CSS_MinMax[(6 * 4) + 3] = 22
	-- Mana Regen
	s__PK_CSS_MinMax[(7 * 4) + 0] = 4194304
	s__PK_CSS_MinMax[(7 * 4) + 1] = 4194304
	s__PK_CSS_MinMax[(7 * 4) + 2] = 22
	s__PK_CSS_MinMax[(7 * 4) + 3] = 21
	-- Health Bonus
	s__PK_CSS_MinMax[(8 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(8 * 4) + 1] = 67108864
	s__PK_CSS_MinMax[(8 * 4) + 2] = 26
	s__PK_CSS_MinMax[(8 * 4) + 3] = 22
	-- Mana Bonus
	s__PK_CSS_MinMax[(9 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(9 * 4) + 1] = 67108864
	s__PK_CSS_MinMax[(9 * 4) + 2] = 26
	s__PK_CSS_MinMax[(9 * 4) + 3] = 22
	-- Sight Range
	s__PK_CSS_MinMax[(10 * 4) + 0] = 8192
	s__PK_CSS_MinMax[(10 * 4) + 1] = 8192
	s__PK_CSS_MinMax[(10 * 4) + 2] = 13
	s__PK_CSS_MinMax[(10 * 4) + 3] = 12
	i = 0
	while true do
		if i > 30 then break end
		if i < 10 then
			idx[i] = i
		elseif (i > 9) and (i < 35) then
			idx[i] = (97 - 48) + (i - 10)
		elseif (i > 34) and (i < 60) then
			idx[i] = (65 - 48) + (i - 35)
		end
		i = i + 1
	end
	i = 0
	while true do
		if i > 30 then break end
		if i < 27 then
			PK_CSS_AbilitiesList[(i + 8) + (30 * 8)] = FourCC("ZxE0") + idx[i]
			PK_CSS_AbilitiesList[(i + 9) + (30 * 9)] = FourCC("ZxD0") + idx[i]
		end
		if i < 26 then
			PK_CSS_AbilitiesList[(i + 6) + (30 * 6)] = FourCC("ZxJ0") + idx[i]
		end
		if i < 24 then
			PK_CSS_AbilitiesList[(i + 0) + (30 * 0)] = FourCC("ZxA0") + idx[i]
			PK_CSS_AbilitiesList[(i + 3) + (30 * 3)] = FourCC("ZxG0") + idx[i]
			PK_CSS_AbilitiesList[(i + 4) + (30 * 4)] = FourCC("ZxH0") + idx[i]
			PK_CSS_AbilitiesList[(i + 5) + (30 * 5)] = FourCC("ZxF0") + idx[i]
		end
		if i < 23 then
			PK_CSS_AbilitiesList[(i + 7) + (30 * 7)] = FourCC("ZxK0") + idx[i]
		end
		if i < 14 then
			--print("положил в массив " + I2S(i + 1 + (_PK_CSS_MaxBonusMult * 1)) + " абилку " + GetObjectName(_PK_CSS_AbilId_AttackSpeed + idx[i]))
			PK_CSS_AbilitiesList[(i + 1) + (30 * 1)] = FourCC("ZxI0") + idx[i]
			PK_CSS_AbilitiesList[(i + 10) + (30 * 10)] = FourCC("ZxC0") + idx[i]
		end
		-- (30) 1073741824 
		PK_CSS_AbilitiesList[(i + 2) + (30 * 2)] = FourCC("ZxB0") + idx[i]
		--print("В массиве под номером: " + I2S(i + (_PK_CSS_MaxBonusMult * 10) + 1) + " Абилка " + GetObjectName(PK_CSS_AbilitiesList[i + (_PK_CSS_MaxBonusMult * 10) + 1]) )
		i = i + 1
	end
	i = 0
	i2 = 1
	while true do
		if i > 30 then break end
		PK_CSS_Power[i] = i2
		i2 = i2 * 2
		i = i + 1
	end
	u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hfoo"), 0, 0, 0.00)
	i = 0
	while true do
		if i > 30 then break end
		UnitAddAbility(u, FourCC("ZxE0") + idx[i])
		UnitAddAbility(u, FourCC("ZxD0") + idx[i])
		UnitAddAbility(u, FourCC("ZxJ0") + idx[i])
		UnitAddAbility(u, FourCC("ZxA0") + idx[i])
		UnitAddAbility(u, FourCC("ZxG0") + idx[i])
		UnitAddAbility(u, FourCC("ZxH0") + idx[i])
		UnitAddAbility(u, FourCC("ZxF0") + idx[i])
		UnitAddAbility(u, FourCC("ZxK0") + idx[i])
		UnitAddAbility(u, FourCC("ZxI0") + idx[i])
		UnitAddAbility(u, FourCC("ZxC0") + idx[i])
		UnitAddAbility(u, FourCC("ZxB0") + idx[i])
		i = i + 1
	end
	RemoveUnit(u)
	--print("SSSS")
	if DEV_MODE then
		Trg_PK_TestCommands = CreateTrigger()
		i = 0
		while true do
			if i > bj_MAX_PLAYERS then break end
			if (GetPlayerController(Player(i)) == MAP_CONTROL_USER) and (GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING) then
				TriggerRegisterPlayerUnitEvent(Trg_PK_TestCommands, Player(i), EVENT_PLAYER_UNIT_SELECTED, nil)
				TriggerRegisterPlayerChatEvent(Trg_PK_TestCommands, Player(i), "", false)
				PK_TestCommandsFog[i] = CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, bj_mapInitialPlayableArea, true, false)
				FogModifierStart(PK_TestCommandsFog[i])
				PK_TestCommandsFogState[i] = true
				PK_TestCommandsUnit[i] = nil
				PK_TestCommandsControl[i] = false
			end
			i = i + 1
		end
		TriggerAddAction(Trg_PK_TestCommands, PK_TestCommandsActivate)
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ff00[Test commands activated]|r |cffffcc00Dont forget turn off before map release.|r\n|cffffcc00You can see list of commands by|r|cff00ff00 -testlist |r|cff00ffff1/2/3/etc|r")
	end
	TimerStart(t, 0, false, PK_AfterStart)
	t = nil
	u = nil
end

function PK_CreateHandles()
	PK_CV = InitHashtable()
	PK_Stable = InitHashtable()
end

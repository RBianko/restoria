
-- Trigger: Players multiboard init
--===========================================================================
function Trig_Players_multiboard_initActions()
	CreateMultiboardBJ(4, udg_PlayersCount, "TRIGSTR_4853")
	udg_MultiboardPlayers = GetLastCreatedMultiboard()
	udg_MultiboardIndex = 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard(), 1, udg_MultiboardIndex, 9.00)
			YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard(), 2, udg_MultiboardIndex, 7.00)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 1, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 2, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 3, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 4, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, udg_PlayerColor[GetForLoopIndexA()] .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
			udg_MultiboardIndex = udg_MultiboardIndex + 1
		else
			if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT then
				YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, "|cff999999" .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
				udg_MultiboardIndex = udg_MultiboardIndex + 1
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	MultiboardDisplayBJ(true, GetLastCreatedMultiboard())
end

--===========================================================================
function InitTrig_Players_multiboard_init()
	gg_trg_Players_multiboard_init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Players_multiboard_init, 1.00)
	TriggerAddAction(gg_trg_Players_multiboard_init, Trig_Players_multiboard_initActions)
end

--===========================================================================
-- Trigger: Players multiboard update
--===========================================================================
function Trig_Players_multiboard_updateActions()
	udg_MultiboardIndex = 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 2, udg_MultiboardIndex, GetHeroProperName(udg_HeroPlayer[GetForLoopIndexA()]))
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 3, udg_MultiboardIndex, "Lvl: |cffffcc00" .. I2S(GetUnitLevel(udg_HeroPlayer[GetForLoopIndexA()])))
			udg_HeroItemLevel[GetForLoopIndexA()] = 0
			bj_forLoopBIndex = 1
			bj_forLoopBIndexEnd = 6
			while true do
				if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
				udg_HeroItemLevel[GetForLoopIndexA()] = udg_HeroItemLevel[GetForLoopIndexA()] + R2I(GetItemLifeBJ(UnitItemInSlotBJ(udg_HeroPlayer[GetForLoopIndexA()], GetForLoopIndexB())))
				bj_forLoopBIndex = bj_forLoopBIndex + 1
			end
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 4, udg_MultiboardIndex, "GS: |cffffcc00" .. I2S(udg_HeroItemLevel[GetForLoopIndexA()]))
			udg_MultiboardIndex = udg_MultiboardIndex + 1
		else
			if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT then
				YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, "|cff999999" .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
				udg_MultiboardIndex = udg_MultiboardIndex + 1
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_Players_multiboard_update()
	gg_trg_Players_multiboard_update = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Players_multiboard_update, 3.00)
	TriggerAddAction(gg_trg_Players_multiboard_update, Trig_Players_multiboard_updateActions)
end


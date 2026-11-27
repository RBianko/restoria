--===========================================================================
-- Trigger: Difficulty Init
--===========================================================================
function Trig_Difficulty_InitActions()
	UnitAddAbilityBJ(FourCC("A04F"), gg_unit_nina_0795)
	UnitAddAbilityBJ(FourCC("A04V"), gg_unit_nina_0795)
	ConditionalTriggerExecute(gg_trg_Difficulty_Set)
end

--===========================================================================
function InitTrig_Difficulty_Init()
	gg_trg_Difficulty_Init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Difficulty_Init, 1.00)
	TriggerAddAction(gg_trg_Difficulty_Init, Trig_Difficulty_InitActions)
end

--===========================================================================
-- Trigger: Difficulty Loop
--===========================================================================
function Trig_Difficulty_LoopActions()
	ConditionalTriggerExecute(gg_trg_Difficulty_Set)
end

--===========================================================================
function InitTrig_Difficulty_Loop()
	gg_trg_Difficulty_Loop = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Difficulty_Loop, 60.00)
	TriggerAddAction(gg_trg_Difficulty_Loop, Trig_Difficulty_LoopActions)
end

--===========================================================================
-- Trigger: Difficulty Set
--===========================================================================
function Trig_Difficulty_SetActions()
	udg_PlayersCount = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_PlayersCount = udg_PlayersCount + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	SetUnitAbilityLevelSwapped(FourCC("A04F"), gg_unit_nina_0795, udg_PlayersCount)
	SetUnitAbilityLevelSwapped(FourCC("A04V"), gg_unit_nina_0795, udg_PlayersCount)
end

--===========================================================================
function InitTrig_Difficulty_Set()
	gg_trg_Difficulty_Set = CreateTrigger()
	TriggerAddAction(gg_trg_Difficulty_Set, Trig_Difficulty_SetActions)
end


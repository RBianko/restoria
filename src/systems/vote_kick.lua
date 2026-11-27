--===========================================================================
-- Trigger: VKSetup
--===========================================================================
function Trig_VKSetupActions()
	-- PASTE PLUGINS ON ME!
	-- Set False to turn off the Votekick System
	udg_VKCheck = true
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick Session Time
	-- The duration allowing players to kick the "victim"
	-- Standard: 45
	udg_VKSetup[0] = 60
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick Text Time
	-- The time the text should display on the screen
	-- Standard: 15
	udg_VKSetup[1] = 15
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick All / Allies / Enemies
	-- Allows you kick players depending on force
	-- 0 : You can kick everyone
	-- 1 : You can kick allies only
	-- 2 or greater : You can kick enemies only
	-- Standard: 0
	udg_VKSetup[2] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Show Timer Window
	-- Show the countdown of the "Votekick Session Time"
	-- 0 : Don't show Timer Window
	-- 1 or greater : Show Timer Window
	-- Standard: 1
	udg_VKSetup[3] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Show Messages
	-- This can enable / disable all text displayed by the system
	-- 0 : Disable Messages
	-- 1 or greater : Enable Messages
	-- Standard: 1
	udg_VKSetup[4] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Kick Requirements
	-- "Yes Votes" has to be higher then or equal to "No Votes" + "Kick Requirements" to preform the kick
	-- Example 1 : Kick Requirements = 1 | Yes = 2 | No = 1 | Kick = YES
	-- Example 2 : Kick Requirements = 2 | Yes = 2 | No = 1 | Kick = NO
	-- Example 3 : Kick Requirements = 1 | Yes = 2 | No = 2 | Kick = NO
	-- Example 4 : Kick Requirements = 5 | Yes = 4 | No = 0 | Kick = NO
	-- Standard: 1
	udg_VKSetup[5] = 6
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Secret Voting / Multiboard
	-- 0 : Multiboard will not be displayed; Amount of votes will not be revealed before the end of the votekick session
	-- 1 or greater : Multiboard will be displayed; Amount of votes will be revealed trough the votekick session
	-- Standard: 1
	udg_VKSetup[6] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Force Kick
	-- The Player #Number that can force / instant kick other players, without checking the conditions
	-- Example 1 : Force Kick = 1 | Player 1 can preform Force Kick
	-- Example 2 : Force Kick = 11 | Player 11 can preform Force Kick
	-- Example 3 : Force Kick = 0 | Nobody can preform Force Kick
	-- Standard: 0
	udg_VKSetup[7] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Abort / Stop / Cancel
	-- The Player #Number that can use the -stop / -abort / -cancel commands to abort the current votekick session
	-- Example 1 : Abort / Stop / Cancel = 1 | Player 1 can preform votekick Aborts
	-- Example 2 : Abort / Stop / Cancel = 11 | Player 11 can preform votekick Aborts
	-- Example 3 : Abort / Stop / Cancel = 0 | Nobody can preform votekick Aborts
	-- Standard: 1 (Player #1)
	udg_VKSetup[8] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Anonymous Voting
	-- 0 : The votes will only be revealed to players that can read your text message
	-- 1 or greater : The votes will be revealed to everyone
	-- Standard: 1
	udg_VKSetup[9] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Playing Players
	-- The number of players starting from 1 to chosen number that can be kicked
	-- Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
	-- Max Limit: 12
	-- Standard: 8 (8 Players)
	udg_VKSetup[10] = 7
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Unkickable Players
	-- Allow you to make player # 1-9 unkickable
	-- Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
	-- Max Length: 9
	-- Standard: 1458 (Player #1, Player #4, Player #5 and Player #8)
	udg_VKSetup[11] = 89
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Kicked Players Units
	-- 0 : Keep all units owned by kicked players
	-- 1 or greater : Remove all units owned by kicked players
	-- Standard: 1
	udg_VKSetup[12] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Other Commands
	-- This displays a message that the entered command was invaild
	-- 0 : Does not display the error message
	-- 1 or greater : Display the error message
	-- NOTE: If you have other commands starting on "-" set this to "0"
	-- Standard: 1
	udg_VKSetup[13] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Player Votes
	-- The amount of votes every player can use during each votekick session
	-- Standard: 1
	udg_VKSetup[14] = 1
	-- Colors
	-- Every player got 10 custom strings you can use to kick them
	-- From 10-19 is for player 1 (Red) | From 20-29 is for player 2 (Blue)...
	-- All strings are allowed for use, not just colors
	udg_VKColors[10] = "red"
	udg_VKColors[20] = "blue"
	udg_VKColors[21] = "aqua"
	udg_VKColors[30] = "teal"
	udg_VKColors[40] = "purple"
	udg_VKColors[41] = "violet"
	udg_VKColors[50] = "yellow"
	udg_VKColors[60] = "orange"
	udg_VKColors[70] = "green"
	udg_VKColors[71] = "lime"
	udg_VKColors[80] = "pink"
	udg_VKColors[90] = "gray"
	udg_VKColors[91] = "grey"
	udg_VKColors[100] = "light blue"
	udg_VKColors[101] = "lightblue"
	udg_VKColors[102] = "lb"
	udg_VKColors[110] = "dark green"
	udg_VKColors[111] = "darkgreen"
	udg_VKColors[112] = "dg"
	udg_VKColors[120] = "brown"
end

--===========================================================================
function InitTrig_VKSetup()
	gg_trg_VKSetup = CreateTrigger()
	TriggerAddAction(gg_trg_VKSetup, Trig_VKSetupActions)
end

--===========================================================================
-- Trigger: VKRefresh
--===========================================================================
function Trig_VKRefreshActions()
	udg_VKSetup[5] = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_VKSetup[5] = udg_VKSetup[5] + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

--===========================================================================
function InitTrig_VKRefresh()
	gg_trg_VKRefresh = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_VKRefresh, 60.00)
	TriggerAddAction(gg_trg_VKRefresh, Trig_VKRefreshActions)
end

--===========================================================================
-- Trigger: VKCommands
--===========================================================================
function Trig_VKCommandsActions()
	-- PASTE PLUGINS ON ME!
	if (udg_VKCheck == true) and (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick ") then
		bj_forLoopBIndex = GetConvertedPlayerId(GetTriggerPlayer()) * 10
		bj_forLoopBIndexEnd = (GetConvertedPlayerId(GetTriggerPlayer()) * 10) + 9
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			if ((SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetConvertedPlayerId(GetTriggerPlayer()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(GetTriggerPlayer()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()]) then
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3865")
					DestroyForce(udg_TempForce)
				end
				return
			else
				bj_forLoopAIndex = 1
				bj_forLoopAIndexEnd = udg_VKSetup[10]
				while true do
					if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
					if udg_VKSetup[7] == GetConvertedPlayerId(GetTriggerPlayer()) then
						bj_forLoopBIndex = GetForLoopIndexA() * 10
						bj_forLoopBIndexEnd = (GetForLoopIndexA() * 10) + 9
						while true do
							if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
							if (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (((SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()])) then
								CustomDefeatBJ(ConvertedPlayer(GetForLoopIndexA()), "TRIGSTR_3861")
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) .. " |cffffff00has been kicked.|r"))
									DestroyForce(udg_TempForce)
								end
								return
							else
								if GetForLoopIndexA() == udg_VKSetup[10] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3860")
										DestroyForce(udg_TempForce)
									end
									return
								end
							end
							bj_forLoopBIndex = bj_forLoopBIndex + 1
						end
					else
						if udg_VKSetup[2] == 0 then
							udg_VKAble = true
						else
							if udg_VKSetup[2] == 1 then
								udg_VKAble = IsPlayerAlly(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
							else
								udg_VKAble = IsPlayerEnemy(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
							end
						end
						bj_forLoopBIndex = GetForLoopIndexA() * 10
						bj_forLoopBIndexEnd = (GetForLoopIndexA() * 10) + 9
						while true do
							if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
							if (((((((((((udg_VKAble == true) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 1, 1)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 2, 2)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 3, 3)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 4, 4)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 5, 5)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 6, 6)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 7, 7)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 8, 8)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 9, 9)))) and (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING)) and (((SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA())) or (SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()])) then
								udg_VKCheck = false
								udg_VKPlayers[0] = GetTriggerPlayer()
								udg_VKPlayers[1] = ConvertedPlayer(GetForLoopIndexA())
								udg_VKVotes[0] = udg_VKSetup[14]
								udg_VKVotes[1] = 0
								udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKSetup[14]
								udg_VKVoted[GetForLoopIndexA()] = udg_VKSetup[14] + 1
								if udg_VKSetup[6] >= 1 then
									CreateMultiboardBJ(1, 2, "Kick player: " .. GetPlayerName(udg_VKPlayers[1]))
									udg_VKMultiboard = GetLastCreatedMultiboard()
									-- Row 1
									YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard, 1, 1, true, false)
									YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 1, "TRIGSTR_3863")
									-- Row 2
									YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard, 1, 2, true, false)
									YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 2, "TRIGSTR_3864")
								end
								StartTimerBJ(udg_VKTime, false, I2R(udg_VKSetup[0]))
								udg_VKTime = GetLastCreatedTimerBJ()
								if udg_VKSetup[3] >= 1 then
									CreateTimerDialogBJ(udg_VKTime, "Kick " .. (GetPlayerName(udg_VKPlayers[1]) .. ":"))
									udg_VKTimeWindow = GetLastCreatedTimerDialogBJ()
								end
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. (" |cffffff00has started a kick session on player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. "."))))
									DestroyForce(udg_TempForce)
								end
								return
							else
								if GetForLoopIndexA() == udg_VKSetup[10] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3862")
										DestroyForce(udg_TempForce)
									end
									return
								end
							end
							bj_forLoopBIndex = bj_forLoopBIndex + 1
						end
					end
					bj_forLoopAIndex = bj_forLoopAIndex + 1
				end
			end
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
	else
		if (GetPlayerName(GetTriggerPlayer()) == "ORPGamer") and (((SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop") or (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort")) or (SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel")) then
			PauseTimerBJ(true, udg_VKTime)
			if udg_VKSetup[3] >= 1 then
				DestroyTimerDialog(udg_VKTimeWindow)
			end
			if udg_VKSetup[6] >= 1 then
				DestroyMultiboard(udg_VKMultiboard)
			end
			udg_VKCheck = true
			if udg_VKSetup[4] >= 1 then
				udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
				DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3873")
				DestroyForce(udg_TempForce)
			end
			return
		else
			if ((SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop") or (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort")) or (SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel") then
				if GetTriggerPlayer() == ConvertedPlayer(udg_VKSetup[8]) then
					if udg_VKSetup[4] >= 1 then
						udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
						DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3867")
						DestroyForce(udg_TempForce)
					end
				else
					if udg_VKSetup[4] >= 1 then
						udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
						DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3866")
						DestroyForce(udg_TempForce)
					end
				end
				return
			else
				if ((udg_VKCheck == false) and (SubStringBJ(GetEventPlayerChatString(), 2, 4) == "yes")) and (udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14]) then
					udg_VKVotes[0] = udg_VKVotes[0] + 1
					udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1
					if udg_VKSetup[6] >= 1 then
						CreateMultiboardBJ(1, 1, "|cff00ff00Yes|r: " .. I2S(udg_VKVotes[0]))
					end
					if udg_VKSetup[4] >= 1 then
						if udg_VKSetup[9] >= 1 then
							udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
							DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. " |cffffff00has voted:|r |cff00ff00Yes|r"))
							DestroyForce(udg_TempForce)
						else
							udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
							DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3872")
							DestroyForce(udg_TempForce)
						end
					end
					return
				else
					if ((udg_VKCheck == false) and (SubStringBJ(GetEventPlayerChatString(), 2, 3) == "no")) and (udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14]) then
						udg_VKVotes[1] = udg_VKVotes[1] + 1
						udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1
						if udg_VKSetup[6] >= 1 then
							CreateMultiboardBJ(1, 2, "|cffff0000No|r: " .. I2S(udg_VKVotes[1]))
						end
						if udg_VKSetup[4] >= 1 then
							if udg_VKSetup[9] >= 1 then
								udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
								DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. " |cffffff00has voted:|r |cffff0000No|r"))
								DestroyForce(udg_TempForce)
							else
								udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
								DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3871")
								DestroyForce(udg_TempForce)
							end
						end
						return
					else
						if (SubStringBJ(GetEventPlayerChatString(), 2, 4) == "yes") or (SubStringBJ(GetEventPlayerChatString(), 2, 3) == "no") then
							if udg_VKCheck == false then
								if udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] == udg_VKSetup[14] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3869")
										DestroyForce(udg_TempForce)
									end
								else
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3868")
										DestroyForce(udg_TempForce)
									end
								end
							else
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3870")
									DestroyForce(udg_TempForce)
								end
							end
							return
						end
					end
				end
			end
		end
	end
	if ((udg_VKSetup[4] >= 1) and (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick ")) and (udg_VKCheck == false) then
		udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
		DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3875")
		DestroyForce(udg_TempForce)
	else
		if (udg_VKSetup[4] >= 1) and (udg_VKSetup[13] >= 1) then
			udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "TRIGSTR_3874")
			DestroyForce(udg_TempForce)
		end
	end
end

--===========================================================================
function InitTrig_VKCommands()
	gg_trg_VKCommands = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(6), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(7), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(8), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(9), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(10), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(11), "-", false)
	TriggerAddAction(gg_trg_VKCommands, Trig_VKCommandsActions)
end

--===========================================================================
-- Trigger: VKEndKick
--===========================================================================
function Trig_VKEndKickFunc004Func004Func002002()
	RemoveUnit(GetEnumUnit())
end

function Trig_VKEndKickActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 12
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_VKVoted[GetForLoopIndexA()] = 0
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if udg_VKSetup[3] >= 1 then
		DestroyTimerDialog(udg_VKTimeWindow)
	end
	if udg_VKSetup[6] >= 1 then
		DestroyMultiboard(udg_VKMultiboard)
	end
	if udg_VKVotes[0] == (udg_VKSetup[5] - 1) then
		CustomDefeatBJ(udg_VKPlayers[1], "TRIGSTR_3876")
		if udg_VKSetup[12] >= 1 then
			udg_TempGroup = YDWEGetUnitsOfPlayerMatchingNull(udg_VKPlayers[1], nil)
			ForGroupBJ(udg_TempGroup, Trig_VKEndKickFunc004Func004Func002002)
			DestroyGroup(udg_TempGroup)
		end
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. " |cffffff00has been kicked.|r"))
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cff00ff00Yes|r: " .. ((I2S(udg_VKVotes[0]) .. " | ") .. ("|cffff0000No|r: " .. (I2S(udg_VKVotes[1]) .. (" + " .. I2S(udg_VKSetup[5]))))))
			DestroyForce(udg_TempForce)
		end
	else
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. " |cffffff00was not kicked.|r"))
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cff00ff00Yes|r: " .. ((I2S(udg_VKVotes[0]) .. " | ") .. ("|cffff0000No|r: " .. (I2S(udg_VKVotes[1]) .. (" + " .. I2S(udg_VKSetup[5]))))))
			DestroyForce(udg_TempForce)
		end
	end
	udg_VKCheck = true
end

--===========================================================================
function InitTrig_VKEndKick()
	gg_trg_VKEndKick = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_VKEndKick, udg_VKTime)
	TriggerAddAction(gg_trg_VKEndKick, Trig_VKEndKickActions)
end


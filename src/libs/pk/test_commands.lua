Ascii__Ints = __jarray(0)
Ascii__Chars = __jarray("")

function AAxPKTestCommands___Char2Ascii(s)
	local i = Ascii__Ints[R2I(StringHash(s) / 0x1F0748) + 0x3EA]
	if (i == 47) and (s == "\\") then
		i = 92
	elseif ((i >= 65) and (i <= 90)) and (s ~= Ascii__Chars[i]) then
		i = i + 32
	end
	return i
end

function AAxPKTestCommands___String2Id(s)
	local result = 0
	local i = 0
	while true do
		result = (result * 256) + AAxPKTestCommands___Char2Ascii(SubString(s, i, i + 1))
		i = i + 1
		if i == 4 then break end
	end
	return result
end

function Ascii__onInit()
	Ascii__Ints[931] = 8
	Ascii__Ints[1075] = 9
	Ascii__Ints[1586] = 10
	Ascii__Ints[1340] = 12
	Ascii__Ints[412] = 13
	Ascii__Ints[198] = 32
	Ascii__Ints[1979] = 33
	Ascii__Ints[1313] = 34
	Ascii__Ints[1003] = 35
	Ascii__Ints[1264] = 36
	Ascii__Ints[983] = 37
	Ascii__Ints[1277] = 38
	Ascii__Ints[306] = 39
	Ascii__Ints[904] = 40
	Ascii__Ints[934] = 41
	Ascii__Ints[917] = 42
	Ascii__Ints[1972] = 43
	Ascii__Ints[1380] = 44
	Ascii__Ints[1985] = 45
	Ascii__Ints[869] = 46
	Ascii__Ints[1906] = 47
	Ascii__Ints[883] = 48
	Ascii__Ints[1558] = 49
	Ascii__Ints[684] = 50
	Ascii__Ints[582] = 51
	Ascii__Ints[668] = 52
	Ascii__Ints[538] = 53
	Ascii__Ints[672] = 54
	Ascii__Ints[1173] = 55
	Ascii__Ints[71] = 56
	Ascii__Ints[277] = 57
	Ascii__Ints[89] = 58
	Ascii__Ints[1141] = 59
	Ascii__Ints[39] = 60
	Ascii__Ints[1171] = 61
	Ascii__Ints[51] = 62
	Ascii__Ints[305] = 0
	Ascii__Ints[0] = 64
	Ascii__Ints[222] = 65
	Ascii__Ints[178] = 66
	Ascii__Ints[236] = 67
	Ascii__Ints[184] = 68
	Ascii__Ints[1295] = 69
	Ascii__Ints[1390] = 70
	Ascii__Ints[1276] = 71
	Ascii__Ints[203] = 72
	Ascii__Ints[1314] = 73
	Ascii__Ints[209] = 74
	Ascii__Ints[1315] = 75
	Ascii__Ints[170] = 76
	Ascii__Ints[1357] = 77
	Ascii__Ints[1343] = 78
	Ascii__Ints[1397] = 79
	Ascii__Ints[1420] = 80
	Ascii__Ints[1419] = 81
	Ascii__Ints[1396] = 82
	Ascii__Ints[1374] = 83
	Ascii__Ints[1407] = 84
	Ascii__Ints[499] = 85
	Ascii__Ints[1465] = 86
	Ascii__Ints[736] = 87
	Ascii__Ints[289] = 88
	Ascii__Ints[986] = 89
	Ascii__Ints[38] = 90
	Ascii__Ints[1230] = 91
	Ascii__Ints[1636] = 93
	Ascii__Ints[1416] = 94
	Ascii__Ints[1917] = 95
	Ascii__Ints[217] = 96
	Ascii__Ints[833] = 123
	Ascii__Ints[1219] = 124
	Ascii__Ints[553] = 125
	Ascii__Ints[58] = 126
	Ascii__Chars[0] = "?"
	Ascii__Chars[8] = "\\b"
	Ascii__Chars[9] = "\t"
	Ascii__Chars[10] = "\n"
	Ascii__Chars[12] = "\\f"
	Ascii__Chars[13] = "\r"
	Ascii__Chars[32] = " "
	Ascii__Chars[33] = "!"
	Ascii__Chars[34] = "\"//"
	Ascii__Chars[35] = "#"
	Ascii__Chars[36] = "$"
	Ascii__Chars[37] = "%"
	Ascii__Chars[38] = "&"
	Ascii__Chars[39] = "'"
	Ascii__Chars[40] = "("
	Ascii__Chars[41] = ")"
	Ascii__Chars[42] = "*"
	Ascii__Chars[43] = "+"
	Ascii__Chars[44] = ","
	Ascii__Chars[45] = "-"
	Ascii__Chars[46] = "."
	Ascii__Chars[47] = "/"
	Ascii__Chars[48] = "0"
	Ascii__Chars[49] = "1"
	Ascii__Chars[50] = "2"
	Ascii__Chars[51] = "3"
	Ascii__Chars[52] = "4"
	Ascii__Chars[53] = "5"
	Ascii__Chars[54] = "6"
	Ascii__Chars[55] = "7"
	Ascii__Chars[56] = "8"
	Ascii__Chars[57] = "9"
	Ascii__Chars[58] = ":"
	Ascii__Chars[59] = ";"
	Ascii__Chars[60] = "<"
	Ascii__Chars[61] = "="
	Ascii__Chars[62] = ">"
	Ascii__Chars[63] = "?"
	Ascii__Chars[64] = "@"
	Ascii__Chars[65] = "A"
	Ascii__Chars[66] = "B"
	Ascii__Chars[67] = "C"
	Ascii__Chars[68] = "D"
	Ascii__Chars[69] = "E"
	Ascii__Chars[70] = "F"
	Ascii__Chars[71] = "G"
	Ascii__Chars[72] = "H"
	Ascii__Chars[73] = "I"
	Ascii__Chars[74] = "J"
	Ascii__Chars[75] = "K"
	Ascii__Chars[76] = "L"
	Ascii__Chars[77] = "M"
	Ascii__Chars[78] = "N"
	Ascii__Chars[79] = "O"
	Ascii__Chars[80] = "P"
	Ascii__Chars[81] = "Q"
	Ascii__Chars[82] = "R"
	Ascii__Chars[83] = "S"
	Ascii__Chars[84] = "T"
	Ascii__Chars[85] = "U"
	Ascii__Chars[86] = "V"
	Ascii__Chars[87] = "W"
	Ascii__Chars[88] = "X"
	Ascii__Chars[89] = "Y"
	Ascii__Chars[90] = "Z"
	Ascii__Chars[91] = "["
	Ascii__Chars[92] = "\\"
	Ascii__Chars[93] = "]"
	Ascii__Chars[94] = "^"
	Ascii__Chars[95] = "_"
	Ascii__Chars[96] = "`"
	Ascii__Chars[97] = "a"
	Ascii__Chars[98] = "b"
	Ascii__Chars[99] = "c"
	Ascii__Chars[100] = "d"
	Ascii__Chars[101] = "e"
	Ascii__Chars[102] = "f"
	Ascii__Chars[103] = "g"
	Ascii__Chars[104] = "h"
	Ascii__Chars[105] = "i"
	Ascii__Chars[106] = "j"
	Ascii__Chars[107] = "k"
	Ascii__Chars[108] = "l"
	Ascii__Chars[109] = "m"
	Ascii__Chars[110] = "n"
	Ascii__Chars[111] = "o"
	Ascii__Chars[112] = "p"
	Ascii__Chars[113] = "q"
	Ascii__Chars[114] = "r"
	Ascii__Chars[115] = "s"
	Ascii__Chars[116] = "t"
	Ascii__Chars[117] = "u"
	Ascii__Chars[118] = "v"
	Ascii__Chars[119] = "w"
	Ascii__Chars[120] = "x"
	Ascii__Chars[121] = "y"
	Ascii__Chars[122] = "z"
	Ascii__Chars[123] = "{"
	Ascii__Chars[124] = "|"
	Ascii__Chars[125] = "}"
	Ascii__Chars[126] = "~"
end

function PK_TestCommandsActivate()
	local s = GetEventPlayerChatString()
	local p = GetTriggerPlayer()
	local pid = GetPlayerId(p)
	local len = StringLength(s)
	local i = 0
	local lvl = 0
	if GetTriggerEventId() == EVENT_PLAYER_UNIT_SELECTED then
		PK_TestCommandsUnit[pid] = GetTriggerUnit()
	else
		-- Control
		if s == "-c" then
			if not PK_TestCommandsControl[pid] then
				PK_TestCommandsControl[pid] = true
			else
				PK_TestCommandsControl[pid] = false
			end
			i = 0
			while true do
				if i > bj_MAX_PLAYERS then break end
				if i ~= GetPlayerId(p) then
					SetPlayerAlliance(Player(i), p, ALLIANCE_SHARED_CONTROL, PK_TestCommandsControl[pid])
				end
				i = i + 1
			end
			-- Owner
		elseif SubString(s, 0, 3) == "-ow" then
			i = IMaxBJ(S2I(SubString(s, 3, len)), 1)
			SetUnitOwner(PK_TestCommandsUnit[pid], Player(i - 1), true)
			-- Animation
		elseif SubString(s, 0, 3) == "-an" then
			SetUnitAnimationByIndex(PK_TestCommandsUnit[pid], S2I(SubString(s, 4, len)))
			-- Level
		elseif SubString(s, 0, 3) == "-ls" then
			i = S2I(SubString(s, 4, len))
			lvl = GetUnitLevel(PK_TestCommandsUnit[pid])
			if i > lvl then
				SetHeroLevel(PK_TestCommandsUnit[pid], i, true)
			elseif i < lvl then
				UnitStripHeroLevel(PK_TestCommandsUnit[pid], lvl - i)
			end
			-- Refresh Full/Only Skills
		elseif s == "-r" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_LIFE, 1000000000.00)
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_MANA, 1000000000.00)
			UnitResetCooldown(PK_TestCommandsUnit[pid])
		elseif s == "-rs" then
			UnitResetCooldown(PK_TestCommandsUnit[pid])
			-- HP/MP
		elseif SubString(s, 0, 3) == "-hp" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_LIFE, S2R(SubString(s, 4, len)))
		elseif SubString(s, 0, 3) == "-mp" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_MANA, S2R(SubString(s, 4, len)))
			-- Invunerable/Vunerable
		elseif s == "-invul" then
			SetUnitInvulnerable(PK_TestCommandsUnit[pid], true)
		elseif s == "-vul" then
			SetUnitInvulnerable(PK_TestCommandsUnit[pid], false)
			-- Pause/Unpause
		elseif s == "-p" then
			PauseUnit(PK_TestCommandsUnit[pid], true)
		elseif s == "-up" then
			PauseUnit(PK_TestCommandsUnit[pid], false)
			-- Gold/Lumber
		elseif SubString(s, 0, 3) == "-g " then
			SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, S2I(SubString(s, 3, len)))
		elseif SubString(s, 0, 3) == "-l " then
			SetPlayerState(p, PLAYER_STATE_RESOURCE_LUMBER, S2I(SubString(s, 3, len)))
			-- Str/Agi/Int
		elseif SubString(s, 0, 4) == "-str" then
			SetHeroStr(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
		elseif SubString(s, 0, 4) == "-agi" then
			SetHeroAgi(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
		elseif SubString(s, 0, 4) == "-int" then
			SetHeroInt(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
			-- Blink
		elseif s == "-b" then
			if GetUnitAbilityLevel(PK_TestCommandsUnit[pid], FourCC("pa00")) < 1 then
				UnitAddAbility(PK_TestCommandsUnit[pid], FourCC("pa00"))
			else
				UnitRemoveAbility(PK_TestCommandsUnit[pid], FourCC("pa00"))
			end
		elseif s == "-fog" then
			if not PK_TestCommandsFogState[pid] then
				FogModifierStart(PK_TestCommandsFog[pid])
				PK_TestCommandsFogState[pid] = true
			else
				FogModifierStop(PK_TestCommandsFog[pid])
				PK_TestCommandsFogState[pid] = false
			end
		elseif s == "-ms" then
			DisplayTimedTextToPlayer(p, 0, 0, 5.00, (("|cff00ffff" .. GetUnitName(PK_TestCommandsUnit[pid])) .. "|r |cffffcc00Move speed: |r") .. I2S(R2I(GetUnitMoveSpeed(PK_TestCommandsUnit[pid]))))
		elseif (s == "-clear") and (s ~= "-с") then
			if PK_LocalPlayer == p then
				ClearTextMessages()
			end
		elseif s == "-k" then
			KillUnit(PK_TestCommandsUnit[pid])
		elseif SubString(s, 0, 4) == "-cam" then
			if (S2I(SubString(s, 5, 10)) > 5000) or (S2I(SubString(s, 5, 10)) < 10) then
			else
				if PK_LocalPlayer == p then
					SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, S2R(SubString(s, 5, 10)), 0)
				end
			end
		elseif SubString(s, 0, 8) == "-setname" then
			SetPlayerName(p, SubString(s, 9, len))
			DisplayTimedTextToPlayer(p, 0, 0, 10.00, ("|cffffcc00Your name has been changed to:|r " .. "|cff00ff00") .. GetPlayerName(p))
		elseif SubString(s, 0, 8) == "-getname" then
			DisplayTimedTextToPlayer(p, 0, 0, 10.00, ("|cffffcc00Your current name is:|r " .. "|cff00ff00") .. GetPlayerName(p))
			-- Create item
		elseif SubString(s, 0, 3) == "-ci" then
			-- The camera position is local to each player; spawning there desyncs, so spawn at the selected unit.
			if PK_TestCommandsUnit[pid] ~= nil then
				CreateItem(AAxPKTestCommands___String2Id(SubString(s, 4, len)), GetUnitX(PK_TestCommandsUnit[pid]), GetUnitY(PK_TestCommandsUnit[pid]))
			end
		elseif SubString(s, 0, 3) == "-cu" then
			if PK_TestCommandsUnit[pid] ~= nil then
				CreateUnit(Player(pid), AAxPKTestCommands___String2Id(SubString(s, 4, len)), GetUnitX(PK_TestCommandsUnit[pid]), GetUnitY(PK_TestCommandsUnit[pid]), 0.)
			end
		elseif SubString(s, 0, 3) == "-aa" then
			-- Add ability
			UnitAddAbility(PK_TestCommandsUnit[pid], AAxPKTestCommands___String2Id(SubString(s, 4, len)))
		elseif SubString(s, 0, 3) == "-ra" then
			-- Remove ability
			UnitRemoveAbility(PK_TestCommandsUnit[pid], AAxPKTestCommands___String2Id(SubString(s, 4, len)))
		elseif s == "-testlist 1" then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ffffTest commands list 1 :|r\n-c control of all units\n-ow # set unit owner\n-an # play unit animation by index\n-ls # set unit level\n-r refresh unit hp/mp/cooldowns\n-rs refresh unit cooldowns\n-hp # set unit health\n-mp # set unit mana\n-invul make unit invulnerable\n-vul make unit vulnerable\n-p pause unit\n-up unpause unit\n-g # set own gold\n-l # set own lumber")
		elseif s == "-testlist 2" then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ffffTest commands list 2 :|r\n-str # set hero str\n-agi # set hero agi\n-int # set hero int\n-b add test blink for unit\n-fog turn on/off own full vision on map\n-ms display unit move speed\n-clear clear all messages from screen\n-k kill unit\n-setname # change own name to\n-getname display own name\n-ci xxx create item by rawcode\n-aa xxx add skill by rawcode\n-ra xxx remove skill by rawcode\n-cu xxx create unit by rawcode")
		end
	end
	p = nil
end

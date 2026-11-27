PlayerUtils__AUTO_COLOR_UNITS = true
PlayerUtils__ARRAY_LOOKUP = false
PlayerUtils__HOOK_SAFETY = false
PlayerUtils__Name = __jarray("")
PlayerUtils__Hex = __jarray("")
PlayerUtils__OriginalHex = __jarray("")
PlayerUtils__CurrentColor = {}
s__User_NULL = 15
s__User_handle = {}
s__User_id = __jarray(0)
s__User_next = __jarray(0)
s__User_prev = __jarray(0)
s__User_originalName = __jarray("")
s__User_isPlaying = __jarray(false)
s__User_first = 0
s__User_last = 0
s__User_Local = nil
s__User_LocalId = 0
s__User_AmountPlaying = 0
s__User_Color = {}
s__User_PlayingPlayer = __jarray(0)
s__User_PlayingPlayerIndex = __jarray(0)

-- similar to Player(#)
function s__User_fromIndex(i)
	return i
end

-- similar to GetLocalPlayer
function s__User_fromLocal()
	return s__User_LocalId
end

-- access active players array
function s__User_fromPlaying(index)
	return s__User_PlayingPlayer[index]
end

function s__User__staticgetindex(p)
	return GetPlayerId(p)
end

function s__User_toPlayer(this)
	return s__User_handle[this]
end

function s__User__get_name(this)
	return GetPlayerName(s__User_handle[this])
end

function s__User__set_name(this, newName)
	SetPlayerName(s__User_handle[this], newName)
end

function s__User__get_color(this)
	return GetPlayerColor(s__User_handle[this])
end

function s__User__get_hex(this)
	return PlayerUtils__OriginalHex[GetHandleId(GetPlayerColor(s__User_handle[this]))]
end

function s__User__set_color(this, c)
	SetPlayerColor(s__User_handle[this], c)
end

function s__User__get_defaultColor(this)
	return s__User_Color[this]
end

function s__User__get_nameColored(this)
	return (PlayerUtils__OriginalHex[GetHandleId(GetPlayerColor(s__User_handle[this]))] .. GetPlayerName(s__User_handle[this])) .. "|r"
end

function s__User_colorUnits(this, c)
	local u = nil
	GroupEnumUnitsOfPlayer(s__User_ENUM_GROUP, s__User_handle[this], nil)
	while true do
		u = FirstOfGroup(s__User_ENUM_GROUP)
		if u == nil then break end
		SetUnitColor(u, c)
		GroupRemoveUnit(s__User_ENUM_GROUP, u)
	end
end

function s__User_onLeave()
	local p = GetPlayerId(GetTriggerPlayer())
	local i = s__User_PlayingPlayerIndex[s__User_id[p]]
	-- clean up
	ForceRemovePlayer(FORCE_PLAYING, s__User_handle[p])
	-- recycle index
	s__User_AmountPlaying = s__User_AmountPlaying - 1
	s__User_PlayingPlayerIndex[i] = s__User_PlayingPlayerIndex[s__User_AmountPlaying]
	s__User_PlayingPlayer[i] = s__User_PlayingPlayer[s__User_AmountPlaying]
	if s__User_AmountPlaying == 1 then
		s__User_next[s__User_prev[p]] = s__User_NULL
		s__User_prev[s__User_next[p]] = s__User_NULL
	else
		s__User_next[s__User_prev[p]] = s__User_next[p]
		s__User_prev[s__User_next[p]] = s__User_prev[p]
	end
	s__User_last = s__User_PlayingPlayer[s__User_AmountPlaying]
	s__User_isPlaying[p] = false
	return false
end

--Implemented from module PlayerUtils__PlayerUtilsInit:
function s__User_PlayerUtils__PlayerUtilsInit___onInit()
	local t = CreateTrigger()
	local i = 0
	local p = 0
	s__User_Local = GetLocalPlayer()
	s__User_LocalId = GetPlayerId(s__User_Local)
	PlayerUtils__OriginalHex[0] = "|cffff0303"
	PlayerUtils__OriginalHex[1] = "|cff0042ff"
	PlayerUtils__OriginalHex[2] = "|cff1ce6b9"
	PlayerUtils__OriginalHex[3] = "|cff540081"
	PlayerUtils__OriginalHex[4] = "|cfffffc01"
	PlayerUtils__OriginalHex[5] = "|cfffe8a0e"
	PlayerUtils__OriginalHex[6] = "|cff20c000"
	PlayerUtils__OriginalHex[7] = "|cffe55bb0"
	PlayerUtils__OriginalHex[8] = "|cff959697"
	PlayerUtils__OriginalHex[9] = "|cff7ebff1"
	PlayerUtils__OriginalHex[10] = "|cff106246"
	PlayerUtils__OriginalHex[11] = "|cff4e2a04"
	s__User_first = s__User_NULL
	while true do
		if i == 12 then break end
		p = i
		s__User_handle[p] = Player(i)
		s__User_id[p] = i
		s__User_Color[i] = GetPlayerColor(s__User_handle[p])
		PlayerUtils__CurrentColor[i] = s__User_Color[i]
		if (GetPlayerController(s__User_handle[p]) == MAP_CONTROL_USER) and (GetPlayerSlotState(s__User_handle[p]) == PLAYER_SLOT_STATE_PLAYING) then
			s__User_PlayingPlayer[s__User_AmountPlaying] = p
			s__User_PlayingPlayerIndex[i] = s__User_AmountPlaying
			s__User_last = i
			if s__User_first == s__User_NULL then
				s__User_first = i
				s__User_next[i] = s__User_NULL
				s__User_prev[i] = s__User_NULL
			else
				s__User_prev[i] = s__User_id[s__User_PlayingPlayer[s__User_AmountPlaying - 1]]
				s__User_next[s__User_PlayingPlayer[s__User_AmountPlaying - 1]] = i
				s__User_next[i] = s__User_NULL
			end
			s__User_isPlaying[p] = true
			TriggerRegisterPlayerEvent(t, s__User_handle[p], EVENT_PLAYER_LEAVE)
			ForceAddPlayer(FORCE_PLAYING, s__User_handle[p])
			PlayerUtils__Hex[p] = PlayerUtils__OriginalHex[GetHandleId(s__User_Color[i])]
			s__User_AmountPlaying = s__User_AmountPlaying + 1
		end
		PlayerUtils__Name[p] = GetPlayerName(s__User_handle[p])
		s__User_originalName[p] = PlayerUtils__Name[p]
		i = i + 1
	end
	TriggerAddCondition(t, Filter(s__User_onLeave))
end

function PlayerUtils__CreateHandles()
	FORCE_PLAYING = CreateForce()
	s__User_ENUM_GROUP = CreateGroup()
end

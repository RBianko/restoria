--library RegisterPlayerUnitEvent:
--textmacro instance: DEFINE_REGISTER_PLAYER_UNIT_EVENT("", "ForPlayer")
function RegisterPlayerUnitEvent(whichEvent, cb)
	local eventId = GetHandleId(whichEvent)
	local index = 0
	while true do
		if RegisterNativeEvent(index, eventId) then
			TriggerRegisterPlayerUnitEvent(RegisterNativeEvent__triggers[eventId], Player(index), whichEvent, nil)
		end
		index = index + 1
		if index == 16 then break end
	end
	TriggerAddCondition(RegisterNativeEvent__triggers[eventId], Condition(cb))
end

function RegisterPlayerUnitEventForPlayer(whichPlayer, whichEvent, cb)
	local eventId = GetHandleId(whichEvent)
	if RegisterNativeEvent(GetPlayerId(whichPlayer), eventId) then
		TriggerRegisterPlayerUnitEvent(RegisterNativeEvent__triggers[eventId], whichPlayer, whichEvent, nil)
	end
	TriggerAddCondition(RegisterNativeEvent__triggers[eventId], Condition(cb))
end

function GetPlayerUnitEventTrigger(whichEvent)
	return RegisterNativeEvent__triggers[GetHandleId(whichEvent)]
end

--end of: DEFINE_REGISTER_PLAYER_UNIT_EVENT("", "ForPlayer")
--library RegisterPlayerUnitEvent ends

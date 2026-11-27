RegisterNativeEvent__triggers = {}
si__RegisterNativeEvent__NativeEvent = 52
s__RegisterNativeEvent__NativeEvent_table = 0

-- 122 native events, unfortunatelly ids are not continuous
function s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId)
	if eventId > 286 then
		return eventId - 174
	elseif eventId > 259 then
		return eventId - 165
	elseif eventId > 91 then
		return eventId - 164
	end
	return eventId
end

--Implemented from module RegisterNativeEvent__NativeEventInit:
function s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit()
	s__RegisterNativeEvent__NativeEvent_table = s__TableArray__staticgetindex(122)
end

function RegisterNativeEvent__RegisterEvent(whichIndex, eventId)
	SaveInteger(Table__ht, s__RegisterNativeEvent__NativeEvent_table + s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId), whichIndex, eventId)
end

function IsNativeEventRegistered(whichIndex, eventId)
	return HaveSavedInteger(Table__ht, s__RegisterNativeEvent__NativeEvent_table + s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId), whichIndex)
end

function RegisterNativeEvent(whichIndex, eventId)
	if not IsNativeEventRegistered(whichIndex, eventId) then
		RegisterNativeEvent__RegisterEvent(whichIndex, eventId)
		if RegisterNativeEvent__triggers[eventId] == nil then
			RegisterNativeEvent__triggers[eventId] = CreateTrigger()
		end
		return true
	end
	return false
end

function GetNativeEventTrigger(eventId)
	return RegisterNativeEvent__triggers[eventId]
end

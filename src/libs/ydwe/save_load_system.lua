--library YDTriggerSaveLoadSystem:
--#    define YDHashS2I(any)                                  YDTRIGGER_S2I(any)
--#    define YDHashH2I(any)                                  YDTRIGGER_H2I(any)
--#      define YDHashClear(handle, type, table, key)         YDTRIGGER_HC_##type##(CLEAR)(handle, I2S(table), #key)
--#      define YDHashHas(handle, type, table, key)           YDTRIGGER_HC_##type##(HAS)(handle, I2S(table), #key)
--#
--#      define YDTRIGGER_CLEAR(Type)                         FlushStored##Type
--#      define YDTRIGGER_HAS(Type)                           HaveStored##Type
--#
--#      define FlushStoredHandleDummy(gc, table, key)        FlushStoredInteger(gc, table, key)
--#      define HaveStoredHandleDummy(gc, table, key)         HaveStoredInteger(gc, table, key)
function YDTRIGGER_SET_timer(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTimerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_trigger(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTriggerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_unit(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveUnitHandle(ht, table, key, h)
end

function YDTRIGGER_SET_item(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_group(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveGroupHandle(ht, table, key, h)
end

function YDTRIGGER_SET_player(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SavePlayerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_location(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLocationHandle(ht, table, key, h)
end

function YDTRIGGER_SET_destructable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveDestructableHandle(ht, table, key, h)
end

function YDTRIGGER_SET_force(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveForceHandle(ht, table, key, h)
end

function YDTRIGGER_SET_rect(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveRectHandle(ht, table, key, h)
end

function YDTRIGGER_SET_region(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveRegionHandle(ht, table, key, h)
end

function YDTRIGGER_SET_sound(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveSoundHandle(ht, table, key, h)
end

function YDTRIGGER_SET_effect(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveEffectHandle(ht, table, key, h)
end

function YDTRIGGER_SET_unitpool(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveUnitPoolHandle(ht, table, key, h)
end

function YDTRIGGER_SET_itempool(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveItemPoolHandle(ht, table, key, h)
end

function YDTRIGGER_SET_quest(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveQuestHandle(ht, table, key, h)
end

function YDTRIGGER_SET_questitem(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveQuestItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_timerdialog(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTimerDialogHandle(ht, table, key, h)
end

function YDTRIGGER_SET_leaderboard(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLeaderboardHandle(ht, table, key, h)
end

function YDTRIGGER_SET_multiboard(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveMultiboardHandle(ht, table, key, h)
end

function YDTRIGGER_SET_multiboarditem(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveMultiboardItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_trackable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTrackableHandle(ht, table, key, h)
end

function YDTRIGGER_SET_dialog(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveDialogHandle(ht, table, key, h)
end

function YDTRIGGER_SET_button(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveButtonHandle(ht, table, key, h)
end

function YDTRIGGER_SET_texttag(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTextTagHandle(ht, table, key, h)
end

function YDTRIGGER_SET_lightning(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLightningHandle(ht, table, key, h)
end

function YDTRIGGER_SET_image(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveImageHandle(ht, table, key, h)
end

function YDTRIGGER_SET_fogstate(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveFogStateHandle(ht, table, key, h)
end

function YDTRIGGER_SET_fogmodifier(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveFogModifierHandle(ht, table, key, h)
end

function YDTRIGGER_SET_hashtable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveHashtableHandle(ht, table, key, h)
end

function YDTriggerSaveLoadSystem___Init()
	YDHT = InitHashtable()
	YDLOC = InitHashtable()
end

--library YDTriggerSaveLoadSystem ends

Table__less = 0
Table__more = 8190
Table__sizeK = 6
Table__listK = 8
si__Table__dex = 3
si__Table__handles = 4
si__Table__agents = 5
si__Table__reals = 6
si__Table__booleans = 7
si__Table__strings = 8
si__Table__integers = 9
si__Table__players = 10
si__Table__widgets = 11
si__Table__destructables = 12
si__Table__items = 13
si__Table__units = 14
si__Table__abilitys = 15
si__Table__timers = 16
si__Table__triggers = 17
si__Table__triggerconditions = 18
si__Table__triggeractions = 19
si__Table__events = 20
si__Table__forces = 21
si__Table__groups = 22
si__Table__locations = 23
si__Table__rects = 24
si__Table__boolexprs = 25
si__Table__sounds = 26
si__Table__effects = 27
si__Table__unitpools = 28
si__Table__itempools = 29
si__Table__quests = 30
si__Table__questitems = 31
si__Table__defeatconditions = 32
si__Table__timerdialogs = 33
si__Table__leaderboards = 34
si__Table__multiboards = 35
si__Table__multiboarditems = 36
si__Table__trackables = 37
si__Table__dialogs = 38
si__Table__buttons = 39
si__Table__texttags = 40
si__Table__lightnings = 41
si__Table__images = 42
si__Table__ubersplats = 43
si__Table__regions = 44
si__Table__fogstates = 45
si__Table__fogmodifiers = 46
si__Table__hashtables = 47
s__TableArray_tempTable = 0
s__TableArray_tempEnd = 0

function s__Table__dex__get_size()
	return Table__sizeK
end

function s__Table__dex__get_list()
	return Table__listK
end

function s__Table__handles_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__handles_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

function s__Table__agents__setindex(this, key, value)
	SaveAgentHandle(Table__ht, this, key, value)
end

--Run these textmacros to include the entire hashtable API as wrappers.
--Don't be intimidated by the number of macros - Vexorian's map optimizer is
--supposed to kill functions which inline (all of these functions inline).
--textmacro instance: NEW_ARRAY_BASIC("Real", "Real", "real")
function s__Table__reals__getindex(this, key)
	return LoadReal(Table__ht, this, key)
end

function s__Table__reals__setindex(this, key, value)
	SaveReal(Table__ht, this, key, value)
end

function s__Table__reals_has(this, key)
	return HaveSavedReal(Table__ht, this, key)
end

function s__Table__reals_remove(this, key)
	RemoveSavedReal(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Real", "Real", "real")
--textmacro instance: NEW_ARRAY_BASIC("Boolean", "Boolean", "boolean")
function s__Table__booleans__getindex(this, key)
	return LoadBoolean(Table__ht, this, key)
end

function s__Table__booleans__setindex(this, key, value)
	SaveBoolean(Table__ht, this, key, value)
end

function s__Table__booleans_has(this, key)
	return HaveSavedBoolean(Table__ht, this, key)
end

function s__Table__booleans_remove(this, key)
	RemoveSavedBoolean(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Boolean", "Boolean", "boolean")
--textmacro instance: NEW_ARRAY_BASIC("String", "Str", "string")
function s__Table__strings__getindex(this, key)
	return LoadStr(Table__ht, this, key)
end

function s__Table__strings__setindex(this, key, value)
	SaveStr(Table__ht, this, key, value)
end

function s__Table__strings_has(this, key)
	return HaveSavedString(Table__ht, this, key)
end

function s__Table__strings_remove(this, key)
	RemoveSavedString(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("String", "Str", "string")
--New textmacro to allow table.integer[] syntax for compatibility with textmacros that might desire it.
--textmacro instance: NEW_ARRAY_BASIC("Integer", "Integer", "integer")
function s__Table__integers__getindex(this, key)
	return LoadInteger(Table__ht, this, key)
end

function s__Table__integers__setindex(this, key, value)
	SaveInteger(Table__ht, this, key, value)
end

function s__Table__integers_has(this, key)
	return HaveSavedInteger(Table__ht, this, key)
end

function s__Table__integers_remove(this, key)
	RemoveSavedInteger(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Integer", "Integer", "integer")
--textmacro instance: NEW_ARRAY("Player", "player")
function s__Table__players__getindex(this, key)
	return LoadPlayerHandle(Table__ht, this, key)
end

function s__Table__players__setindex(this, key, value)
	SavePlayerHandle(Table__ht, this, key, value)
end

function s__Table__players_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__players_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Player", "player")
--textmacro instance: NEW_ARRAY("Widget", "widget")
function s__Table__widgets__getindex(this, key)
	return LoadWidgetHandle(Table__ht, this, key)
end

function s__Table__widgets__setindex(this, key, value)
	SaveWidgetHandle(Table__ht, this, key, value)
end

function s__Table__widgets_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__widgets_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Widget", "widget")
--textmacro instance: NEW_ARRAY("Destructable", "destructable")
function s__Table__destructables__getindex(this, key)
	return LoadDestructableHandle(Table__ht, this, key)
end

function s__Table__destructables__setindex(this, key, value)
	SaveDestructableHandle(Table__ht, this, key, value)
end

function s__Table__destructables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__destructables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Destructable", "destructable")
--textmacro instance: NEW_ARRAY("Item", "item")
function s__Table__items__getindex(this, key)
	return LoadItemHandle(Table__ht, this, key)
end

function s__Table__items__setindex(this, key, value)
	SaveItemHandle(Table__ht, this, key, value)
end

function s__Table__items_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__items_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Item", "item")
--textmacro instance: NEW_ARRAY("Unit", "unit")
function s__Table__units__getindex(this, key)
	return LoadUnitHandle(Table__ht, this, key)
end

function s__Table__units__setindex(this, key, value)
	SaveUnitHandle(Table__ht, this, key, value)
end

function s__Table__units_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__units_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Unit", "unit")
--textmacro instance: NEW_ARRAY("Ability", "ability")
function s__Table__abilitys__getindex(this, key)
	return LoadAbilityHandle(Table__ht, this, key)
end

function s__Table__abilitys__setindex(this, key, value)
	SaveAbilityHandle(Table__ht, this, key, value)
end

function s__Table__abilitys_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__abilitys_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Ability", "ability")
--textmacro instance: NEW_ARRAY("Timer", "timer")
function s__Table__timers__getindex(this, key)
	return LoadTimerHandle(Table__ht, this, key)
end

function s__Table__timers__setindex(this, key, value)
	SaveTimerHandle(Table__ht, this, key, value)
end

function s__Table__timers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__timers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Timer", "timer")
--textmacro instance: NEW_ARRAY("Trigger", "trigger")
function s__Table__triggers__getindex(this, key)
	return LoadTriggerHandle(Table__ht, this, key)
end

function s__Table__triggers__setindex(this, key, value)
	SaveTriggerHandle(Table__ht, this, key, value)
end

function s__Table__triggers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Trigger", "trigger")
--textmacro instance: NEW_ARRAY("TriggerCondition", "triggercondition")
function s__Table__triggerconditions__getindex(this, key)
	return LoadTriggerConditionHandle(Table__ht, this, key)
end

function s__Table__triggerconditions__setindex(this, key, value)
	SaveTriggerConditionHandle(Table__ht, this, key, value)
end

function s__Table__triggerconditions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggerconditions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerCondition", "triggercondition")
--textmacro instance: NEW_ARRAY("TriggerAction", "triggeraction")
function s__Table__triggeractions__getindex(this, key)
	return LoadTriggerActionHandle(Table__ht, this, key)
end

function s__Table__triggeractions__setindex(this, key, value)
	SaveTriggerActionHandle(Table__ht, this, key, value)
end

function s__Table__triggeractions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggeractions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerAction", "triggeraction")
--textmacro instance: NEW_ARRAY("TriggerEvent", "event")
function s__Table__events__getindex(this, key)
	return LoadTriggerEventHandle(Table__ht, this, key)
end

function s__Table__events__setindex(this, key, value)
	SaveTriggerEventHandle(Table__ht, this, key, value)
end

function s__Table__events_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__events_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerEvent", "event")
--textmacro instance: NEW_ARRAY("Force", "force")
function s__Table__forces__getindex(this, key)
	return LoadForceHandle(Table__ht, this, key)
end

function s__Table__forces__setindex(this, key, value)
	SaveForceHandle(Table__ht, this, key, value)
end

function s__Table__forces_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__forces_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Force", "force")
--textmacro instance: NEW_ARRAY("Group", "group")
function s__Table__groups__getindex(this, key)
	return LoadGroupHandle(Table__ht, this, key)
end

function s__Table__groups__setindex(this, key, value)
	SaveGroupHandle(Table__ht, this, key, value)
end

function s__Table__groups_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__groups_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Group", "group")
--textmacro instance: NEW_ARRAY("Location", "location")
function s__Table__locations__getindex(this, key)
	return LoadLocationHandle(Table__ht, this, key)
end

function s__Table__locations__setindex(this, key, value)
	SaveLocationHandle(Table__ht, this, key, value)
end

function s__Table__locations_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__locations_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Location", "location")
--textmacro instance: NEW_ARRAY("Rect", "rect")
function s__Table__rects__getindex(this, key)
	return LoadRectHandle(Table__ht, this, key)
end

function s__Table__rects__setindex(this, key, value)
	SaveRectHandle(Table__ht, this, key, value)
end

function s__Table__rects_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__rects_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Rect", "rect")
--textmacro instance: NEW_ARRAY("BooleanExpr", "boolexpr")
function s__Table__boolexprs__getindex(this, key)
	return LoadBooleanExprHandle(Table__ht, this, key)
end

function s__Table__boolexprs__setindex(this, key, value)
	SaveBooleanExprHandle(Table__ht, this, key, value)
end

function s__Table__boolexprs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__boolexprs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("BooleanExpr", "boolexpr")
--textmacro instance: NEW_ARRAY("Sound", "sound")
function s__Table__sounds__getindex(this, key)
	return LoadSoundHandle(Table__ht, this, key)
end

function s__Table__sounds__setindex(this, key, value)
	SaveSoundHandle(Table__ht, this, key, value)
end

function s__Table__sounds_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__sounds_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Sound", "sound")
--textmacro instance: NEW_ARRAY("Effect", "effect")
function s__Table__effects__getindex(this, key)
	return LoadEffectHandle(Table__ht, this, key)
end

function s__Table__effects__setindex(this, key, value)
	SaveEffectHandle(Table__ht, this, key, value)
end

function s__Table__effects_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__effects_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Effect", "effect")
--textmacro instance: NEW_ARRAY("UnitPool", "unitpool")
function s__Table__unitpools__getindex(this, key)
	return LoadUnitPoolHandle(Table__ht, this, key)
end

function s__Table__unitpools__setindex(this, key, value)
	SaveUnitPoolHandle(Table__ht, this, key, value)
end

function s__Table__unitpools_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__unitpools_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("UnitPool", "unitpool")
--textmacro instance: NEW_ARRAY("ItemPool", "itempool")
function s__Table__itempools__getindex(this, key)
	return LoadItemPoolHandle(Table__ht, this, key)
end

function s__Table__itempools__setindex(this, key, value)
	SaveItemPoolHandle(Table__ht, this, key, value)
end

function s__Table__itempools_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__itempools_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("ItemPool", "itempool")
--textmacro instance: NEW_ARRAY("Quest", "quest")
function s__Table__quests__getindex(this, key)
	return LoadQuestHandle(Table__ht, this, key)
end

function s__Table__quests__setindex(this, key, value)
	SaveQuestHandle(Table__ht, this, key, value)
end

function s__Table__quests_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__quests_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Quest", "quest")
--textmacro instance: NEW_ARRAY("QuestItem", "questitem")
function s__Table__questitems__getindex(this, key)
	return LoadQuestItemHandle(Table__ht, this, key)
end

function s__Table__questitems__setindex(this, key, value)
	SaveQuestItemHandle(Table__ht, this, key, value)
end

function s__Table__questitems_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__questitems_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("QuestItem", "questitem")
--textmacro instance: NEW_ARRAY("DefeatCondition", "defeatcondition")
function s__Table__defeatconditions__getindex(this, key)
	return LoadDefeatConditionHandle(Table__ht, this, key)
end

function s__Table__defeatconditions__setindex(this, key, value)
	SaveDefeatConditionHandle(Table__ht, this, key, value)
end

function s__Table__defeatconditions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__defeatconditions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("DefeatCondition", "defeatcondition")
--textmacro instance: NEW_ARRAY("TimerDialog", "timerdialog")
function s__Table__timerdialogs__getindex(this, key)
	return LoadTimerDialogHandle(Table__ht, this, key)
end

function s__Table__timerdialogs__setindex(this, key, value)
	SaveTimerDialogHandle(Table__ht, this, key, value)
end

function s__Table__timerdialogs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__timerdialogs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TimerDialog", "timerdialog")
--textmacro instance: NEW_ARRAY("Leaderboard", "leaderboard")
function s__Table__leaderboards__getindex(this, key)
	return LoadLeaderboardHandle(Table__ht, this, key)
end

function s__Table__leaderboards__setindex(this, key, value)
	SaveLeaderboardHandle(Table__ht, this, key, value)
end

function s__Table__leaderboards_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__leaderboards_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Leaderboard", "leaderboard")
--textmacro instance: NEW_ARRAY("Multiboard", "multiboard")
function s__Table__multiboards__getindex(this, key)
	return LoadMultiboardHandle(Table__ht, this, key)
end

function s__Table__multiboards__setindex(this, key, value)
	SaveMultiboardHandle(Table__ht, this, key, value)
end

function s__Table__multiboards_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__multiboards_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Multiboard", "multiboard")
--textmacro instance: NEW_ARRAY("MultiboardItem", "multiboarditem")
function s__Table__multiboarditems__getindex(this, key)
	return LoadMultiboardItemHandle(Table__ht, this, key)
end

function s__Table__multiboarditems__setindex(this, key, value)
	SaveMultiboardItemHandle(Table__ht, this, key, value)
end

function s__Table__multiboarditems_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__multiboarditems_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("MultiboardItem", "multiboarditem")
--textmacro instance: NEW_ARRAY("Trackable", "trackable")
function s__Table__trackables__getindex(this, key)
	return LoadTrackableHandle(Table__ht, this, key)
end

function s__Table__trackables__setindex(this, key, value)
	SaveTrackableHandle(Table__ht, this, key, value)
end

function s__Table__trackables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__trackables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Trackable", "trackable")
--textmacro instance: NEW_ARRAY("Dialog", "dialog")
function s__Table__dialogs__getindex(this, key)
	return LoadDialogHandle(Table__ht, this, key)
end

function s__Table__dialogs__setindex(this, key, value)
	SaveDialogHandle(Table__ht, this, key, value)
end

function s__Table__dialogs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__dialogs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Dialog", "dialog")
--textmacro instance: NEW_ARRAY("Button", "button")
function s__Table__buttons__getindex(this, key)
	return LoadButtonHandle(Table__ht, this, key)
end

function s__Table__buttons__setindex(this, key, value)
	SaveButtonHandle(Table__ht, this, key, value)
end

function s__Table__buttons_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__buttons_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Button", "button")
--textmacro instance: NEW_ARRAY("TextTag", "texttag")
function s__Table__texttags__getindex(this, key)
	return LoadTextTagHandle(Table__ht, this, key)
end

function s__Table__texttags__setindex(this, key, value)
	SaveTextTagHandle(Table__ht, this, key, value)
end

function s__Table__texttags_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__texttags_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TextTag", "texttag")
--textmacro instance: NEW_ARRAY("Lightning", "lightning")
function s__Table__lightnings__getindex(this, key)
	return LoadLightningHandle(Table__ht, this, key)
end

function s__Table__lightnings__setindex(this, key, value)
	SaveLightningHandle(Table__ht, this, key, value)
end

function s__Table__lightnings_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__lightnings_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Lightning", "lightning")
--textmacro instance: NEW_ARRAY("Image", "image")
function s__Table__images__getindex(this, key)
	return LoadImageHandle(Table__ht, this, key)
end

function s__Table__images__setindex(this, key, value)
	SaveImageHandle(Table__ht, this, key, value)
end

function s__Table__images_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__images_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Image", "image")
--textmacro instance: NEW_ARRAY("Ubersplat", "ubersplat")
function s__Table__ubersplats__getindex(this, key)
	return LoadUbersplatHandle(Table__ht, this, key)
end

function s__Table__ubersplats__setindex(this, key, value)
	SaveUbersplatHandle(Table__ht, this, key, value)
end

function s__Table__ubersplats_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__ubersplats_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Ubersplat", "ubersplat")
--textmacro instance: NEW_ARRAY("Region", "region")
function s__Table__regions__getindex(this, key)
	return LoadRegionHandle(Table__ht, this, key)
end

function s__Table__regions__setindex(this, key, value)
	SaveRegionHandle(Table__ht, this, key, value)
end

function s__Table__regions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__regions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Region", "region")
--textmacro instance: NEW_ARRAY("FogState", "fogstate")
function s__Table__fogstates__getindex(this, key)
	return LoadFogStateHandle(Table__ht, this, key)
end

function s__Table__fogstates__setindex(this, key, value)
	SaveFogStateHandle(Table__ht, this, key, value)
end

function s__Table__fogstates_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__fogstates_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("FogState", "fogstate")
--textmacro instance: NEW_ARRAY("FogModifier", "fogmodifier")
function s__Table__fogmodifiers__getindex(this, key)
	return LoadFogModifierHandle(Table__ht, this, key)
end

function s__Table__fogmodifiers__setindex(this, key, value)
	SaveFogModifierHandle(Table__ht, this, key, value)
end

function s__Table__fogmodifiers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__fogmodifiers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("FogModifier", "fogmodifier")
--textmacro instance: NEW_ARRAY("Hashtable", "hashtable")
function s__Table__hashtables__getindex(this, key)
	return LoadHashtableHandle(Table__ht, this, key)
end

function s__Table__hashtables__setindex(this, key, value)
	SaveHashtableHandle(Table__ht, this, key, value)
end

function s__Table__hashtables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__hashtables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Hashtable", "hashtable")
-- Implement modules for intuitive syntax (tb.handle; tb.unit; etc.)
--Implemented from module Table__realm:
function s__Table__get_real(this)
	return this
end

--Implemented from module Table__integerm:
function s__Table__get_integer(this)
	return this
end

--Implemented from module Table__booleanm:
function s__Table__get_boolean(this)
	return this
end

--Implemented from module Table__stringm:
function s__Table__get_string(this)
	return this
end

--Implemented from module Table__playerm:
function s__Table__get_player(this)
	return this
end

--Implemented from module Table__widgetm:
function s__Table__get_widget(this)
	return this
end

--Implemented from module Table__destructablem:
function s__Table__get_destructable(this)
	return this
end

--Implemented from module Table__itemm:
function s__Table__get_item(this)
	return this
end

--Implemented from module Table__unitm:
function s__Table__get_unit(this)
	return this
end

--Implemented from module Table__abilitym:
function s__Table__get_ability(this)
	return this
end

--Implemented from module Table__timerm:
function s__Table__get_timer(this)
	return this
end

--Implemented from module Table__triggerm:
function s__Table__get_trigger(this)
	return this
end

--Implemented from module Table__triggerconditionm:
function s__Table__get_triggercondition(this)
	return this
end

--Implemented from module Table__triggeractionm:
function s__Table__get_triggeraction(this)
	return this
end

--Implemented from module Table__eventm:
function s__Table__get_event(this)
	return this
end

--Implemented from module Table__forcem:
function s__Table__get_force(this)
	return this
end

--Implemented from module Table__groupm:
function s__Table__get_group(this)
	return this
end

--Implemented from module Table__locationm:
function s__Table__get_location(this)
	return this
end

--Implemented from module Table__rectm:
function s__Table__get_rect(this)
	return this
end

--Implemented from module Table__boolexprm:
function s__Table__get_boolexpr(this)
	return this
end

--Implemented from module Table__soundm:
function s__Table__get_sound(this)
	return this
end

--Implemented from module Table__effectm:
function s__Table__get_effect(this)
	return this
end

--Implemented from module Table__unitpoolm:
function s__Table__get_unitpool(this)
	return this
end

--Implemented from module Table__itempoolm:
function s__Table__get_itempool(this)
	return this
end

--Implemented from module Table__questm:
function s__Table__get_quest(this)
	return this
end

--Implemented from module Table__questitemm:
function s__Table__get_questitem(this)
	return this
end

--Implemented from module Table__defeatconditionm:
function s__Table__get_defeatcondition(this)
	return this
end

--Implemented from module Table__timerdialogm:
function s__Table__get_timerdialog(this)
	return this
end

--Implemented from module Table__leaderboardm:
function s__Table__get_leaderboard(this)
	return this
end

--Implemented from module Table__multiboardm:
function s__Table__get_multiboard(this)
	return this
end

--Implemented from module Table__multiboarditemm:
function s__Table__get_multiboarditem(this)
	return this
end

--Implemented from module Table__trackablem:
function s__Table__get_trackable(this)
	return this
end

--Implemented from module Table__dialogm:
function s__Table__get_dialog(this)
	return this
end

--Implemented from module Table__buttonm:
function s__Table__get_button(this)
	return this
end

--Implemented from module Table__texttagm:
function s__Table__get_texttag(this)
	return this
end

--Implemented from module Table__lightningm:
function s__Table__get_lightning(this)
	return this
end

--Implemented from module Table__imagem:
function s__Table__get_image(this)
	return this
end

--Implemented from module Table__ubersplatm:
function s__Table__get_ubersplat(this)
	return this
end

--Implemented from module Table__regionm:
function s__Table__get_region(this)
	return this
end

--Implemented from module Table__fogstatem:
function s__Table__get_fogstate(this)
	return this
end

--Implemented from module Table__fogmodifierm:
function s__Table__get_fogmodifier(this)
	return this
end

--Implemented from module Table__hashtablem:
function s__Table__get_hashtable(this)
	return this
end

function s__Table__get_handle(this)
	return this
end

function s__Table__get_agent(this)
	return this
end

--set this = tb[GetSpellAbilityId()]
function s__Table__getindex(this, key)
	return LoadInteger(Table__ht, this, key)
end

--set tb[389034] = 8192
function s__Table__setindex(this, key, tb)
	SaveInteger(Table__ht, this, key, tb)
end

--set b = tb.has(2493223)
function s__Table_has(this, key)
	return HaveSavedInteger(Table__ht, this, key)
end

--call tb.remove(294080)
function s__Table_remove(this, key)
	RemoveSavedInteger(Table__ht, this, key)
end

--Remove all data from a Table instance
function s__Table_flush(this)
	FlushChildHashtable(Table__ht, this)
end

--local Table tb = Table.create()
function s__Table_create()
	local this = LoadInteger(Table__ht, Table__listK, 0)
	if this == 0 then
		this = Table__more + 1
		Table__more = this
	else
		SaveInteger(Table__ht, Table__listK, 0, LoadInteger(Table__ht, Table__listK, this))
		RemoveSavedInteger(Table__ht, Table__listK, this)
	end
	return this
end

-- Removes all data from a Table instance and recycles its index.
--
--     call tb.destroy()
--
function s__Table_destroy(this)
	FlushChildHashtable(Table__ht, this)
	SaveInteger(Table__ht, Table__listK, this, LoadInteger(Table__ht, Table__listK, 0))
	SaveInteger(Table__ht, Table__listK, 0, this)
end

--ignored textmacro command: TABLE_BC_METHODS()
--ignored textmacro command: TABLE_BC_STRUCTS()
--Returns a new TableArray to do your bidding. Simply use:
--
--    local TableArray ta = TableArray[array_size]
--
function s__TableArray__staticgetindex(array_size)
	local tb = LoadInteger(Table__ht, Table__sizeK, array_size)
	local this = LoadInteger(Table__ht, tb, 0)
	if this == 0 then
		this = Table__less - array_size
		Table__less = this
	else
		SaveInteger(Table__ht, tb, 0, LoadInteger(Table__ht, tb, this))
		RemoveSavedInteger(Table__ht, tb, this)
	end
	SaveInteger(Table__ht, Table__sizeK, this, array_size)
	return this
end

--Returns the size of the TableArray
function s__TableArray__get_size(this)
	return LoadInteger(Table__ht, Table__sizeK, this)
end

--This magic method enables two-dimensional[array][syntax] for Tables,
--similar to the two-dimensional utility provided by hashtables them-
--selves.
--
--ta[integer a].unit[integer b] = unit u
--ta[integer a][integer c] = integer d
--
--Inline-friendly when not running in debug mode
--
function s__TableArray__getindex(this, key)
	return this + key
end

--Destroys a TableArray without flushing it; I assume you call .flush()
--if you want it flushed too. This is a public method so that you don't
--have to loop through all TableArray indices to flush them if you don't
--need to (ie. if you were flushing all child-keys as you used them).
--
function s__TableArray_destroy(this)
	local tb = LoadInteger(Table__ht, Table__sizeK, LoadInteger(Table__ht, Table__sizeK, this))
	if tb == 0 then
		--Create a Table to index recycled instances with their array size
		tb = s__Table_create()
		SaveInteger(Table__ht, Table__sizeK, LoadInteger(Table__ht, Table__sizeK, this), tb)
	end
	RemoveSavedInteger(Table__ht, Table__sizeK, this)
	SaveInteger(Table__ht, tb, this, LoadInteger(Table__ht, tb, 0))
	SaveInteger(Table__ht, tb, 0, this)
end

--Avoids hitting the op limit
function s__TableArray_clean()
	local tb = s__TableArray_tempTable
	local end_ = tb + 0x1000
	if end_ < s__TableArray_tempEnd then
		s__TableArray_tempTable = end_
		ForForce(bj_FORCE_PLAYER[0], s__TableArray_clean)
	else
		end_ = s__TableArray_tempEnd
	end
	while true do
		FlushChildHashtable(Table__ht, tb)
		tb = tb + 1
		if tb == end_ then break end
	end
end

--Flushes the TableArray and also destroys it. Doesn't get any more
--similar to the FlushParentHashtable native than this.
--
function s__TableArray_flush(this)
	s__TableArray_tempTable = this
	s__TableArray_tempEnd = this + LoadInteger(Table__ht, Table__sizeK, this)
	ForForce(bj_FORCE_PLAYER[0], s__TableArray_clean)
	s__TableArray_destroy(this)
end

function Table__CreateHandles()
	Table__ht = InitHashtable()
end

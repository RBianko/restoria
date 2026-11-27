EQUAL, NOT_EQUAL, LESS_THAN, LESS_THAN_OR_EQUAL, GREATER_THAN, GREATER_THAN_OR_EQUAL = {}, {}, {}, {}, {}, {}
local fired = {}
function IsTriggerEnabled(t) return true end
function TriggerEvaluate(t) return true end
function TriggerExecute(t) fired[#fired + 1] = t.name end
dofile(arg[1] .. "/src/core/variable_events.lua")
PKG_DE_UnitIndexEvent = 0
TriggerRegisterVariableEvent({name = "index"}, "PKG_DE_UnitIndexEvent", EQUAL, 1.00)
TriggerRegisterVariableEvent({name = "deindex"}, "PKG_DE_UnitIndexEvent", EQUAL, 2.00)
assert(PKG_DE_UnitIndexEvent == 0, "value kept when watched")
PKG_DE_UnitIndexEvent = 1.00
PKG_DE_UnitIndexEvent = 0.00
PKG_DE_UnitIndexEvent = 2
assert(PKG_DE_UnitIndexEvent == 2)
other = 5
other = 6
assert(other == 6, "unwatched globals untouched")
assert(table.concat(fired, ",") == "index,deindex", table.concat(fired, ","))
print("VARIABLE_EVENTS_OK")

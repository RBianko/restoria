local shown = {}
function GetLocalPlayer() return "p" end
function DisplayTimedTextToPlayer(p, x, y, d, msg) shown[#shown + 1] = msg end
local made = 0
function Condition(f) made = made + 1; return {fn = f} end
function Filter(f) made = made + 1; return {fn = f} end
local actions = {}
function TriggerAddAction(t, f) actions[#actions + 1] = f end
function TimerStart(t, d, p, f) if f then f() end end
function ForGroup(g, f) f() end
function ForForce(g, f) f() end
function EnumItemsInRect(r, fl, f) f() end
function EnumDestructablesInRect(r, fl, f) f() end
function CreateTimer() return {} end
local destroyed = 0
function DestroyBoolExpr(e) destroyed = destroyed + 1 end
dofile(arg[1] .. "/src/core/safe_callbacks.lua")
dofile(arg[1] .. "/src/core/timer_bj.lua")
local function cond() return true end
local c1, c2 = Condition(cond), Condition(cond)
assert(c1 == c2 and made == 1, "condition cache")
assert(c1.fn() == true, "guarded condition returns value")
assert(Filter(nil) ~= nil)
TriggerAddAction("t", function() local s = nil; return "a" .. s end)
actions[1]()
assert(#shown == 1 and shown[1]:find("concatenate"), shown[1])
for i = 1, 5 do actions[1]() end
assert(#shown == 3, "dedupe after 3")
local ran = false
TimerStart({}, 1, false, function() ran = true end)
assert(ran)
local t = CreateTimerBJ(false, 5)
assert(GetLastCreatedTimerBJ() == t)
local t2 = {}
assert(StartTimerBJ(t2, true, 2) == t2 and GetLastCreatedTimerBJ() == t2)
DestroyBoolExpr(c1)
assert(destroyed == 0, "cached boolexpr must survive")
DestroyBoolExpr({})
assert(destroyed == 1)
print("CALLBACKS_OK")

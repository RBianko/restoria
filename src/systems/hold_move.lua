HoldMove = {}

do
	local R = HoldMoveRules
	local ABILITY_ORDERS = 852000
	local ARROW_PATH = "UI\\Feedback\\Confirmation\\Confirmation.mdl"
	local states = {}
	local moveTriggers = {}
	local tracking = {}
	local bounds = nil
	local timer = nil
	local running = false
	local issuing = false
	local arrows = {}
	local arrowCounts = {}
	local lastArrows = {}

	local function stateOf(p)
		return states[GetPlayerId(p)]
	end

	-- Ability orders start at 852000: a unit on one is casting or channeling, and a move would cancel it.
	local function paused(unit)
		return Cast.active(unit) ~= nil or GetUnitCurrentOrder(unit) >= ABILITY_ORDERS
	end

	local function setMoveTracking(p, on)
		local id = GetPlayerId(p)
		local t = moveTriggers[id]
		if t == nil or tracking[id] == on then
			return
		end
		tracking[id] = on
		if on then
			EnableTrigger(t)
		else
			DisableTrigger(t)
		end
	end

	-- Created for every player; only the holder gets the model path, so handle counts stay in step.
	local function showArrow(id, x, y, now)
		local e = AddSpecialEffect(GetLocalPlayer() == Player(id) and ARROW_PATH or "", x, y)
		BlzSetSpecialEffectColor(e, 0, 255, 0)
		arrows[#arrows + 1] = {effect = e, at = now, id = id}
		arrowCounts[id] = (arrowCounts[id] or 0) + 1
		lastArrows[id] = e
	end

	-- Gone before the model's single 0.57 s sequence ends, so its last frame never lingers.
	local function expireArrows(now)
		for i = #arrows, 1, -1 do
			local a = arrows[i]
			if now - a.at >= R.TUNING.ARROW_LIFE - 1e-6 then
				BlzSetSpecialEffectAlpha(a.effect, 0)
				DestroyEffect(a.effect)
				if lastArrows[a.id] == a.effect then
					lastArrows[a.id] = nil
				end
				table.remove(arrows, i)
			end
		end
	end

	local function tick()
		local now = Clock.now()
		local busy = false
		for id = 0, bj_MAX_PLAYERS - 1 do
			local s = states[id]
			if s ~= nil then
				local orders, arrow = R.tick(s, now, paused)
				for i = 1, #orders do
					local o = orders[i]
					if UnitAlive(o.unit) then
						issuing = true
						IssuePointOrderById(o.unit, ORDER_move, o.x, o.y)
						issuing = false
					else
						R.lost(s, o.unit)
					end
				end
				if arrow ~= nil then
					showArrow(id, arrow.x, arrow.y, now)
				end
				if s.down and s.phase ~= "idle" then
					busy = true
				else
					setMoveTracking(Player(id), false)
				end
			end
		end
		expireArrows(now)
		if not busy and #arrows == 0 then
			running = false
			PauseTimer(timer)
		end
	end

	local function wake()
		if timer == nil then
			timer = CreateTimer()
		end
		if not running then
			running = true
			TimerStart(timer, R.TUNING.TICK, true, tick)
		end
	end

	function HoldMove.mouseDown(p, button, x, y)
		local s = stateOf(p)
		if s == nil then
			return
		end
		if button == MOUSE_BUTTON_TYPE_RIGHT then
			R.down(s, Clock.now(), x, y)
			if s.phase ~= "idle" then
				setMoveTracking(p, true)
				wake()
			end
		elseif button == MOUSE_BUTTON_TYPE_LEFT then
			R.left(s)
			setMoveTracking(p, false)
		end
	end

	function HoldMove.mouseUp(p, button)
		local s = stateOf(p)
		if s ~= nil and button == MOUSE_BUTTON_TYPE_RIGHT then
			R.up(s)
			setMoveTracking(p, false)
		end
	end

	function HoldMove.mouseMove(p, x, y)
		local s = stateOf(p)
		if s ~= nil then
			R.move(s, x, y)
		end
	end

	function HoldMove.enabled(p)
		local s = stateOf(p)
		return s ~= nil and s.enabled
	end

	function HoldMove.setEnabled(p, on)
		local s = stateOf(p)
		if s ~= nil then
			R.setEnabled(s, on)
			if not on then
				setMoveTracking(p, false)
			end
		end
	end

	function HoldMove.arrowCount(p)
		return arrowCounts[GetPlayerId(p)] or 0
	end

	function HoldMove.lastArrow(p)
		return lastArrows[GetPlayerId(p)]
	end

	function HoldMove.following(p)
		local s = stateOf(p)
		return s ~= nil and R.following(s)
	end

	local function onOrder(unit, kind, x, y)
		local s = stateOf(GetOwningPlayer(unit))
		if s ~= nil then
			R.order(s, Clock.now(), unit, kind, x, y, issuing)
		end
	end

	local function onPointOrder(unit)
		local id = GetIssuedOrderId()
		local kind = (id == ORDER_smart or id == ORDER_move) and "ground" or "other"
		onOrder(unit, kind, GetOrderPointX(), GetOrderPointY())
	end

	local function onTargetOrder(unit)
		onOrder(unit, GetIssuedOrderId() == ORDER_smart and "widget" or "other", 0, 0)
	end

	local function onImmediateOrder(unit)
		onOrder(unit, "other", 0, 0)
	end

	local function onLost(unit)
		local s = stateOf(GetOwningPlayer(unit))
		if s ~= nil then
			R.lost(s, unit)
		end
	end

	local function onDeselected(unit)
		local s = stateOf(GetTriggerPlayer())
		if s ~= nil then
			R.lost(s, unit)
		end
	end

	local function onToggle(p)
		local on = not HoldMove.enabled(p)
		HoldMove.setEnabled(p, on)
		DisplayTextToPlayer(p, 0, 0, "|cffffcc00Hold to move:|r " .. (on and "on" or "off"))
	end

	function HoldMove.init()
		bounds = {
			minX = GetRectMinX(bj_mapInitialPlayableArea), maxX = GetRectMaxX(bj_mapInitialPlayableArea),
			minY = GetRectMinY(bj_mapInitialPlayableArea), maxY = GetRectMaxY(bj_mapInitialPlayableArea),
		}
		local buttons = CreateTrigger()
		for id = 0, bj_MAX_PLAYERS - 1 do
			local p = Player(id)
			if GetPlayerController(p) == MAP_CONTROL_USER and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
				states[id] = R.new(bounds)
				TriggerRegisterPlayerEvent(buttons, p, EVENT_PLAYER_MOUSE_DOWN)
				TriggerRegisterPlayerEvent(buttons, p, EVENT_PLAYER_MOUSE_UP)
				local move = CreateTrigger()
				TriggerRegisterPlayerEvent(move, p, EVENT_PLAYER_MOUSE_MOVE)
				TriggerAddAction(move, function()
					HoldMove.mouseMove(GetTriggerPlayer(), BlzGetTriggerPlayerMouseX(), BlzGetTriggerPlayerMouseY())
				end)
				DisableTrigger(move)
				moveTriggers[id] = move
				tracking[id] = false
			end
		end
		TriggerAddAction(buttons, function()
			local p, button = GetTriggerPlayer(), BlzGetTriggerPlayerMouseButton()
			if GetTriggerEventId() == EVENT_PLAYER_MOUSE_DOWN then
				HoldMove.mouseDown(p, button, BlzGetTriggerPlayerMouseX(), BlzGetTriggerPlayerMouseY())
			else
				HoldMove.mouseUp(p, button)
			end
		end)
		Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, onPointOrder)
		Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, onTargetOrder)
		Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_ORDER, onImmediateOrder)
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onLost)
		Events.onUnit(EVENT_PLAYER_UNIT_DESELECTED, onDeselected)
		Events.onPlayerChat("-holdmove", true, onToggle)
	end
end

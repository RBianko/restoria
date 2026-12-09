Cast = {
	TIME_SCALE = 1.00,
	TICK = 0.05,
	HOLD_SLACK = 1.00,
	DISPLACE = 50.00,
	RANGE_SLACK = 300.00,
	PUSHBACK = 0.00,
	PUSHBACK_CAP = 0.80,
	MANA_SLACK = 0.01,
	SPEED_CAP = 0.50,
	FILLER_CC_LOCK = 10.00,
}

do
	local defs = {}
	local active = {}
	local byUnit = {}
	local grants = {}
	local listeners = {}
	local timer = nil
	local running = false
	local listening = false

	function Cast.timeFor(def, level, mods)
		local t = def.castTime
		if type(t) == "table" then
			t = t[level] or t[#t]
		elseif type(t) == "function" then
			t = t(level)
		end
		if mods ~= nil then
			if mods.instant then
				return 0.00
			end
			if mods.factor ~= nil then
				t = t * mods.factor
			end
			if mods.castingSpeed ~= nil and mods.castingSpeed > 0 then
				t = t / (1.00 + Cast.cappedSpeed(mods.castingSpeed))
			end
		end
		return math.max(0.00, (t or 0.00) * Cast.TIME_SCALE)
	end

	function Cast.cappedSpeed(castingSpeed)
		return math.max(0.00, math.min(castingSpeed or 0.00, Cast.SPEED_CAP))
	end

	-- A filler's cooldown is its own cast, so the button is ready the moment the cast lands.
	function Cast.fillerCooldown(def, time)
		if def.filler and time > 0 then
			return time
		end
		return nil
	end

	-- A filler's stun or root lands on a target once per FILLER_CC_LOCK seconds per caster.
	function Cast.takeControl(caster, target, store)
		store = store or SkillMarks
		if store.get(target, "filler_cc", caster) ~= nil then
			return false
		end
		store.add(target, "filler_cc", {owner = caster, duration = Cast.FILLER_CC_LOCK})
		return true
	end

	function Cast.step(s)
		if not s.alive then
			return "died"
		end
		-- The slack only absorbs float error on an exact-cost cast; the charge at the finish is clamped at 0.
		local short = (s.cost or 0) > 0 and (s.mana or 0) < s.cost - Cast.MANA_SLACK
		if s.ended then
			if s.now < s.deadline - Cast.TICK then
				return "cancel"
			end
			return short and "mana" or "done"
		end
		if short then
			return "mana"
		end
		if (s.moved2 or 0) > Cast.DISPLACE * Cast.DISPLACE then
			return "moved"
		end
		if s.target ~= nil then
			if not s.targetAlive or not s.targetSeen then
				return "lost"
			end
			local reach = (s.range or 0) + Cast.RANGE_SLACK
			if s.range ~= nil and s.distance2 > reach * reach then
				return "range"
			end
		end
		if s.now >= s.deadline then
			return "done"
		end
		return "tick"
	end

	-- Mana is charged only when a cast lands; every interrupt but a removal gives the cooldown back.
	function Cast.settle(reason)
		if reason == "done" then
			return true, false
		end
		return false, reason ~= "removed"
	end

	function Cast.takeInstant(list, id, now)
		if list == nil then
			return false
		end
		for i = #list, 1, -1 do
			local g = list[i]
			if g.charges <= 0 or (g.expires ~= nil and g.expires <= now) then
				table.remove(list, i)
			end
		end
		for i = 1, #list do
			local g = list[i]
			if g.codes == nil or g.codes[id] then
				g.charges = g.charges - 1
				if g.charges <= 0 then
					table.remove(list, i)
				end
				return true
			end
		end
		return false
	end

	function Cast.pushed(state, seconds)
		local room = state.started + state.time + Cast.PUSHBACK_CAP - state.deadline
		local add = math.max(0.00, math.min(seconds, room))
		state.deadline = state.deadline + add
		return add
	end

	function Cast.on(fn)
		assert(type(fn) == "function", "Cast.on: fn must be a function")
		listeners[#listeners + 1] = fn
	end

	local function emit(event, state, reason)
		for i = 1, #listeners do
			SafeCall(listeners[i], event, state, reason)
		end
	end

	function Cast.active(unit)
		return byUnit[unit]
	end

	function Cast.definition(abilityId)
		if type(abilityId) == "string" then
			abilityId = FourCC(abilityId)
		end
		return defs[abilityId]
	end

	local function sleep()
		if running and #active == 0 and CastBar.overheadCount() == 0 then
			running = false
			PauseTimer(timer)
		end
	end

	local function remove(state)
		if byUnit[state.caster] == state then
			byUnit[state.caster] = nil
		end
		for i = #active, 1, -1 do
			if active[i] == state then
				table.remove(active, i)
			end
		end
		sleep()
	end

	local function stopHold(caster)
		if UnitAlive(caster) then
			IssueImmediateOrder(caster, "stop")
		end
	end

	-- The state leaves the table before the stop order, so the end-cast that order fires is ignored.
	local function finish(state, holding)
		remove(state)
		state.result = "done"
		if holding then
			stopHold(state.caster)
		end
		local caster, id = state.caster, state.id
		if state.owed then
			state.owed = false
			state.charged = state.mana
			SetUnitState(caster, UNIT_STATE_MANA, math.max(0.00, GetUnitState(caster, UNIT_STATE_MANA) - state.mana))
		end
		if state.fillerCooldown ~= nil then
			BlzEndUnitAbilityCooldown(caster, id)
		end
		CastBar.stop(state, "done")
		SafeCall(state.def.handler, caster, state.target, state.level, state.x, state.y)
		Spells.cast(caster, id, state.target, state.level, state.x, state.y)
		emit("finish", state)
	end

	local function interrupt(state, reason, holding)
		remove(state)
		state.result = reason
		state.owed = false
		local caster, id = state.caster, state.id
		local _, cooldown = Cast.settle(reason)
		if cooldown then
			BlzEndUnitAbilityCooldown(caster, id)
		end
		if holding then
			stopHold(caster)
		end
		CastBar.stop(state, reason)
		emit("interrupt", state, reason)
	end

	function Cast.interrupt(unit, reason)
		local state = byUnit[unit]
		if state == nil then
			return false
		end
		interrupt(state, reason or "script", true)
		return true
	end

	local function check(state, now)
		local caster, target = state.caster, state.target
		local dx, dy = GetUnitX(caster) - state.x0, GetUnitY(caster) - state.y0
		local facts = {
			alive = UnitAlive(caster), now = now, deadline = state.deadline, moved2 = dx * dx + dy * dy,
			target = target, range = state.range, distance2 = 0.00,
			cost = state.owed and state.mana or 0, mana = GetUnitState(caster, UNIT_STATE_MANA),
		}
		if target ~= nil then
			facts.targetAlive = UnitAlive(target)
			facts.targetSeen = not IsUnitHidden(target) and IsUnitVisible(target, GetOwningPlayer(caster))
			local tx, ty = GetUnitX(target) - GetUnitX(caster), GetUnitY(target) - GetUnitY(caster)
			facts.distance2 = tx * tx + ty * ty
		end
		return Cast.step(facts)
	end

	local function tick()
		local now = Clock.now()
		local list = {}
		for i = 1, #active do
			list[i] = active[i]
		end
		for i = 1, #list do
			local state = list[i]
			if byUnit[state.caster] == state then
				local next = check(state, now)
				if next == "done" then
					finish(state, true)
				elseif next == "died" then
					interrupt(state, next, false)
				elseif next ~= "tick" then
					interrupt(state, next, true)
				end
			end
		end
		CastBar.tickOverhead(now)
		sleep()
	end

	function Cast.wake()
		if timer == nil then
			timer = CreateTimer()
		end
		if not running then
			running = true
			TimerStart(timer, Cast.TICK, true, tick)
		end
	end

	local function levelOf(caster, id)
		return GetUnitAbilityLevel(caster, id)
	end

	-- The engine reads the follow-through when the channel starts, so the hold always outlasts the cast time.
	local function onChannel(caster)
		local def = defs[GetSpellAbilityId()]
		if def == nil then
			return
		end
		local level = levelOf(caster, def.id)
		local hold = Cast.timeFor(def, level, {castingSpeed = Stats.get(caster, "castingSpeed")}) + Cast.HOLD_SLACK
		BlzSetAbilityRealLevelField(BlzGetUnitAbility(caster, def.id), ABILITY_RLF_FOLLOW_THROUGH_TIME, level - 1, hold)
	end

	local function onEndCast(caster)
		local state = byUnit[caster]
		if state == nil or GetSpellAbilityId() ~= state.id then
			return
		end
		local next = Cast.step({
			alive = UnitAlive(caster), ended = true, now = Clock.now(), deadline = state.deadline,
			cost = state.owed and state.mana or 0, mana = GetUnitState(caster, UNIT_STATE_MANA),
		})
		if next == "done" then
			finish(state, false)
			return
		end
		interrupt(state, next, false)
		-- A stunned caster re-casts by itself when the stun ends (cooldown back, mana never left); a stop during the stun drops that.
		local check = CreateTimer()
		TimerStart(check, 0.00, false, function()
			DestroyTimer(check)
			if UnitAlive(caster) and GetUnitCurrentOrder(caster) == ORDER_stunned then
				IssueImmediateOrder(caster, "stop")
			end
		end)
	end

	local function onDamage(event)
		local state = event.target ~= nil and byUnit[event.target] or nil
		if state ~= nil and Cast.PUSHBACK > 0 and event.amount > 0 and event.source ~= nil
			and IsUnitEnemy(event.source, GetOwningPlayer(event.target)) then
			Cast.pushed(state, Cast.PUSHBACK)
		end
	end

	local function listen()
		if listening then
			return
		end
		listening = true
		Events.onUnit(EVENT_PLAYER_UNIT_SPELL_CHANNEL, onChannel)
		Events.onUnit(EVENT_PLAYER_UNIT_SPELL_ENDCAST, onEndCast)
	end

	function Cast.define(def)
		assert(defs[def.id] == nil, "Cast.define: ability defined twice")
		defs[def.id] = def
		listen()
	end

	local function tellInstant(caster)
		local left = Cast.instantCharges(caster)
		if left > 0 then
			SafeCall(BuffBar.refresh, caster, "cast_instant", {stacks = left})
		else
			grants[caster].show = nil
			SafeCall(BuffBar.hide, caster, "cast_instant")
		end
	end

	function Cast.begin(caster, def, target, level, x, y)
		local old = byUnit[caster]
		if old ~= nil then
			interrupt(old, "cancel", false)
		end
		local id = def.id
		local now = Clock.now()
		local instant = Cast.takeInstant(grants[caster], id, now)
		local grantShown = instant and grants[caster].show ~= nil
		local time = Cast.timeFor(def, level, {instant = instant, castingSpeed = Stats.get(caster, "castingSpeed")})
		local state = {
			caster = caster, def = def, id = id, level = level, target = target, x = x, y = y,
			started = now, time = time, deadline = now + time, instant = instant,
			mana = BlzGetUnitAbilityManaCost(caster, id, level - 1),
			x0 = GetUnitX(caster), y0 = GetUnitY(caster),
			label = def.label or GetObjectName(id),
		}
		if target ~= nil then
			state.range = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, id), ABILITY_RLF_CAST_RANGE, level - 1)
		end
		-- The engine took the cost before this event; it goes back now and is charged again only when the cast lands.
		if time > 0 and state.mana > 0 then
			state.owed = true
			SetUnitState(caster, UNIT_STATE_MANA, GetUnitState(caster, UNIT_STATE_MANA) + state.mana)
		end
		local cooldown = Cast.fillerCooldown(def, time)
		if cooldown ~= nil then
			state.fillerCooldown = cooldown
			BlzStartUnitAbilityCooldown(caster, id, cooldown)
		end
		emit("start", state)
		if time <= 0 then
			local stop = CreateTimer()
			TimerStart(stop, 0.00, false, function()
				DestroyTimer(stop)
				if byUnit[caster] == nil then
					stopHold(caster)
				end
			end)
			finish(state, false)
			if grantShown then
				tellInstant(caster)
			end
			return state
		end
		byUnit[caster] = state
		active[#active + 1] = state
		CastBar.start(state)
		Cast.wake()
		if grantShown then
			tellInstant(caster)
		end
		return state
	end

	function Cast.grantInstant(unit, opts)
		opts = opts or {}
		local codes = nil
		if opts.codes ~= nil then
			codes = {}
			for i = 1, #opts.codes do
				local code = opts.codes[i]
				codes[type(code) == "string" and FourCC(code) or code] = true
			end
		end
		local list = grants[unit]
		if list == nil then
			list = {}
			grants[unit] = list
		end
		list[#list + 1] = {
			codes = codes, charges = opts.charges or 1,
			expires = opts.duration ~= nil and Clock.now() + opts.duration or nil,
		}
		if opts.show ~= nil then
			list.show = opts.show
			SafeCall(BuffBar.show, unit, "cast_instant", {name = opts.show.name, icon = opts.show.icon, tip = opts.show.tip,
				duration = opts.duration, stacks = Cast.instantCharges(unit)})
		end
	end

	function Cast.instantCharges(unit)
		local list, now, total = grants[unit], Clock.now(), 0
		if list ~= nil then
			for i = 1, #list do
				if list[i].expires == nil or list[i].expires > now then
					total = total + list[i].charges
				end
			end
		end
		return total
	end

	Damage.onAfter(onDamage)

	function Cast.init()
		CastBar.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			local state = byUnit[unit]
			if state ~= nil then
				remove(state)
				state.result = "removed"
				CastBar.stop(state, "removed")
				emit("interrupt", state, "removed")
			end
			grants[unit] = nil
		end)
	end
end

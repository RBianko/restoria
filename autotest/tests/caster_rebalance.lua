do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local log = {}
	Cast.on(function(event, state, reason)
		log[#log + 1] = {event = event, caster = state.caster, id = state.id, reason = reason, at = Clock.fine(), state = state,
			cd = BlzGetUnitAbilityCooldownRemaining(state.caster, state.id)}
	end)
	local controls = {}
	local originalDummy = DummyCast.target
	DummyCast.target = function(source, code, level, order, target)
		local ok, dummy = originalDummy(source, code, level, order, target)
		controls[#controls + 1] = {source = source, code = code, target = target, ok = ok, at = Clock.fine()}
		return ok, dummy
	end
	-- Stats only count for a player's hero, so the tests stand the caster in as udg_HeroPlayer[1].
	local speed = {}
	Stats.addSource(function(unit, totals)
		if speed[unit] ~= nil then
			totals.castingSpeed = totals.castingSpeed + speed[unit]
		end
	end, {live = true})

	local hits = {}
	Damage.onAfter(function(e)
		if not e.isAttack and e.amount > 0.001 then
			hits[#hits + 1] = {source = e.source, target = e.target, amount = e.amount, at = Clock.fine()}
		end
	end)

	local spawned = {}

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function test(name, fn)
		AT_Test(name, function()
			local previous = udg_HeroPlayer[1]
			local ok, err = pcall(fn)
			udg_HeroPlayer[1] = previous
			for i = #spawned, 1, -1 do
				speed[spawned[i]] = nil
				RemoveUnit(spawned[i])
				spawned[i] = nil
			end
			Cast.TIME_SCALE = 1.00
			Cast.FILLER_CC_LOCK = 10.00
			if not ok then
				error(err, 0)
			end
		end)
	end

	local function hero(code, skill, level)
		local x, y = spot()
		local u = CreateUnit(P, FourCC(code), x, y, 0)
		spawned[#spawned + 1] = u
		SetUnitInvulnerable(u, true)
		SetHeroLevel(u, 40, false)
		BlzSetUnitMaxMana(u, 1000)
		BlzSetUnitRealField(u, UNIT_RF_MANA_REGENERATION, 0)
		SetUnitState(u, UNIT_STATE_MANA, 1000)
		local id = FourCC(skill)
		if GetUnitAbilityLevel(u, id) == 0 then
			UnitAddAbility(u, id)
		end
		SetUnitAbilityLevel(u, id, level or 3)
		return u
	end

	local function enemy(dx, dy, awake)
		local x, y = spot()
		local u = CreateUnit(AGGRO, FourCC("hfoo"), x + dx, y + (dy or 0), 180)
		spawned[#spawned + 1] = u
		BlzSetUnitMaxHP(u, 100000)
		SetWidgetLife(u, 100000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		if awake then
			IssueImmediateOrder(u, "holdposition")
		else
			PauseUnit(u, true)
		end
		return u
	end

	local function last(caster, event, since)
		for i = #log, since + 1, -1 do
			if log[i].caster == caster and (event == nil or log[i].event == event) then
				return log[i]
			end
		end
		return nil
	end

	local function count(caster, event, since)
		local n = 0
		for i = since + 1, #log do
			if log[i].caster == caster and log[i].event == event then
				n = n + 1
			end
		end
		return n
	end

	local function controlsOn(code, target, since)
		local n = 0
		for i = since + 1, #controls do
			if controls[i].code == code and controls[i].target == target then
				n = n + 1
			end
		end
		return n
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.01)
	end

	-- Five Ice Magic casts, each ordered as soon as the one before lands; a press during the second is refused.
	test("caster_filler_chain", function()
		local mage = hero("H00H", "A01G")
		local target = enemy(400)
		local id = FourCC("A01G")
		local since = #log
		local refused, sameCast = nil, nil
		local function press()
			return IssueTargetOrder(mage, "magicleash", target)
		end
		local t0 = Clock.fine()
		AT_Check(press(), "first order rejected")
		AT_Check(AT_WaitUntil(function() return count(mage, "start", since) >= 1 end, 2, 0.02), "first cast did not start")
		local done = 1
		while done < 5 do
			AT_Check(AT_WaitUntil(function() return count(mage, "finish", since) >= done end, 3, 0.01), "cast " .. done .. " did not land")
			local finish = last(mage, "finish", since)
			AT_Check(finish.cd <= 0.05, "cooldown " .. finish.cd .. " left when cast " .. done .. " landed")
			AT_Check(press(), "order " .. (done + 1) .. " right after the landing rejected, cooldown " .. BlzGetUnitAbilityCooldownRemaining(mage, id))
			done = done + 1
			if done == 2 then
				AT_Check(AT_WaitUntil(function() return count(mage, "start", since) >= 2 end, 2, 0.02), "second cast did not start")
				local state = Cast.active(mage)
				AT_Wait(0.4)
				refused = not IssueTargetOrder(mage, "magicleash", target)
				sameCast = Cast.active(mage) == state
			end
		end
		AT_Check(AT_WaitUntil(function() return count(mage, "finish", since) >= 5 end, 3, 0.01), "cast 5 did not land")
		local total = last(mage, "finish", since).at - t0
		local cycle = BlzGetUnitRealField(mage, UNIT_RF_CAST_POINT) + 1.5
		AT_Log(string.format("INFO caster_filler_chain: 5 casts in %.2f s (5 x %.2f = %.2f), interrupts %d", total, cycle, 5 * cycle, count(mage, "interrupt", since)))
		AT_Check(refused, "a second order during the cast was accepted")
		AT_Check(sameCast, "the second order broke the cast")
		AT_Equal(count(mage, "interrupt", since), 0, "interrupts in the chain")
		AT_Equal(count(mage, "finish", since), 5, "casts landed")
		AT_Check(math.abs(total - 5 * cycle) <= 0.3 + 5 * 0.06, "five casts took " .. total .. " s, expected " .. 5 * cycle)
	end)

	test("caster_filler_casting_speed", function()
		local mage = hero("H00H", "A01G")
		udg_HeroPlayer[1] = mage
		local target = enemy(400)
		local id = FourCC("A01G")
		for _, case in ipairs({{speed = 0.25, time = 1.2}, {speed = 0.8, time = 1.5 / 1.8}, {speed = 1.0, time = 0.75}, {speed = 4.0, time = 0.3}}) do
			speed[mage] = case.speed
			BlzEndUnitAbilityCooldown(mage, id)
			local since = #log
			AT_Check(IssueTargetOrder(mage, "magicleash", target), "order rejected")
			AT_Check(AT_WaitUntil(function() return last(mage, "start", since) ~= nil end, 2, 0.02), "no cast")
			local start = last(mage, "start", since)
			AT_Log(string.format("INFO caster_filler_casting_speed %.2f: cast %.3f s, cooldown at the start %.3f", case.speed, start.state.time, start.cd))
			AT_Check(near(start.state.time, case.time, 0.001), "cast time " .. start.state.time .. " with Casting Speed " .. case.speed)
			AT_Check(near(start.cd, case.time, 0.02), "cooldown " .. start.cd .. " with Casting Speed " .. case.speed)
			AT_Check(AT_WaitUntil(function() return last(mage, "finish", since) ~= nil end, 2, 0.02), "no finish")
			local finish = last(mage, "finish", since)
			local took = finish.at - start.at
			AT_Check(math.abs(took - case.time) <= 0.1, "landed after " .. took .. " s")
			AT_Check(finish.cd <= 0.05, "cooldown " .. finish.cd .. " left at the landing with Casting Speed " .. case.speed)
			AT_Equal(count(mage, "interrupt", since), 0, "interrupts with Casting Speed " .. case.speed)
		end
	end)

	test("caster_filler_interrupt_refund", function()
		local mage = hero("H00H", "A01G")
		local target = enemy(400)
		local id = FourCC("A01G")
		local mana = GetUnitState(mage, UNIT_STATE_MANA)
		local since = #log
		AT_Check(IssueTargetOrder(mage, "magicleash", target), "order rejected")
		AT_Check(AT_WaitUntil(function() return last(mage, "start", since) ~= nil end, 2, 0.02), "no cast")
		AT_Wait(0.5)
		AT_Check(BlzGetUnitAbilityCooldownRemaining(mage, id) > 0.5, "no cooldown during the cast")
		AT_Check(IssuePointOrder(mage, "move", GetUnitX(mage) - 300, GetUnitY(mage)), "move rejected")
		AT_Check(AT_WaitUntil(function() return last(mage, "interrupt", since) ~= nil end, 1, 0.02), "no interrupt")
		AT_Check(near(GetUnitState(mage, UNIT_STATE_MANA), mana, 0.01), "mana " .. GetUnitState(mage, UNIT_STATE_MANA) .. ", before " .. mana)
		AT_Check(BlzGetUnitAbilityCooldownRemaining(mage, id) < 0.01, "cooldown left " .. BlzGetUnitAbilityCooldownRemaining(mage, id))
	end)

	-- The lock is shortened to 4 s here; caster_filler_data pins the production 10 s.
	local LOCKED = {
		{hero = "H00J", code = "A01J", order = "hex", dummy = "A3E2"},
		{hero = "H00G", code = "A01H", order = "sleep", dummy = "A3E3"},
		{hero = "H00T", code = "A2K3", order = "entanglingroots", dummy = "A3D1"},
	}
	test("caster_filler_cc_lock", function()
		for _, spec in ipairs(LOCKED) do
			Cast.FILLER_CC_LOCK = 4.00
			Cast.TIME_SCALE = 0.50
			local caster = hero(spec.hero, spec.code)
			local target = enemy(350, 0, true)
			local other = enemy(350, 200, true)
			local since, mark = #controls, #log
			local function castOn(u)
				local before = count(caster, "finish", mark)
				AT_Check(AT_WaitUntil(function() return BlzGetUnitAbilityCooldownRemaining(caster, FourCC(spec.code)) <= 0 end, 3, 0.02), spec.code .. " never ready")
				AT_Check(IssueTargetOrder(caster, spec.order, u), spec.code .. " order rejected")
				AT_Check(AT_WaitUntil(function() return count(caster, "finish", mark) > before end, 3, 0.02), spec.code .. " did not land")
				AT_Wait(0.05)
			end
			castOn(target)
			local first = Clock.fine()
			AT_Equal(controlsOn(spec.dummy, target, since), 1, spec.code .. " first cast stuns")
			castOn(target)
			castOn(target)
			AT_Check(Clock.fine() - first < Cast.FILLER_CC_LOCK, spec.code .. " casts too slow for the lock test")
			AT_Equal(controlsOn(spec.dummy, target, since), 1, spec.code .. " stuns again inside the lock")
			castOn(other)
			AT_Equal(controlsOn(spec.dummy, other, since), 1, spec.code .. " another target is not locked")
			AT_Wait(math.max(0, first + Cast.FILLER_CC_LOCK + 0.2 - Clock.fine()))
			castOn(target)
			AT_Equal(controlsOn(spec.dummy, target, since), 2, spec.code .. " stuns again after the lock")
			AT_Log("INFO caster_filler_cc_lock " .. spec.code .. ": " .. count(caster, "finish", mark) .. " casts, stuns on the target " .. controlsOn(spec.dummy, target, since))
		end
	end)

	local function hitsOn(source, target, since)
		local list = {}
		for i = since + 1, #hits do
			if hits[i].source == source and hits[i].target == target then
				list[#list + 1] = hits[i]
			end
		end
		return list
	end

	test("overlord_siphon_casting_speed", function()
		local overlord = hero("H003", "A2O1", 1)
		udg_HeroPlayer[1] = overlord
		local target = enemy(400)
		local id = FourCC("A2O1")
		speed[overlord] = 0.25
		local since = #hits
		local t0 = Clock.fine()
		AT_Check(IssueTargetOrder(overlord, "drain", target), "drain rejected")
		AT_Check(AT_WaitUntil(function() return #hitsOn(overlord, target, since) >= 1 end, 2, 0.02), "no first pulse")
		local cooldown = BlzGetUnitAbilityCooldownRemaining(overlord, id)
		AT_Check(AT_WaitUntil(function() return #hitsOn(overlord, target, since) >= 8 end, 4, 0.02), "no 8 pulses")
		local list = hitsOn(overlord, target, since)
		local span = list[8].at - list[1].at
		AT_Wait(0.1)
		local order = GetUnitCurrentOrder(overlord)
		AT_Wait(0.6)
		AT_Log(string.format("INFO overlord_siphon_casting_speed: pulses %d, first to 8th %.2f s, cooldown after the first %.2f, order after %d",
			#hitsOn(overlord, target, since), span, cooldown, order))
		AT_Check(math.abs(span - 7 * 0.4) <= 0.1, "pulses 0.4 s apart with 25 % Casting Speed: " .. span)
		AT_Check(cooldown <= 3.2 and cooldown >= 2.6, "cooldown " .. cooldown .. " after the first pulse, the channel is 3.2 s")
		AT_Equal(#hitsOn(overlord, target, since), 8, "pulses")
		AT_Check(order ~= OrderId("drain"), "the Overlord still channels after the 8th pulse")
		AT_Check(BlzGetUnitAbilityCooldownRemaining(overlord, id) <= 0.01, "Soul Siphon not ready after its channel")
		AT_Check(math.abs(list[1].at - t0 - BlzGetUnitRealField(overlord, UNIT_RF_CAST_POINT) - 0.4) <= 0.15, "first pulse " .. (list[1].at - t0) .. " s after the order")
	end)

	test("overlord_siphon_high_speed", function()
		local overlord = hero("H003", "A2O1", 1)
		udg_HeroPlayer[1] = overlord
		local target = enemy(400)
		local id = FourCC("A2O1")
		speed[overlord] = 3.00
		local since = #hits
		AT_Check(IssueTargetOrder(overlord, "drain", target), "drain rejected")
		AT_Check(AT_WaitUntil(function() return #hitsOn(overlord, target, since) >= 8 end, 3, 0.02), "no 8 pulses")
		local list = hitsOn(overlord, target, since)
		local span = list[8].at - list[1].at
		AT_Wait(0.6)
		AT_Log(string.format("INFO overlord_siphon_high_speed: pulses %d, first to 8th %.3f s", #hitsOn(overlord, target, since), span))
		AT_Check(math.abs(span - 7 * 0.125) <= 0.1, "pulses 0.125 s apart with 300 % Casting Speed: " .. span)
		AT_Equal(#hitsOn(overlord, target, since), 8, "pulses")
		AT_Check(GetUnitCurrentOrder(overlord) ~= OrderId("drain"), "the Overlord still channels after the 8th pulse")
		AT_Check(BlzGetUnitAbilityCooldownRemaining(overlord, id) <= 0.01, "Soul Siphon not ready after its channel")
	end)

	-- Wellspring refunds every spell of its 10 s until the cap is spent.
	test("wellspring_refunds_every_spell", function()
		local prophet = hero("H00V", "A2P2", 1)
		local mage = hero("H00H", "A01G", 3)
		SetUnitX(mage, GetUnitX(prophet) + 150)
		local target = enemy(400)
		AT_Check(IssueTargetOrder(prophet, "innerfire", mage), "Wellspring rejected")
		AT_Check(AT_WaitUntil(function() return Prophet.springOf(mage) ~= nil end, 2, 0.05), "no Wellspring")
		local spring = Prophet.springOf(mage)
		spring.regen = 0
		local cost = BlzGetUnitAbilityManaCost(mage, FourCC("A01G"), 2)
		local since = #log
		for i = 1, 3 do
			SetUnitState(mage, UNIT_STATE_MANA, 1000)
			local before = count(mage, "finish", since)
			AT_Check(AT_WaitUntil(function() return BlzGetUnitAbilityCooldownRemaining(mage, FourCC("A01G")) <= 0 end, 3, 0.02), "Ice Magic never ready")
			AT_Check(IssueTargetOrder(mage, "magicleash", target), "Ice Magic rejected")
			AT_Check(AT_WaitUntil(function() return count(mage, "finish", since) > before end, 3, 0.02), "Ice Magic did not land")
			local mana = GetUnitState(mage, UNIT_STATE_MANA)
			AT_Check(mana > 999.5, "cast " .. i .. " was not refunded: mana " .. mana .. " of 1000")
		end
		AT_Equal(spring.left, spring.cap - 3 * cost, "budget left")
		spring.left = cost - 1
		SetUnitState(mage, UNIT_STATE_MANA, 1000)
		AT_Check(IssueTargetOrder(mage, "magicleash", target), "Ice Magic rejected")
		AT_Check(AT_WaitUntil(function() return count(mage, "finish", since) >= 4 end, 3, 0.02), "Ice Magic did not land")
		AT_Check(math.abs(GetUnitState(mage, UNIT_STATE_MANA) - 999) < 0.5, "the last of the budget refunds only what is left: " .. GetUnitState(mage, UNIT_STATE_MANA))
		AT_Equal(spring.left, 0, "budget spent")
	end)

	test("caster_filler_data", function()
		AT_Check(near(Cast.FILLER_CC_LOCK, 10.00), "production lock 10 s")
		AT_Check(Cast.SPEED_CAP == nil, "Casting Speed has no cap")
		AT_Check(near(Overlord.SIPHON_STEP_MIN, 0.05, 0.0001), "Soul Siphon minimum pulse 0.05 s")
		for _, code in ipairs({"A01G", "A01J", "A00T", "A01H", "A016", "A2S3", "A2E1", "A2K3"}) do
			local def = Cast.definition(code)
			AT_Check(def ~= nil and def.filler, code .. " is a filler")
			for level = 1, 5 do
				AT_Check(near(BlzGetAbilityCooldown(FourCC(code), level - 1), Cast.timeFor(def, level), 0.001), code .. " object cooldown at " .. level .. " is the cast time")
			end
		end
	end)

	local distance = nil
	local function look(u)
		distance = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
		SelectUnitForPlayerSingle(u, P)
		SetCameraPosition(GetUnitX(u) + 200, GetUnitY(u))
		SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 1400, 0)
		BossMeter.hide(P)
		ClearTextMessages()
		AT_Wait(0.6)
	end

	local function shot(name, hold)
		AT_Log("INFO SCREENSHOT " .. name)
		AT_Wait(hold)
	end

	-- The casts run at half speed so the capture lands mid-cast.
	test("caster_filler_screenshot", function()
		Cast.TIME_SCALE = 2.00
		local mage = hero("H00H", "A01G")
		local target = enemy(400)
		local id = FourCC("A01G")
		look(mage)
		local since = #log
		AT_Check(IssueTargetOrder(mage, "magicleash", target), "first order rejected")
		AT_Check(AT_WaitUntil(function() return count(mage, "finish", since) >= 1 end, 5, 0.01), "first cast did not land")
		AT_Check(IssueTargetOrder(mage, "magicleash", target), "second order rejected")
		AT_Check(AT_WaitUntil(function() return count(mage, "start", since) >= 2 end, 2, 0.02), "second cast did not start")
		AT_Wait(0.6)
		local start = last(mage, "start", since)
		AT_Log(string.format("INFO caster_filler_screenshot: %.2f s into a %.2f s cast, cooldown %.2f s", Clock.fine() - start.at, start.state.time, BlzGetUnitAbilityCooldownRemaining(mage, id)))
		shot("caster_filler_second_cast", 1.2)
		AT_Check(Cast.active(mage) == start.state, "the second cast ended before the capture")
		AT_Check(AT_WaitUntil(function() return count(mage, "finish", since) >= 2 end, 3, 0.02), "second cast did not land")
		SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, distance, 0)
	end)

	test("frost_nova_screenshot", function()
		local sorcerer = hero("H00U", "A2S3", 1)
		local target = enemy(450, 0, true)
		local pack = {enemy(560, 90, true), enemy(560, -90, true), enemy(380, 150, true), enemy(380, -150, true)}
		look(sorcerer)
		local since = #log
		AT_Check(IssueTargetOrder(sorcerer, "frostnova", target), "Frost Nova rejected")
		AT_Check(AT_WaitUntil(function() return count(sorcerer, "finish", since) >= 1 end, 4, 0.01), "Frost Nova did not land")
		shot("frost_nova_land", 1.2)
		local slowed = GetUnitAbilityLevel(target, FourCC("Bfro")) > 0
		local chilled = 0
		for _, u in ipairs(pack) do
			chilled = chilled + (GetUnitAbilityLevel(u, FourCC("Bfro")) > 0 and 1 or 0)
		end
		AT_Log("INFO frost_nova_screenshot: Bfro on the target " .. tostring(slowed) .. ", on the pack " .. chilled .. " of " .. #pack)
		shot("frost_nova_slow", 1.5)
		SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, distance, 0)
		AT_Check(slowed, "no slow buff on the main target")
	end)
end

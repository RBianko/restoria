do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local FIXTURE = FourCC("A3C1")
	local ORDER = "doom"
	local fixtureTime = 1.00
	local effects = {}
	local log = {}

	Spells.register("A3C1", function(caster, target, level)
		effects[#effects + 1] = {caster = caster, target = target, level = level, at = Clock.now()}
	end, {castTime = function() return fixtureTime end, label = "Cast fixture"})

	Cast.on(function(event, state, reason)
		log[#log + 1] = {event = event, caster = state.caster, id = state.id, reason = reason, at = Clock.now(), state = state,
			mana = GetUnitState(state.caster, UNIT_STATE_MANA)}
	end)

	local spawned = {}

	local function cleanup()
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
		fixtureTime = 1.00
		Cast.TIME_SCALE = 1.00
	end

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function caster(code)
		local x, y = spot()
		local u = CreateUnit(P, FourCC(code or "H001"), x, y, 0)
		spawned[#spawned + 1] = u
		SetHeroLevel(u, 30, false)
		UnitAddAbility(u, FIXTURE)
		BlzSetUnitMaxMana(u, 1000)
		BlzSetUnitRealField(u, UNIT_RF_MANA_REGENERATION, 0)
		SetUnitState(u, UNIT_STATE_MANA, 500)
		return u
	end

	local function enemy(dx)
		local x, y = spot()
		local u = CreateUnit(AGGRO, FourCC("hfoo"), x + dx, y, 180)
		spawned[#spawned + 1] = u
		BlzSetUnitMaxHP(u, 100000)
		SetWidgetLife(u, 100000)
		PauseUnit(u, true)
		return u
	end

	local function effectsOf(u)
		local n = 0
		for _, e in ipairs(effects) do
			if e.caster == u then
				n = n + 1
			end
		end
		return n
	end

	local function last(u, event)
		for i = #log, 1, -1 do
			if log[i].caster == u and (event == nil or log[i].event == event) then
				return log[i]
			end
		end
		return nil
	end

	local function test(name, fn)
		AT_Test(name, function()
			local ok, err = pcall(fn)
			cleanup()
			if not ok then
				error(err, 0)
			end
		end)
	end

	-- Orders the fixture and waits for the cast to start; returns the mana right before the order.
	local function begin(hero, target, mana)
		mana = mana or 500
		SetUnitState(hero, UNIT_STATE_MANA, mana)
		BlzEndUnitAbilityCooldown(hero, FIXTURE)
		local since = #log
		AT_Check(IssueTargetOrder(hero, ORDER, target), "fixture order rejected")
		AT_Check(AT_WaitUntil(function()
			local e = last(hero, "start")
			return e ~= nil and #log > since
		end, 2, 0.05), "cast did not start")
		return mana
	end

	local function stunned(hero)
		local x, y = spot()
		local source = CreateUnit(AGGRO, FourCC("hfoo"), x, y - 300, 90)
		spawned[#spawned + 1] = source
		PauseUnit(source, true)
		AT_Check(DummyCast.target(source, "A2S6", 1, "creepthunderbolt", hero), "stun dummy order rejected")
	end

	local function silenced(hero)
		local x, y = spot()
		local source = CreateUnit(AGGRO, FourCC("hfoo"), x, y - 300, 90)
		spawned[#spawned + 1] = source
		PauseUnit(source, true)
		AT_Check(DummyCast.point(source, "A2K6", 1, "silence", GetUnitX(hero), GetUnitY(hero)), "silence dummy order rejected")
	end

	test("cast_completes", function()
		local hero = caster()
		local target = enemy(500)
		local before = begin(hero, target)
		local started = last(hero, "start").at
		AT_Check(Cast.active(hero) ~= nil, "no active cast")
		AT_Wait(0.7)
		AT_Equal(effectsOf(hero), 0, "effect before the deadline")
		AT_Check(AT_WaitUntil(function() return effectsOf(hero) == 1 end, 0.8, 0.05), "no effect after the deadline")
		local took = effects[#effects].at - started
		AT_Log("INFO cast_completes: effect " .. string.format("%.2f", took) .. " s after the start")
		AT_Check(took >= 0.95 and took <= 1.15, "effect at " .. took)
		AT_Equal(effects[#effects].target, target, "target passed")
		AT_Equal(last(hero).event, "finish", "last event")
		AT_Check(Cast.active(hero) == nil, "cast still active")
		AT_Wait(0.1)
		AT_Check(GetUnitCurrentOrder(hero) ~= OrderId(ORDER), "still holding the channel")
		local spent = before - GetUnitState(hero, UNIT_STATE_MANA)
		AT_Check(spent > 35 and spent < 41, "mana spent " .. spent)
		AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE) > 8, "cooldown not running")
		Cast.TIME_SCALE = 0.5
		begin(hero, target)
		started = last(hero, "start").at
		AT_Check(AT_WaitUntil(function() return effectsOf(hero) == 2 end, 1.0, 0.05), "no effect at time scale 0.5")
		took = effects[#effects].at - started
		AT_Check(took >= 0.45 and took <= 0.65, "scaled effect at " .. took)
	end)

	local function interrupted(name, reason, act, opts)
		opts = opts or {}
		test("cast_interrupt_" .. name, function()
			local hero = caster()
			local target = enemy(500)
			local before = begin(hero, target)
			AT_Wait(0.3)
			act(hero, target)
			AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.0, 0.05), "cast not interrupted")
			local e = last(hero)
			AT_Equal(e.event, "interrupt", "event")
			AT_Equal(e.reason, reason, "reason")
			AT_Wait(fixtureTime + 0.3)
			AT_Equal(effectsOf(hero), 0, "effect after an interrupt")
			AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE) < 0.01, "cooldown left " .. BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE))
			AT_Check(e.mana > before - 1 and e.mana < before + 6, "mana " .. e.mana .. " at the interrupt vs " .. before .. " before the cast")
			if not opts.dead then
				local mana = GetUnitState(hero, UNIT_STATE_MANA)
				AT_Check(mana > before - 1 and mana < before + 6, "mana " .. mana .. " vs " .. before .. " before the cast")
				AT_Check(GetUnitCurrentOrder(hero) ~= OrderId(ORDER), "still holding the channel")
			end
			AT_Log("INFO cast_interrupt_" .. name .. ": " .. e.reason .. ", mana " .. string.format("%.1f", GetUnitState(hero, UNIT_STATE_MANA)))
		end)
	end

	interrupted("move", "cancel", function(hero)
		IssuePointOrder(hero, "move", GetUnitX(hero) - 300, GetUnitY(hero))
	end)
	interrupted("stop", "cancel", function(hero)
		IssueImmediateOrder(hero, "stop")
	end)
	interrupted("stun", "cancel", stunned)
	interrupted("silence", "cancel", silenced)
	interrupted("death", "died", function(hero)
		KillUnit(hero)
	end, {dead = true})
	interrupted("displaced", "moved", function(hero)
		SetUnitX(hero, GetUnitX(hero) + 200)
	end)
	interrupted("target_died", "lost", function(_, target)
		PauseUnit(target, false)
		KillUnit(target)
	end)

	test("cast_instant_charge", function()
		local hero = caster()
		local target = enemy(500)
		Cast.grantInstant(hero, {codes = {"A3C1"}, charges = 1, duration = 10})
		AT_Equal(Cast.instantCharges(hero), 1, "charges")
		begin(hero, target)
		AT_Check(AT_WaitUntil(function() return effectsOf(hero) == 1 end, 0.1, 0.02), "instant cast had no effect at once")
		AT_Equal(Cast.instantCharges(hero), 0, "charge not used")
		AT_Check(last(hero, "start").state.instant, "start not marked instant")
		AT_Wait(0.2)
		AT_Check(GetUnitCurrentOrder(hero) ~= OrderId(ORDER), "still holding after an instant cast")
		begin(hero, target)
		AT_Wait(0.6)
		AT_Equal(effectsOf(hero), 1, "the next cast was instant too")
		AT_Check(AT_WaitUntil(function() return effectsOf(hero) == 2 end, 0.8, 0.05), "the next cast did not finish")
	end)

	-- Single player: the local frame reads below are this client's own state.
	test("cast_bar_local", function()
		local hero = caster()
		local target = enemy(500)
		local bg, fg, text, done, failed, border = CastBar.frames()
		AT_Check(bg ~= nil and fg ~= nil and text ~= nil and done ~= nil and failed ~= nil and border ~= nil, "bar frames missing")
		AT_Wait(CastBar.FLASH + 0.1)
		AT_Check(not BlzFrameIsVisible(fg), "bar visible before a cast")
		begin(hero, target)
		AT_Wait(0.25)
		local early = BlzFrameGetValue(fg)
		ClearTextMessages()
		AT_Log("INFO SCREENSHOT cast_bar_mid")
		AT_Check(BlzFrameIsVisible(fg) and BlzFrameIsVisible(bg) and BlzFrameIsVisible(text) and BlzFrameIsVisible(border), "bar hidden during the cast")
		AT_Wait(0.4)
		local later = BlzFrameGetValue(fg)
		AT_Log("INFO cast_bar_local: value " .. string.format("%.0f -> %.0f", early, later) .. ", text '" .. BlzFrameGetText(text) .. "'")
		AT_Check(later > early + 20, "bar not rising: " .. early .. " -> " .. later)
		AT_Check(BlzFrameGetText(text):find("Cast fixture", 1, true) ~= nil, "label " .. BlzFrameGetText(text))
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.0, 0.05), "cast did not end")
		AT_Check(BlzFrameIsVisible(done) and not BlzFrameIsVisible(fg), "no green flash after the finish")
		AT_Wait(CastBar.FLASH + 0.2)
		AT_Check(not BlzFrameIsVisible(done) and not BlzFrameIsVisible(border) and not BlzFrameIsVisible(text), "bar left after the finish")
		begin(hero, target)
		AT_Wait(0.3)
		IssueImmediateOrder(hero, "stop")
		AT_Wait(0.1)
		AT_Check(BlzFrameIsVisible(failed) and not BlzFrameIsVisible(fg), "no red flash after an interrupt")
		AT_Equal(BlzFrameGetText(text), "Interrupted", "interrupt text")
		AT_Wait(CastBar.FLASH + 0.2)
		AT_Check(not BlzFrameIsVisible(failed) and not BlzFrameIsVisible(bg), "bar left after an interrupt")
	end)

	-- The bar redraws on its own timer; the cast rules keep their 0.05 s tick, so the cast time does not move.
	test("cast_bar_draw_rate", function()
		local hero = caster()
		local target = enemy(500)
		local _, fg = CastBar.frames()
		AT_Check(fg ~= nil, "bar frame missing")
		local native = BlzFrameSetValue
		local changes, value, first, latest = 0, nil, nil, nil
		BlzFrameSetValue = function(frame, v)
			if frame == fg and Cast.active(hero) ~= nil and v ~= value then
				value = v
				changes = changes + 1
				first = first or AT_Now()
				latest = AT_Now()
			end
			return native(frame, v)
		end
		local ok, err = pcall(function()
			begin(hero, target)
			local start = last(hero, "start")
			AT_Check(math.abs(start.state.time - fixtureTime) < 0.001, "cast time " .. start.state.time)
			AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.5, 0.02), "cast did not end")
			local finish = last(hero, "finish")
			AT_Check(finish ~= nil and finish.at > start.at, "cast did not finish")
			local took = finish.at - start.at
			local span = (latest or 0) - (first or 0)
			local rate = span > 0 and (changes - 1) / span or 0
			AT_Log("INFO cast_bar_draw_rate: " .. changes .. " value changes over " .. string.format("%.2f", span) .. " s = " .. string.format("%.0f", rate)
				.. " per second; cast " .. string.format("%.3f", took) .. " s; frame value " .. string.format("%.1f", BlzFrameGetValue(fg)))
			AT_Check(span > 0.6, "bar drawn over " .. span .. " s of a 1 s cast")
			AT_Check(rate >= 40, "bar redrawn " .. rate .. " times per second")
			AT_Check(took >= 0.95 and took <= 1.10, "cast took " .. took)
			AT_Equal(CastBar.drawCount(), 0, "bars still drawn after the cast")
		end)
		BlzFrameSetValue = native
		if not ok then
			error(err, 0)
		end
	end)

	test("cast_bar_no_hero_model", function()
		local hero = caster()
		local target = enemy(500)
		local base = CastBar.barCount()
		begin(hero, target)
		AT_Wait(0.25)
		local state = Cast.active(hero)
		AT_Check(state ~= nil, "cast did not start")
		AT_Check(state.effect == nil, "bar model over the caster")
		AT_Equal(CastBar.barCount(), base, "bar effects during a hero cast")
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.5, 0.05), "cast did not end")
		AT_Equal(CastBar.barCount(), base, "bar effects after the finish")
	end)

	test("cast_wellspring_no_double_refund", function()
		local hero = caster("H00V")
		UnitAddAbility(hero, FourCC("A2P2"))
		local target = enemy(500)
		SetUnitState(hero, UNIT_STATE_MANA, 500)
		AT_Check(IssueTargetOrder(hero, "innerfire", hero), "Wellspring on self rejected")
		AT_Check(AT_WaitUntil(function() return Prophet.springOf(hero) ~= nil end, 2), "no Wellspring")
		AT_Wait(0.3)
		local before = begin(hero, target)
		AT_Wait(0.3)
		IssueImmediateOrder(hero, "stop")
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.0, 0.05), "not interrupted")
		local mana = GetUnitState(hero, UNIT_STATE_MANA)
		local spring = Prophet.springOf(hero)
		AT_Log("INFO wellspring after an interrupt: mana " .. string.format("%.1f", mana) .. ", budget left " .. spring.left .. " of " .. spring.cap)
		AT_Equal(spring.left, spring.cap, "Wellspring budget after an interrupted cast")
		AT_Check(mana < before + 10, "refunded twice: " .. mana)
		before = begin(hero, target)
		AT_Check(AT_WaitUntil(function() return effectsOf(hero) == 1 end, 2, 0.05), "cast did not finish")
		AT_Check(spring.left < spring.cap, "Wellspring not used by the finished cast")
		mana = GetUnitState(hero, UNIT_STATE_MANA)
		AT_Log("INFO wellspring after a finished cast: mana " .. string.format("%.1f", mana) .. ", budget left " .. spring.left)
		AT_Check(mana > before - 3 and mana < before + 10, "finished cast mana " .. mana .. " vs " .. before)
	end)

	local function fixtureCost(hero)
		local cost = BlzGetUnitAbilityManaCost(hero, FIXTURE, 0)
		AT_Check(cost > 0, "the fixture costs no mana")
		return cost
	end

	-- Mana is charged when the cast lands: the bar does not drop at the start and drops by the cost at the finish.
	test("cast_mana_charged_at_finish", function()
		local hero = caster()
		local target = enemy(500)
		local cost = fixtureCost(hero)
		local before = begin(hero, target)
		local start = last(hero, "start")
		AT_Log("INFO cast_mana_charged_at_finish: mana " .. string.format("%.2f", start.mana) .. " at the start, cost " .. cost)
		AT_Check(start.state.mana == cost and start.state.owed, "start state cost " .. tostring(start.state.mana) .. ", owed " .. tostring(start.state.owed))
		AT_Check(start.mana > before - 0.01, "mana dropped at the start: " .. start.mana)
		local lowest = start.mana
		while Cast.active(hero) ~= nil and Clock.now() < start.at + 2 do
			lowest = math.min(lowest, GetUnitState(hero, UNIT_STATE_MANA))
			AT_Wait(0.05)
		end
		AT_Check(lowest > before - 0.01, "mana dropped during the cast: " .. lowest)
		local finish = last(hero, "finish")
		AT_Check(finish ~= nil and finish.at > start.at, "cast did not finish")
		AT_Equal(effectsOf(hero), 1, "effects")
		AT_Equal(finish.state.charged, cost, "charged")
		local spent = before - finish.mana
		AT_Log("INFO cast_mana_charged_at_finish: mana " .. string.format("%.2f", finish.mana) .. " after the finish, spent " .. string.format("%.2f", spent))
		AT_Check(spent > cost - 4 and spent < cost + 0.01, "mana spent " .. spent .. ", cost " .. cost)
	end)

	test("cast_mana_burned_fails", function()
		local hero = caster()
		local target = enemy(500)
		local cost = fixtureCost(hero)
		begin(hero, target)
		AT_Wait(0.3)
		AT_Check(Cast.active(hero) ~= nil, "cast ended before the burn")
		local burnAt = Clock.now()
		SetUnitState(hero, UNIT_STATE_MANA, cost - 5)
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 0.2, 0.01), "cast went on below its cost")
		local e = last(hero)
		AT_Equal(e.event, "interrupt", "event")
		AT_Equal(e.reason, "mana", "reason")
		AT_Check(e.at - burnAt <= Cast.TICK + 0.02, "failed " .. (e.at - burnAt) .. " s after the burn")
		local _, _, text, _, failed = CastBar.frames()
		AT_Check(BlzFrameIsVisible(failed), "no red flash")
		AT_Equal(BlzFrameGetText(text), "Not enough mana", "bar text")
		ClearTextMessages()
		AT_Log("INFO SCREENSHOT cast_bar_no_mana")
		AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE) < 0.01, "cooldown left " .. BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE))
		AT_Wait(fixtureTime + 0.3)
		AT_Equal(effectsOf(hero), 0, "effect after a failed cast")
		AT_Equal(last(hero, "finish"), nil, "finish after a failed cast")
		local mana = GetUnitState(hero, UNIT_STATE_MANA)
		AT_Log("INFO cast_mana_burned_fails: failed after " .. string.format("%.3f", e.at - burnAt) .. " s, mana " .. string.format("%.2f", mana))
		AT_Check(e.mana > cost - 5.01 and e.mana < cost - 4, "mana " .. e.mana .. " at the failure, burned to " .. (cost - 5))
		AT_Check(GetUnitCurrentOrder(hero) ~= OrderId(ORDER), "still holding the channel")
	end)

	-- Noaru's Mana Burn (25, 0.5 s casting time) from a dummy takes a caster with cost + 10 below the cost.
	test("cast_mana_burn_ability", function()
		fixtureTime = 2.00
		local hero = caster()
		local target = enemy(500)
		local source = enemy(150)
		local cost = fixtureCost(hero)
		begin(hero, target, cost + 10)
		AT_Wait(0.1)
		AT_Check(Cast.active(hero) ~= nil, "cast ended before the burn")
		local ok = DummyCast.target(source, "A3K4", 1, "manaburn", hero)
		AT_Check(ok, "mana burn order rejected")
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.0, 0.02), "cast went on after the burn")
		local e = last(hero)
		AT_Log("INFO cast_mana_burn_ability: " .. e.event .. " " .. tostring(e.reason) .. ", mana " .. string.format("%.2f", e.mana))
		AT_Equal(e.event, "interrupt", "event")
		AT_Equal(e.reason, "mana", "reason")
		AT_Check(e.mana < cost, "mana " .. e.mana .. " not below the cost " .. cost)
		AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE) < 0.01, "cooldown left")
		AT_Wait(fixtureTime)
		AT_Equal(effectsOf(hero), 0, "effect after a burned cast")
	end)

	test("cast_mana_exact_cost", function()
		local hero = caster()
		local target = enemy(500)
		local cost = fixtureCost(hero)
		begin(hero, target, cost)
		local start = last(hero, "start")
		AT_Check(start.mana > cost - 0.01, "mana " .. start.mana .. " at the start, cost " .. cost)
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.5, 0.05), "cast did not end")
		local e = last(hero)
		AT_Equal(e.event, "finish", "an exact-cost cast")
		AT_Equal(effectsOf(hero), 1, "effects")
		AT_Equal(e.state.charged, cost, "charged")
		AT_Log("INFO cast_mana_exact_cost: mana " .. string.format("%.3f", e.mana) .. " after the finish, cost " .. cost)
		AT_Check(e.mana >= 0 and e.mana < 6, "mana " .. e.mana .. " after an exact-cost cast (only the regeneration of the cast left)")
		AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE) > 8, "cooldown not running")
	end)

	test("cast_time_data", function()
		AT_Equal(Cast.TIME_SCALE, 1.00, "time scale in production")
		local rows = {A2P3 = 3.00, A2N5 = 1.50}
		for _, code in ipairs({"A2P3", "A2N5"}) do
			local def = Cast.definition(code)
			AT_Check(def ~= nil, code .. " is not a cast skill")
			AT_Check(math.abs(Cast.timeFor(def, 1) - rows[code]) < 0.001, code .. " cast time " .. Cast.timeFor(def, 1))
		end
		local hero = caster("H00V")
		for _, code in ipairs({"A2P3", "A2N5", "A3C1"}) do
			local id = FourCC(code)
			if GetUnitAbilityLevel(hero, id) == 0 then
				UnitAddAbility(hero, id)
			end
			AT_Check(not BlzGetAbilityBooleanLevelField(BlzGetUnitAbility(hero, id), ABILITY_BLF_DISABLE_OTHER_ABILITIES, 0), code .. " disables other abilities: orders could not break the cast")
		end
	end)
end

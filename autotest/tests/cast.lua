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
		log[#log + 1] = {event = event, caster = state.caster, id = state.id, reason = reason, at = Clock.now(), state = state}
	end)

	local spawned = {}

	local function cleanup()
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
		fixtureTime = 1.00
		Cast.TIME_SCALE = 1.00
		CastBar.TAG_FOR_OWNER = false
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
	local function begin(hero, target)
		SetUnitState(hero, UNIT_STATE_MANA, 500)
		BlzEndUnitAbilityCooldown(hero, FIXTURE)
		local since = #log
		AT_Check(IssueTargetOrder(hero, ORDER, target), "fixture order rejected")
		AT_Check(AT_WaitUntil(function()
			local e = last(hero, "start")
			return e ~= nil and #log > since
		end, 2, 0.05), "cast did not start")
		return 500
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
		local state = Cast.active(hero)
		AT_Check(state ~= nil and state.effect ~= nil, "no bar over the caster")
		AT_Check(BlzFrameIsVisible(fg) and BlzFrameIsVisible(bg) and BlzFrameIsVisible(text) and BlzFrameIsVisible(border), "bar hidden during the cast")
		AT_Wait(0.4)
		local later = BlzFrameGetValue(fg)
		AT_Log("INFO cast_bar_local: value " .. string.format("%.0f -> %.0f", early, later) .. ", text '" .. BlzFrameGetText(text) .. "'")
		AT_Check(later > early + 20, "bar not rising: " .. early .. " -> " .. later)
		AT_Check(BlzFrameGetText(text):find("Cast fixture", 1, true) ~= nil, "label " .. BlzFrameGetText(text))
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.0, 0.05), "cast did not end")
		AT_Check(state.effect == nil, "bar over the caster left after the finish")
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

	test("cast_bar_hero_model", function()
		local hero = caster()
		local target = enemy(500)
		local base = CastBar.barCount()
		begin(hero, target)
		local first = Cast.active(hero)
		AT_Check(first ~= nil and first.effect ~= nil, "no bar over the caster")
		AT_Equal(CastBar.barCount(), base + 1, "bars during the cast")
		AT_Check(CastBar.shownTo(P, Player(1), IsUnitVisible(hero, Player(1))) == IsUnitVisible(hero, Player(1)), "bar for another player who sees the caster")
		AT_Check(not CastBar.shownTo(P, P, true), "bar shown to the caster's owner")
		AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 1.5, 0.05), "cast did not end")
		AT_Check(first.effect == nil, "bar left after the finish")
		AT_Equal(CastBar.barCount(), base, "bars after the finish")
		begin(hero, target)
		local second = Cast.active(hero)
		AT_Wait(0.3)
		BlzEndUnitAbilityCooldown(hero, FIXTURE)
		SetUnitState(hero, UNIT_STATE_MANA, 500)
		AT_Check(IssueTargetOrder(hero, ORDER, target), "second order rejected")
		AT_Check(AT_WaitUntil(function()
			local s = Cast.active(hero)
			return s ~= nil and s ~= second
		end, 2, 0.05), "second cast did not start")
		local third = Cast.active(hero)
		AT_Check(second.effect == nil and third.effect ~= nil, "the second cast did not replace the bar")
		AT_Equal(CastBar.barCount(), base + 1, "bars after a second cast")
		IssueImmediateOrder(hero, "stop")
		AT_Wait(0.1)
		AT_Check(third.effect == nil, "bar left after an interrupt")
		AT_Equal(CastBar.barCount(), base, "bars after an interrupt")
		begin(hero, target)
		local fourth = Cast.active(hero)
		KillUnit(hero)
		AT_Wait(0.1)
		AT_Check(fourth.effect == nil, "bar left after the caster died")
		AT_Equal(CastBar.barCount(), base, "bars at the end")
	end)

	test("cast_bar_hero_screenshot", function()
		local hero = caster()
		local target = enemy(400)
		CastBar.TAG_FOR_OWNER = true
		fixtureTime = 4.00
		local default = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
		for _, zoom in ipairs({{"1000", 1000.00}, {"default", default}}) do
			SetCameraFieldForPlayer(P, CAMERA_FIELD_TARGET_DISTANCE, zoom[2], 0.00)
			begin(hero, target)
			local state = Cast.active(hero)
			AT_WaitUntil(function() return Cast.active(hero) == nil or CastBar.fill(state.started, state.deadline, Clock.now()) >= 0.50 end, 4.0, 0.01)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			ClearTextMessages()
			AT_Log("INFO SCREENSHOT cast_bar_model_hero_" .. zoom[1])
			AT_Wait(0.60)
			AT_Check(AT_WaitUntil(function() return Cast.active(hero) == nil end, 4.0, 0.05), "cast did not end")
			AT_Wait(0.70)
		end
		SetCameraFieldForPlayer(P, CAMERA_FIELD_TARGET_DISTANCE, default, 0.00)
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
		AT_Log("INFO wellspring after an interrupt: mana " .. string.format("%.1f", mana) .. ", spring used " .. tostring(Prophet.springOf(hero).used))
		AT_Check(not Prophet.springOf(hero).used, "Wellspring spent on an interrupted cast")
		AT_Check(mana < before + 10, "refunded twice: " .. mana)
		before = begin(hero, target)
		AT_Check(AT_WaitUntil(function() return effectsOf(hero) == 1 end, 2, 0.05), "cast did not finish")
		AT_Check(Prophet.springOf(hero).used, "Wellspring not used by the finished cast")
		mana = GetUnitState(hero, UNIT_STATE_MANA)
		AT_Log("INFO wellspring after a finished cast: mana " .. string.format("%.1f", mana))
		AT_Check(mana > before - 3 and mana < before + 10, "finished cast mana " .. mana .. " vs " .. before)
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

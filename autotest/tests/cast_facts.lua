do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local FIXTURE = FourCC("A3C1")
	local FIXTURE_ORDER = "doom"
	local NAMES = {
		{EVENT_PLAYER_UNIT_SPELL_CHANNEL, "channel"},
		{EVENT_PLAYER_UNIT_SPELL_CAST, "cast"},
		{EVENT_PLAYER_UNIT_SPELL_EFFECT, "effect"},
		{EVENT_PLAYER_UNIT_SPELL_FINISH, "finish"},
		{EVENT_PLAYER_UNIT_SPELL_ENDCAST, "endcast"},
	}

	local function fact(key, value)
		AT_Log("FACT " .. key .. " = " .. tostring(value))
	end

	local spawned = {}

	local function cleanup()
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
	end

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function caster(code, dx)
		local x, y = spot()
		local u = CreateUnit(P, FourCC(code or "H001"), x + (dx or 0), y, 0)
		spawned[#spawned + 1] = u
		SetHeroLevel(u, 30, false)
		BlzSetUnitMaxMana(u, 1000)
		BlzSetUnitRealField(u, UNIT_RF_MANA_REGENERATION, 0)
		SetUnitState(u, UNIT_STATE_MANA, 1000)
		return u
	end

	local function withFixture(u)
		UnitAddAbility(u, FIXTURE)
		return u
	end

	local function enemy(dx, dy)
		local x, y = spot()
		local u = CreateUnit(AGGRO, FourCC("hfoo"), x + dx, y + (dy or 0), 180)
		spawned[#spawned + 1] = u
		BlzSetUnitMaxHP(u, 100000)
		SetWidgetLife(u, 100000)
		PauseUnit(u, true)
		return u
	end

	local function record(u, id)
		local log = {}
		local t = CreateTrigger()
		for _, e in ipairs(NAMES) do
			TriggerRegisterPlayerUnitEvent(t, P, e[1], nil)
		end
		TriggerAddAction(t, function()
			if GetTriggerUnit() ~= u or GetSpellAbilityId() ~= id then
				return
			end
			local ev, name = GetTriggerEventId(), "?"
			for _, e in ipairs(NAMES) do
				if ev == e[1] then
					name = e[2]
				end
			end
			log[#log + 1] = {
				name = name, t = AT_Now(), mana = GetUnitState(u, UNIT_STATE_MANA),
				cd = BlzGetUnitAbilityCooldownRemaining(u, id), order = GetUnitCurrentOrder(u),
			}
		end)
		return log, t
	end

	local function describe(log, t0)
		local parts = {}
		for _, e in ipairs(log) do
			parts[#parts + 1] = string.format("%s@%.2f m%.0f cd%.1f o%d", e.name, e.t - t0, e.mana, e.cd, e.order)
		end
		return #parts > 0 and table.concat(parts, ", ") or "no events"
	end

	local function has(log, name)
		for _, e in ipairs(log) do
			if e.name == name then
				return e
			end
		end
		return nil
	end

	local function stun(target)
		local x, y = spot()
		local source = CreateUnit(AGGRO, FourCC("hfoo"), x, y - 300, 90)
		spawned[#spawned + 1] = source
		PauseUnit(source, true)
		return DummyCast.target(source, "A2S6", 1, "creepthunderbolt", target)
	end

	local function silence(target)
		local x, y = spot()
		local source = CreateUnit(AGGRO, FourCC("hfoo"), x, y - 300, 90)
		spawned[#spawned + 1] = source
		PauseUnit(source, true)
		return DummyCast.point(source, "A2K6", 1, "silence", GetUnitX(target), GetUnitY(target))
	end

	local function probe(name, fn)
		AT_Test(name, function()
			local ok, err = pcall(fn)
			cleanup()
			if not ok then
				error(err, 0)
			end
		end)
	end

	-- P1: native casting time (A001, acas 1.0) and what a new order does during it.
	local function nativeCast(label, interrupt)
		local hero = caster("H00K")
		UnitAddAbility(hero, FourCC("A001"))
		local id = FourCC("A001")
		local target = enemy(400)
		local log, t = record(hero, id)
		local x0 = GetUnitX(hero)
		local mana0 = GetUnitState(hero, UNIT_STATE_MANA)
		local t0 = AT_Now()
		AT_Check(IssueTargetOrder(hero, "acidbomb", target), "A001 order rejected")
		AT_Wait(0.3)
		local issued = interrupt ~= nil and interrupt(hero) or "none"
		AT_Wait(0.3)
		local moved06 = GetUnitX(hero) - x0
		AT_Wait(2.4)
		local effect = has(log, "effect")
		fact("P1 acas " .. label, "order " .. tostring(issued) .. "; events " .. describe(log, t0)
			.. "; effect " .. (effect and string.format("yes at %.2f", effect.t - t0) or "no")
			.. string.format("; moved %.0f at 0.6 s, %.0f at 3 s", moved06, GetUnitX(hero) - x0)
			.. string.format("; mana spent %.0f; cd left %.1f", mana0 - GetUnitState(hero, UNIT_STATE_MANA), BlzGetUnitAbilityCooldownRemaining(hero, id)))
		DestroyTrigger(t)
	end

	probe("fact_cast_p1_acas_plain", function()
		nativeCast("plain", nil)
	end)

	probe("fact_cast_p1_acas_move", function()
		nativeCast("move at 0.3 s", function(hero)
			return IssuePointOrder(hero, "move", GetUnitX(hero) - 400, GetUnitY(hero))
		end)
	end)

	probe("fact_cast_p1_acas_stop", function()
		nativeCast("stop at 0.3 s", function(hero)
			return IssueImmediateOrder(hero, "stop")
		end)
	end)

	probe("fact_cast_p1_acas_stun", function()
		nativeCast("stun at 0.3 s", function(hero)
			return stun(hero)
		end)
	end)

	-- P2: Channel follow-through (A3C1, Ncl1 3.0, Ncl5 0) and what ends it.
	local function channel(label, interrupt, opts)
		opts = opts or {}
		local hero = withFixture(caster())
		local target = enemy(500)
		if opts.prepare then
			opts.prepare(hero, target)
		end
		local log, t = record(hero, FIXTURE)
		local mana0 = GetUnitState(hero, UNIT_STATE_MANA)
		local t0 = AT_Now()
		AT_Check(IssueTargetOrder(hero, FIXTURE_ORDER, target), "fixture order rejected")
		AT_Check(AT_WaitUntil(function() return has(log, "effect") ~= nil end, 2, 0.05), "no effect: " .. describe(log, t0))
		AT_Wait(0.5)
		local orderHold = GetUnitCurrentOrder(hero)
		local issued = interrupt ~= nil and interrupt(hero, target) or "none"
		AT_Wait(0.1)
		local afterOrder = GetUnitCurrentOrder(hero)
		AT_Wait(opts.wait or 3.2)
		local ended = has(log, "endcast")
		fact("P2 channel " .. label, "call " .. tostring(issued) .. "; order during hold " .. orderHold .. " (doom " .. OrderId(FIXTURE_ORDER)
			.. "), 0.1 s after " .. afterOrder .. ", at end " .. GetUnitCurrentOrder(hero) .. "; events " .. describe(log, t0)
			.. "; endcast " .. (ended and string.format("%.2f", ended.t - t0) or "none")
			.. string.format("; mana spent %.0f; cd left %.1f", mana0 - GetUnitState(hero, UNIT_STATE_MANA), BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE)))
		DestroyTrigger(t)
		return hero, log
	end

	probe("fact_cast_p2_natural", function()
		channel("natural", nil)
	end)

	probe("fact_cast_p2_stop_from_timer", function()
		channel("stop from a timer", function(hero)
			local result = nil
			local timer = CreateTimer()
			TimerStart(timer, 0.00, false, function()
				result = IssueImmediateOrder(hero, "stop")
				DestroyTimer(timer)
			end)
			AT_Wait(0.02)
			return result
		end)
	end)

	probe("fact_cast_p2_holdposition", function()
		channel("holdposition", function(hero)
			return IssueImmediateOrder(hero, "holdposition")
		end)
	end)

	probe("fact_cast_p2_move", function()
		channel("move", function(hero)
			return IssuePointOrder(hero, "move", GetUnitX(hero) - 300, GetUnitY(hero))
		end)
	end)

	probe("fact_cast_p2_recast_same_order", function()
		channel("same order again (cooldown running)", function(hero, target)
			return IssueTargetOrder(hero, FIXTURE_ORDER, target)
		end)
	end)

	probe("fact_cast_p2_stun", function()
		channel("stun", function(hero)
			return stun(hero)
		end)
	end)

	local function stunThen(label, during)
		local hero = withFixture(caster())
		local target = enemy(500)
		local log, t = record(hero, FIXTURE)
		local t0 = AT_Now()
		AT_Check(IssueTargetOrder(hero, FIXTURE_ORDER, target), "fixture order rejected")
		AT_Check(AT_WaitUntil(function() return has(log, "effect") ~= nil end, 2, 0.05), "no effect")
		AT_Wait(0.3)
		stun(hero)
		AT_Check(AT_WaitUntil(function() return has(log, "endcast") ~= nil end, 1, 0.05), "stun did not end the hold")
		BlzEndUnitAbilityCooldown(hero, FIXTURE)
		local stunnedOrder = GetUnitCurrentOrder(hero)
		local result = during ~= nil and during(hero) or "none"
		AT_Wait(2.5)
		fact("P2 after a stun with the cooldown ended, " .. label, "order while stunned " .. stunnedOrder .. ", call " .. tostring(result)
			.. ", order now " .. GetUnitCurrentOrder(hero) .. "; events " .. describe(log, t0))
		DestroyTrigger(t)
	end

	probe("fact_cast_p2_stun_resume", function()
		stunThen("nothing", nil)
	end)

	probe("fact_cast_p2_stun_stop_while_stunned", function()
		stunThen("stop while stunned", function(hero)
			return IssueImmediateOrder(hero, "stop")
		end)
	end)

	probe("fact_cast_p2_silence", function()
		channel("silence", function(hero)
			local ok = silence(hero)
			AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("BNsi")) > 0 end, 0.5, 0.05)
			return tostring(ok) .. ", buff " .. GetUnitAbilityLevel(hero, FourCC("BNsi"))
		end)
	end)

	probe("fact_cast_p2_death", function()
		channel("caster killed", function(hero)
			KillUnit(hero)
			return "killed"
		end, {wait = 1.0})
	end)

	probe("fact_cast_p2_displaced", function()
		channel("SetUnitX +200", function(hero)
			SetUnitX(hero, GetUnitX(hero) + 200)
			return "moved"
		end)
	end)

	probe("fact_cast_p2_target_dies", function()
		channel("target killed", function(_, target)
			PauseUnit(target, false)
			KillUnit(target)
			return "killed"
		end)
	end)

	probe("fact_cast_p2_potion", function()
		channel("potion used", function(hero)
			local it = CreateItem(FourCC("I017"), GetUnitX(hero), GetUnitY(hero))
			SetWidgetLife(it, 1)
			UnitAddItem(hero, it)
			return UnitUseItem(hero, it)
		end, {prepare = function(hero)
			SetWidgetLife(hero, GetUnitState(hero, UNIT_STATE_MAX_LIFE) * 0.5)
		end})
	end)

	probe("fact_cast_p2_disable_ability", function()
		channel("BlzUnitDisableAbility true then false", function(hero)
			BlzUnitDisableAbility(hero, FIXTURE, true, false)
			BlzUnitDisableAbility(hero, FIXTURE, false, false)
			return "toggled"
		end)
	end)

	-- P3: cooldown and mana around the effect.
	probe("fact_cast_p3_end_cooldown_in_effect", function()
		local hero = withFixture(caster())
		local target = enemy(500)
		local inEffect = nil
		local t = CreateTrigger()
		TriggerRegisterPlayerUnitEvent(t, P, EVENT_PLAYER_UNIT_SPELL_EFFECT, nil)
		TriggerAddAction(t, function()
			if GetTriggerUnit() == hero and GetSpellAbilityId() == FIXTURE then
				local before = BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE)
				local mana = GetUnitState(hero, UNIT_STATE_MANA)
				BlzEndUnitAbilityCooldown(hero, FIXTURE)
				SetUnitState(hero, UNIT_STATE_MANA, mana + 40)
				inEffect = string.format("cd %.1f -> %.1f, mana %.0f -> %.0f", before, BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE), mana, GetUnitState(hero, UNIT_STATE_MANA))
			end
		end)
		AT_Check(IssueTargetOrder(hero, FIXTURE_ORDER, target), "fixture order rejected")
		AT_Wait(0.5)
		fact("P3 end cooldown + refund mana inside EFFECT", tostring(inEffect) .. string.format("; 0.5 s later cd %.1f, mana %.0f",
			BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE), GetUnitState(hero, UNIT_STATE_MANA)))
		DestroyTrigger(t)
	end)

	probe("fact_cast_p3_end_cooldown_after", function()
		local hero = withFixture(caster())
		local target = enemy(500)
		local log, t = record(hero, FIXTURE)
		AT_Check(IssueTargetOrder(hero, FIXTURE_ORDER, target), "fixture order rejected")
		AT_Check(AT_WaitUntil(function() return has(log, "effect") ~= nil end, 2, 0.05), "no effect")
		AT_Wait(0.5)
		local before = BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE)
		IssueImmediateOrder(hero, "stop")
		BlzEndUnitAbilityCooldown(hero, FIXTURE)
		local after = BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE)
		AT_Wait(0.2)
		local again = IssueTargetOrder(hero, FIXTURE_ORDER, target)
		AT_Wait(0.3)
		fact("P3 end cooldown 0.5 s into the hold, after stop", string.format("cd %.1f -> %.1f, 0.2 s later %.1f; recast accepted %s; events %s",
			before, after, BlzGetUnitAbilityCooldownRemaining(hero, FIXTURE), tostring(again), describe(log, 0)))
		DestroyTrigger(t)
	end)

	-- P4: follow-through time set per unit.
	probe("fact_cast_p4_follow_through_per_unit", function()
		local a = withFixture(caster("H001", 0))
		local b = withFixture(caster("H001", 200))
		local c = withFixture(caster("H001", -200))
		local target = enemy(600)
		local set = BlzSetAbilityRealLevelField(BlzGetUnitAbility(a, FIXTURE), ABILITY_RLF_FOLLOW_THROUGH_TIME, 0, 1.0)
		local readA = BlzGetAbilityRealLevelField(BlzGetUnitAbility(a, FIXTURE), ABILITY_RLF_FOLLOW_THROUGH_TIME, 0)
		local readB = BlzGetAbilityRealLevelField(BlzGetUnitAbility(b, FIXTURE), ABILITY_RLF_FOLLOW_THROUGH_TIME, 0)
		local setInChannel = nil
		local tc = CreateTrigger()
		TriggerRegisterPlayerUnitEvent(tc, P, EVENT_PLAYER_UNIT_SPELL_CHANNEL, nil)
		TriggerAddAction(tc, function()
			if GetTriggerUnit() == c and GetSpellAbilityId() == FIXTURE then
				setInChannel = BlzSetAbilityRealLevelField(BlzGetUnitAbility(c, FIXTURE), ABILITY_RLF_FOLLOW_THROUGH_TIME, 0, 1.0)
			end
		end)
		local la, ta = record(a, FIXTURE)
		local lb, tb = record(b, FIXTURE)
		local lc, tcl = record(c, FIXTURE)
		local t0 = AT_Now()
		IssueTargetOrder(a, FIXTURE_ORDER, target)
		IssueTargetOrder(b, FIXTURE_ORDER, target)
		IssueTargetOrder(c, FIXTURE_ORDER, target)
		AT_Wait(4.0)
		fact("P4 follow-through 1.0 set on unit a before the order", string.format("set %s, read a %.2f b %.2f; a: %s | b: %s | c (set in CHANNEL: %s): %s",
			tostring(set), readA, readB, describe(la, t0), describe(lb, t0), tostring(setInChannel), describe(lc, t0)))
		DestroyTrigger(ta)
		DestroyTrigger(tb)
		DestroyTrigger(tcl)
		DestroyTrigger(tc)
	end)

	-- Frames: SIMPLESTATUSBAR by type without fdf or toc.
	probe("fact_cast_statusbar_frame", function()
		local parent = BlzGetFrameByName("ConsoleUI", 0)
		local bar = BlzCreateFrameByType("SIMPLESTATUSBAR", "RestoriaFactBar", parent, "", 0)
		local result = "nil"
		if bar ~= nil then
			BlzFrameSetTexture(bar, "replaceabletextures\\teamcolor\\teamcolor04", 0, false)
			BlzFrameSetVertexColor(bar, BlzConvertColor(255, 255, 200, 0))
			BlzFrameSetSize(bar, 0.2, 0.014)
			BlzFrameSetAbsPoint(bar, FRAMEPOINT_CENTER, 0.4, 0.19)
			BlzFrameSetMinMaxValue(bar, 0, 100)
			BlzFrameSetValue(bar, 40)
			BlzFrameSetVisible(bar, true)
			result = string.format("created, parent %s, value %.1f, visible %s", tostring(parent ~= nil), BlzFrameGetValue(bar), tostring(BlzFrameIsVisible(bar)))
			AT_Wait(0.5)
			BlzFrameSetValue(bar, 75)
			result = result .. string.format(", later %.1f", BlzFrameGetValue(bar))
			BlzFrameSetVisible(bar, false)
		end
		fact("SIMPLESTATUSBAR by type under ConsoleUI", result)
	end)
end

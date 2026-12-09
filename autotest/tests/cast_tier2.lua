do
	local T = Tier2Test
	local P, AGGRO, events = T.P, T.AGGRO, T.events
	local dummy, learn, hits, near = T.dummy, T.learn, T.hits, T.near

	local log = {}
	Cast.on(function(event, state, reason)
		log[#log + 1] = {event = event, caster = state.caster, id = state.id, reason = reason, at = Clock.now(), state = state}
	end)

	local function last(hero, id, event, since)
		for i = #log, since + 1, -1 do
			local e = log[i]
			if e.caster == hero and e.id == id and (event == nil or e.event == event) then
				return e
			end
		end
		return nil
	end

	local function withCaster(spec, level, fn)
		T.withHero(spec.hero, spec.ult and Ultimates.LEVELS[level] or 45, function(hero)
			BlzSetUnitMaxMana(hero, 1000)
			BlzSetUnitRealField(hero, UNIT_RF_MANA_REGENERATION, 0)
			if spec.ult then
				Ultimates.set(hero, level)
			else
				learn(hero, spec.code, level)
			end
			AT_Equal(GetUnitAbilityLevel(hero, FourCC(spec.code)), level, spec.code .. " level")
			fn(hero)
		end)
	end

	local function issue(hero, spec, target)
		if spec.kind == "target" then
			return IssueTargetOrder(hero, spec.order, target)
		elseif spec.kind == "point" then
			return IssuePointOrder(hero, spec.order, GetUnitX(target), GetUnitY(target))
		end
		return IssueImmediateOrder(hero, spec.order)
	end

	-- Orders the skill with 500 of 1000 mana and waits for the cast to start; returns the start entry and the log mark.
	local function begin(hero, spec, target)
		local id = FourCC(spec.code)
		SetUnitState(hero, UNIT_STATE_MANA, 500)
		BlzEndUnitAbilityCooldown(hero, id)
		local mark = #log
		AT_Check(issue(hero, spec, target), spec.code .. ": '" .. spec.order .. "' rejected")
		AT_Check(AT_WaitUntil(function() return last(hero, id, "start", mark) ~= nil end, 2, 0.02), spec.code .. " cast did not start")
		return last(hero, id, "start", mark), mark
	end

	local function completes(spec)
		AT_Test("cast_t2_" .. spec.code .. "_completes", function()
			local id = FourCC(spec.code)
			withCaster(spec, 1, function(hero)
				local target = spec.setup(hero)
				local since, healsSince = #events, #T.heals
				local start, mark = begin(hero, spec, target)
				local time = Cast.timeFor(Cast.definition(spec.code), 1)
				AT_Check(near(start.state.time, time, 0.001), spec.code .. " cast time " .. start.state.time .. ", definition " .. time)
				AT_Check(AT_WaitUntil(function() return Clock.now() >= start.at + time - 0.15 end, time + 0.5, 0.02), "clock")
				AT_Check(not spec.landed(hero, target, since, healsSince), spec.code .. " took effect before the deadline")
				AT_Check(AT_WaitUntil(function() return last(hero, id, "finish", mark) ~= nil end, 1.0, 0.02), spec.code .. " cast did not finish")
				local finish = last(hero, id, "finish", mark)
				AT_Check(start.state.mana > 0 and finish.state.charged == start.state.mana, spec.code .. " charged " .. tostring(finish.state.charged) .. " of " .. start.state.mana .. " at the finish")
				local took = finish.at - start.at
				AT_Check(took >= time - 0.06 and took <= time + 0.15, spec.code .. " finished " .. took .. " s after the start, cast time " .. time)
				AT_Check(AT_WaitUntil(function() return spec.landed(hero, target, since, healsSince) end, (spec.delay or 0) + 1.0, 0.02), spec.code .. " no effect after the cast")
				local after = Clock.now() - finish.at
				AT_Log("INFO cast_t2 " .. spec.code .. ": cast " .. string.format("%.2f", took) .. " s, effect " .. string.format("%.2f", after) .. " s after the finish")
				if spec.delay ~= nil then
					AT_Check(after >= spec.delay - 0.1 and after <= spec.delay + 0.15, spec.code .. " landed " .. after .. " s after the finish, expected " .. spec.delay)
				end
				spec.verify(hero, target, since, healsSince, 1)
			end)
		end)
	end

	local function interrupted(spec)
		AT_Test("cast_t2_" .. spec.code .. "_interrupt_move", function()
			local id = FourCC(spec.code)
			withCaster(spec, 1, function(hero)
				local target = spec.setup(hero)
				local since, healsSince = #events, #T.heals
				local start, mark = begin(hero, spec, target)
				AT_Wait(0.3)
				local during = GetUnitState(hero, UNIT_STATE_MANA)
				AT_Check(during > 499.99, spec.code .. " mana " .. during .. " during the cast, 500 before it")
				AT_Check(IssuePointOrder(hero, "move", GetUnitX(hero) - 200, GetUnitY(hero)), "move rejected")
				AT_Check(AT_WaitUntil(function() return last(hero, id, "interrupt", mark) ~= nil end, 1.0, 0.02), spec.code .. " cast not interrupted")
				AT_Equal(last(hero, id, "interrupt", mark).reason, "cancel", "reason")
				local mana = GetUnitState(hero, UNIT_STATE_MANA)
				AT_Log("INFO cast_t2 " .. spec.code .. " interrupted: mana " .. string.format("%.1f", mana) .. " (500 before, cost " .. start.state.mana .. ")")
				AT_Check(start.state.mana > 0, spec.code .. " costs no mana")
				AT_Check(mana > 499.99 and mana < 512, spec.code .. " mana " .. mana .. " after the interrupt, 500 before the cast")
				AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, id) < 0.01, spec.code .. " cooldown left " .. BlzGetUnitAbilityCooldownRemaining(hero, id))
				AT_Wait(start.state.time + (spec.delay or 0) + 0.5)
				AT_Check(not spec.landed(hero, target, since, healsSince), spec.code .. " took effect after an interrupt")
				AT_Equal(last(hero, id, "finish", mark), nil, "finish after an interrupt")
			end)
		end)
	end

	local function firstHit(since, hero, target)
		local list = hits(since, hero, target)
		return list[1] and list[1].amount or nil
	end

	local SPECS = {
		{code = "A2E1", hero = "H00S", order = "chainlightning", kind = "target",
			setup = function() return dummy(AGGRO, 400) end,
			landed = function(hero, target, since) return #hits(since, hero, target) > 0 end,
			verify = function(hero, target, since, _, level)
				local amount = SkillScaling.amount(hero, SkillScaling.row("A2E1"), level)
				AT_Check(near(firstHit(since, hero, target), amount), "Chain Lightning " .. firstHit(since, hero, target) .. ", formula " .. amount)
			end},
		{code = "A2S3", hero = "H00U", order = "frostnova", kind = "target",
			setup = function() return dummy(AGGRO, 400) end,
			landed = function(hero, target, since) return #hits(since, hero, target) > 0 end,
			verify = function(hero, target, since, _, level)
				local amount = SkillScaling.amount(hero, SkillScaling.row("A2S3"), level) * Sorcerer.NOVA_MAIN
				AT_Check(near(firstHit(since, hero, target), amount), "Frost Nova " .. firstHit(since, hero, target) .. ", formula x 1.5 " .. amount)
				AT_Equal(Sorcerer.attunement(hero), Sorcerer.FROST, "attuned to Frost at the finish")
				AT_Check(SkillMarks.get(target, "sorcerer_chill") ~= nil, "no chill mark at the finish")
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("BUfa")) > 0 or GetUnitAbilityLevel(target, FourCC("Bfro")) > 0 end, 1.0, 0.05),
					"no Frost Nova slow from the A3E6 dummy")
			end},
		{code = "A2S1", hero = "H00U", order = "flamestrike", kind = "point", delay = Sorcerer.FLAME_DELAY,
			setup = function() return dummy(AGGRO, 400) end,
			landed = function(hero, target, since) return #hits(since, hero, target) > 0 end,
			verify = function(hero, target, since, _, level)
				local amount = SkillScaling.amount(hero, SkillScaling.row("A2S1"), level)
				AT_Check(near(firstHit(since, hero, target), amount), "Flamestrike " .. firstHit(since, hero, target) .. ", formula " .. amount)
				AT_Equal(Sorcerer.attunement(hero), Sorcerer.FIRE, "attuned to Fire at the finish")
			end},
		{code = "A2K3", hero = "H00T", order = "entanglingroots", kind = "target",
			setup = function() return dummy(AGGRO, 400) end,
			landed = function(hero, target, since) return #hits(since, hero, target) > 0 end,
			verify = function(hero, target, since, _, level)
				local amount = SkillScaling.amount(hero, SkillScaling.row("A2K3"), level)
				AT_Check(near(firstHit(since, hero, target), amount), "Thornbind " .. firstHit(since, hero, target) .. ", formula " .. amount)
			end},
		{code = "A2S5", ult = true, hero = "H00U", order = "blizzard", kind = "point", delay = Sorcerer.METEOR_DELAY,
			setup = function() return dummy(AGGRO, 500) end,
			landed = function(hero, target, since) return #hits(since, hero, target) > 0 end,
			verify = function(hero, target, since, _, level)
				local amount = SkillScaling.amount(hero, SkillScaling.row("A2S5"), level)
				AT_Check(near(firstHit(since, hero, target), amount), "Meteor " .. firstHit(since, hero, target) .. ", formula " .. amount)
			end},
		{code = "A2E5", ult = true, hero = "H00S", order = "blizzard", kind = "point",
			setup = function() return dummy(AGGRO, 500) end,
			landed = function(hero) return Seer.maelstromOf(hero) ~= nil end,
			verify = function(hero, target, since, _, level)
				local amount = SkillScaling.amount(hero, SkillScaling.row("A2E5"), level)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, target) > 0 end, 1.0, 0.05), "no zap")
				AT_Check(near(firstHit(since, hero, target), amount), "Maelstrom zap " .. firstHit(since, hero, target) .. ", formula " .. amount)
				Zones.stop(Seer.maelstromOf(hero))
			end},
		{code = "A2O4", ult = true, hero = "H003", order = "roar", kind = "none",
			setup = function() return dummy(AGGRO, 300) end,
			landed = function(hero, target) return SkillMarks.get(target, "plague", hero) ~= nil end,
			verify = function(hero, target, since, _, level)
				local tick = SkillScaling.amount(hero, SkillScaling.row("A2O4"), level) / Overlord.PLAGUE_TICKS
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, target) > 0 end, 1.5, 0.05), "no plague tick")
				AT_Check(near(firstHit(since, hero, target), tick), "Plague tick " .. firstHit(since, hero, target) .. ", formula " .. tick)
			end},
		{code = "A2K2", ult = true, hero = "H00T", order = "forceofnature", kind = "point",
			setup = function() return dummy(P, 350, 0, {life = 1000, maxLife = 100000}) end,
			landed = function(hero) return Keeper.treantOf(hero) ~= nil end,
			verify = function(hero, target, _, healsSince, level)
				local treant = Keeper.treantOf(hero)
				T.spawned[#T.spawned + 1] = treant
				PauseUnit(treant, true)
				local landing = SkillScaling.amount(hero, SkillScaling.row("A2K2"), level, "second")
				local healed = T.healsOn(healsSince, hero, target)
				AT_Check(near(healed, landing), "Grove Guardian landing heal " .. healed .. ", formula " .. landing)
			end},
	}

	local function specOf(code)
		for i = 1, #SPECS do
			if SPECS[i].code == code then
				return SPECS[i]
			end
		end
		return nil
	end

	for i = 1, #SPECS do
		completes(SPECS[i])
		interrupted(SPECS[i])
	end

	AT_Test("cast_t2_A2E1_totem_echo_at_finish", function()
		local spec = specOf("A2E1")
		withCaster(spec, 1, function(hero)
			learn(hero, "A2E4", 1)
			local x, y = T.remoteSpot()
			local target = dummy(AGGRO, -400, 0)
			T.ready(hero, "A2E4")
			AT_Check(IssuePointOrder(hero, "stasistrap", x + 300, y + 600), "totem order rejected")
			AT_Check(AT_WaitUntil(function() return Seer.totemOf(hero) ~= nil end, 2), "no totem")
			AT_Wait(0.5)
			local since = #events
			local start, mark = begin(hero, spec, target)
			AT_Check(AT_WaitUntil(function() return Clock.now() >= start.at + start.state.time - 0.15 end, 3, 0.02), "clock")
			AT_Equal(#hits(since, hero, target), 0, "a hit (or the totem's copy) before the deadline")
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, target) >= 2 end, 1.0, 0.02), "no totem copy at the finish")
			AT_Check(last(hero, FourCC("A2E1"), "finish", mark) ~= nil, "copy without a finish")
			local list = hits(since, hero, target)
			local amount = SkillScaling.amount(hero, SkillScaling.row("A2E1"), 1)
			AT_Log("INFO cast_t2 totem copy: " .. string.format("%.1f + %.1f", list[1].amount, list[2].amount) .. ", formula " .. string.format("%.1f", amount))
			AT_Check(near(list[1].amount, amount) and near(list[2].amount, amount * Seer.ECHO), "Chain Lightning and the totem's copy")
		end)
	end)

	-- Frost Nova at long range, then Flamestrike timed by the hero's real cast point to land `after` s past the chill.
	local function shockAt(after, fn)
		local spec = specOf("A2S1")
		withCaster(spec, 1, function(hero)
			learn(hero, "A2S3", 1)
			local target = dummy(AGGRO, 650)
			T.ready(hero, "A2S3")
			AT_Check(IssueTargetOrder(hero, "frostnova", target), "Frost Nova rejected")
			AT_Check(AT_WaitUntil(function() return SkillMarks.get(target, "sorcerer_chill") ~= nil end, 3, 0.02), "no chill")
			local chilledAt = Clock.now()
			IssueImmediateOrder(hero, "holdposition")
			local chain =BlzGetUnitRealField(hero, UNIT_RF_CAST_POINT) + Cast.timeFor(Cast.definition("A2S1"), 1) + Sorcerer.FLAME_DELAY
			AT_Wait(math.max(0, after - chain))
			local since = #events
			begin(hero, spec, target)
			local chilledAtStart = SkillMarks.get(target, "sorcerer_chill") ~= nil
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, target) > 0 end, chain + 2, 0.02), "Flamestrike did not land")
			local landedAt = Clock.now() - chilledAt
			local impact = SkillScaling.amount(hero, SkillScaling.row("A2S1"), 1)
			local got = firstHit(since, hero, target)
			AT_Log("INFO cast_t2 thermal shock: chain " .. string.format("%.2f", chain) .. " s, landed " .. string.format("%.2f", landedAt)
				.. " s after the chill, " .. string.format("%.1f", got) .. ", plain " .. string.format("%.1f", impact))
			fn({landedAt = landedAt, got = got, impact = impact, chilledAtStart = chilledAtStart,
				chilledAtLanding = SkillMarks.get(target, "sorcerer_chill") ~= nil})
		end)
	end

	AT_Test("cast_t2_A2S1_thermal_shock_long_range", function()
		shockAt(Sorcerer.CHILL_TIME - 0.6, function(r)
			AT_Check(r.landedAt > 3.0, "landed inside the stock 3 s slow: the mark's length is not tested")
			AT_Check(r.chilledAtLanding and r.landedAt < Sorcerer.CHILL_TIME, "chill mark over at the landing")
			AT_Check(near(r.got, r.impact * Sorcerer.THERMAL_SHOCK), "no Thermal Shock with the chill on at the landing: " .. r.got)
		end)
	end)

	AT_Test("cast_t2_A2S1_thermal_shock_expired", function()
		shockAt(Sorcerer.CHILL_TIME + 0.4, function(r)
			AT_Check(r.chilledAtStart, "chill already over at the cast start: the old snapshot case is not tested")
			AT_Check(not r.chilledAtLanding and r.landedAt > Sorcerer.CHILL_TIME, "chill still on at the landing")
			AT_Check(near(r.got, r.impact), "Thermal Shock from an expired chill: " .. r.got .. ", plain " .. r.impact)
		end)
	end)

	AT_Test("cast_t2_A2K3_roots", function()
		withCaster(specOf("A2K3"), 1, function(hero)
			local target = dummy(AGGRO, 400)
			local since = #events
			begin(hero, specOf("A2K3"), target)
			AT_Equal(GetUnitAbilityLevel(target, FourCC("BEer")), 0, "rooted at the cast start")
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, target) > 0 end, 3, 0.02), "Thornbind did not hit")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("BEer")) > 0 end, 0.6, 0.02), "no root after the cast")
			-- Buff timers stand still on a paused unit.
			PauseUnit(target, false)
			local x = GetUnitX(target)
			IssuePointOrder(target, "move", x + 400, GetUnitY(target))
			AT_Wait(1.0)
			AT_Check(math.abs(GetUnitX(target) - x) < 5, "a rooted enemy walked " .. (GetUnitX(target) - x))
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("BEer")) == 0 end, 1.6, 0.05), "root not over after 2 s")
		end)
	end)

	AT_Test("cast_t2_root_object_data", function()
		withCaster(specOf("A2K3"), 1, function(hero)
			local id = FourCC("A3D1")
			UnitAddAbility(hero, id)
			local a = BlzGetUnitAbility(hero, id)
			AT_Check(near(BlzGetAbilityRealLevelField(a, ConvertAbilityRealLevelField(FourCC("Eer1")), 0), 0, 0.001), "root deals no stock damage")
			AT_Check(near(BlzGetAbilityRealLevelField(a, ABILITY_RLF_DURATION_NORMAL, 0), 2, 0.01), "root 2 s on units")
			AT_Check(near(BlzGetAbilityRealLevelField(a, ABILITY_RLF_DURATION_HERO, 0), 2, 0.01), "root 2 s on heroes")
			AT_Equal(BlzGetUnitAbilityManaCost(hero, id, 0), 0, "root mana")
			UnitRemoveAbility(hero, id)
		end)
	end)

	-- Production cast times; tests may scale them with Cast.TIME_SCALE, this pins the shipped values.
	local PRODUCTION = {A2E1 = 1.5, A2S1 = 1.5, A2S3 = 1.5, A2K3 = 1.5, A2S5 = 2.0, A2E5 = 2.0, A2O4 = 2.0, A2K2 = 2.0}

	-- Stock behaviour of the rebased skills, now set on their Channel copies; mana and cooldown are the old values.
	local REBASED = {
		A2S1 = {icon = "BTNWallOfFire", x = 0, y = 2, targetType = 2, options = 3, order = "flamestrike", range = 800, area = 225,
			cooldown = {10, 10, 10, 10, 10}, mana = {80, 90, 100, 110, 120}},
		A2S3 = {icon = "BTNGlacier", x = 2, y = 2, targetType = 1, options = 1, order = "frostnova", range = 700, area = 250,
			cooldown = {1.5, 1.5, 1.5, 1.5, 1.5}, mana = {17, 19, 22, 24, 26}},
		A2K3 = {icon = "BTNEntanglingRoots", x = 2, y = 2, targetType = 1, options = 1, order = "entanglingroots", range = 600,
			cooldown = {1.5, 1.5, 1.5, 1.5, 1.5}, mana = {14, 16, 17, 18, 20}},
	}

	local function intField(hero, id, field, level)
		return BlzGetAbilityIntegerLevelField(BlzGetUnitAbility(hero, id), ConvertAbilityIntegerLevelField(FourCC(field)), level - 1)
	end

	local function realField(hero, id, field, level)
		return BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, id), ConvertAbilityRealLevelField(FourCC(field)), level - 1)
	end

	AT_Test("cast_t2_rebased_object_data", function()
		for i = 1, #SPECS do
			local spec = SPECS[i]
			local want = REBASED[spec.code]
			if want ~= nil then
				local id = FourCC(spec.code)
				withCaster(spec, 1, function(hero)
					AT_Check(BlzGetAbilityIcon(id):find(want.icon, 1, true) ~= nil, spec.code .. " icon " .. BlzGetAbilityIcon(id))
					AT_Equal(BlzGetAbilityPosX(id), want.x, spec.code .. " button x")
					AT_Equal(BlzGetAbilityPosY(id), want.y, spec.code .. " button y")
					for level = 1, 5 do
						SetUnitAbilityLevel(hero, id, level)
						local at = spec.code .. " level " .. level
						AT_Equal(intField(hero, id, "Ncl2", level), want.targetType, at .. " target type")
						AT_Equal(intField(hero, id, "Ncl3", level), want.options, at .. " options")
						AT_Equal(BlzGetAbilityStringLevelField(BlzGetUnitAbility(hero, id), ConvertAbilityStringLevelField(FourCC("Ncl6")), level - 1), want.order, at .. " order")
						AT_Check(near(realField(hero, id, "aran", level), want.range, 0.01), at .. " range " .. realField(hero, id, "aran", level))
						if want.area ~= nil then
							AT_Check(near(realField(hero, id, "aare", level), want.area, 0.01), at .. " area")
						end
						AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), want.cooldown[level], 0.01), at .. " cooldown " .. BlzGetUnitAbilityCooldown(hero, id, level - 1))
						AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), want.mana[level], at .. " mana")
					end
				end)
			end
		end
	end)

	AT_Test("cast_t2_data", function()
		AT_Equal(Cast.TIME_SCALE, 1.00, "time scale in production")
		for i = 1, #SPECS do
			local spec = SPECS[i]
			local code, id = spec.code, FourCC(spec.code)
			local def = Cast.definition(code)
			AT_Check(def ~= nil, code .. " is not a cast skill")
			AT_Check(near(SkillScaling.row(code).castTime, PRODUCTION[code], 0.001), code .. " row cast time")
			local levels = spec.ult and #Ultimates.LEVELS or 5
			withCaster(spec, 1, function(hero)
				AT_Check(not BlzGetAbilityBooleanLevelField(BlzGetUnitAbility(hero, id), ABILITY_BLF_DISABLE_OTHER_ABILITIES, 0), code .. " disables other abilities")
			end)
			for level = 1, levels do
				AT_Check(near(Cast.timeFor(def, level), PRODUCTION[code], 0.001), code .. " cast time at " .. level .. ": " .. Cast.timeFor(def, level))
				local line = "Cast time |cffffcc00" .. string.format("%.1f", PRODUCTION[code]) .. "|r s.|n|cFF77BBFFCooldown|r"
				AT_Check((BlzGetAbilityExtendedTooltip(id, level - 1) or ""):find(line, 1, true) ~= nil, code .. " tooltip " .. level .. " lacks the cast time line")
			end
		end
	end)
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local LEVEL = 3
	local SCALE = 0.50

	-- Production cast times, orders and the stock values the old bases had (read in game before the rebase).
	local SKILLS = {
		A000 = {hero = "H00K", order = "charm", time = 1.0, kind = "heal", cd = 1.0, range = {500, 500, 500, 500, 500}, mana = {1, 1, 1, 2, 2},
			button = {1, 2, 1, 0}, art = "Abilities\\Spells\\Orc\\HealingWave\\HealingWaveTarget.mdl"},
		A001 = {hero = "H00K", order = "manaburn", time = 1.0, kind = "damage", cd = 1.0, range = {500, 500, 500, 500, 500}, mana = {1, 1, 1, 2, 2},
			button = {0, 2, 0, 0}, art = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"},
		A003 = {hero = "H002", order = "drunkenhaze", time = 1.0, kind = "damage", cd = 1.0, range = {400, 400, 400, 400, 400}, mana = {3, 3, 3, 4, 4},
			button = {1, 2, 0, 0}, dummy = "A3E1", stun = {0.1, 0.1, 0.1, 0.1, 0.1}, missile = 800,
			missileArt = "Abilities\\Weapons\\MurgulMagicMissile\\MurgulMagicMissile.mdl"},
		A00T = {hero = "H00F", order = "possession", time = 1.5, kind = "damage", cd = 1.5, range = {550, 550, 550, 550, 550}, mana = {7, 8, 10, 12, 13},
			button = {1, 2, 0, 0}, art = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl", lightning = "CLPB"},
		A01J = {hero = "H00J", order = "hex", time = 1.75, kind = "damage", cd = 1.75, range = {600, 600, 600, 600, 600}, mana = {5, 6, 7, 8, 9},
			button = {1, 2, 1, 0}, dummy = "A3E2", stun = {1.0, 1.0, 1.25, 1.25, 1.5}, buff = "B00N", missile = 1000,
			missileArt = "Abilities\\Spells\\Undead\\OrbOfDeath\\AnnihilationMissile.mdl"},
		A016 = {hero = "H00E", order = "controlmagic", time = 1.5, kind = "heal", cd = 1.5, range = {450, 450, 450, 500, 550}, mana = {7, 9, 11, 14, 16},
			button = {0, 2, 0, 0}, art = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"},
		A01O = {hero = "H00E", order = "transmute", time = 2.0, kind = "heal", cd = 10, range = {450, 450, 450, 450, 450}, mana = {40, 45, 50, 55, 60},
			button = {1, 2, 0, 0}, art = "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl", lightning = "HWPB", area = 250},
		A01H = {hero = "H00G", order = "sleep", time = 1.5, kind = "damage", cd = 1.5, range = {450, 450, 450, 450, 450}, mana = {8, 9, 10, 12, 14},
			button = {0, 2, 0, 0}, dummy = "A3E3", stun = {1.0, 1.0, 1.5, 1.5, 1.5}, buff = "B00L", missile = 0,
			targetArt = "Abilities\\Spells\\Other\\Monsoon\\MonsoonBoltTarget.mdl"},
		A01G = {hero = "H00H", order = "magicleash", time = 1.5, kind = "damage", cd = 1.5, range = {550, 550, 550, 550, 550}, mana = {7, 8, 10, 12, 13},
			button = {0, 2, 0, 0}, dummy = "A3E4", slow = {1.5, 1.5, 1.5, 1.5, 1.5}, buff = "B00J", missile = 1200,
			missileArt = "Abilities\\Weapons\\LichMissile\\LichMissile.mdl"},
		A01M = {hero = "H00H", order = "darkconversion", time = 2.0, kind = "damage", cd = 8, range = {500, 500, 500, 500, 500}, mana = {25, 35, 45, 55, 65},
			button = {1, 2, 2, 0}, dummy = "A3E5", slow = {3.0, 3.0, 3.0, 3.0, 3.0}, buff = "B00K", missile = 1200,
			missileArt = "Abilities\\Weapons\\RedDragonBreath\\RedDragonMissile.mdl"},
	}
	local ORDER = {"A000", "A001", "A003", "A00T", "A01J", "A016", "A01O", "A01H", "A01G", "A01M"}
	-- L1 and L5 numbers; the five fillers carry the caster rebalance rows, the cooldown is the cast time.
	local NUMBERS = {
		A00T = {25, 0.50, 60, 0.70}, A01J = {20, 0.45, 50, 0.55}, A016 = {20, 0.45, 50, 0.55}, A01O = {85, 1.95, 225, 2.45},
		A01H = {20, 0.45, 55, 0.60}, A01G = {35, 0.80, 95, 1.00}, A01M = {105, 2.20, 265, 2.85},
	}

	local hits, heals, events, lightnings, effects = {}, {}, {}, {}, {}
	Damage.onAfter(function(e)
		if not e.isAttack and e.amount > 0.001 then
			hits[#hits + 1] = {source = e.source, target = e.target, amount = e.amount, at = AT_Now()}
		end
	end)
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount, opts)
		local healed, crit = originalApply(source, target, amount, opts)
		heals[#heals + 1] = {source = source, target = target, amount = amount, at = AT_Now()}
		return healed, crit
	end
	local originalLightning = AddLightningEx
	AddLightningEx = function(kind, ...)
		lightnings[#lightnings + 1] = {kind = kind, at = AT_Now()}
		return originalLightning(kind, ...)
	end
	local originalEffect = AddSpecialEffectTarget
	AddSpecialEffectTarget = function(path, target, point)
		effects[#effects + 1] = {path = path, target = target, at = AT_Now()}
		return originalEffect(path, target, point)
	end
	local dummyCasts = {}
	local originalDummy = DummyCast.target
	DummyCast.target = function(source, code, level, order, target)
		local ok, dummy = originalDummy(source, code, level, order, target)
		dummyCasts[#dummyCasts + 1] = {code = code, ok = ok, target = target}
		return ok, dummy
	end
	Cast.on(function(event, state, reason)
		events[#events + 1] = {event = event, caster = state.caster, id = state.id, reason = reason, at = AT_Now()}
	end)

	local spawned = {}

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function test(name, fn)
		AT_Test(name, function()
			local ok, err = pcall(fn)
			for i = #spawned, 1, -1 do
				RemoveUnit(spawned[i])
				spawned[i] = nil
			end
			Cast.TIME_SCALE = 1.00
			if not ok then
				error(err, 0)
			end
		end)
	end

	local function hero(code, skill)
		local x, y = spot()
		local u = CreateUnit(P, FourCC(code), x, y, 0)
		spawned[#spawned + 1] = u
		SetUnitInvulnerable(u, true)
		SetHeroLevel(u, 20, false)
		BlzSetUnitMaxMana(u, 1000)
		BlzSetUnitRealField(u, UNIT_RF_MANA_REGENERATION, 0)
		SetUnitState(u, UNIT_STATE_MANA, 1000)
		local id = FourCC(skill)
		if GetUnitAbilityLevel(u, id) == 0 then
			UnitAddAbility(u, id)
		end
		SetUnitAbilityLevel(u, id, LEVEL)
		AT_Equal(GetUnitAbilityLevel(u, id), LEVEL, skill .. " level")
		return u
	end

	local function other(owner, code, dx, dy, life)
		local x, y = spot()
		local u = CreateUnit(owner, FourCC(code), x + dx, y + (dy or 0), 180)
		spawned[#spawned + 1] = u
		BlzSetUnitMaxHP(u, 100000)
		SetWidgetLife(u, life or 100000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		PauseUnit(u, true)
		return u
	end

	local function lastEvent(caster, event, since)
		for i = #events, since + 1, -1 do
			if events[i].caster == caster and (event == nil or events[i].event == event) then
				return events[i]
			end
		end
		return nil
	end

	local function amountOn(list, since, source, target)
		local total, count = 0, 0
		for i = since + 1, #list do
			if list[i].source == source and list[i].target == target then
				total, count = total + list[i].amount, count + 1
			end
		end
		return total, count
	end

	local function count(list, since, key, value)
		local n = 0
		for i = since + 1, #list do
			if list[i][key] == value then
				n = n + 1
			end
		end
		return n
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.5)
	end

	-- Orders the skill and waits for the cast to start; returns the event index before the order.
	local function begin(caster, code, target)
		local since = #events
		AT_Check(IssueTargetOrder(caster, SKILLS[code].order, target), code .. ": order '" .. SKILLS[code].order .. "' rejected")
		AT_Check(AT_WaitUntil(function() return lastEvent(caster, "start", since) ~= nil end, 2, 0.05), code .. ": cast did not start")
		return since
	end

	local function expectedOf(code, caster)
		if code == "A000" then
			return 0.45 * GetHeroInt(caster, true) + LEVEL
		elseif code == "A001" then
			return (0.45 * GetHeroInt(caster, true) + LEVEL) * (Stats.get(caster, "spellPower") + 1.00)
		elseif code == "A003" then
			local stats = GetHeroStr(caster, true) + GetHeroAgi(caster, true) + GetHeroInt(caster, true)
			return stats * (0.40 + 0.02 * LEVEL) * (Stats.get(caster, "spellPower") + 1.00)
		end
		local row = SkillScaling.row(code)
		local amount = SkillScaling.amount(caster, row, LEVEL)
		if row.shape == "chain" then
			return SkillScaling.chainShares(amount, row.targets, row.growth)[1]
		end
		return amount
	end

	local function stunned(target, buff)
		return IsUnitType(target, UNIT_TYPE_STUNNED) or GetUnitAbilityLevel(target, FourCC(buff or "BPSE")) > 0
			or GetUnitAbilityLevel(target, FourCC("BPSE")) > 0
	end

	local function stunnedWithin(target, buff, seconds)
		local seen = AT_WaitUntil(function() return stunned(target, buff) end, seconds, 0.02)
		if not seen then
			AT_Log("INFO stun check: stunned type " .. tostring(IsUnitType(target, UNIT_TYPE_STUNNED)) .. ", " .. tostring(buff)
				.. " " .. GetUnitAbilityLevel(target, FourCC(buff or "BPSE")) .. ", BPSE " .. GetUnitAbilityLevel(target, FourCC("BPSE"))
				.. ", order " .. OrderId2String(GetUnitCurrentOrder(target)))
		end
		return seen
	end

	local function field(ab, f, level)
		return BlzGetAbilityRealLevelField(ab, f, level - 1)
	end

	test("cast_t1_data", function()
		local x, y = spot()
		local probe = CreateUnit(P, FourCC("H001"), x, y, 0)
		spawned[#spawned + 1] = probe
		for _, code in ipairs(ORDER) do
			local s = SKILLS[code]
			local id = FourCC(code)
			local def = Cast.definition(code)
			AT_Check(def ~= nil, code .. " is no Cast skill")
			for level = 1, 5 do
				AT_Equal(Cast.timeFor(def, level), s.time, code .. " production cast time at " .. level)
			end
			UnitAddAbility(probe, id)
			SetUnitAbilityLevel(probe, id, 5)
			local ab = BlzGetUnitAbility(probe, id)
			for level = 1, 5 do
				AT_Equal(field(ab, ABILITY_RLF_CASTING_TIME, level), 0.0, code .. " native casting time at " .. level)
				AT_Check(not BlzGetAbilityBooleanLevelField(ab, ABILITY_BLF_DISABLE_OTHER_ABILITIES, level - 1), code .. " disables other abilities at " .. level)
				AT_Equal(BlzGetAbilityStringLevelField(ab, ABILITY_SLF_BASE_ORDER_ID_NCL6, level - 1), s.order, code .. " order at " .. level)
				AT_Check(near(field(ab, ABILITY_RLF_COOLDOWN, level), s.cd, 0.01), code .. " cooldown at " .. level)
				AT_Check(near(field(ab, ABILITY_RLF_CAST_RANGE, level), s.range[level], 0.01), code .. " range at " .. level)
				AT_Equal(BlzGetAbilityIntegerLevelField(ab, ABILITY_ILF_MANA_COST, level - 1), s.mana[level], code .. " mana at " .. level)
				if s.area ~= nil then
					AT_Check(near(field(ab, ABILITY_RLF_AREA_OF_EFFECT, level), s.area, 0.01), code .. " bounce area at " .. level)
				end
			end
			AT_Equal(BlzGetAbilityIntegerField(ab, ABILITY_IF_BUTTON_POSITION_NORMAL_X), s.button[1], code .. " button x")
			AT_Equal(BlzGetAbilityIntegerField(ab, ABILITY_IF_BUTTON_POSITION_NORMAL_Y), s.button[2], code .. " button y")
			AT_Equal(BlzGetAbilityIntegerField(ab, ABILITY_IF_BUTTON_POSITION_RESEARCH_X), s.button[3], code .. " research x")
			AT_Equal(BlzGetAbilityIntegerField(ab, ABILITY_IF_BUTTON_POSITION_RESEARCH_Y), s.button[4], code .. " research y")
			AT_Equal(BlzGetAbilityIntegerField(ab, ABILITY_IF_REQUIRED_LEVEL), 1, code .. " required level")
			AT_Equal(BlzGetAbilityIntegerField(ab, ABILITY_IF_LEVELS), 5, code .. " levels")
			AT_Check(BlzGetAbilityBooleanField(ab, ABILITY_BF_HERO_ABILITY), code .. " is a hero ability")
			AT_Equal(BlzGetAbilityStringLevelField(ab, ABILITY_SLF_TARGET, 0), "", code .. " target art")
			AT_Equal(BlzGetAbilityStringLevelField(ab, ABILITY_SLF_CASTER, 0), "", code .. " caster art")
			AT_Equal(BlzGetAbilityStringLevelField(ab, ABILITY_SLF_EFFECT, 0), "", code .. " effect art")
			AT_Check(BlzGetAbilityStringField(ab, ABILITY_SF_ICON_RESEARCH):find("BTNTemp", 1, true) == nil, code .. " research icon")
			if s.dummy ~= nil then
				UnitAddAbility(probe, FourCC(s.dummy))
				SetUnitAbilityLevel(probe, FourCC(s.dummy), 5)
				local d = BlzGetUnitAbility(probe, FourCC(s.dummy))
				for level = 1, 5 do
					local hold = s.stun or s.slow
					AT_Check(near(field(d, ABILITY_RLF_DURATION_HERO, level), hold[level], 0.001), s.dummy .. " hero duration at " .. level)
					AT_Check(near(field(d, ABILITY_RLF_DURATION_NORMAL, level), hold[level], 0.001), s.dummy .. " duration at " .. level)
					AT_Equal(field(d, ABILITY_RLF_CASTING_TIME, level), 0.0, s.dummy .. " casting time at " .. level)
				end
				AT_Equal(BlzGetAbilityIntegerField(d, ABILITY_IF_MISSILE_SPEED), s.missile, s.dummy .. " missile speed")
				AT_Equal(BlzGetAbilityStringLevelField(d, ABILITY_SLF_MISSILE_ART, 0), s.missileArt or "", s.dummy .. " missile art")
				if s.targetArt ~= nil then
					AT_Equal(BlzGetAbilityStringLevelField(d, ABILITY_SLF_TARGET, 0), s.targetArt, s.dummy .. " target art")
				end
			end
		end
		for code, n in pairs(NUMBERS) do
			local row = SkillScaling.row(code)
			AT_Check(row.flat[1] == n[1] and near(row.k[1], n[2], 1e-9) and row.flat[5] == n[3] and near(row.k[5], n[4], 1e-9),
				code .. " numbers changed: " .. row.flat[1] .. " + " .. row.k[1] .. " / " .. row.flat[5] .. " + " .. row.k[5])
		end
	end)

	for _, code in ipairs(ORDER) do
		local s = SKILLS[code]
		test("cast_t1_" .. code, function()
			Cast.TIME_SCALE = SCALE
			local caster = hero(s.hero, code)
			local target, extra = nil, {}
			if s.kind == "damage" then
				target = other(AGGRO, "hfoo", 300)
				if s.stun ~= nil then
					PauseUnit(target, false)
					IssueImmediateOrder(target, "holdposition")
				end
			elseif code == "A01O" then
				target = other(P, "H001", 300, 0, 1000)
				extra[1] = other(P, "H001", 300, 150, 1000)
				extra[2] = other(P, "H001", 300, 300, 1000)
			else
				target = other(P, "hfoo", 300, 0, 1000)
			end
			local list = s.kind == "damage" and hits or heals
			local hitsBefore, effectsBefore, lightningsBefore, dummiesBefore = #list, #effects, #lightnings, #dummyCasts
			local since = begin(caster, code, target)
			local started = lastEvent(caster, "start", since).at
			local deadline = s.time * SCALE
			AT_Wait(math.max(0, deadline - 0.15))
			AT_Equal(select(2, amountOn(list, hitsBefore, caster, target)), 0, code .. ": landed before the deadline")
			AT_Check(AT_WaitUntil(function() return lastEvent(caster, "finish", since) ~= nil end, 1.0, 0.05), code .. ": no finish")
			local took = lastEvent(caster, "finish", since).at - started
			AT_Check(took >= deadline - 0.06 and took <= deadline + 0.15, code .. ": finished " .. took .. " s after the start, cast time " .. deadline)
			if s.dummy ~= nil then
				AT_Check(AT_WaitUntil(function() return count(dummyCasts, dummiesBefore, "code", s.dummy) > 0 end, 1, 0.02), code .. ": no dummy cast")
				AT_Check(dummyCasts[#dummyCasts].ok, code .. ": dummy order '" .. s.dummy .. "' rejected")
			end
			if s.stun ~= nil then
				AT_Check(stunnedWithin(target, s.buff, 1.5), code .. ": the dummy stun did not land")
			end
			AT_Check(AT_WaitUntil(function() return select(2, amountOn(list, hitsBefore, caster, target)) >= 1 end, 4.5), code .. ": no damage or heal")
			if code == "A01M" then
				AT_Wait(3.2)
			end
			local total = amountOn(list, hitsBefore, caster, target)
			local expected = expectedOf(code, caster)
			AT_Check(near(total, expected), code .. " amount " .. total .. ", formula " .. expected)
			if s.buff ~= nil and code ~= "A01M" then
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC(s.buff)) > 0 end, 1.5, 0.05), code .. ": no " .. s.buff .. " on the target")
			end
			if s.art ~= nil then
				AT_Check(count(effects, effectsBefore, "path", s.art) >= 1, code .. ": no " .. s.art)
			end
			if s.lightning ~= nil then
				AT_Equal(count(lightnings, lightningsBefore, "kind", s.lightning), 1, code .. " " .. s.lightning .. " lightnings")
			end
			if code == "A01O" then
				for i = 1, 2 do
					AT_Equal(select(2, amountOn(heals, hitsBefore, caster, extra[i])), 1, "A01O bounce " .. i .. " heals")
				end
				AT_Equal(count(lightnings, lightningsBefore, "kind", "HWSB"), 2, "A01O HWSB bounce lightnings")
				AT_Equal(count(effects, effectsBefore, "path", s.art), 3, "A01O art on every healed target")
			end
			AT_Check(GetUnitCurrentOrder(caster) ~= OrderId(s.order), code .. ": still holding the channel")
		end)
	end

	-- A01M's burn buff sits on the target while its 3 ticks run, so it is checked right after the finish.
	test("cast_t1_A01M_burn_buff", function()
		Cast.TIME_SCALE = SCALE
		local caster = hero("H00H", "A01M")
		local target = other(AGGRO, "hfoo", 300)
		local since = begin(caster, "A01M", target)
		AT_Check(AT_WaitUntil(function() return lastEvent(caster, "finish", since) ~= nil end, 2, 0.05), "no finish")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("B00K")) > 0 end, 1.5, 0.05), "no B00K burn on the target")
	end)

	test("cast_t1_A003_locked_hits_at_once", function()
		Cast.TIME_SCALE = SCALE
		local caster = hero("H002", "A003")
		local target = other(AGGRO, "hfoo", 300)
		PauseUnit(target, false)
		IssueImmediateOrder(target, "holdposition")
		local before = #hits
		local since = begin(caster, "A003", target)
		AT_Check(AT_WaitUntil(function() return select(2, amountOn(hits, before, caster, target)) >= 1 end, 2.5, 0.05), "first cast: no damage")
		AT_Check(AT_WaitUntil(function() return BlzGetUnitAbilityCooldownRemaining(caster, FourCC("A003")) < 0.01 end, 2, 0.05), "cooldown not over")
		local hitsBefore, effectsBefore, dummiesBefore = #hits, #effects, #dummyCasts
		since = begin(caster, "A003", target)
		AT_Check(AT_WaitUntil(function() return lastEvent(caster, "finish", since) ~= nil end, 1.5, 0.02), "second cast: no finish")
		local finished = lastEvent(caster, "finish", since).at
		AT_Check(AT_WaitUntil(function() return select(2, amountOn(hits, hitsBefore, caster, target)) >= 1 end, 1.0, 0.02), "second cast: no damage")
		local landed
		for i = hitsBefore + 1, #hits do
			if hits[i].source == caster and hits[i].target == target then
				landed = hits[i].at
				break
			end
		end
		AT_Check(landed - finished <= 0.1, "second cast landed " .. (landed - finished) .. " s after the finish")
		AT_Equal(count(dummyCasts, dummiesBefore, "code", "A3E1"), 0, "second cast: A3E1 missile under the lock")
		AT_Check(count(effects, effectsBefore, "path", "Abilities\\Weapons\\Bolt\\BoltImpact.mdl") >= 1, "second cast: no bolt art")
		AT_Check(near(amountOn(hits, hitsBefore, caster, target), expectedOf("A003", caster)), "second cast amount")
	end)

	-- One skill per profession: the mana never leaves during the cast, a move order ends it with the cooldown back, and nothing lands.
	local INTERRUPT = {"A001", "A003", "A00T", "A01J", "A016", "A01H", "A01G"}
	for _, code in ipairs(INTERRUPT) do
		local s = SKILLS[code]
		test("cast_t1_interrupt_" .. code, function()
			local caster = hero(s.hero, code)
			local target = s.kind == "damage" and other(AGGRO, "hfoo", 300) or other(P, "hfoo", 300, 0, 1000)
			local list = s.kind == "damage" and hits or heals
			local before, mana = #list, GetUnitState(caster, UNIT_STATE_MANA)
			local since = begin(caster, code, target)
			AT_Wait(0.2)
			AT_Check(near(GetUnitState(caster, UNIT_STATE_MANA), mana, 0.01), code .. ": mana " .. GetUnitState(caster, UNIT_STATE_MANA) .. " during the cast, before " .. mana)
			AT_Check(IssuePointOrder(caster, "move", GetUnitX(caster) - 300, GetUnitY(caster)), "move order rejected")
			AT_Check(AT_WaitUntil(function() return lastEvent(caster, "interrupt", since) ~= nil end, 1, 0.05), code .. ": no interrupt")
			AT_Equal(lastEvent(caster, "interrupt", since).reason, "cancel", code .. " interrupt reason")
			AT_Wait(s.time + 0.5)
			AT_Equal(select(2, amountOn(list, before, caster, target)), 0, code .. ": landed after the interrupt")
			AT_Check(near(GetUnitState(caster, UNIT_STATE_MANA), mana, 0.01), code .. ": mana " .. GetUnitState(caster, UNIT_STATE_MANA) .. ", before " .. mana)
			AT_Check(BlzGetUnitAbilityCooldownRemaining(caster, FourCC(code)) < 0.01, code .. ": cooldown not refunded")
			AT_Check(lastEvent(caster, "finish", since) == nil, code .. ": finished anyway")
			if s.buff ~= nil then
				AT_Equal(GetUnitAbilityLevel(target, FourCC(s.buff)), 0, code .. ": " .. s.buff .. " landed after the interrupt")
			end
			AT_Check(not stunned(target, s.buff), code .. ": target stunned after the interrupt")
		end)
	end
end

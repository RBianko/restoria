do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local spawned = {}

	local function remote()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function make(owner, code, dx, dy)
		local x, y = remote()
		local u = CreateUnit(owner, FourCC(code), x + dx, y + (dy or 0), 0)
		spawned[#spawned + 1] = u
		return u
	end

	local function dummy(owner, dx, dy)
		local u = make(owner, "hfoo", dx, dy)
		BlzSetUnitMaxHP(u, 100000)
		SetWidgetLife(u, 100000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		PauseUnit(u, true)
		return u
	end

	local function cleanup()
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
	end

	local function test(name, fn, options)
		AT_Test(name, function()
			local ok, err = pcall(fn)
			cleanup()
			if not ok then
				error(err, 0)
			end
		end, options)
	end

	local function distance(u, x, y)
		local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
		return math.sqrt(dx * dx + dy * dy)
	end

	test("helper_dash_slide_and_arc", function()
		local hero = make(P, "H001", 0)
		SetUnitInvulnerable(hero, true)
		local x, y = GetUnitX(hero), GetUnitY(hero)
		local landed = nil
		Dash.move(hero, x + 300, y, {duration = 0.3, onLand = function(u, lx, ly, stopped) landed = {x = lx, y = ly, stopped = stopped} end})
		AT_Check(AT_WaitUntil(function() return landed ~= nil end, 2, 0.05), "slide never landed")
		AT_Log("INFO slide landed " .. distance(hero, x + 300, y) .. " from the point, stopped " .. tostring(landed.stopped))
		if not landed.stopped then
			AT_Check(distance(hero, x + 300, y) < 16, "slide ended " .. distance(hero, x + 300, y) .. " from its point")
		end
		landed = nil
		local peak = 0
		Dash.move(hero, x, y, {duration = 0.35, height = 200, onLand = function(u, lx, ly, stopped) landed = {stopped = stopped} end})
		AT_WaitUntil(function()
			peak = math.max(peak, GetUnitFlyHeight(hero))
			return landed ~= nil
		end, 2, 0.03)
		AT_Check(landed ~= nil, "arc never landed")
		AT_Check(peak > 50, "arc peak only " .. peak)
		AT_Check(GetUnitFlyHeight(hero) < 1, "back on the ground: height " .. GetUnitFlyHeight(hero))
		AT_Log("INFO arc peak seen " .. peak .. ", landed " .. distance(hero, x, y) .. " from the point")
	end)

	test("helper_zone_ticks_and_ward", function()
		local caster = make(P, "H001", 0)
		local inside = dummy(AGGRO, 150)
		local outside = dummy(AGGRO, 500)
		local hits = {}
		local ended = false
		local x, y = remote()
		local zone = Zones.start({owner = caster, x = x, y = y, radius = 250, duration = 3, interval = 1, tag = "probe", ward = "h01T",
			onTick = function(z)
				local list = Zones.units(z, Targets.enemiesOf(caster))
				for i = 1, #list do
					hits[list[i].unit] = (hits[list[i].unit] or 0) + 1
				end
			end,
			onEnd = function() ended = true end})
		AT_Check(zone.ward ~= nil and GetUnitTypeId(zone.ward) == FourCC("h01T"), "ward planted")
		AT_Equal(Zones.covering(inside, "probe"), zone, "zone covers the unit inside")
		AT_Equal(Zones.covering(outside, "probe"), nil, "zone does not cover the unit outside")
		AT_Wait(3.3)
		AT_Equal(hits[inside], 3, "ticks on the unit inside")
		AT_Equal(hits[outside], nil, "ticks on the unit outside")
		AT_Check(ended, "zone ended")
		AT_Check(not UnitAlive(zone.ward), "ward gone with the zone")
	end)

	test("helper_marks_expire", function()
		local target = dummy(AGGRO, 100)
		local caster = make(P, "H001", 0)
		local expired = 0
		SkillMarks.add(target, "probe", {owner = caster, duration = 2, max = 3, onExpire = function() expired = expired + 1 end})
		SkillMarks.add(target, "probe", {owner = caster, duration = 2, max = 3})
		AT_Wait(1)
		AT_Equal(SkillMarks.stacks(target, "probe", caster), 2, "stacks after 1 s")
		AT_Wait(1.4)
		AT_Equal(SkillMarks.stacks(target, "probe", caster), 0, "stacks after 2.4 s")
		AT_Equal(expired, 1, "onExpire calls")
	end)

	test("helper_unit_deltas_restored", function()
		local u = dummy(AGGRO, 100)
		BlzSetUnitArmor(u, 2)
		local armor, life = BlzGetUnitArmor(u), BlzGetUnitMaxHP(u)
		UnitDeltas.set(u, "probe", "armor", 5)
		AT_Check(math.abs(BlzGetUnitArmor(u) - armor - 5) < 0.01, "armor +5: " .. BlzGetUnitArmor(u))
		UnitDeltas.timed(u, "armor", -3, 1)
		AT_Check(math.abs(BlzGetUnitArmor(u) - armor - 2) < 0.01, "timed -3: " .. BlzGetUnitArmor(u))
		AT_Wait(1.3)
		AT_Check(math.abs(BlzGetUnitArmor(u) - armor - 5) < 0.01, "timed part back: " .. BlzGetUnitArmor(u))
		UnitDeltas.set(u, "probe", "armor", 0)
		AT_Check(math.abs(BlzGetUnitArmor(u) - armor) < 0.01, "all back: " .. BlzGetUnitArmor(u))
		UnitDeltas.set(u, "probe", "maxLife", 500)
		AT_Equal(BlzGetUnitMaxHP(u), life + 500, "max life +500")
		UnitDeltas.set(u, "probe", "maxLife", 0)
		AT_Equal(BlzGetUnitMaxHP(u), life, "max life back")
	end)

	test("helper_dummy_cast_stock_slow", function()
		local caster = make(P, "H001", 0)
		SetUnitInvulnerable(caster, true)
		local enemy = dummy(AGGRO, 300)
		PauseUnit(enemy, false)
		local speed = GetUnitMoveSpeed(enemy)
		local ok, caster2 = DummyCast.target(caster, "Aslo", 1, "slow", enemy)
		AT_Check(ok, "slow order rejected")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(enemy, FourCC("Bslo")) > 0 end, 2, 0.1), "no Bslo on the target")
		AT_Check(GetUnitMoveSpeed(enemy) < speed, "move speed " .. GetUnitMoveSpeed(enemy) .. " not below " .. speed)
		AT_Equal(GetOwningPlayer(caster2), P, "dummy belongs to the caster's owner")
	end)

	test("helper_channel_life_drain", function()
		local hero = make(P, "H001", 0)
		SetUnitInvulnerable(hero, true)
		UnitAddAbility(hero, FourCC("ANdr"))
		BlzSetUnitAbilityManaCost(hero, FourCC("ANdr"), 0, 0)
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
		local enemy = dummy(AGGRO, 300)
		AT_Check(IssueTargetOrder(hero, "drain", enemy), "drain order rejected")
		AT_Wait(0.1)
		local ticks, reason = 0, nil
		Channel.track(hero, {interval = 0.5, ticks = 4, target = enemy, breakRange = 900,
			onTick = function() ticks = ticks + 1 end, onEnd = function(n, why) reason = why end})
		AT_Check(AT_WaitUntil(function() return reason ~= nil end, 4), "channel never ended")
		AT_Log("INFO Channel on ANdr: " .. ticks .. " ticks, " .. reason)
		AT_Equal(reason, "done", "Life Drain held for 2 s")
		AT_Equal(ticks, 4, "ticks")
		IssueImmediateOrder(hero, "stop")
		reason = nil
		BlzEndUnitAbilityCooldown(hero, FourCC("ANdr"))
		AT_Check(IssueTargetOrder(hero, "drain", enemy), "second drain order rejected")
		AT_Wait(0.1)
		Channel.track(hero, {interval = 0.5, ticks = 8, target = enemy, onEnd = function(n, why) reason = why end})
		AT_Wait(0.6)
		IssueImmediateOrder(hero, "stop")
		AT_Check(AT_WaitUntil(function() return reason ~= nil end, 1), "stopped channel never ended")
		AT_Equal(reason, "interrupted", "stop interrupts")
	end)

	test("helper_targets_line", function()
		local caster = make(P, "H001", 0)
		local first = dummy(AGGRO, 200, 30)
		local second = dummy(AGGRO, 400, -40)
		local third = dummy(AGGRO, 700, 0)
		dummy(AGGRO, 400, 250)
		dummy(P, 300, 0)
		local x, y = remote()
		local list = Targets.line(x, y, x + 1000, y, 100, Targets.enemiesOf(caster))
		AT_Equal(#list, 3, "enemies on the line (one 250 off it and an ally left out)")
		AT_Check(list[1].unit == first and list[2].unit == second and list[3].unit == third, "ordered along the line")
	end)
end

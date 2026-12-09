do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	-- Hero, the stock unit that owns its model, what was copied: "melee" points + sound, "ranged" points + projectile, "points" only, "cast" cast point only (model unit has no attack).
	local PAIRS = {
		{"H001", "hpea", "melee"}, {"H004", "opeo", "melee"}, {"H002", "nhew", "melee"},
		{"H00B", "ogru", "melee"}, {"H00A", "hmil", "melee"}, {"H00N", "orai", "melee"},
		{"H00M", "hcth", "melee"}, {"H000", "ugho", "melee"}, {"H00P", "Hart", "melee"},
		{"H00X", "edoc", "melee"}, {"H00Q", "nwat", "melee"},
		{"H00F", "oshm", "ranged"}, {"H00E", "hsor", "ranged"}, {"H00G", "edot", "ranged"},
		{"H00H", "hmpr", "ranged"}, {"H00I", "nhea", "ranged"}, {"H00U", "nmed", "ranged"},
		{"H00V", "Hjai", "ranged"}, {"H003", "unec", "ranged"}, {"H2W0", "nchw", "ranged"},
		{"H00S", "Ofar", "ranged"}, {"H00T", "Efur", "ranged"}, {"H00W", "earc", "ranged"},
		{"H02L", "ndqp", "ranged"},
		{"H00J", "uaco", "points"}, {"H00L", "ndqn", "points"},
		{"H00K", "nhef", "cast"}, {"H00C", "enec", "cast"},
	}
	-- Owner's World Editor save b020 gave the Prophet its own projectile.
	local ART = {H00V = "Abilities\\Weapons\\FaerieDragonMissile\\FaerieDragonMissile.mdl"}

	local attackedAt = {}
	local starts = {}
	local landed = {}
	local listening = false

	local function listen()
		if listening then
			return
		end
		listening = true
		Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function()
			local attacker = GetAttacker()
			if starts[attacker] ~= nil then
				table.insert(starts[attacker], Clock.now())
			end
			if attackedAt[attacker] ~= nil and attackedAt[attacker] < 0 then
				attackedAt[attacker] = Clock.now()
			end
		end)
		Damage.onAfter(function(e)
			local list = landed[e.source]
			if list ~= nil and e.isAttack then
				list[#list + 1] = {at = Clock.now(), target = e.target, amount = e.amount}
			end
		end)
	end

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function weapon(u)
		return {
			point = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_DAMAGE_POINT, 0),
			backswing = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_BACKSWING_POINT, 0),
			art = BlzGetUnitWeaponStringField(u, UNIT_WEAPON_SF_ATTACK_PROJECTILE_ART, 0),
			speed = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_PROJECTILE_SPEED, 0),
			arc = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_PROJECTILE_ARC, 0),
			homing = BlzGetUnitWeaponBooleanField(u, UNIT_WEAPON_BF_ATTACK_PROJECTILE_HOMING_ENABLED, 0),
			sound = BlzGetUnitWeaponIntegerField(u, UNIT_WEAPON_IF_ATTACK_WEAPON_SOUND, 0),
			walk = BlzGetUnitRealField(u, UNIT_RF_ANIMATION_WALK_SPEED),
			run = BlzGetUnitRealField(u, UNIT_RF_ANIMATION_RUN_SPEED),
			castPoint = BlzGetUnitRealField(u, UNIT_RF_CAST_POINT),
			castBackswing = BlzGetUnitRealField(u, UNIT_RF_CAST_BACK_SWING),
			cooldown = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_BASE_COOLDOWN, 0),
		}
	end

	local function show(w)
		return string.format("point %.3f backswing %.3f cooldown %.2f art %s speed %.0f arc %.2f homing %s sound %d walk %.0f run %.0f cast %.2f/%.2f",
			w.point, w.backswing, w.cooldown, w.art, w.speed, w.arc, tostring(w.homing), w.sound, w.walk, w.run, w.castPoint, w.castBackswing)
	end

	local function near(a, b)
		return math.abs(a - b) < 0.002
	end

	AT_Test("hero_attack_data_matches_stock", function()
		local x, y = spot()
		local bad = {}
		for _, pair in ipairs(PAIRS) do
			local code, stockCode, kind = pair[1], pair[2], pair[3]
			local hero = CreateUnit(P, FourCC(code), x, y, 0)
			local stock = CreateUnit(P, FourCC(stockCode), x + 200, y, 0)
			AT_Check(hero ~= nil and stock ~= nil, code .. " / " .. stockCode .. " not created")
			local h, s = weapon(hero), weapon(stock)
			AT_Log("FACT stock " .. stockCode .. ": " .. show(s))
			AT_Log("INFO hero " .. code .. ": " .. show(h))
			local function expect(ok, what)
				if not ok then
					bad[#bad + 1] = code .. " " .. what
				end
			end
			-- The engine trims a backswing that would reach the cooldown (The Captain: 0.5 + 0.5 on a 1.0 cooldown reads 0.49).
			local clipped = s.point + s.backswing >= s.cooldown - 0.011 and h.backswing > s.backswing
			if kind ~= "cast" then
				expect(near(h.point, s.point) and (near(h.backswing, s.backswing) or clipped), "attack points")
			end
			expect(near(h.walk, s.walk) and near(h.run, s.run), "walk/run animation speed")
			expect(near(h.castPoint, s.castPoint) and near(h.castBackswing, s.castBackswing), "cast point/backswing")
			if kind == "ranged" then
				expect(string.lower(h.art) == string.lower(ART[code] or s.art), "projectile art")
				-- Homing is not copied: the stock archers' non-homing arrows miss a target that walks away.
				expect(near(h.speed, s.speed) and near(h.arc, s.arc) and h.homing, "projectile speed/arc, homing on")
			elseif kind == "melee" then
				expect(h.sound == s.sound, "weapon sound")
			end
			RemoveUnit(hero)
			RemoveUnit(stock)
		end
		AT_Check(#bad == 0, "differs from the stock unit: " .. table.concat(bad, "; "))
	end)

	local function fighter(code, dx)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroAgi(hero, 0, true)
		local target = CreateUnit(AGGRO, FourCC("hfoo"), x + dx, y, 180)
		BlzSetUnitMaxHP(target, 1000000)
		SetWidgetLife(target, 1000000)
		return hero, target
	end

	local function firstHit(hero, target, timeout)
		attackedAt[hero] = -1
		landed[hero] = {}
		AT_Check(IssueTargetOrder(hero, "attack", target), "attack order rejected")
		AT_WaitUntil(function() return #landed[hero] > 0 end, timeout, 0.02)
		local started, hits = attackedAt[hero], landed[hero]
		attackedAt[hero], landed[hero] = nil, nil
		AT_Check(started ~= nil and started >= 0, GetUnitName(hero) .. " never started an attack")
		AT_Check(#hits > 0, GetUnitName(hero) .. " attack never landed")
		AT_Check(hits[1].target == target and hits[1].amount > 0, GetUnitName(hero) .. " hit the wrong unit or for 0")
		return hits[1].at - started
	end

	AT_Test("hero_attack_data_in_game", function()
		listen()
		local melee, dummy = fighter("H00B", 90)
		PauseUnit(dummy, true)
		local point = BlzGetUnitWeaponRealField(melee, UNIT_WEAPON_RF_ATTACK_DAMAGE_POINT, 0)
		local delay = firstHit(melee, dummy, 5)
		AT_Log(string.format("INFO melee H00B: damage point %.3f, attack start to hit %.3f s", point, delay))
		AT_Check(math.abs(delay - point) <= 0.08, string.format("melee hit at %.3f s, damage point %.3f", delay, point))
		RemoveUnit(melee)
		RemoveUnit(dummy)

		local ranged, target = fighter("H00W", 500)
		PauseUnit(target, true)
		point = BlzGetUnitWeaponRealField(ranged, UNIT_WEAPON_RF_ATTACK_DAMAGE_POINT, 0)
		local speed = BlzGetUnitWeaponRealField(ranged, UNIT_WEAPON_RF_ATTACK_PROJECTILE_SPEED, 0)
		delay = firstHit(ranged, target, 5)
		AT_Log(string.format("INFO ranged H00W: damage point %.3f, speed %.0f, attack start to hit %.3f s", point, speed, delay))
		AT_Check(delay >= point + 300 / speed and delay <= point + 600 / speed + 0.2,
			string.format("arrow landed at %.3f s, damage point %.3f + flight", delay, point))

		-- Out of range the hero chases and drops swings it started; a long range keeps every swing a shot.
		BlzSetUnitWeaponRealField(ranged, UNIT_WEAPON_RF_ATTACK_RANGE, 1,
			BlzGetUnitWeaponRealField(ranged, UNIT_WEAPON_RF_ATTACK_RANGE, 1) + 2500 - BlzGetUnitWeaponRealField(ranged, UNIT_WEAPON_RF_ATTACK_RANGE, 0))
		PauseUnit(target, false)
		IssuePointOrder(target, "move", GetUnitX(target), GetUnitY(target) + 1500)
		landed[ranged], starts[ranged] = {}, {}
		IssueTargetOrder(ranged, "attack", target)
		AT_WaitUntil(function() return #landed[ranged] >= 4 end, 10, 0.05)
		local hits, shots = landed[ranged], starts[ranged]
		landed[ranged], starts[ranged] = nil, nil
		local times = {}
		for i = 1, #shots do
			times[#times + 1] = string.format("shot %.2f", shots[i])
		end
		for i = 1, #hits do
			times[#times + 1] = string.format("hit %.2f", hits[i].at)
		end
		AT_Log("INFO ranged H00W on a walking target: " .. #shots .. " attacks started, " .. #hits .. " landed; " .. table.concat(times, " "))
		AT_Check(#hits >= 4 and #shots >= 4, "fewer than 4 arrows: " .. #shots .. " shots, " .. #hits .. " hits")
		-- Each of the first four arrows lands before the next swing starts, so none of them missed.
		for i = 1, 4 do
			local nextShot = shots[i + 1] or math.huge
			AT_Check(hits[i].at > shots[i] and hits[i].at < nextShot, "arrow " .. i .. " missed the walking target")
		end
		RemoveUnit(ranged)
		RemoveUnit(target)
	end)
end

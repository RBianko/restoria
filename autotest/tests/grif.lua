do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local QUIET = {bindFirst = 600.00, fallFirst = 600.00}
	local PRODUCTION = {
		bindFirst = 8.00, bindEvery = 20.00, bindEveryLate = 15.00, bindWarn = 1.50, bindFail = 8.00, snapRange = 1000.00,
		drainEvery = 1.00, drainShare = 0.03, failShare = 0.30, failRoot = 2.00, bindSlow = 0.30, tornTaken = 1.15, tornFor = 6.00,
		fallFirst = 5.00, fallEvery = 12.00, fallEveryLast = 8.00, fallWarn = 2.00, fallRadius = 200.00, fallShare = 0.25, fallStun = 1.00,
		poolRadius = 250.00, poolShare = 0.08, poolLife = 15.00, poolMax = 6, uprootTime = 2.00, walkBack = 3.00,
		rootedRange = 700.00, rootedCooldown = 1.60, uprootedRange = 150.00, uprootedCooldown = 1.40,
	}

	local function grif()
		return Boss.get("grif")
	end

	local function grifTest(name, fn, options)
		AT_Test(name, function()
			local def = grif()
			AT_Check(def ~= nil and def.state ~= Boss.ABSENT, "Grif (n5G0) or gg_rct_GrifHome is not on the map")
			fn()
		end, options)
	end

	local function grifFight(fn, overrides)
		BT_MechanicsFight("grif", QUIET, overrides, fn)
	end

	local function ranges(u)
		return BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 0), BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1)
	end

	local function checkStance(u, rootedStance, label)
		local a, b = ranges(u)
		local window = GetUnitPropWindow(u)
		local cooldown = BlzGetUnitAttackCooldown(u, 0)
		AT_Log("INFO grif " .. label .. ": range index 0 " .. string.format("%.0f", a) .. ", index 1 " .. string.format("%.0f", b) .. ", prop window " .. string.format("%.3f", window) .. ", cooldown " .. string.format("%.2f", cooldown))
		local range = rootedStance and PRODUCTION.rootedRange or PRODUCTION.uprootedRange
		AT_Check(math.abs(a - range) < 1 or math.abs(b - range) < 1, label .. ": attack range " .. a .. " / " .. b .. ", expected " .. range)
		AT_Check(math.abs(cooldown - (rootedStance and PRODUCTION.rootedCooldown or PRODUCTION.uprootedCooldown)) < 0.01, label .. ": attack cooldown " .. cooldown)
		AT_Equal(Grif.rooted(u), rootedStance, label .. ": rooted flag")
		if rootedStance then
			AT_Check(window < 0.01, label .. ": propulsion window " .. window .. " on a rooted Grif")
		else
			AT_Check(window > 0.01, label .. ": propulsion window 0 on an uprooted Grif")
		end
	end

	local function awayFrom(boss, h, distance)
		local angle = BossGeo.angleTo(GetUnitX(boss), GetUnitY(boss), GetUnitX(h), GetUnitY(h))
		return BossGeo.polar(GetUnitX(boss), GetUnitY(boss), distance, angle)
	end

	local function awaitBind(since, timeout)
		local bind = BT_WaitEvent(since, "grif", "bind", timeout)
		AT_Check(bind ~= nil, "no rootbind")
		return bind.data.hero
	end

	AT_Test("grif_data", function()
		local def = grif()
		AT_Check(def ~= nil, "Grif is not defined")
		AT_Equal(def.level, 55, "level")
		AT_Equal(def.respawn, 240, "respawn")
		AT_Equal(def.leash.after, 10, "leash")
		AT_Equal(def.leash.radius, 1500, "leash radius")
		AT_Check(def.optional == true, "Grif must stay optional until it is placed")
		for k, v in pairs(PRODUCTION) do
			AT_Equal(def.tuning[k], v, "tuning " .. k)
		end
		AT_Equal(BossShares.grif.bindHeal, 0.004, "bind heal share")
		AT_Equal(BossShares.grif.failHeal, 0.03, "fail heal share")
		AT_Check(CreepRespawn.excluded(FourCC("n5G0")), "n5G0 gets a creep respawn slot")
		AT_Log("INFO grif state at boot: " .. tostring(def.state))
	end)

	grifTest("grif_stats", function()
		local def = grif()
		if def.state == Boss.DEAD then
			Boss.respawn("grif")
		end
		local u = def.unit
		AT_Equal(GetUnitLevel(u), 55, "level")
		AT_Equal(BlzGetUnitMaxHP(u), Boss.maxHp(55, Boss.playingUsers()), "max HP")
		AT_Equal(BlzGetUnitBaseDamage(u, 0), 295, "base damage")
		AT_Equal(BlzGetUnitDiceNumber(u, 0), 2, "damage dice")
		AT_Equal(BlzGetUnitDiceSides(u, 0), 9, "damage sides")
		local armor = BlzGetUnitArmor(u)
		AT_Log("INFO grif armor " .. string.format("%.2f", armor) .. ", move speed " .. string.format("%.0f", GetUnitDefaultMoveSpeed(u)))
		AT_Check(math.abs(armor - 26) < 0.5, "armor " .. armor)
		AT_Check(GetUnitDefaultMoveSpeed(u) >= 150, "object move speed " .. GetUnitDefaultMoveSpeed(u) .. ": uprooted Grif could not walk")
		AT_Equal(#BT_UnitsOf(AGGRO, "n5G0"), 1, "living n5G0")
		AT_Check(BT_AtHome("grif"), "Grif not on gg_rct_GrifHome")
		checkStance(u, true, "idle")
	end)

	local attacks = {}
	Damage.onAfter(function(event)
		if event.isAttack and event.amount > 0 and event.target == Boss.unit("grif") then
			attacks[event.source] = (attacks[event.source] or 0) + event.amount
		end
	end)

	grifTest("grif_attackable", function()
		grifFight(function(def)
			local boss = def.unit
			AT_Check(not IsUnitType(boss, UNIT_TYPE_STRUCTURE), "Grif is a structure")
			AT_Check(IsUnitType(boss, UNIT_TYPE_GROUND), "Grif is not a ground unit")
			PauseUnit(boss, true)
			local x, y = GetUnitX(boss), GetUnitY(boss)
			for _, case in ipairs({{"H001", 150.00, "melee"}, {"H00E", 450.00, "ranged"}}) do
				local hx, hy = BossGeo.polar(x, y, case[2], 200.00)
				local u = BT_ExtraHero(case[1], hx, hy, {paused = false})
				AT_Check(IssueTargetOrder(u, "attack", boss), case[3] .. " hero refused the attack order on Grif")
				AT_Check(AT_WaitUntil(function() return (attacks[u] or 0) > 0 end, 6), case[3] .. " hero attack did not damage Grif")
				AT_Log("INFO grif took " .. string.format("%.1f", attacks[u] or 0) .. " from the " .. case[3] .. " hero's attacks")
				IssueImmediateOrder(u, "stop")
			end
			local ok = DummyCast.target(BT_Hero(), "ACfn", 1, "frostnova", boss)
			AT_Check(ok, "a targeted spell was refused on Grif")
		end)
	end)

	grifTest("grif_bind_snap", function()
		grifFight(function(def)
			local boss = def.unit
			local beams = BossFx.live("lightning")
			local since = #BT_Events
			BT_DamageTo("grif", 0.90)
			local warn = BT_WaitEvent(since, "grif", "bind_warn", 1.5)
			AT_Check(warn ~= nil, "no rootbind warning")
			AT_Equal(#warn.data.heroes, 1, "binds for one hero")
			local h = awaitBind(since, 1.5)
			AT_Equal(h, BT_Hero(), "bound hero")
			AT_Equal(BossFx.live("lightning"), beams + 1, "drain beams")
			AT_Check(BossFx.slowed(h), "bound hero not slowed")
			local drain = BT_WaitEvent(since, "grif", "bind_drain", 1.5)
			AT_Check(drain ~= nil, "no drain while bound")
			AT_Check(drain.data.healed > 0, "the drain did not heal Grif")
			SetUnitPosition(h, awayFrom(boss, h, PRODUCTION.snapRange + 100))
			local snapped = BT_WaitEvent(since, "grif", "bind_snap", 0.6)
			AT_Check(snapped ~= nil, "running past the snap range did not snap the root")
			AT_Equal(BossFx.live("lightning"), beams, "drain beams after the snap")
			AT_Check(not BossFx.slowed(h), "hero still slowed after the snap")
			AT_Check(math.abs(BossFx.taken(boss) - PRODUCTION.tornTaken) < 0.001, "Torn Root multiplier " .. BossFx.taken(boss))
			AT_Equal(#BT_EventsSince(since, "grif", "pool"), 0, "pools in phase 1")
			local life, drains = GetWidgetLife(boss), #BT_EventsSince(since, "grif", "bind_drain")
			AT_Wait(1.5)
			AT_Equal(#BT_EventsSince(since, "grif", "bind_drain"), drains, "drains after the snap")
			AT_Equal(#BT_EventsSince(since, "grif", "bind_fail"), 0, "fails after the snap")
			AT_Check(GetWidgetLife(boss) <= life + 0.002 * BlzGetUnitMaxHP(boss), "Grif healed " .. (GetWidgetLife(boss) - life) .. " after the snap")
			AT_Wait(1.7)
			AT_Equal(BossFx.taken(boss), 1.00, "Torn Root after tornFor")
		end, {bindFirst = 0.50, bindWarn = 0.50, bindFail = 6.00, tornFor = 3.00})
	end)

	grifTest("grif_bind_fail", function()
		grifFight(function(def)
			local boss = def.unit
			local since = #BT_Events
			BT_DamageTo("grif", 0.90)
			local h = awaitBind(since, 2)
			BT_Full(h)
			local before, bossBefore = GetWidgetLife(h), GetWidgetLife(boss)
			local failed = BT_WaitEvent(since, "grif", "bind_fail", 3)
			AT_Check(failed ~= nil, "a bound hero held in place got no fail")
			AT_Equal(failed.data.hero, h, "failed hero")
			AT_Equal(#BT_EventsSince(since, "grif", "bind_drain"), 2, "drains in a 2 s bind")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(h, before), 2 * PRODUCTION.drainShare + PRODUCTION.failShare, "two drains and the fail")
			local expected = 2 * BossShares.of("grif", "bindHeal") + BossShares.of("grif", "failHeal")
			local grew = GetWidgetLife(boss) - bossBefore
			AT_Log("INFO grif bind fail healed " .. string.format("%.0f", grew) .. " of " .. expected)
			AT_Check(math.abs(grew - expected) < 0.005 * BlzGetUnitMaxHP(boss), "Grif grew " .. grew .. ", expected " .. expected)
			AT_Check(BossFx.paused(h), "hero not rooted after the fail")
			AT_Check(not BossFx.slowed(h), "hero still slowed after the fail")
			AT_Wait(1.0 + 0.3)
			AT_Check(not BossFx.paused(h), "hero still rooted after failRoot")
		end, {bindFirst = 0.50, bindWarn = 0.50, bindFail = 2.00, failRoot = 1.00})
	end)

	grifTest("grif_bind_spares_tank", function()
		grifFight(function(def)
			local h = BT_Hero()
			BT_ExtraHero("H001", GetUnitX(h) + 150, GetUnitY(h) + 150)
			BT_ExtraHero("H001", GetUnitX(h) + 150, GetUnitY(h) - 150)
			local since = #BT_Events
			BT_DamageTo("grif", 0.90)
			AT_Check(AT_WaitUntil(function() return def.fight ~= nil and def.fight.target ~= nil end, 3, 0.1), "Grif attacked nobody")
			-- Grif turns before its first attack; a warning before that has no target to spare, and a bind holds its hero.
			local function aimed()
				local out = {}
				for _, e in ipairs(BT_EventsSince(since, "grif", "bind_warn")) do
					if e.data.target ~= nil then
						out[#out + 1] = e
					end
				end
				return out
			end
			AT_WaitUntil(function() return #aimed() >= 1 end, 6, 0.1)
			local warns = aimed()
			AT_Check(#warns >= 1, "no rootbind warning with a known target")
			for _, e in ipairs(warns) do
				AT_Equal(e.data.n, 3, "heroes counted")
				AT_Equal(#e.data.heroes, 1, "binds for three heroes in phase 1")
				AT_Check(e.data.target ~= nil, "no target known at the warning")
				AT_Check(e.data.heroes[1] ~= e.data.target, "the tank was bound while two other heroes stood in range")
			end
		end, {bindFirst = 3.00, bindEvery = 1.50, bindWarn = 0.30, bindFail = 60.00, snapRange = 100000.00})
	end)

	grifTest("grif_deadfall", function()
		grifFight(function(def)
			local h = BT_Hero()
			local e = BT_ExtraHero("H001", GetUnitX(h), GetUnitY(h) + 500, {vulnerable = true})
			BT_Full(h)
			BT_Full(e)
			local before, dealt = GetWidgetLife(h), #AT_Damage
			local since = #BT_Events
			BT_DamageTo("grif", 0.90)
			local fall = BT_WaitEvent(since, "grif", "deadfall", 1.5)
			AT_Check(fall ~= nil, "no deadfall")
			AT_Equal(fall.data.count, 2, "circles for two heroes in phase 1")
			SetUnitPosition(e, GetUnitX(e), GetUnitY(e) + 600)
			local hit = BT_WaitEvent(since, "grif", "deadfall_hit", 1.5)
			AT_Check(hit ~= nil, "the deadfall hit nobody")
			AT_Equal(hit.data.count, 1, "deadfall hits")
			AT_Equal(hit.data.heroes[1], h, "hero under the branch")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(h, before), PRODUCTION.fallShare, "deadfall")
			AT_Equal(#BT_DealtTo(dealt, e), 0, "hits on the hero who stepped out")
			AT_Check(BossFx.paused(h), "hero under the branch not stunned")
			AT_Check(not BossFx.paused(e), "the hero who stepped out is stunned")
			AT_Wait(0.5 + 0.3)
			AT_Check(not BossFx.paused(h), "hero still stunned after fallStun")
		end, {fallFirst = 0.50, fallWarn = 1.00, fallEvery = 60.00, fallStun = 0.50})
	end)

	grifTest("grif_uproot", function()
		grifFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local since = #BT_Events
			BT_DamageTo("grif", 0.90)
			SetUnitPosition(h, awayFrom(boss, h, 900))
			AT_Wait(2.5)
			local drift = BT_Distance(boss, def.homeX, def.homeY)
			AT_Log("INFO grif rooted drift " .. string.format("%.0f", drift))
			AT_Check(drift < 50, "rooted Grif walked " .. drift .. " towards a hero at 900")
			checkStance(boss, true, "phase 1")
			BT_DamageTo("grif", 0.59)
			AT_Check(BT_WaitEvent(since, "grif", "phase:uproot", 0.5) ~= nil, "no uproot phase at 60 %")
			AT_Check(BossFx.paused(boss), "Grif not held while uprooting")
			AT_Check(Grif.rooted(boss), "Grif uprooted before uprootTime")
			AT_Check(BT_WaitEvent(since, "grif", "uproot", 1.5) ~= nil, "Grif did not uproot")
			AT_Equal(def.fight.phase, 2, "phase")
			AT_Check(not BossFx.paused(boss), "Grif still held after uprooting")
			checkStance(boss, false, "uprooted")
			local from = BT_Distance(boss, GetUnitX(h), GetUnitY(h))
			AT_Check(AT_WaitUntil(function() return BT_Distance(boss, GetUnitX(h), GetUnitY(h)) < from - 200 end, 5, 0.25), "uprooted Grif did not chase its target")
			AT_Equal(#BT_EventsSince(since, "grif", "phase:lastroot"), 0, "last root above 25 %")
		end, {uprootTime = 1.00})
	end)

	grifTest("grif_lastroot", function()
		grifFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local since = #BT_Events
			BT_DamageTo("grif", 0.59)
			AT_Check(BT_WaitEvent(since, "grif", "uproot", 1.5) ~= nil, "Grif did not uproot")
			SetUnitPosition(h, awayFrom(boss, h, 700))
			AT_WaitUntil(function() return BT_Distance(boss, def.homeX, def.homeY) > 250 end, 4, 0.25)
			AT_Log("INFO grif walked " .. string.format("%.0f", BT_Distance(boss, def.homeX, def.homeY)) .. " from home before the last root")
			BT_DamageTo("grif", 0.24)
			AT_Check(BT_WaitEvent(since, "grif", "phase:lastroot", 0.5) ~= nil, "no last root phase at 25 %")
			AT_Check(BossFx.paused(boss), "Grif not held while walking back")
			AT_Check(BT_WaitEvent(since, "grif", "lastroot", 2) ~= nil, "Grif did not root again")
			AT_Check(BT_Distance(boss, def.homeX, def.homeY) < 200, "Grif rooted " .. BT_Distance(boss, def.homeX, def.homeY) .. " from the centre")
			AT_Equal(def.fight.phase, 3, "phase")
			AT_Check(not BossFx.paused(boss), "Grif still held after the last root")
			AT_Check(not Grif.pathingOff(boss), "Grif pathing still off")
			checkStance(boss, true, "last root")
			AT_Equal(GrifRules.fallEvery(def.tuning, def.fight.phase), def.tuning.fallEveryLast, "deadfall cadence in phase 3")
			AT_Equal(GrifRules.bindEvery(def.tuning, def.fight.phase), def.tuning.bindEveryLate, "rootbind cadence in phase 3")
		end, {uprootTime = 0.50, walkBack = 1.00})
	end)

	grifTest("grif_pools", function()
		grifFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local marks = BossFx.live("mark")
			local since = #BT_Events
			BT_DamageTo("grif", 0.59)
			AT_Check(BT_WaitEvent(since, "grif", "uproot", 1) ~= nil, "Grif did not uproot")
			awaitBind(since, 2)
			SetUnitPosition(h, awayFrom(boss, h, PRODUCTION.snapRange + 100))
			local pool = BT_WaitEvent(since, "grif", "pool", 0.6)
			AT_Check(pool ~= nil, "a snap in phase 2 left no pool")
			AT_Check(BT_Distance(h, pool.data.x, pool.data.y) < 50, "pool not at the snapping hero")
			BT_Full(h)
			local dealt, from = #AT_Damage, #BT_Events
			local hit = BT_WaitEvent(from, "grif", "pool_hit", 1.5)
			AT_Check(hit ~= nil, "the pool did not hurt the hero standing in it")
			local hits = BT_DealtTo(dealt, h, boss)
			AT_Check(#hits >= 1, "no pool damage dealt")
			local expected = PRODUCTION.poolShare * BlzGetUnitMaxHP(h)
			AT_Check(math.abs(hits[1].amount * Boss.LANDED - expected) < 1, "pool tick dealt " .. hits[1].amount .. ", expected " .. expected)
			for i = 1, PRODUCTION.poolMax + 2 do
				local x, y = BossGeo.polar(def.homeX, def.homeY, 2500, 40 * i)
				Grif.pool(def.fight, x, y)
			end
			AT_Equal(#def.fight.pools, PRODUCTION.poolMax, "pools kept")
			AT_Equal(BossFx.live("mark"), marks + PRODUCTION.poolMax, "pool circles left")
		end, {bindFirst = 0.30, bindWarn = 0.30, bindEvery = 60.00, uprootTime = 0.30, poolLife = 60.00})
	end)

	grifTest("grif_pool_expires", function()
		grifFight(function(def)
			local marks = BossFx.live("mark")
			BT_DamageTo("grif", 0.90)
			AT_Check(AT_WaitUntil(function() return def.fight ~= nil end, 1, 0.1), "no fight")
			Grif.pool(def.fight, def.homeX + 2500, def.homeY)
			AT_Equal(BossFx.live("mark"), marks + 1, "pool circle")
			AT_Wait(1.3)
			AT_Equal(#def.fight.pools, 0, "pools after poolLife")
			AT_Equal(BossFx.live("mark"), marks, "pool circles after poolLife")
			BT_DamageTo("grif", 0.24)
			AT_Check(AT_WaitUntil(function() return def.fight.phase == 3 end, 1, 0.1), "no phase 3")
			Grif.pool(def.fight, def.homeX + 2500, def.homeY)
			AT_Wait(1.3)
			AT_Equal(#def.fight.pools, 1, "a phase 3 pool expired")
		end, {poolLife = 1.00, uprootTime = 0.20, walkBack = 0.20})
	end)

	grifTest("grif_reset_clears_all", function()
		grifFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local fx = BT_LiveFx()
			local since = #BT_Events
			BT_DamageTo("grif", 0.59)
			AT_Check(BT_WaitEvent(since, "grif", "uproot", 1) ~= nil, "Grif did not uproot")
			awaitBind(since, 2)
			Grif.pool(def.fight, def.homeX + 400, def.homeY)
			AT_Check(BT_WaitEvent(since, "grif", "deadfall", 1.5) ~= nil, "no deadfall")
			AT_Check(BossFx.live("lightning") > fx.lightning and BossFx.slowed(h) and BossFx.live("mark") > fx.mark, "bind, pool and circles not up before the reset")
			local gen = def.fight.gen
			BT_AwaitLeashReset("grif")
			local resetAt = #BT_Events
			AT_Wait(0.5)
			for kind, n in pairs(fx) do
				AT_Equal(BossFx.live(kind), n, kind .. " left after reset")
			end
			AT_Check(not BossFx.slowed(h), "hero still slowed after reset")
			AT_Check(not BossFx.paused(boss), "Grif held after reset")
			AT_Equal(BossFx.taken(boss), 1.00, "damage taken after reset")
			AT_Check(not Grif.pathingOff(boss), "Grif pathing off after reset")
			checkStance(boss, true, "after reset")
			AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, "Grif life not restored: " .. GetWidgetLife(boss))
			AT_Check(BT_AtHome("grif"), "Grif not home")
			AT_Wait(1.0)
			for _, e in ipairs(BT_EventsSince(resetAt, "grif")) do
				AT_Check(e.gen ~= gen, "the reset fight still emits " .. e.what)
			end
			BT_Enter("grif")
			local again = #BT_Events
			BT_DamageTo("grif", 0.59)
			AT_Check(BT_WaitEvent(again, "grif", "phase:uproot", 0.5) ~= nil, "uproot not re-armed after reset")
		end, {bindFirst = 0.30, bindWarn = 0.30, bindFail = 60.00, snapRange = 100000.00, uprootTime = 0.30, fallFirst = 0.80, fallWarn = 60.00, poolLife = 60.00})
	end)

	grifTest("grif_respawn_timer", function()
		BT_TimedRespawn("grif")
		AT_Equal(#BT_UnitsOf(AGGRO, "n5G0"), 1, "n5G0 respawned count")
		local def = grif()
		AT_Check(UnitAlive(def.unit) and def.unit ~= def.preplaced, "Boss unit of grif is not the new Grif")
		AT_Equal(def.state, Boss.IDLE, "state after the timed respawn")
		AT_Check(BT_AtHome("grif"), "respawned Grif not home")
		AT_Equal(BlzGetUnitMaxHP(def.unit), Boss.maxHp(55, Boss.playingUsers()), "respawned max HP")
		checkStance(def.unit, true, "timed respawn")
		grifFight(function()
			local since = #BT_Events
			BT_DamageTo("grif", 0.59)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "grif", "phase:uproot"), 1, "uproot of the timed respawn")
		end)
	end)
end

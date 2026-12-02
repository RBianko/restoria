Cospar = {}

do
	local MINE = "Units\\Creeps\\GoblinLandMine\\GoblinLandMine.mdl"
	local FUSE = "Abilities\\Spells\\Other\\BreathOfFire\\BreathOfFireDamage.mdl"
	local DUST = "Objects\\Spawnmodels\\Undead\\ImpaleTargetDust\\ImpaleTargetDust.mdl"
	local BLAST = "Objects\\Spawnmodels\\Other\\NeutralBuildingExplosion\\NeutralBuildingExplosion.mdl"
	local SMOKE = "Objects\\Spawnmodels\\Other\\ToonBoom\\ToonBoom.mdl"
	local DAZE = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local EXPOSED = "Abilities\\Spells\\Undead\\UnholyFrenzy\\UnholyFrenzyTarget.mdl"
	local DROP_IN = "Abilities\\Spells\\Orc\\MirrorImage\\MirrorImageCaster.mdl"
	local WAVE = "Abilities\\Spells\\Orc\\Shockwave\\ShockwaveMissile.mdl"
	local SHOOTER = "nass"
	local AIM_BEAM = "AFOD"
	local TICK = 0.10
	local WAVE_STEP = 0.05
	local FLASH = 2.00
	local SPREAD_MIN, SPREAD_MAX = 300.00, 700.00
	local RIDGE_ANGLE = 60.00

	local def = Boss.define{
		id = "cospar",
		type = "n000",
		level = 35,
		name = "|cff573d13Cospar|r",
		lines = {
			intro = "Your gold or your life, stranger.",
			phases = {ambush1 = "To me, boys!", ambush2 = "Lads, put them down!"},
			shockwave = "Out of my way!",
		},
		home = "gg_rct_CosparHome",
		facing = 196.71,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			chargeFirst = 8.00,
			chargeEvery = 22.00,
			chargeFuse = 7.00,
			chargeRadius = 300.00,
			chargeShare = 0.45,
			defuseRadius = 120.00,
			defuseTime = 1.50,
			dazeTime = 3.00,
			exposeTaken = 1.25,
			exposeTime = 6.00,
			chargeEveryLate = 14.00,
			chargeFuseLate = 5.00,
			ambushDistance = 800.00,
			aimEvery = 9.00,
			aimTime = 4.00,
			aimShare = 0.40,
			flinchShare = 0.25,
			waveFirst = 14.00,
			waveEvery = 13.00,
			waveWarn = 2.00,
			waveLength = 800.00,
			waveWidth = 125.00,
			waveSpeed = 1050.00,
			waveShare = 0.30,
			waveGap = 1.50,
		},
		phases = {
			{id = "ambush1", atLife = 0.60, run = function(fight)
				Cospar.ambush(fight)
			end},
			{id = "ambush2", atLife = 0.30, run = function(fight)
				fight.late = true
				Cospar.ambush(fight)
			end},
		},
		onStart = function(fight)
			Cospar.start(fight)
		end,
	}

	local function removeFrom(list, item)
		for i = #list, 1, -1 do
			if list[i] == item then
				table.remove(list, i)
				return
			end
		end
	end

	-- Tests replace this to place charges on purpose.
	function Cospar.spots(fight, count)
		local boss = fight.def.unit
		local bx, by = GetUnitX(boss), GetUnitY(boss)
		local spots = {}
		local first = Boss.pickHeroes(fight, {avoidTarget = true, strict = true})[1]
		if first then
			spots[1] = {x = GetUnitX(first), y = GetUnitY(first)}
		end
		while #spots < count do
			local x, y = BossGeo.polar(bx, by, GetRandomReal(SPREAD_MIN, SPREAD_MAX), GetRandomReal(0.00, 360.00))
			spots[#spots + 1] = {x = x, y = y}
		end
		return spots
	end

	function Cospar.chargeCount(heroes)
		return 2 + heroes // 3
	end

	local function placeCharge(fight, x, y)
		local tuning = fight.def.tuning
		local fuse = fight.late and tuning.chargeFuseLate or tuning.chargeFuse
		DestroyEffect(AddSpecialEffect(DUST, x, y))
		local c = {x = x, y = y, standing = 0.00, blowsAt = Boss.now() + fuse}
		c.mine = fight:effect(AddSpecialEffect(MINE, x, y))
		c.spark = fight:effect(AddSpecialEffect(FUSE, x, y))
		c.circle = BossFx.circle(fight, x, y, tuning.chargeRadius, nil, "red")
		fight.charges[#fight.charges + 1] = c
		fight:emit("charge", {charge = c, x = x, y = y})
	end

	function Cospar.volley(fight)
		local boss = fight.def.unit
		local n = #Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		if n == 0 then
			return
		end
		SetUnitAnimation(boss, "spell")
		local spots = Cospar.spots(fight, Cospar.chargeCount(n))
		for i = 1, #spots do
			placeCharge(fight, spots[i].x, spots[i].y)
		end
	end

	local function clearCharge(fight, c)
		removeFrom(fight.charges, c)
		fight:destroy(c.mine)
		fight:destroy(c.spark)
		c.circle:remove()
		if c.flash then
			c.flash:remove()
		end
	end

	local function daze(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		SetUnitState(boss, UNIT_STATE_LIFE, math.max(1.00, GetWidgetLife(boss) - BossShares.of("cospar", "chargeBoss")))
		fight:pause(boss, tuning.dazeTime)
		local stun = fight:effect(AddSpecialEffectTarget(DAZE, boss, "overhead"))
		fight:after(tuning.dazeTime, function()
			fight:destroy(stun)
		end)
		-- One Exposed at a time: a second blast refreshes it instead of stacking.
		if fight.exposed then
			fight.exposed:remove()
			fight:destroy(fight.exposedArt)
		end
		fight.exposed = fight:modifier{unit = boss, taken = tuning.exposeTaken, seconds = tuning.exposeTime}
		local glow = fight:effect(AddSpecialEffectTarget(EXPOSED, boss, "chest"))
		fight.exposedArt = glow
		fight:after(tuning.exposeTime, function()
			fight:destroy(glow)
		end)
		fight:emit("cospar_dazed")
		Boss.check("cospar")
	end

	local function blast(fight, c)
		local tuning = fight.def.tuning
		local boss = fight.def.unit
		DestroyEffect(AddSpecialEffect(BLAST, c.x, c.y))
		local hit = Boss.hit(fight, Boss.heroesIn(c.x, c.y, tuning.chargeRadius), tuning.chargeShare, "charge")
		fight:emit("charge_blast", {charge = c, count = #hit})
		if UnitAlive(boss) and BossGeo.dist(GetUnitX(boss), GetUnitY(boss), c.x, c.y) <= tuning.chargeRadius then
			daze(fight)
		end
	end

	local function tickCharges(fight)
		local tuning = fight.def.tuning
		local now = Boss.now()
		local list = {table.unpack(fight.charges)}
		for i = 1, #list do
			local c = list[i]
			if tuning.defuseRadius > 0 and #Boss.heroesIn(c.x, c.y, tuning.defuseRadius) > 0 then
				c.standing = c.standing + TICK
			end
			if c.standing >= tuning.defuseTime - 0.001 then
				clearCharge(fight, c)
				DestroyEffect(AddSpecialEffect(SMOKE, c.x, c.y))
				fight:emit("charge_defused", {charge = c})
			elseif now >= c.blowsAt - 0.001 then
				clearCharge(fight, c)
				blast(fight, c)
			elseif c.flash == nil and now >= c.blowsAt - FLASH then
				c.flash = BossFx.circle(fight, c.x, c.y, tuning.chargeRadius - 40.00, nil, "flash")
			end
		end
	end

	local function endAim(fight, a)
		fight.aims[a.shooter] = nil
		fight:cancel(a.timer)
		a.beam:remove()
	end

	local function aim(fight, shooter)
		if not UnitAlive(shooter) or fight.aims[shooter] then
			return
		end
		local target = Boss.pickHeroes(fight, {avoidTarget = true})[1]
		if target == nil then
			return
		end
		local aimTime = fight.def.tuning.aimTime
		fight.aimSeq = fight.aimSeq + 1
		local a = {id = fight.aimSeq, shooter = shooter, target = target, taken = 0.00}
		a.beam = fight:lightning(AIM_BEAM, shooter, target)
		fight.aims[shooter] = a
		fight:emit("aim", {aim = a.id, shooter = shooter, target = target})
		a.timer = fight:after(aimTime, function()
			if fight.aims[shooter] ~= a then
				return
			end
			endAim(fight, a)
			if UnitAlive(shooter) and UnitAlive(target) then
				Boss.hit(fight, {target}, fight.def.tuning.aimShare, nil, shooter)
				fight:emit("aim_hit", {aim = a.id, shooter = shooter, target = target})
			end
		end)
	end

	function Cospar.ambush(fight)
		local tuning = fight.def.tuning
		local life = BossShares.of("cospar", "assassinLife")
		for _, side in ipairs({RIDGE_ANGLE, -RIDGE_ANGLE}) do
			local angle = def.facing + side
			local x, y = BossGeo.polar(def.homeX, def.homeY, tuning.ambushDistance, angle)
			DestroyEffect(AddSpecialEffect(DROP_IN, x, y))
			local u = fight:spawn(SHOOTER, x, y, angle + 180.00)
			BlzSetUnitMaxHP(u, life)
			SetUnitState(u, UNIT_STATE_LIFE, life)
			SetUnitMoveSpeed(u, 0.00)
			IssueImmediateOrder(u, "holdposition")
			fight.shooters[#fight.shooters + 1] = u
			fight:every(tuning.aimEvery, function()
				aim(fight, u)
			end)
		end
		fight:emit("ambush")
	end

	function Cospar.inBand(px, py, ax, ay, bx, by, width)
		local dx, dy = bx - ax, by - ay
		local length = math.sqrt(dx * dx + dy * dy)
		if length <= 0 then
			return false
		end
		local along = ((px - ax) * dx + (py - ay) * dy) / length
		local side = math.abs((px - ax) * dy - (py - ay) * dx) / length
		return along >= 0 and along <= length and side <= width
	end

	-- A wave never runs while a volley is thrown: its precast and travel keep waveGap clear of every throw.
	function Cospar.waveDelay(now, lastVolley, nextVolley, tuning)
		local busy = tuning.waveWarn + tuning.waveLength / tuning.waveSpeed
		if nextVolley and nextVolley - now < busy + tuning.waveGap then
			return nextVolley + tuning.waveGap - now
		end
		if lastVolley and now - lastVolley < tuning.waveGap then
			return lastVolley + tuning.waveGap - now
		end
		return 0.00
	end

	local function sweep(fight, ax, ay, angle, from, to, hit)
		local tuning = fight.def.tuning
		local fx, fy = BossGeo.polar(ax, ay, from, angle)
		local tx, ty = BossGeo.polar(ax, ay, to, angle)
		local fresh = {}
		local found = Boss.heroesIn((fx + tx) / 2, (fy + ty) / 2, (to - from) / 2 + tuning.waveWidth)
		for i = 1, #found do
			local h = found[i]
			if not hit[h] and Cospar.inBand(GetUnitX(h), GetUnitY(h), fx, fy, tx, ty, tuning.waveWidth) then
				hit[h] = true
				fresh[#fresh + 1] = h
			end
		end
		return Boss.hit(fight, fresh, tuning.waveShare, "shockwave")
	end

	-- The line is locked when the telegraph appears, so a hero who steps off it during the precast is safe.
	local function shockwave(fight, wait)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local target = Boss.pickHeroes(fight, {avoidTarget = true, range = tuning.waveLength})[1]
		if target == nil then
			return
		end
		fight.wave = true
		local ax, ay = GetUnitX(boss), GetUnitY(boss)
		local angle = BossGeo.angleTo(ax, ay, GetUnitX(target), GetUnitY(target))
		local bx, by = BossGeo.polar(ax, ay, tuning.waveLength, angle)
		IssueImmediateOrder(boss, "stop")
		BlzSetUnitFacingEx(boss, angle)
		local hold = fight:pause(boss)
		local edges = {}
		for _, side in ipairs({90.00, -90.00}) do
			local sx, sy = BossGeo.polar(ax, ay, tuning.waveWidth, angle + side)
			local ex, ey = BossGeo.polar(bx, by, tuning.waveWidth, angle + side)
			edges[#edges + 1] = BossFx.line(fight, sx, sy, ex, ey, nil, "red")
		end
		fight:emit("shockwave", {target = target, x1 = ax, y1 = ay, x2 = bx, y2 = by})
		wait(tuning.waveWarn)
		for i = 1, #edges do
			edges[i]:remove()
		end
		hold:remove()
		SetUnitAnimation(boss, "spell")
		fight:emit("shockwave_fire")
		local missile = fight:effect(AddSpecialEffect(WAVE, ax, ay))
		BlzSetSpecialEffectYaw(missile, math.rad(angle))
		local travel = tuning.waveLength / tuning.waveSpeed
		local hit, count, done, reach = {}, 0, 0.00, 0.00
		repeat
			wait(WAVE_STEP)
			done = math.min(travel, done + WAVE_STEP)
			local was = reach
			reach = tuning.waveLength * done / travel
			local mx, my = BossGeo.polar(ax, ay, reach, angle)
			BlzSetSpecialEffectPosition(missile, mx, my, BossFx.groundZ(mx, my))
			count = count + #sweep(fight, ax, ay, angle, was, reach, hit)
		until done >= travel - 0.001
		fight:destroy(missile)
		fight.wave = false
		fight:emit("shockwave_end", {count = count})
	end

	function Cospar.start(fight)
		local tuning = fight.def.tuning
		fight.charges, fight.aims, fight.shooters, fight.aimSeq = {}, {}, {}, 0
		fight.nextVolley = Boss.now() + tuning.chargeFirst
		fight:every(TICK, function()
			tickCharges(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.chargeFirst)
			while true do
				while fight.wave do
					wait(TICK)
				end
				Cospar.volley(fight)
				local t = fight.def.tuning
				local every = fight.late and t.chargeEveryLate or t.chargeEvery
				fight.lastVolley, fight.nextVolley = Boss.now(), Boss.now() + every
				wait(every)
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.waveFirst)
			while true do
				while true do
					local delay = Cospar.waveDelay(Boss.now(), fight.lastVolley, fight.nextVolley, fight.def.tuning)
					if delay <= 0 and not BossFx.paused(fight.def.unit) then
						break
					end
					wait(math.max(delay, TICK))
				end
				local started = Boss.now()
				shockwave(fight, wait)
				wait(math.max(TICK, fight.def.tuning.waveEvery - (Boss.now() - started)))
			end
		end)
	end

	Damage.onAfter(function(event)
		local fight = def.fight
		local a = fight and fight.aims[event.target]
		if a == nil then
			return
		end
		a.taken = a.taken + event.amount
		if a.taken >= fight.def.tuning.flinchShare * BlzGetUnitMaxHP(a.shooter) then
			endAim(fight, a)
			fight:emit("aim_broken", {aim = a.id, shooter = a.shooter})
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		local fight = def.fight
		local a = fight and fight.aims[u]
		if a then
			endAim(fight, a)
		end
	end)
end

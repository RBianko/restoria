do
	local QUIET = {
		cospar = {chargeFirst = 600.00, aimEvery = 600.00, waveFirst = 600.00},
		askara = {linkFirst = 600.00, wailFirst = 600.00, mirrorEvery = 600.00},
		cronk = {huntFirst = 600.00, breathFirst = 600.00},
		balar = {novaEvery = 600.00, avalancheFirst = 600.00, shellPerHero = 0.00},
		grif = {bindFirst = 600.00, fallFirst = 600.00},
	}

	local function present(id)
		local def = Boss.get(id)
		if def == nil or def.state == Boss.ABSENT then
			AT_Log("INFO SKIP " .. id .. " is not on the map")
			return false
		end
		return true
	end

	local function fight(id, tuning, fn)
		BT_MechanicsFight(id, QUIET[id], tuning, fn)
		if Boss.get(id).state == Boss.DEAD then
			Boss.respawn(id)
		end
	end

	-- Returns the moment the bar was first seen and what it showed.
	local function expectBar(def, label, seconds, what)
		local bar = CastBar.overheadOf(def.unit)
		AT_Check(bar ~= nil, def.id .. ": no cast bar during " .. what)
		AT_Equal(bar.label, label, def.id .. " cast bar label")
		AT_Check(bar.effect and bar.labelTag, def.id .. ": cast bar effect or label tag missing")
		AT_Equal(bar.height, def.lineHeight, def.id .. " cast bar height")
		AT_Check(math.abs(bar.remaining - seconds) < 0.20, def.id .. " " .. label .. ": " .. bar.remaining .. " s left at the start, expected " .. seconds)
		AT_Equal(BossFx.live("castbar"), 1, def.id .. ": fight cast bars")
		return AT_Now(), bar
	end

	local function expectGone(def, label, seen, bar)
		AT_Check(AT_WaitUntil(function() return CastBar.overheadOf(def.unit) == nil end, bar.remaining + 0.50, 0.05), def.id .. ": " .. label .. " bar still up after its windup")
		local lasted = AT_Now() - seen
		AT_Log("INFO " .. def.id .. " " .. label .. " bar gone " .. string.format("%.2f", lasted) .. " s after it was seen, " .. string.format("%.2f", bar.remaining) .. " s left then")
		AT_Check(math.abs(lasted - bar.remaining) < 0.25, def.id .. ": " .. label .. " bar lasted " .. lasted .. " s, expected " .. bar.remaining)
		-- The bar ends on the cast bar clock and the fight entry on its own timer; both are due at the same moment.
		AT_WaitUntil(function() return BossFx.live("castbar") == 0 end, 0.10, 0.01)
		AT_Equal(BossFx.live("castbar"), 0, def.id .. ": fight cast bars after the windup")
	end

	local function windup(id, tuning, what, label, seconds, start)
		if not present(id) then
			return
		end
		fight(id, tuning, function(def)
			-- A landing windup (Avalanche 1000) kills the level-1 test hero, who then stays dead for the next boss.
			BT_GuardAll[BT_Hero()] = true
			local since = #BT_Events
			BT_DamageTo(id, 0.90)
			if start then
				AT_Check(BT_WaitEvent(since, id, "start", 1) ~= nil, id .. ": no fight start")
				start(def)
			end
			local e = BT_WaitEvent(since, id, what, 3)
			AT_Check(e ~= nil, id .. ": no " .. what)
			local seen, bar = expectBar(def, label, seconds, what)
			expectGone(def, label, seen, bar)
		end)
	end

	AT_Test("boss_cast_bar_overhead", function()
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage)
		local u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hfoo"), x + 200, y, 0.00)
		PauseUnit(u, true)
		local count, bars = CastBar.overheadCount(), CastBar.barCount()
		local first = CastBar.overhead(u, "Probe", 1.00)
		local bar = CastBar.overheadOf(u)
		AT_Check(bar ~= nil and bar.effect and bar.labelTag, "no overhead bar")
		AT_Equal(bar.label, "Probe", "label")
		AT_Equal(CastBar.overheadCount(), count + 1, "bars after one overhead")
		CastBar.overhead(u, "Second", 2.00)
		AT_Equal(CastBar.overheadCount(), count + 1, "bars after a second overhead on the same unit")
		AT_Equal(CastBar.overheadOf(u).label, "Second", "the second overhead replaces the first")
		first:cancel()
		AT_Check(CastBar.overheadOf(u) ~= nil, "cancelling the replaced handle removed the new bar")
		AT_Wait(1.80)
		AT_Check(CastBar.overheadOf(u) ~= nil, "bar gone before its 2 s")
		AT_Check(AT_WaitUntil(function() return CastBar.overheadOf(u) == nil end, 0.50, 0.05), "bar still up after its 2 s")
		AT_Equal(CastBar.overheadCount(), count, "bars after the end")
		local handle = CastBar.overhead(u, "Cancel", 5.00)
		handle:cancel()
		AT_Check(CastBar.overheadOf(u) == nil, "cancel left the bar")
		CastBar.overhead(u, "Death", 5.00)
		KillUnit(u)
		AT_Check(AT_WaitUntil(function() return CastBar.overheadOf(u) == nil end, 0.30, 0.05), "bar still up after the unit died")
		RemoveUnit(u)
		local v = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hfoo"), x + 200, y, 0.00)
		CastBar.overhead(v, "Removal", 5.00)
		RemoveUnit(v)
		AT_Check(AT_WaitUntil(function() return CastBar.overheadOf(v) == nil end, 0.30, 0.05), "bar still up after the unit was removed")
		AT_Equal(CastBar.overheadCount(), count, "bars left")
		AT_Equal(CastBar.barCount(), bars, "bar effects left")
	end)

	AT_Test("boss_cast_bar_windup", function()
		windup("cospar", {waveFirst = 0.50, waveWarn = 1.20}, "shockwave", "Shockwave", 1.20)
	end)

	local function interrupted(how)
		fight("cospar", {waveFirst = 0.50, waveWarn = 3.00}, function(def)
			local boss = def.unit
			local since = #BT_Events
			BT_DamageTo("cospar", 0.90)
			AT_Check(BT_WaitEvent(since, "cospar", "shockwave", 2) ~= nil, "no Shockwave")
			expectBar(def, "Shockwave", 3.00, "the Shockwave precast")
			how()
			AT_Check(CastBar.overheadOf(boss) == nil, "cast bar left after the interruption")
			AT_Equal(BossFx.live("castbar"), 0, "fight cast bars after the interruption")
			AT_Wait(3.20)
			AT_Equal(#BT_EventsSince(since, "cospar", "shockwave_fire"), 0, "the interrupted Shockwave fired")
		end)
	end

	AT_Test("boss_cast_bar_reset_clears", function()
		interrupted(function()
			Boss.reset("cospar")
		end)
	end)

	AT_Test("boss_cast_bar_death_clears", function()
		interrupted(function()
			BT_Kill("cospar")
		end)
	end)

	AT_Test("boss_cast_bar_cospar_shockwave", function()
		windup("cospar", {waveFirst = 0.50, waveWarn = 0.80}, "shockwave", "Shockwave", 0.80)
	end)

	AT_Test("boss_cast_bar_askara_wail", function()
		windup("askara", {wailFirst = 0.50, wailCast = 1.00}, "wail", "Wail of Suffering", 1.00)
	end)

	AT_Test("boss_cast_bar_askara_mirror", function()
		windup("askara", {mirrorWarn = 1.00, mirrorTime = 1.00}, "mirror_warn", "Mirror of Pain", 1.00, function(def)
			Askara.mirror(def.fight)
		end)
	end)

	AT_Test("boss_cast_bar_cronk_hunt", function()
		windup("cronk", {huntFirst = 0.50, huntTrack = 1.00, huntLock = 0.40}, "hunt", "The Hunt", 1.40)
	end)

	AT_Test("boss_cast_bar_cronk_breath", function()
		windup("cronk", {breathFirst = 0.50, breathWarn = 1.00}, "breath", "Frost Breath", 1.00)
	end)

	AT_Test("boss_cast_bar_balar_avalanche", function()
		windup("balar", {avalancheFirst = 0.50, avalancheWarn = 1.00}, "avalanche", "Avalanche", 1.00)
	end)

	local function shell(tuning, fn)
		fight("balar", tuning, function(def)
			local since = #BT_Events
			BT_DamageTo("balar", 0.74)
			AT_Check(BT_WaitEvent(since, "balar", "shell", 1) ~= nil, "no shell at 75 %")
			local seen, bar = expectBar(def, "Glacial Shatter", tuning.shellCast, "the Ice Shell")
			fn(def, since, seen, bar)
		end)
	end

	AT_Test("boss_cast_bar_balar_shatter", function()
		shell({shellPerHero = 400.00, shellCast = 1.50}, function(def, since, seen, bar)
			expectGone(def, "Glacial Shatter", seen, bar)
			AT_Check(BT_WaitEvent(since, "balar", "glacial_shatter", 0.3) ~= nil, "no Glacial Shatter at the end of the bar")
		end)
	end)

	AT_Test("boss_cast_bar_balar_shell_broken", function()
		shell({shellPerHero = 400.00, shellCast = 4.00}, function(def, since)
			for _ = 1, 10 do
				if BossFx.shieldLeft(def.unit) <= 0 then
					break
				end
				UnitDamageTarget(BT_Hero(), def.unit, 500, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			end
			AT_Check(BT_WaitEvent(since, "balar", "shell_broken", 0.5) ~= nil, "the shell did not break")
			AT_Check(CastBar.overheadOf(def.unit) == nil, "Glacial Shatter bar left on a dazed Balar")
			AT_Equal(BossFx.live("castbar"), 0, "fight cast bars after the break")
		end)
	end)

	AT_Test("boss_cast_bar_grif_rootbind", function()
		windup("grif", {bindFirst = 0.50, bindWarn = 1.00}, "bind_warn", "Rootbind", 1.00)
	end)

	AT_Test("boss_cast_bar_grif_deadfall", function()
		windup("grif", {fallFirst = 0.50, fallWarn = 1.00}, "deadfall", "Deadfall", 1.00)
	end)

	local ZOOMS = {{"1000", 1000.00}, {"default", nil}, {"2500", 2500.00}}
	local SHOT_SECONDS = 8.00

	-- One fight per zoom; a capture at 30 % and 70 % of the windup, the countdown label shows the exact moment.
	local function captures(id, tuning, what, label, name)
		if not present(id) then
			return
		end
		local default = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
		for _, zoom in ipairs(ZOOMS) do
			fight(id, tuning, function(def)
				local boss = def.unit
				BT_GuardAll[BT_Hero()] = true
				SetCameraFieldForPlayer(Player(0), CAMERA_FIELD_TARGET_DISTANCE, zoom[2] or default, 0.00)
				SetCameraPosition(GetUnitX(boss), GetUnitY(boss))
				local since = #BT_Events
				BT_DamageTo(id, 0.90)
				AT_Check(BT_WaitEvent(since, id, what, 2) ~= nil, id .. ": no " .. what)
				expectBar(def, label, SHOT_SECONDS, what)
				for _, pct in ipairs({30, 70}) do
					AT_WaitUntil(function()
						local bar = CastBar.overheadOf(boss)
						return bar == nil or bar.remaining <= SHOT_SECONDS * (100 - pct) / 100
					end, SHOT_SECONDS, 0.01)
					SetCameraPosition(GetUnitX(boss), GetUnitY(boss))
					ClearTextMessages()
					AT_Log("INFO SCREENSHOT cast_bar_model_" .. name .. "_" .. zoom[1] .. "_" .. pct)
					AT_Wait(0.60)
				end
				AT_Check(CastBar.overheadOf(boss) ~= nil, "bar gone before the end of the windup")
				AT_WaitUntil(function() return CastBar.overheadOf(boss) == nil end, SHOT_SECONDS, 0.01)
				AT_Wait(0.05)
				if zoom[1] == "default" then
					AT_Log("INFO SCREENSHOT cast_bar_model_" .. name .. "_" .. zoom[1] .. "_end")
					AT_Wait(0.60)
				end
			end)
		end
		SetCameraFieldForPlayer(Player(0), CAMERA_FIELD_TARGET_DISTANCE, default, 0.00)
	end

	AT_Test("boss_cast_bar_screenshot", function()
		captures("cospar", {waveFirst = 0.50, waveWarn = SHOT_SECONDS}, "shockwave", "Shockwave", "cospar")
	end)

	AT_Test("boss_cast_bar_screenshot_cronk", function()
		captures("cronk", {breathFirst = 0.50, breathWarn = SHOT_SECONDS}, "breath", "Frost Breath", "cronk")
	end)

	-- One capture at half of each boss windup, with a second hero in melee range for the health bar overlap.
	local HALF = 4.00
	local ALL = {
		{"cospar", "shockwave", {waveFirst = 0.50, waveWarn = HALF}, "shockwave", "Shockwave"},
		{"askara", "wail", {wailFirst = 0.50, wailCast = HALF}, "wail", "Wail of Suffering"},
		{"askara", "mirror", {mirrorWarn = HALF, mirrorTime = 1.00}, "mirror_warn", "Mirror of Pain", function(def)
			Askara.mirror(def.fight)
		end},
		{"cronk", "hunt", {huntFirst = 0.50, huntTrack = HALF - 0.40, huntLock = 0.40}, "hunt", "The Hunt"},
		{"cronk", "breath", {breathFirst = 0.50, breathWarn = HALF}, "breath", "Frost Breath"},
		{"balar", "shatter", {shellPerHero = 400.00, shellCast = HALF}, "shell", "Glacial Shatter", nil, 0.74},
		{"balar", "avalanche", {avalancheFirst = 0.50, avalancheWarn = HALF}, "avalanche", "Avalanche"},
		{"grif", "rootbind", {bindFirst = 0.50, bindWarn = HALF}, "bind_warn", "Rootbind"},
		{"grif", "deadfall", {fallFirst = 0.50, fallWarn = HALF}, "deadfall", "Deadfall"},
	}

	AT_Test("boss_cast_bar_screenshot_all", function()
		for _, w in ipairs(ALL) do
			local id, name, tuning, what, label, start, damage = w[1], w[2], w[3], w[4], w[5], w[6], w[7]
			if present(id) then
				fight(id, tuning, function(def)
					local boss = def.unit
					BT_GuardAll[BT_Hero()] = true
					local x, y = GetUnitX(boss), GetUnitY(boss)
					SetUnitPosition(BT_Hero(), x + 110.00, y - 80.00)
					BT_GuardAll[BT_ExtraHero("H001", x - 100.00, y - 90.00)] = true
					SetCameraPosition(x, y)
					local since = #BT_Events
					BT_DamageTo(id, damage or 0.90)
					if start then
						AT_Check(BT_WaitEvent(since, id, "start", 1) ~= nil, id .. ": no fight start")
						start(def)
					end
					AT_Check(BT_WaitEvent(since, id, what, 3) ~= nil, id .. ": no " .. what)
					expectBar(def, label, HALF, what)
					AT_WaitUntil(function()
						local bar = CastBar.overheadOf(boss)
						return bar == nil or bar.remaining <= HALF / 2
					end, HALF, 0.01)
					SetCameraPosition(GetUnitX(boss), GetUnitY(boss))
					ClearTextMessages()
					AT_Log("INFO SCREENSHOT cast_bar_model_all_" .. id .. "_" .. name)
					AT_Wait(0.60)
					AT_WaitUntil(function() return CastBar.overheadOf(boss) == nil end, HALF, 0.05)
				end)
			end
		end
	end)
end

do
	local ID = "vulfern"
	local P = Player(0)

	local function near(a, b, eps)
		return math.abs(a - b) <= (eps or 0.01)
	end

	local function strike(def, source, amount)
		local boss = def.unit
		local life = GetWidgetLife(boss)
		local _, landed = Damage.deal(source, boss, amount, Damage.PHYSICAL)
		return math.min(landed, life)
	end

	local function kill(def, source)
		local dealt = 0
		for _ = 1, 5 do
			if def.state == Boss.DEAD then
				break
			end
			dealt = dealt + strike(def, source, GetWidgetLife(def.unit) * 3 + 1000)
		end
		AT_Check(AT_WaitUntil(function() return def.state == Boss.DEAD end, 2, 0.05), ID .. " did not die")
		return dealt
	end

	local function fight(fn)
		BossMeter.hide(P)
		BT_MechanicsFight(ID, {}, {}, function(def)
			PauseUnit(def.unit, true)
			SetUnitInvulnerable(def.unit, false)
			fn(def)
		end)
		if Boss.get(ID).state == Boss.DEAD then
			Boss.respawn(ID)
		end
		BossMeter.hide(P)
	end

	local function withClose(seconds, fn)
		local saved = BossMeter.tuning.close
		BossMeter.tuning.close = seconds
		local ok, err = pcall(fn)
		BossMeter.tuning.close = saved
		if not ok then
			error(err, 0)
		end
	end

	local function opened()
		return BossMeter.isOpen(P) and BossMeterPanel.isShown()
	end

	local function closed()
		return not BossMeter.isOpen(P) and not BossMeterPanel.isShown()
	end

	AT_Test("boss_meter_data", function()
		AT_Equal(BossMeter.tuning.close, 30.00, "production close timeout")
		local root, plate, title, close, rows = BossMeterPanel.frames()
		AT_Check(root ~= nil and plate ~= nil and title ~= nil and close ~= nil, "panel frames were not created")
		AT_Equal(#rows, BossMeterPanel.MAX_ROWS, "row frames")
		BossMeter.hide(P)
		AT_Check(closed(), "panel visible after hide")
	end)

	AT_Test("boss_meter_kill_numbers", function()
		withClose(2.00, function()
			fight(function(def)
				local h = BT_Hero()
				local since = #BT_Events
				local expected = strike(def, h, 400)
				AT_Check(BT_WaitEvent(since, ID, "start", 1) ~= nil, "no fight start")
				AT_Wait(1.00)
				expected = expected + strike(def, h, 400)
				AT_Wait(1.00)
				expected = expected + kill(def, h)
				local start = BT_EventsSince(since, ID, "start")[1]
				local death = BT_EventsSince(since, ID, "death")[1]
				local s = BossMeter.last()
				AT_Check(s ~= nil and s.boss == ID, "no summary for " .. ID)
				AT_Log("INFO boss_meter kill: expected " .. string.format("%.2f", expected) .. ", meter " .. string.format("%.2f", s.total) .. " in " .. string.format("%.2f", s.seconds) .. " s")
				AT_Equal(s.name, "Wolfern", "boss name without colour codes")
				AT_Equal(#s.rows, 1, "rows")
				AT_Equal(s.rows[1].id, 0, "row player")
				AT_Check(near(s.rows[1].damage, expected), "damage " .. s.rows[1].damage .. ", dealt " .. expected)
				AT_Check(near(s.total, expected), "total " .. s.total .. ", dealt " .. expected)
				AT_Check(near(s.rows[1].share, 1, 1e-6), "share " .. s.rows[1].share)
				AT_Check(near(s.seconds, death.t - start.t, 1e-6), "fight time " .. s.seconds .. ", events " .. (death.t - start.t))
				AT_Check(s.seconds > 1.8 and s.seconds < 2.5, "fight time " .. s.seconds)
				AT_Check(near(s.rows[1].dps, expected / s.seconds), "dps " .. s.rows[1].dps)
				AT_Check(BossMeter.active(ID) == nil, "record left after the death")
				AT_Check(opened(), "panel not shown after the kill")
				AT_Equal(BossMeterPanel.rowsShown(), 1, "rows on the panel")
				AT_Check(AT_WaitUntil(closed, 2.50, 0.10), "panel still shown after the shortened timeout")
				AT_Check(AT_Chat(P, "-dps") > 0, "-dps reached no trigger")
				AT_Check(opened(), "-dps did not show the last fight")
				AT_Equal(BossMeter.last(), s, "-dps shows the same summary")
				AT_Chat(P, "-dps")
				AT_Check(closed(), "a second -dps did not close the panel")
			end)
		end)
	end)

	AT_Test("boss_meter_pet_and_add_credit", function()
		fight(function(def)
			local h = BT_Hero()
			local x, y = GetUnitX(def.unit), GetUnitY(def.unit)
			local since = #BT_Events
			strike(def, h, 100)
			AT_Check(BT_WaitEvent(since, ID, "start", 1) ~= nil, "no fight start")
			local rec = BossMeter.active(ID)
			AT_Check(rec ~= nil and rec.rows[0] ~= nil, "no record after the first hit")
			local before = rec.rows[0].damage
			local summon = CreateUnit(P, FourCC("hfoo"), x + 200, y, 0.00)
			PauseUnit(summon, true)
			local dealt = strike(def, summon, 150)
			AT_Check(dealt > 0, "the summon's hit did not land")
			AT_Check(near(rec.rows[0].damage, before + dealt), "summon damage on its owner: " .. (rec.rows[0].damage - before) .. ", dealt " .. dealt)
			local pet = udg_Pet[1]
			if pet ~= nil and UnitAlive(pet) and not IsUnitHidden(pet) then
				before = rec.rows[0].damage
				dealt = strike(def, pet, 120)
				AT_Check(near(rec.rows[0].damage, before + dealt), "pet damage on its owner: " .. (rec.rows[0].damage - before) .. ", dealt " .. dealt)
			else
				AT_Log("INFO boss_meter: no pet for player 1, summon only")
			end
			local add = def.fight:spawn("hfoo", x - 200, y)
			PauseUnit(add, true)
			before = rec.rows[0].damage
			local life = GetWidgetLife(add)
			local _, landed = Damage.deal(h, add, 90, Damage.PHYSICAL)
			AT_Check(near(rec.rows[0].damage, before + math.min(landed, life)), "damage to a fight add: " .. (rec.rows[0].damage - before) .. ", dealt " .. landed)
			local stray = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC("hfoo"), x - 250, y, 0.00)
			PauseUnit(stray, true)
			before = rec.rows[0].damage
			Damage.deal(h, stray, 90, Damage.PHYSICAL)
			AT_Check(near(rec.rows[0].damage, before), "damage to a unit outside the fight was counted")
			RemoveUnit(stray)
			RemoveUnit(summon)
			AT_Equal(#BossMeter.finish(rec, Boss.now()).rows, 1, "one row for the player, pet and summon included")
		end)
	end)

	AT_Test("boss_meter_heal", function()
		fight(function(def)
			local h = BT_Hero()
			local since = #BT_Events
			strike(def, h, 100)
			AT_Check(BT_WaitEvent(since, ID, "start", 1) ~= nil, "no fight start")
			local rec = BossMeter.active(ID)
			SetWidgetLife(h, BlzGetUnitMaxHP(h) * 0.50)
			local healed = Heal.apply(h, h, 100)
			AT_Check(healed > 0, "nothing healed")
			AT_Check(near(rec.rows[0].heal, healed), "heal " .. rec.rows[0].heal .. ", healed " .. healed)
			BT_Full(h)
			AT_Check(Heal.apply(h, h, 100) == 0, "overheal at full life")
			AT_Check(near(rec.rows[0].heal, healed), "overheal counted: " .. rec.rows[0].heal)
			local s = BossMeter.finish(rec, Boss.now())
			AT_Check(near(s.rows[1].heal, healed), "summary heal")
		end)
	end)

	AT_Test("boss_meter_reset_clears", function()
		fight(function(def)
			local h = BT_Hero()
			local since = #BT_Events
			local previous = BossMeter.last()
			strike(def, h, 300)
			AT_Check(BT_WaitEvent(since, ID, "start", 1) ~= nil, "no fight start")
			AT_Check(BossMeter.active(ID) ~= nil, "no record during the fight")
			Boss.reset(ID)
			AT_Check(BT_WaitEvent(since, ID, "reset", 1) ~= nil, "no reset event")
			AT_Check(BossMeter.active(ID) == nil, "record kept after the reset")
			AT_Equal(BossMeter.last(), previous, "a reset replaced the last summary")
			AT_Wait(0.20)
			AT_Check(closed(), "panel shown after a reset")
			local again = #BT_Events
			local dealt = strike(def, h, 300)
			AT_Check(BT_WaitEvent(again, ID, "start", 1) ~= nil, "no second fight start")
			local rec = BossMeter.active(ID)
			AT_Check(rec ~= nil and rec.gen == def.gen, "no record for the next fight")
			AT_Check(near(rec.rows[0].damage, dealt), "the next fight starts from zero: " .. rec.rows[0].damage .. ", dealt " .. dealt)
		end)
	end)

	local function fake(names)
		local rec = BossMeter.new("askara", 0, "Askara", 0.00)
		local colors = {"|CFFFF0303", "|CFF0042FF", "|CFF1CB619", "|CFF540081", "|CFFFFFF01", "|CFFFE8A0E", "|CFF20C000", "|CFFE55BB0"}
		local damage = {41234, 30577, 18450, 0, 9876, 7421, 3002, 512}
		local heal = {0, 2300, 0, 24890, 0, 1200, 0, 0}
		for i = 1, #names do
			BossMeter.addDamage(rec, i - 1, damage[i], 1e9)
			BossMeter.addHeal(rec, i - 1, heal[i])
		end
		return BossMeter.finish(rec, 154.30, function(id)
			return names[id + 1], colors[id + 1]
		end)
	end

	local function capture(name, summary)
		local h = BT_Hero()
		SetCameraPosition(GetUnitX(h), GetUnitY(h))
		BossMeter.publish(summary)
		AT_Check(opened(), "panel not shown")
		AT_Equal(BossMeterPanel.rowsShown(), math.min(#summary.rows, BossMeterPanel.MAX_ROWS), "rows on the panel")
		ClearTextMessages()
		AT_Log("INFO SCREENSHOT " .. name)
		AT_Wait(0.60)
		BossMeter.hide(P)
	end

	AT_Test("boss_meter_screenshot", function()
		capture("dps_meter_border", fake({"Thrallsbane", "Mirelle", "Kor'gath", "Lightwell"}))
		capture("boss_meter_full", fake({"Thrallsbane", "Mirelle", "Kor'gath", "Lightwell", "Averyverylon", "Dusk", "Ash", "Pip"}))
		AT_Check(closed(), "panel left open")
	end)

	AT_Test("boss_meter_close_button", function()
		local _, _, _, close = BossMeterPanel.frames()
		BossMeter.publish(fake({"Thrallsbane", "Mirelle", "Kor'gath"}))
		AT_Check(opened(), "panel not shown")
		BlzFrameClick(close)
		AT_Check(AT_WaitUntil(closed, 1.00, 0.05), "the close button did not close the panel")
	end)
end

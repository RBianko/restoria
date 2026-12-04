do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local RIGHT = MOUSE_BUTTON_TYPE_RIGHT
	local X, Y = 256, -11334
	local spawned = {}
	local castLog = {}

	if Cast.definition("A3C1") == nil then
		Spells.register("A3C1", function() end, {castTime = 1.00, label = "Cast fixture"})
	end

	Cast.on(function(event, state, reason)
		castLog[#castLog + 1] = {event = event, caster = state.caster, reason = reason}
	end)

	local function spawn(owner, code, x, y)
		local u = CreateUnit(owner, FourCC(code), x, y, 0)
		spawned[#spawned + 1] = u
		SetUnitInvulnerable(u, true)
		return u
	end

	local function hero()
		local u = spawn(P, "H001", X, Y)
		SelectUnitForPlayerSingle(u, P)
		AT_Wait(0.3)
		return u
	end

	local function dist(u, x, y)
		local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
		return math.sqrt(dx * dx + dy * dy)
	end

	local function walkable(x, y)
		AT_Check(not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY), "test point not walkable: " .. x .. ", " .. y)
	end

	-- What a real right-click on the ground produces: the mouse-down event and the engine's smart point order.
	local function groundClick(units, x, y)
		HoldMove.mouseDown(P, RIGHT, x, y)
		for _, u in ipairs(units) do
			-- The engine returns false for a point smart order it does carry out.
			IssuePointOrder(u, "smart", x, y)
			AT_Equal(GetUnitCurrentOrder(u), ORDER_smart, "order after the smart click")
		end
	end

	local function release()
		HoldMove.mouseUp(P, RIGHT)
	end

	local function test(name, fn)
		AT_Test(name, function()
			HoldMove.setEnabled(P, true)
			local ok, err = pcall(fn)
			release()
			HoldMove.setEnabled(P, true)
			for i = #spawned, 1, -1 do
				RemoveUnit(spawned[i])
				spawned[i] = nil
			end
			if not ok then
				error(err, 0)
			end
		end)
	end

	test("hold_move_walks_and_turns", function()
		walkable(X + 500, Y)
		walkable(X + 250, Y + 450)
		local u = hero()
		groundClick({u}, X + 100, Y)
		AT_Wait(0.1)
		HoldMove.mouseMove(P, X + 500, Y)
		AT_Check(AT_WaitUntil(function() return GetUnitX(u) > X + 200 end, 2.5, 0.1), "hero did not walk past the click point toward the cursor")
		AT_Check(HoldMove.following(P), "not following while the button is held")
		AT_Equal(GetUnitCurrentOrder(u), ORDER_move, "hero order")
		local y0 = GetUnitY(u)
		HoldMove.mouseMove(P, X + 250, Y + 450)
		AT_Check(AT_WaitUntil(function() return GetUnitY(u) > y0 + 150 end, 2.0, 0.1), "hero did not turn toward the moved cursor")
	end)

	test("hold_move_enemy_click_keeps_attack", function()
		walkable(X - 400, Y)
		local u = hero()
		local foe = spawn(AGGRO, "hfoo", X + 300, Y)
		SetUnitInvulnerable(foe, false)
		BlzSetUnitMaxHP(foe, 100000)
		SetWidgetLife(foe, 100000)
		PauseUnit(foe, true)
		HoldMove.mouseDown(P, RIGHT, X + 300, Y)
		AT_Check(IssueTargetOrder(u, "smart", foe), "smart on the enemy rejected")
		AT_Wait(0.1)
		HoldMove.mouseMove(P, X - 400, Y)
		AT_Wait(1.5)
		HoldMove.mouseMove(P, X - 300, Y + 200)
		AT_Wait(0.5)
		AT_Check(not HoldMove.following(P), "following after a click on an enemy")
		local order = GetUnitCurrentOrder(u)
		AT_Check(order == ORDER_attack or order == ORDER_smart, "hero order " .. order)
		AT_Check(dist(u, X + 300, Y) < 250, "hero left the enemy: " .. dist(u, X + 300, Y))
	end)

	test("hold_move_release_stops", function()
		walkable(X + 400, Y)
		walkable(X + 400, Y + 400)
		local u = hero()
		groundClick({u}, X + 100, Y)
		AT_Wait(0.1)
		HoldMove.mouseMove(P, X + 400, Y)
		AT_Check(AT_WaitUntil(function() return dist(u, X + 400, Y) < 60 end, 3.0, 0.1), "hero did not reach the cursor")
		release()
		AT_Check(not HoldMove.following(P), "following after release")
		HoldMove.mouseMove(P, X + 400, Y + 400)
		AT_Wait(1.0)
		AT_Check(dist(u, X + 400, Y) < 80, "hero walked after release: " .. dist(u, X + 400, Y))
	end)

	test("hold_move_toggle_off", function()
		walkable(X + 500, Y)
		local u = hero()
		local since = #AT_Messages
		AT_Chat(P, "-holdmove")
		AT_Check(AT_MessagesSince(since, "Hold to move:|r off") ~= nil, "no off confirmation")
		AT_Check(not HoldMove.enabled(P), "still enabled")
		groundClick({u}, X + 100, Y)
		AT_Wait(0.1)
		HoldMove.mouseMove(P, X + 500, Y)
		AT_Wait(2.0)
		AT_Check(not HoldMove.following(P), "following while off")
		AT_Check(GetUnitX(u) < X + 160, "hero followed the cursor while off: " .. (GetUnitX(u) - X))
		release()
		since = #AT_Messages
		AT_Chat(P, "-holdmove")
		AT_Check(AT_MessagesSince(since, "Hold to move:|r on") ~= nil, "no on confirmation")
		AT_Check(HoldMove.enabled(P), "not enabled again")
	end)

	test("hold_move_cast_not_cancelled", function()
		walkable(X - 300, Y)
		local u = hero()
		SetHeroLevel(u, 30, false)
		UnitAddAbility(u, FourCC("A3C1"))
		BlzSetUnitMaxMana(u, 1000)
		SetUnitState(u, UNIT_STATE_MANA, 500)
		local foe = spawn(AGGRO, "hfoo", X + 300, Y)
		SetUnitInvulnerable(foe, false)
		BlzSetUnitMaxHP(foe, 100000)
		SetWidgetLife(foe, 100000)
		PauseUnit(foe, true)
		groundClick({u}, X - 50, Y)
		AT_Wait(0.1)
		HoldMove.mouseMove(P, X - 200, Y)
		AT_Wait(0.3)
		local since = #castLog
		AT_Check(IssueTargetOrder(u, "doom", foe), "fixture order rejected")
		AT_Check(AT_WaitUntil(function() return Cast.active(u) ~= nil end, 2.0, 0.05), "cast did not start")
		for i = 1, 12 do
			HoldMove.mouseMove(P, X - 300 + (i % 2) * 200, Y + (i % 2) * 300)
			AT_Wait(0.1)
		end
		AT_Check(AT_WaitUntil(function() return Cast.active(u) == nil end, 1.0, 0.05), "cast did not end")
		local finished, interrupted = false, nil
		for i = since + 1, #castLog do
			local e = castLog[i]
			if e.caster == u and e.event == "finish" then
				finished = true
			elseif e.caster == u and e.event == "interrupt" then
				interrupted = e.reason
			end
		end
		AT_Check(interrupted == nil, "cast interrupted: " .. tostring(interrupted))
		AT_Check(finished, "cast did not finish")
	end)

	test("hold_move_pet_follows", function()
		walkable(X + 200, Y + 450)
		local h = spawn(P, "H001", X, Y)
		local pet = spawn(P, "U002", X + 100, Y)
		local previousPetHero, previousPet, previousShow = udg_PetHero[1], udg_Pet[1], udg_PetShow[1]
		udg_PetHero[1], udg_Pet[1], udg_PetShow[1] = h, pet, 0
		local ok, err = pcall(function()
			SelectUnitForPlayerSingle(pet, P)
			AT_Wait(0.3)
			groundClick({pet}, X + 200, Y)
			AT_Wait(0.1)
			HoldMove.mouseMove(P, X + 200, Y + 450)
			AT_Check(AT_WaitUntil(function() return GetUnitY(pet) > Y + 200 end, 3.0, 0.1), "pet did not follow the cursor")
			AT_Check(dist(h, X, Y) < 30, "hero moved without being selected")
		end)
		udg_PetHero[1], udg_Pet[1], udg_PetShow[1] = previousPetHero, previousPet, previousShow
		if not ok then
			error(err, 0)
		end
	end)
end

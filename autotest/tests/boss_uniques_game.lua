do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function clearSlots(unit)
		for slot = 0, 5 do
			local it = UnitItemInSlot(unit, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
	end

	local function view(unit)
		ClearSelection()
		SelectUnit(unit, true)
		SetCameraPosition(GetUnitX(unit), GetUnitY(unit))
		ClearTextMessages()
	end

	local OPEN_X, OPEN_Y = 2800, -10000

	local function onStage(level, fn)
		FV_WithHero(level, function(hero)
			SetUnitX(hero, OPEN_X)
			SetUnitY(hero, OPEN_Y)
			IssueImmediateOrder(hero, "stop")
			local distance = GetCameraField(CAMERA_FIELD_TARGET_DISTANCE)
			SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, 1250, 0)
			AT_Wait(2.8)
			local ok, err = pcall(fn, hero)
			SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, distance, 0)
			if not ok then
				error(err, 0)
			end
		end)
	end

	local function foe(x, y, life)
		local u = CreateUnit(AGGRO, FourCC("hfoo"), x, y, 180)
		BlzSetUnitMaxHP(u, life or 100000)
		SetWidgetLife(u, life or 100000)
		return u
	end

	local function cleanup(units, fn)
		local ok, err = pcall(fn)
		for _, u in ipairs(units) do
			RemoveUnit(u)
		end
		if not ok then
			error(err, 0)
		end
	end

	local function hoverShot(level, code, name)
		FV_WithHero(level, function(hero)
			clearSlots(hero)
			UnitAddItemToSlotById(hero, FourCC(code), 0)
			AT_Check(GetItemTypeId(UnitItemInSlot(hero, 0)) == FourCC(code), code .. " not in slot 0")
			view(hero)
			AT_Wait(0.5)
			AT_Log("INFO SCREENSHOT " .. name .. "_inventory")
			AT_Wait(0.6)
			AT_Log("INFO HOVER " .. name)
			AT_Wait(15)
			ClearSelection()
			RemoveItem(UnitItemInSlot(hero, 0))
		end)
	end

	AT_Test("bu_tooltip_fang", function() hoverShot(5, "I598", "unique_fang") end)
	AT_Test("bu_tooltip_hide", function() hoverShot(10, "I599", "unique_hide") end)
	AT_Test("bu_tooltip_fetish", function() hoverShot(12, "I59A", "unique_fetish") end)
	AT_Test("bu_tooltip_sting", function() hoverShot(20, "I02P", "unique_sting") end)
	AT_Test("bu_tooltip_orb", function() hoverShot(27, "I59B", "unique_orb") end)
	AT_Test("bu_tooltip_sabre", function() hoverShot(35, "I597", "unique_sabre") end)

	local function inSlot0(hero, code)
		clearSlots(hero)
		UnitAddItemToSlotById(hero, FourCC(code), 0)
		local it = UnitItemInSlot(hero, 0)
		AT_Check(GetItemTypeId(it) == FourCC(code), code .. " not in slot 0")
		return it
	end

	AT_Test("bu_duel_screenshot", function()
		onStage(35, function(hero)
			local sabre = inSlot0(hero, UniqueItems.SABRE)
			local opponent = foe(GetUnitX(hero) + 220, GetUnitY(hero))
			cleanup({opponent}, function()
				view(hero)
				AT_Check(UnitUseItemTarget(hero, sabre, opponent), "the Sabre could not be used")
				AT_Check(AT_WaitUntil(function() return UniqueItems.inDuel(hero, opponent) end, 2.0, 0.05), "no duel")
				AT_Wait(1.5)
				AT_Log("INFO SCREENSHOT unique_duel")
				AT_Wait(0.6)
			end)
		end)
	end)

	-- Only with --only: the player's own click on the inventory slot and then on a footman, driven by a watcher's real mouse.
	local clickTest = AT_Only and AT_Only.bu_duel_real_click and AT_Test or function() end
	clickTest("bu_duel_real_click", function()
		FV_WithHero(35, function(hero)
			inSlot0(hero, UniqueItems.SABRE)
			local cx, cy = GetUnitX(hero), GetUnitY(hero) + 250
			local foes = {}
			for i = -1, 1 do
				for j = -1, 1 do
					local u = foe(cx + i * 70, cy + j * 70)
					PauseUnit(u, true)
					foes[#foes + 1] = u
				end
			end
			cleanup(foes, function()
				local function dueling()
					for _, u in ipairs(foes) do
						if UniqueItems.inDuel(hero, u) then
							return true
						end
					end
					return false
				end
				local points = {{0.40, 0.30}, {0.40, 0.33}, {0.40, 0.27}, {0.40, 0.36}}
				local started = false
				for _, p in ipairs(points) do
					if not started then
						ClearSelection()
						SelectUnit(hero, true)
						SetCameraPosition(cx, cy)
						AT_Wait(0.5)
						AT_Log(string.format("INFO CLICKUSE sabre_click %.2f %.2f", p[1], p[2]))
						started = AT_WaitUntil(dueling, 6.0, 0.05)
						AT_Log("INFO CLICKUSE_RESULT " .. tostring(started))
					end
				end
				AT_Check(started, "a real click on the Sabre and a footman started no duel")
				AT_Wait(0.5)
				AT_Log("INFO SCREENSHOT unique_duel_click")
				AT_Wait(0.6)
				AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FourCC(UniqueItems.DUEL.ability)) > 20, "no cooldown after the real use")
			end)
		end)
	end)

	AT_Test("bu_roar_screenshot", function()
		onStage(10, function(hero)
			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 10000)
			SetWidgetLife(hero, 5000)
			local hide = inSlot0(hero, UniqueItems.HIDE)
			local x, y = GetUnitX(hero), GetUnitY(hero)
			local pack = {}
			for i = 1, 3 do
				local u = foe(x + 300, y + (i - 2) * 140)
				BlzSetUnitAttackCooldown(u, 0.6, 0)
				IssueImmediateOrder(u, "holdposition")
				pack[i] = u
			end
			cleanup(pack, function()
				view(hero)
				AT_Check(UnitUseItem(hero, hide), "the Hide could not be used")
				AT_Check(AT_WaitUntil(function() return UniqueItems.roaring(hero) end, 2.0, 0.05), "no roar")
				AT_Wait(2.0)
				AT_Log("INFO SCREENSHOT unique_roar")
				AT_Wait(0.6)
			end)
			SetUnitInvulnerable(hero, true)
		end)
	end)

	AT_Test("bu_web_screenshot", function()
		onStage(20, function(hero)
			local sting = inSlot0(hero, UniqueItems.STING)
			local target = foe(GetUnitX(hero) + 250, GetUnitY(hero))
			cleanup({target}, function()
				view(hero)
				AT_Check(UnitUseItemTarget(hero, sting, target), "the Sting could not be used")
				AT_Check(AT_WaitUntil(function() return UniqueItems.rooted(target) end, 2.0, 0.05), "no web")
				SetCameraPosition(GetUnitX(hero) + 125, GetUnitY(hero))
				AT_Wait(0.8)
				AT_Log("INFO SCREENSHOT unique_web")
				AT_Wait(0.6)
			end)
		end)
	end)

	AT_Test("bu_step_screenshot", function()
		onStage(27, function(hero)
			local orb = inSlot0(hero, UniqueItems.ORB)
			local x0, y0 = GetUnitX(hero), GetUnitY(hero)
			local target = foe(x0 + 520, y0)
			PauseUnit(target, true)
			cleanup({target}, function()
				view(hero)
				UnitUseItemPoint(hero, orb, x0 + 400, y0)
				AT_Check(AT_WaitUntil(function() return UniqueItems.stepping(hero) end, 2.0, 0.03), "no Arcane Step window")
				SetCameraPosition(GetUnitX(hero) + 60, GetUnitY(hero))
				Damage.deal(hero, target, 300, Damage.ELEMENTAL)
				AT_Wait(0.35)
				AT_Log("INFO SCREENSHOT unique_step")
				AT_Wait(0.6)
			end)
		end)
	end)

	AT_Test("bu_bloodlust_screenshot", function()
		onStage(12, function(hero)
			inSlot0(hero, UniqueItems.FETISH)
			local saved = udg_HeroPlayer[2]
			local ally = CreateUnit(Player(1), FourCC("H001"), GetUnitX(hero) + 150, GetUnitY(hero), 180)
			SetHeroLevel(ally, 12, false)
			SetUnitInvulnerable(ally, true)
			SetWidgetLife(ally, GetWidgetLife(ally) * 0.5)
			udg_HeroPlayer[2] = ally
			local own = udg_HeroPlayer[1]
			local ok, err = pcall(function()
				AT_Check(Heal.apply(hero, ally, 100) > 0, "the heal on the ally restored nothing")
				AT_Check(UniqueItems.bloodlusting(ally), "no Bloodlust on the ally")
				-- The bar draws the local player's hero: show the ally's bar as its owner sees it.
				udg_HeroPlayer[1] = ally
				BuffBar.update()
				view(ally)
				AT_Wait(0.8)
				AT_Log("INFO SCREENSHOT unique_bloodlust")
				AT_Wait(0.6)
			end)
			udg_HeroPlayer[1] = own
			udg_HeroPlayer[2] = saved
			RemoveUnit(ally)
			BuffBar.update()
			if not ok then
				error(err, 0)
			end
		end)
	end)

	-- UnitUseItemPoint casts this point active but reports false: tests check the effect, not the return value.
	AT_Test("bu_orb_point_use_native", function()
		onStage(27, function(hero)
			local orb = inSlot0(hero, UniqueItems.ORB)
			local ok = UnitUseItemPoint(hero, orb, GetUnitX(hero) + 300, GetUnitY(hero))
			AT_Check(AT_WaitUntil(function() return UniqueItems.stepping(hero) end, 2.0, 0.03), "the Orb's point use did not step")
			AT_Log("FACT unit_use_item_point_ancl = " .. tostring(ok))
		end)
	end)
end

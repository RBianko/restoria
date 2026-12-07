do
	local P = Player(0)
	local B = PlayerBoard
	local V = PlayerBoardView

	local function row()
		V.refresh()
		local model = V.painted()
		AT_Check(model ~= nil, "board never painted")
		return model.rows[1], model
	end

	local function waitRow(predicate, timeout)
		local found = nil
		local ok = AT_WaitUntil(function()
			local model = V.painted()
			found = model and model.rows[1]
			return found ~= nil and predicate(found)
		end, timeout or 0.30, 0.05)
		return ok, found
	end

	local function sameIcon(a, b)
		return a ~= nil and b ~= nil and a:lower():gsub("%.blp$", "") == b:lower():gsub("%.blp$", "")
	end

	local function levelText(level)
		return "Lvl " .. B.GOLD .. level .. "|r"
	end

	local function gsText(gs)
		return "GS " .. B.GOLD .. gs .. "|r"
	end

	local function withPlayerHero(code, level, fn)
		local x, y = GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		for _, u in ipairs({current, hero}) do
			if u ~= nil and u ~= previous and GetUnitTypeId(u) ~= 0 then
				for slot = 0, 5 do
					local it = UnitItemInSlot(u, slot)
					if it ~= nil then
						RemoveItem(it)
					end
				end
				RemoveUnit(u)
			end
		end
		V.refresh()
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("board_data", function()
		local board = V.board()
		AT_Check(board ~= nil, "board not built")
		AT_Check(udg_MultiboardPlayers == board, "udg_MultiboardPlayers is not the board")
		AT_Equal(MultiboardGetTitleText(board), B.TITLE, "title")
		AT_Equal(MultiboardGetColumnCount(board), 4, "columns")
		local _, model = row()
		AT_Equal(#V.slots(), 1, "one slot in single player")
		AT_Equal(V.slots()[1], 1, "slot of player 1")
		AT_Equal(MultiboardGetRowCount(board), #V.slots(), "rows")
		AT_Equal(#model.rows, #V.slots(), "painted rows")
		AT_Equal(#model.widths, 4, "widths")
		for c = 1, 4 do
			AT_Check(model.widths[c] > 0.03, "column " .. c .. " width " .. tostring(model.widths[c]))
		end
		AT_Log("FACT board_unit_icon_native H001 = " .. tostring(BlzGetAbilityIcon(FourCC("H001"))))
		AT_Log("FACT board_unit_icon_native H00P = " .. tostring(BlzGetAbilityIcon(FourCC("H00P"))))
	end)

	AT_Test("board_after_pick", function()
		local hero = udg_HeroPlayer[1]
		AT_Check(hero ~= nil and GetUnitTypeId(hero) ~= 0, "player 1 has no hero")
		local r = row()
		AT_Log("FACT board_unit_name " .. GetUnitName(hero) .. ", proper " .. GetHeroProperName(hero))
		AT_Equal(r.cells[1].text, udg_PlayerColor[1] .. B.playerName(GetPlayerName(P)) .. "|r", "name cell")
		AT_Equal(r.cells[2].text, B.plain(GetUnitName(hero)), "hero cell")
		AT_Check(sameIcon(r.cells[2].icon, B.heroIcon(GetUnitTypeId(hero), nil)), "hero icon " .. tostring(r.cells[2].icon))
		AT_Equal(r.cells[3].text, levelText(GetHeroLevel(hero)), "level cell")
		local gs = 0
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil then
				gs = gs + R2I(GetWidgetLife(it))
			end
		end
		AT_Equal(r.gs, gs, "gear score")
		AT_Equal(r.cells[4].text, gsText(gs), "gear score cell")
		AT_Equal(udg_HeroItemLevel[1], gs, "udg_HeroItemLevel")
		if GetUnitTypeId(hero) == FourCC("H001") then
			AT_Equal(r.cells[2].text, "Man", "class name of H001")
		end
	end)

	AT_Test("board_no_hero_and_removed_hero", function()
		local previous = udg_HeroPlayer[1]
		local ok, err = pcall(function()
			udg_HeroPlayer[1] = nil
			local r = row()
			for c = 2, 4 do
				AT_Equal(r.cells[c].text, B.NO_HERO, "no hero, cell " .. c)
				AT_Equal(r.cells[c].icon, nil, "no hero, icon " .. c)
			end
			AT_Equal(udg_HeroItemLevel[1], 0, "udg_HeroItemLevel without a hero")
			local gone = CreateUnit(P, FourCC("H001"), GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098), 0)
			udg_HeroPlayer[1] = gone
			RemoveUnit(gone)
			AT_Wait(0.60)
			r = row()
			AT_Equal(r.cells[2].text, B.NO_HERO, "removed hero")
		end)
		udg_HeroPlayer[1] = previous
		V.refresh()
		AT_Check(ok, err)
	end)

	AT_Test("board_follows_level_up", function()
		withPlayerHero("H001", 5, function(hero)
			AT_Equal(row().cells[3].text, levelText(5), "level before")
			SetHeroLevel(hero, 8, false)
			local ok, r = waitRow(function(found) return found.cells[3].text == levelText(8) end)
			AT_Check(ok, "level not shown after the level up: " .. tostring(r and r.cells[3].text))
		end)
	end)

	AT_Test("board_follows_items", function()
		withPlayerHero("H001", 60, function(hero)
			local base = row().gs
			local it = CreateItem(FourCC("I03E"), GetUnitX(hero), GetUnitY(hero))
			Items.bind(it, P)
			local level = R2I(GetWidgetLife(it))
			AT_Check(level > 1, "I03E has no item level")
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "hero refused I03E")
			local ok, r = waitRow(function(found) return found.gs == base + level end)
			AT_Check(ok, "pickup: gear score " .. tostring(r and r.gs) .. ", want " .. (base + level))
			UnitRemoveItem(hero, it)
			ok, r = waitRow(function(found) return found.gs == base end)
			AT_Check(ok, "drop: gear score " .. tostring(r and r.gs) .. ", want " .. base)
			UnitAddItem(hero, it)
			ok = waitRow(function(found) return found.gs == base + level end)
			AT_Check(ok, "second pickup not shown")
			local pet = udg_Pet[1]
			if pet ~= nil and GetUnitTypeId(pet) ~= 0 then
				UnitRemoveItem(hero, it)
				UnitAddItem(pet, it)
				if UnitHasItem(pet, it) then
					ok, r = waitRow(function(found) return found.gs == base end)
					AT_Check(ok, "moved to the pet: gear score " .. tostring(r and r.gs) .. ", want " .. base)
				else
					AT_Log("INFO board_follows_items: the pet took no item, pet step skipped")
				end
			else
				AT_Log("INFO board_follows_items: no pet, pet step skipped")
			end
			RemoveItem(it)
		end)
	end)

	AT_Test("board_follows_tier2_swap", function()
		local defender = nil
		for _, profession in ipairs(Professions.list) do
			if profession.id == "defender" then
				defender = profession
			end
		end
		AT_Check(defender ~= nil, "no defender row")
		withPlayerHero(defender.from[1], defender.minLevel, function(old)
			local it = CreateItem(FourCC("I03E"), GetUnitX(old), GetUnitY(old))
			Items.bind(it, P)
			UnitAddItem(old, it)
			AT_Check(UnitHasItem(old, it), "knight refused I03E")
			local before = row()
			AT_Equal(before.cells[2].text, B.plain(GetUnitName(old)), "class before the swap")
			local hero = Professions.swap(old, defender)
			AT_Check(hero ~= nil and udg_HeroPlayer[1] == hero, "no new hero")
			local ok, r = waitRow(function(found) return found.cells[2].text == B.plain(GetUnitName(hero)) end)
			AT_Check(ok, "class after the swap: " .. tostring(r and r.cells[2].text))
			AT_Equal(r.cells[2].text, "Defender", "tier-2 class name")
			AT_Check(sameIcon(r.cells[2].icon, B.ICON_DIR .. "BTNTheCaptain"), "tier-2 icon " .. tostring(r.cells[2].icon))
			AT_Equal(r.cells[3].text, levelText(defender.minLevel), "level kept")
			AT_Equal(r.gs, before.gs, "gear score kept")
		end)
	end)

	local function fake()
		local function hero(code, name, level, lives)
			local id = FourCC(code)
			return {name = name, typeId = id, icon = BlzGetAbilityIcon(id), level = level, lives = lives}
		end
		local slots = {
			{id = 1, name = "Thrallsbane#2187", hero = hero("H00E", "Enchantress", 125, {60, 60, 55, 55, 50, 45})},
			{id = 2, name = "Averyverylongna", hero = hero("H00D", "Soul Warden", 47, {45, 45, 40, 40, 35, nil})},
			{id = 3, name = "Kor'gath", hero = hero("H2W0", "Warcrafter", 60, {55, 50, 50, 45, 1, 1})},
			{id = 4, name = "Lightwell", left = true},
			{id = 5, name = "Dusk"},
			{id = 6, name = "Ворон", hero = hero("H00P", GetObjectName(FourCC("H00P")), 41, {40, 40, nil, nil, nil, nil})},
			{id = 7, name = "Pip", hero = hero("H001", "Man", 3, {5, nil, nil, nil, nil, nil})},
		}
		for _, s in ipairs(slots) do
			s.color = udg_PlayerColor[s.id]
		end
		return B.build(slots)
	end

	local function fakeMeter()
		local names = {"Thrallsbane", "Mirelle", "Kor'gath", "Lightwell"}
		local colors = {"|CFFFF0303", "|CFF0042FF", "|CFF1CB619", "|CFF540081"}
		local rec = BossMeter.new("askara", 0, "Askara", 0.00)
		local damage, heal = {41234, 30577, 18450, 0}, {0, 2300, 0, 24890}
		for i = 1, #names do
			BossMeter.addDamage(rec, i - 1, damage[i], 1e9)
			BossMeter.addHeal(rec, i - 1, heal[i])
		end
		return BossMeter.finish(rec, 154.30, function(id)
			return names[id + 1], colors[id + 1]
		end)
	end

	AT_Test("board_screenshot", function()
		local board = V.board()
		local ok, err = pcall(function()
			V.hold(true)
			local model = fake()
			V.paint(model)
			AT_Equal(MultiboardGetRowCount(board), 7, "fake rows")
			AT_Equal(V.painted(), model, "fake model painted")
			MultiboardDisplay(board, true)
			MultiboardMinimize(board, false)
			local h = udg_HeroPlayer[1]
			if h ~= nil then
				SetCameraPosition(GetUnitX(h), GetUnitY(h))
			end
			ClearTextMessages()
			AT_Log("INFO board widths " .. table.concat(model.widths, " "))
			AT_Log("INFO SCREENSHOT board")
			AT_Wait(0.60)
			if h ~= nil then
				BuffBar.show(h, "shot_blessing", {name = "Blessing of Light", icon = "ReplaceableTextures\\CommandButtons\\BTNHolyBolt.blp", tip = "Health Regeneration increased by 6.", duration = 185})
				SelectUnitForPlayerSingle(h, P)
			end
			StatPanel.show(P)
			BossMeter.publish(fakeMeter())
			AT_Check(StatPanelPanel.isShown() and BossMeterPanel.isShown(), "stat panel or boss meter not shown")
			AT_Wait(0.6)
			ClearTextMessages()
			AT_Log("INFO SCREENSHOT stat_panel_full")
			AT_Wait(0.60)
		end)
		StatPanel.hide(P)
		BossMeter.hide(P)
		if udg_HeroPlayer[1] ~= nil then
			BuffBar.hide(udg_HeroPlayer[1], "shot_blessing")
		end
		V.hold(false)
		AT_Check(ok, err)
		AT_Equal(MultiboardGetRowCount(board), #V.slots(), "rows back to the real slots")
	end)
end

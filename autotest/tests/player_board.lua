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

	local valueOf = nil

	local function tableGs(unit)
		if valueOf == nil then
			valueOf = {}
			for code, vp in pairs(ItemValues) do
				valueOf[FourCC(code)] = vp
			end
		end
		local gs = 0
		for slot = 0, 5 do
			local it = UnitItemInSlot(unit, slot)
			if it ~= nil then
				gs = gs + (valueOf[GetItemTypeId(it)] or 0)
			end
		end
		return gs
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
		local gs = tableGs(hero)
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
			local made = {}
			local function give(unit, code)
				local it = CreateItem(FourCC(code), GetUnitX(unit), GetUnitY(unit))
				made[#made + 1] = it
				Items.bind(it, P)
				UnitAddItem(unit, it)
				AT_Check(UnitHasItem(unit, it), GetUnitName(unit) .. " refused " .. code)
				return it
			end
			local function expect(want, what)
				local ok, r = waitRow(function(found) return found.gs == want end)
				AT_Check(ok, what .. ": gear score " .. tostring(r and r.gs) .. ", want " .. want)
				AT_Equal(udg_HeroItemLevel[1], want, what .. ": udg_HeroItemLevel")
				AT_Equal(r.cells[4].text, gsText(want), what .. ": gear score cell")
			end
			local pet = CreateUnit(P, FourCC("U002"), GetUnitX(hero) + 100, GetUnitY(hero), 0)
			SetUnitInvulnerable(pet, true)
			SetHeroLevel(pet, 60, false)
			local ok, err = pcall(function()
				for slot = 0, 5 do
					AT_Check(UnitItemInSlot(hero, slot) == nil, "new hero carries an item in slot " .. slot)
				end
				AT_Equal(row().gs, 0, "no equipment")
				local ring, axe = ItemValues.I03E, ItemValues.I501
				AT_Check(ring ~= nil and ring > 0 and axe ~= nil and axe > 0, "I03E or I501 missing from ItemValues")
				AT_Check(ItemValues.I017 == nil and ItemValues.I01B == nil, "elixir or recipe in ItemValues")
				local elixir = give(hero, "I017")
				local recipe = give(hero, "I01B")
				AT_Check(R2I(GetWidgetLife(elixir)) >= 1 and R2I(GetWidgetLife(recipe)) >= 1, "elixir or recipe without an item life")
				expect(0, "elixir and recipe")
				local it = give(hero, "I03E")
				AT_Check(R2I(GetWidgetLife(it)) > 1, "I03E has no item level")
				expect(ring, "ring pickup")
				UnitRemoveItem(hero, it)
				expect(0, "ring drop")
				UnitAddItem(hero, it)
				AT_Check(UnitHasItem(hero, it), "second pickup refused")
				expect(ring, "second ring pickup")
				give(hero, "I501")
				expect(ring + axe, "two-hand pickup")
				AT_Equal(tableGs(hero), ring + axe, "table sum over the slots")
				UnitRemoveItem(hero, it)
				UnitAddItem(pet, it)
				AT_Check(UnitHasItem(pet, it), "pet refused I03E")
				expect(axe, "ring moved to the pet")
			end)
			for _, it in ipairs(made) do
				RemoveItem(it)
			end
			RemoveUnit(pet)
			if not ok then
				error(err, 0)
			end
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
		local function hero(code, name, level, codes)
			local id = FourCC(code)
			local items = {}
			for i = 1, 6 do
				items[i] = codes[i] and FourCC(codes[i]) or nil
			end
			return {name = name, typeId = id, icon = BlzGetAbilityIcon(id), level = level, items = items}
		end
		local slots = {
			{id = 1, name = "Thrallsbane#2187", hero = hero("H00E", "Enchantress", 125, {"I520", "I513", "I511", "I515", "I518", "I531"})},
			{id = 2, name = "Averyverylongna", hero = hero("H00D", "Soul Warden", 47, {"I501", "I500", "I506", "I531", "I530"})},
			{id = 3, name = "Kor'gath", hero = hero("H2W0", "Warcrafter", 60, {"I522", "I512", "I516", "I517", "I017", "I01B"})},
			{id = 4, name = "Lightwell", left = true},
			{id = 5, name = "Dusk"},
			{id = 6, name = "Ворон", hero = hero("H00P", GetObjectName(FourCC("H00P")), 41, {"I03H", "I03O"})},
			{id = 7, name = "Pip", hero = hero("H001", "Man", 3, {"I006"})},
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

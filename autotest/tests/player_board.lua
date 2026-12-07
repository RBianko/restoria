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
	end)

	AT_Test("board_after_pick", function()
		local hero = udg_HeroPlayer[1]
		AT_Check(hero ~= nil and GetUnitTypeId(hero) ~= 0, "player 1 has no hero")
		local r = row()
		AT_Log("FACT board_unit_name " .. GetUnitName(hero) .. ", proper " .. GetHeroProperName(hero))
		AT_Equal(r.cells[1].text, udg_PlayerColor[1] .. B.playerName(GetPlayerName(P)) .. "|r", "name cell")
		AT_Equal(r.cells[2].text, B.plain(GetUnitName(hero)), "hero cell")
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
			AT_Equal(r.cells[3].text, levelText(defender.minLevel), "level kept")
			AT_Equal(r.gs, before.gs, "gear score kept")
		end)
	end)

end

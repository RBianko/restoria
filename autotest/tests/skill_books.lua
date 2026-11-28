do
	local RED, BLUE = Player(0), Player(1)

	-- Dialog clicks cannot be faked by natives: tests pass the real buttons of the shown dialog to SkillBooks.click.
	local function spot(dx)
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400 + dx, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
	end

	local function newHero(owner, code, dx, levels)
		local x, y = spot(dx)
		local hero = CreateUnit(owner, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, 20, false)
		Professions.grantSkills(hero)
		for ability, level in pairs(levels or {}) do
			SetUnitAbilityLevel(hero, FourCC(ability), level)
		end
		return hero
	end

	local function cleanup(units)
		for i = 1, #units do
			for slot = 0, 5 do
				local it = UnitItemInSlot(units[i], slot)
				if it ~= nil then
					RemoveItem(it)
				end
			end
			RemoveUnit(units[i])
		end
	end

	local function withHeroes(specs, fn)
		local units = {}
		for i = 1, #specs do
			units[i] = newHero(specs[i][1], specs[i][2], (i - 1) * 150, specs[i][3])
		end
		local ok, err = pcall(fn, table.unpack(units))
		for _, p in ipairs({RED, BLUE}) do
			local state = SkillBooks.pending(p)
			if state ~= nil then
				DialogDisplay(p, state.dialog, false)
			end
		end
		cleanup(units)
		if not ok then
			error(err, 0)
		end
	end

	local function book(hero, code, charges)
		local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
		if charges then
			SetItemCharges(it, charges)
		end
		Items.bind(it, GetOwningPlayer(hero))
		UnitAddItem(hero, it)
		AT_Check(UnitHasItem(hero, it), GetUnitName(hero) .. " refused " .. code)
		return it
	end

	local function levelsOf(hero, codes)
		local out = {}
		for i = 1, #codes do
			out[i] = GetUnitAbilityLevel(hero, FourCC(codes[i]))
		end
		return table.concat(out)
	end

	local function buttonFor(state, code)
		for i = 1, #state.skills do
			if state.skills[i].code == code then
				return state.buttons[i]
			end
		end
		error("no button for " .. code)
	end

	local function heldBook(hero, code)
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				return it
			end
		end
		return nil
	end

	local WARLOCK = {"A01I", "A01J", "A01K"}
	local BERSERK = {"A012", "A00V", "A013"}

	AT_Test("skill_books_two_players_at_once", function()
		withHeroes({{RED, "H00J"}, {BLUE, "H00B"}, {RED, "H00J"}}, function(red, blue, redOther)
			AT_Equal(levelsOf(red, WARLOCK), "111", "Warlock skills before")
			AT_Equal(levelsOf(blue, BERSERK), "111", "Berserk skills before")
			local redBook, blueBook = book(red, "I02Y"), book(blue, "I02Y")
			AT_Check(UnitUseItem(red, redBook), "red could not use I02Y")
			AT_Check(UnitUseItem(blue, blueBook), "blue could not use I02Y")
			local redState, blueState = SkillBooks.pending(RED), SkillBooks.pending(BLUE)
			AT_Check(redState ~= nil and blueState ~= nil, "both dialogs pending")
			AT_Check(redState.dialog ~= blueState.dialog, "players share a dialog")
			AT_Equal(#redState.skills, 3, "red candidates")
			AT_Equal(redState.book.hero, red, "red state hero")
			AT_Equal(GetItemTypeId(redBook), 0, "used book consumed")
			AT_Equal(SkillBooks.click(BLUE, buttonFor(blueState, "A013")).code, "A013", "blue choice")
			AT_Equal(SkillBooks.pending(RED), redState, "red dialog survives blue's click")
			AT_Equal(SkillBooks.click(RED, buttonFor(redState, "A01J")).code, "A01J", "red choice")
			AT_Equal(levelsOf(red, WARLOCK), "121", "red Warlock after")
			AT_Equal(levelsOf(blue, BERSERK), "112", "blue Berserk after")
			AT_Equal(levelsOf(redOther, WARLOCK), "111", "red's other Warlock unchanged")
			AT_Equal(heldBook(red, "I02Y"), nil, "no refund after a choice")
			AT_Equal(Professions.skillLevels(red)[2], 2, "skillLevels reads the new level")
		end)
	end)

	AT_Test("skill_books_cancel_refunds", function()
		withHeroes({{RED, "H00J", {A01J = 2}}}, function(red)
			local used = book(red, "I035")
			AT_Check(UnitUseItem(red, used), "could not use I035")
			local state = SkillBooks.pending(RED)
			AT_Check(state ~= nil, "no dialog")
			AT_Equal(#state.skills, 1, "only the level 2 skill")
			AT_Equal(state.skills[1].code, "A01J", "candidate")
			AT_Equal(SkillBooks.click(RED, state.cancel), nil, "cancel chose a skill")
			AT_Equal(levelsOf(red, WARLOCK), "121", "levels after cancel")
			local refund = heldBook(red, "I035")
			AT_Check(refund ~= nil, "I035 not refunded")
			AT_Equal(GetItemCharges(refund), 1, "refund charges")
			AT_Equal(Items.ownerOf(refund), RED, "refund binding")
			AT_Equal(SkillBooks.pending(RED), nil, "dialog still pending")

			local stack = book(red, "I02Y", 2)
			AT_Check(UnitUseItem(red, stack), "could not use the I02Y stack")
			AT_Equal(GetItemCharges(stack), 1, "one charge used")
			SkillBooks.click(RED, SkillBooks.pending(RED).cancel)
			AT_Equal(GetItemCharges(stack), 2, "stack charge refunded")
		end)
	end)

	AT_Test("skill_books_max_level", function()
		withHeroes({{RED, "H00J", {A01I = 3, A01J = 3, A01K = 3}}}, function(red)
			AT_Equal(SkillBooks.maxLevel(red, FourCC("A01I")), 5, "A01I levels")
			AT_Equal(SkillBooks.maxLevel(red, FourCC("A01J")), 4, "A01J levels")
			AT_Equal(SkillBooks.maxLevel(red, FourCC("A01K")), 3, "A01K levels")
			local function plan(tier)
				local list, reason = SkillBooks.plan(Professions.of(GetUnitTypeId(red)), tier, function(id)
					return GetUnitAbilityLevel(red, id)
				end, function(id)
					return SkillBooks.maxLevel(red, id)
				end)
				if list == nil then
					return reason
				end
				local codes = {}
				for i = 1, #list do
					codes[i] = list[i].code
				end
				return table.concat(codes, ",")
			end
			AT_Equal(plan(4), "A01I,A01J", "tier 4 skips A01K at its max level 3")
			SetUnitAbilityLevel(red, FourCC("A01I"), 5)
			AT_Equal(plan(6), "none", "tier 6 above every max level")
		end)
	end)

	AT_Test("skill_books_nothing_qualifies_refunds", function()
		withHeroes({{RED, "H00J", {A01I = 2, A01J = 2, A01K = 2}}, {RED, "H001"}}, function(red, base)
			local since = #AT_Messages
			AT_Check(UnitUseItem(red, book(red, "I02Y")), "could not use I02Y")
			AT_Equal(SkillBooks.pending(RED), nil, "dialog shown without candidates")
			AT_Check(AT_MessagesSince(since, "TRIGSTR_5635") ~= nil, "no 'none of your skills' message")
			AT_Wait(0.1)
			local refund = heldBook(red, "I02Y")
			AT_Check(refund ~= nil, "I02Y not refunded")
			AT_Equal(Items.ownerOf(refund), RED, "refund binding")
			AT_Equal(levelsOf(red, WARLOCK), "222", "levels unchanged")

			since = #AT_Messages
			AT_Check(UnitUseItem(base, book(base, "I02Y")), "base hero could not use I02Y")
			AT_Check(AT_MessagesSince(since, "TRIGSTR_5634") ~= nil, "no 'profession classes only' message")
			AT_Wait(0.1)
			AT_Check(heldBook(base, "I02Y") ~= nil, "base hero not refunded")
		end)
	end)
end

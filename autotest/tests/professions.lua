do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local ORDER_PATROL = 851990

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
	end

	local function withHero(code, level, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		local previous, previousPet, previousShow = udg_HeroPlayer[1], udg_PetHero[1], udg_PetShow[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		udg_PetShow[1] = previousShow
		if current ~= hero and current ~= previous then
			for slot = 0, 5 do
				local it = UnitItemInSlot(current, slot)
				if it ~= nil then
					RemoveItem(it)
				end
			end
			RemoveUnit(current)
		end
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function give(u, code, charges)
		local it = CreateItem(FourCC(code), GetUnitX(u), GetUnitY(u))
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		if charges then
			SetItemCharges(it, charges)
		end
		UnitAddItem(u, it)
		AT_Check(UnitHasItem(u, it), GetUnitName(u) .. " refused " .. code)
		return it
	end

	local function slotOf(u, it)
		for slot = 0, 5 do
			if UnitItemInSlot(u, slot) == it then
				return slot
			end
		end
		return nil
	end

	local function walkInto(hero, rect)
		SetUnitPosition(hero, GetRectCenterX(rect), GetRectCenterY(rect))
	end

	local function walkOut(hero)
		SetUnitPosition(hero, spot())
		AT_Wait(0.3)
	end

	local function waitSwap(old)
		AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3)
		return udg_HeroPlayer[1] ~= old and udg_HeroPlayer[1] or nil
	end

	local function professionById(id)
		for i = 1, #Professions.list do
			if Professions.list[i].id == id then
				return Professions.list[i]
			end
		end
		error("no profession " .. id)
	end

	local function swapTest(id, base)
		AT_Test("profession_" .. id, function()
			local profession = professionById(id)
			withHero(base, 20, function(old)
				AddHeroXP(old, 37, false)
				local book = give(old, profession.book)
				local helmet = give(old, "I027")
				local filler = give(old, "I00B")
				local blade = give(old, "I028")
				local potion = give(old, "I017", 2)
				local branch = give(old, "I00H")
				RemoveItem(filler)
				Items.bind(branch, P)
				local slots = {[1] = helmet, [3] = blade, [4] = potion, [5] = branch}
				for slot, it in pairs(slots) do
					AT_Equal(slotOf(old, it), slot, "test setup slot of " .. GetItemName(it))
				end
				local xp, sp, hp = GetHeroXP(old), Stats.get(old, "spellPower"), Stats.get(old, "healPower")
				AT_Equal(GetUnitAbilityLevel(old, FourCC("A04Z")), 2, "Bandit tooltip level before the swap")
				udg_PetShow[1] = 1
				walkInto(old, _G[profession.rect])
				local hero = waitSwap(old)
				AT_Check(hero ~= nil, "no swap into " .. profession.code)
				AT_Equal(GetUnitTypeId(hero), profession.toId, "new hero type")
				AT_Equal(GetUnitTypeId(old), 0, "old hero removed")
				AT_Equal(GetHeroLevel(hero), 20, "level kept")
				AT_Equal(GetHeroXP(hero), xp, "XP kept")
				AT_Equal(GetItemTypeId(book), 0, "book consumed")
				for slot, it in pairs(slots) do
					AT_Equal(slotOf(hero, it), slot, GetItemName(it) .. " slot")
				end
				AT_Equal(UnitItemInSlot(hero, 0), nil, "book slot empty")
				AT_Equal(UnitItemInSlot(hero, 2), nil, "gap kept")
				AT_Equal(GetItemCharges(potion), 2, "potion charges")
				AT_Equal(Items.ownerOf(branch), P, "binding kept")
				AT_Check(math.abs(Stats.get(hero, "spellPower") - sp) < 0.001 and math.abs(Stats.get(hero, "healPower") - hp) < 0.001, "spell/heal power " .. Stats.get(hero, "spellPower") .. "/" .. Stats.get(hero, "healPower") .. " ~= " .. sp .. "/" .. hp)
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A04Z")), 2, "Bandit tooltip level")
				AT_Equal(GetUnitAbilityLevel(hero, FourCC("A02V")), 1, "Bandit 2-piece bonus")
				for i = 1, #profession.skills do
					AT_Equal(GetUnitAbilityLevel(hero, profession.skills[i].id), 1, profession.skills[i].code .. " level")
				end
				AT_Equal(udg_PetHero[1], hero, "pet follows the new hero")
				AT_Equal(GetUnitCurrentOrder(udg_Pet[1]), ORDER_PATROL, "pet ordered to follow")
				AT_Check(IsUnitSelected(hero, P), "new hero selected")
			end)
		end)
	end

	swapTest("berserk", "H004")
	swapTest("shaman", "H004")
	swapTest("warlock", "H001")
	swapTest("enchantress", "H00K")

	AT_Test("profession_skill_level_requirements", function()
		withHero("H004", 10, function(old)
			give(old, "I001")
			walkInto(old, gg_rct________________100)
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no Berserk swap at level 10")
			local function levels()
				return GetUnitAbilityLevel(hero, FourCC("A013")) .. GetUnitAbilityLevel(hero, FourCC("A012")) .. GetUnitAbilityLevel(hero, FourCC("A00V"))
			end
			AT_Equal(levels(), "100", "A013/A012/A00V at level 10")
			local since = #AT_Messages
			SetHeroLevel(hero, 12, false)
			AT_Equal(levels(), "110", "A013/A012/A00V at level 12")
			AT_Check(AT_MessagesSince(since, "New skill") ~= nil, "unlock not announced")
			AddHeroXP(hero, 100000, false)
			AT_Check(GetHeroLevel(hero) >= 15, "XP did not reach level 15")
			AT_Equal(levels(), "111", "A013/A012/A00V at level " .. GetHeroLevel(hero))
		end)
	end)

	local function rejected(base, level, bookCode, rect, pattern)
		withHero(base, level, function(old)
			if bookCode then
				give(old, bookCode)
			end
			local since = #AT_Messages
			walkInto(old, rect)
			AT_Wait(0.5)
			AT_Equal(udg_HeroPlayer[1], old, base .. " level " .. level .. " swapped")
			AT_Check(AT_MessagesSince(since, pattern) ~= nil, "no message '" .. pattern .. "'")
			if bookCode then
				AT_Check(UnitHasItemOfTypeBJ(old, FourCC(bookCode)), "book taken on a rejected swap")
			end
		end)
	end

	AT_Test("profession_rejections", function()
		rejected("H001", 20, "I001", gg_rct________________100, "can only be learned by")
		rejected("H004", 9, "I001", gg_rct________________100, "requires hero level 10")
		rejected("H004", 10, nil, gg_rct________________100, "in the hero's inventory")
		rejected("H00K", 20, "I003", gg_rct________________104, "in the hero's inventory")
	end)

	AT_Test("profession_pet_entering_ignored", function()
		local pet = udg_Pet[1]
		local since = #AT_Messages
		local x, y = GetUnitX(pet), GetUnitY(pet)
		walkInto(pet, gg_rct________________103)
		AT_Wait(0.5)
		SetUnitPosition(pet, x, y)
		AT_Equal(AT_MessagesSince(since, "can only be learned by"), nil, "message for the pet")
	end)

	local heals = {}
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount)
		local healed = originalApply(source, target, amount)
		heals[#heals + 1] = {source = source, target = target, amount = amount, healed = healed}
		return healed
	end

	-- Far from the village: its regeneration would hide spell damage.
	local function remoteSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function dummy(owner, code, dx)
		local x, y = remoteSpot()
		local u = CreateUnit(owner, FourCC(code), x + dx, y, 180)
		BlzSetUnitMaxHP(u, 1000)
		SetWidgetLife(u, 500)
		PauseUnit(u, true)
		return u
	end

	local function cast(hero, abilityId, order, target)
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(hero, abilityId)
		return IssueTargetOrder(hero, order, target)
	end

	AT_Test("profession_warlock_a01k_cast", function()
		withHero("H001", 20, function(old)
			give(old, "I003")
			walkInto(old, gg_rct________________103)
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no Warlock swap")
			SetUnitPosition(hero, remoteSpot())
			SetWidgetLife(hero, 100)
			local enemy = dummy(AGGRO, "hfoo", 200)
			local lifeBefore = GetWidgetLife(enemy)
			local before = #heals
			AT_Check(cast(hero, FourCC("A01K"), "deathcoil", enemy), "deathcoil order rejected")
			AT_Check(AT_WaitUntil(function() return #heals > before end, 6), "no caster heal")
			AT_WaitUntil(function() return GetWidgetLife(enemy) < lifeBefore - 140 end, 3)
			local h = heals[before + 1]
			AT_Equal(h.target, hero, "A01K heals the caster")
			AT_Check(math.abs(h.amount - 75) < 0.01, "A01K level 1 heal " .. h.amount)
			local lost = lifeBefore - GetWidgetLife(enemy)
			AT_Log("INFO A01K level 1 damage to hfoo = " .. lost)
			AT_Check(lost >= 140 and lost <= 160, "A01K dealt " .. lost .. ", tooltip 150")
			RemoveUnit(enemy)
		end)
	end)

	AT_Test("profession_enchantress_a016_cast", function()
		withHero("H00K", 20, function(old)
			give(old, "I00Z")
			walkInto(old, gg_rct________________104)
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no Enchantress swap")
			SetUnitPosition(hero, remoteSpot())
			local ally = dummy(P, "hfoo", 200)
			local before = #heals
			AT_Check(cast(hero, FourCC("A016"), "holybolt", ally), "holybolt on an ally rejected")
			AT_Check(AT_WaitUntil(function() return #heals > before end, 6), "no heal on the ally")
			AT_Check(heals[before + 1].target == ally and math.abs(heals[before + 1].amount - 100) < 0.01, "A016 level 1 heal " .. heals[before + 1].amount)
			RemoveUnit(ally)
			local undead = dummy(AGGRO, "ugho", 200)
			local lifeBefore = GetWidgetLife(undead)
			before = #heals
			local ordered = cast(hero, FourCC("A016"), "holybolt", undead)
			AT_Wait(2)
			AT_Log("INFO A016 on an enemy undead: order accepted = " .. tostring(ordered) .. ", life " .. lifeBefore .. " -> " .. GetWidgetLife(undead))
			AT_Equal(#heals, before, "enemy healed")
			RemoveUnit(undead)
		end)
	end)
end

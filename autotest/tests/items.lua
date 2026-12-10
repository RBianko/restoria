do
	local P = Player(0)
	local OTHER = Player(1)

	local texts = {}
	local changed = {}

	Items.onChanged(function(u)
		changed[u] = (changed[u] or 0) + 1
	end)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
	end

	local function captureTexts(fn)
		local native = CreateTextTagUnitBJ
		texts = {}
		CreateTextTagUnitBJ = function(s, ...)
			texts[#texts + 1] = s
			return native(s, ...)
		end
		local ok, err = pcall(fn)
		CreateTextTagUnitBJ = native
		if not ok then
			error(err, 0)
		end
	end

	local function textWith(pattern)
		for i = 1, #texts do
			if texts[i]:find(pattern, 1, true) then
				return texts[i]
			end
		end
		return nil
	end

	-- Slot rules only apply to the player's main hero, so the test hero stands in for it.
	local function withHero(level, fn, unitType)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(unitType or "H001"), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function newItem(code, charges)
		local it = CreateItem(FourCC(code), spot())
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		if charges then
			SetItemCharges(it, charges)
		end
		return it
	end

	local function give(u, code, charges)
		local it = newItem(code, charges)
		UnitAddItem(u, it)
		return it
	end

	local function refusedWith(since, text)
		return AT_MessagesSince(since, "|cffffcc00" .. text .. "|r") ~= nil
	end

	local function chargesOf(u, code)
		local list = {}
		for slot = 0, 5 do
			local it = UnitItemInSlot(u, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				list[#list + 1] = GetItemCharges(it)
			end
		end
		return table.concat(list, ",")
	end

	AT_Test("items_object_identity", function()
		withHero(99, function(hero)
			local it = newItem("I00A")
			local seen = nil
			local t = CreateTrigger()
			TriggerRegisterPlayerUnitEvent(t, P, EVENT_PLAYER_UNIT_PICKUP_ITEM, nil)
			TriggerAddAction(t, function()
				seen = rawequal(GetManipulatedItem(), it)
			end)
			UnitAddItem(hero, it)
			DestroyTrigger(t)
			AT_Log("FACT item userdata identity = GetManipulatedItem " .. tostring(seen) .. ", UnitItemInSlot " .. tostring(rawequal(UnitItemInSlot(hero, 0), it)))
			AT_Check(seen == true, "GetManipulatedItem() is not the created item object")
			AT_Check(rawequal(UnitItemInSlot(hero, 0), it), "UnitItemInSlot() is not the created item object")
		end)
	end)

	AT_Test("items_bound_refused_for_other_player", function()
		withHero(99, function(hero)
			local it = newItem("I00A")
			Items.bind(it, OTHER)
			captureTexts(function()
				UnitAddItem(hero, it)
			end)
			AT_Check(not UnitHasItem(hero, it), "item bound to another player kept")
			AT_Check(textWith("bound* to: ") and textWith(GetPlayerName(OTHER)), "no bound text: " .. table.concat(texts, " | "))
			Items.bind(it, P)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "own bound item refused")
		end)
	end)

	AT_Test("items_level_refused", function()
		withHero(1, function(hero)
			local it = newItem("I00B")
			captureTexts(function()
				UnitAddItem(hero, it)
			end)
			AT_Check(not UnitHasItem(hero, it), "level 10 item kept by a level 1 hero")
			AT_Check(textWith("Required Level: |cFFD7000010"), "no level text: " .. table.concat(texts, " | "))
			SetHeroLevel(hero, 10, false)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "level 10 item refused at level 10")
		end)
	end)

	AT_Test("items_level_is_the_name_level", function()
		for _, case in ipairs({{"I00F", 5}, {"I02G", 15}, {"I013", 20, "H00G"}}) do
			withHero(case[2] - 1, function(hero)
				local it = newItem(case[1])
				AT_Equal(R2I(GetWidgetLife(it)), case[2], case[1] .. " required level")
				captureTexts(function()
					UnitAddItem(hero, it)
				end)
				AT_Check(not UnitHasItem(hero, it), case[1] .. " kept below level " .. case[2])
				AT_Check(textWith("Required Level: |cFFD70000" .. case[2]), case[1] .. ": no level text: " .. table.concat(texts, " | "))
				SetHeroLevel(hero, case[2], false)
				UnitAddItem(hero, it)
				AT_Check(UnitHasItem(hero, it), case[1] .. " refused at level " .. case[2])
				RemoveItem(it)
			end, case[3])
		end
	end)

	AT_Test("items_slot_rules", function()
		withHero(99, function(hero)
			local since = #AT_Messages
			local r1, r2, r3 = give(hero, "I00A"), give(hero, "I00C"), give(hero, "I00D")
			AT_Check(UnitHasItem(hero, r1) and UnitHasItem(hero, r2), "two rings allowed")
			AT_Check(not UnitHasItem(hero, r3), "third ring kept")
			AT_Check(refusedWith(since, "Both ring slots are taken."), "no ring message")
			RemoveItem(r1)
			RemoveItem(r2)
			RemoveItem(r3)
			since = #AT_Messages
			local a1, a2 = give(hero, "I006"), give(hero, "I00G")
			local shield = give(hero, "I009")
			AT_Check(UnitHasItem(hero, a1) and UnitHasItem(hero, a2), "two one-hand weapons allowed")
			AT_Check(not UnitHasItem(hero, shield), "shield kept with two one-hand weapons")
			AT_Check(refusedWith(since, "Both hands are full."), "no full hands message for the shield")
			RemoveItem(a2)
			since = #AT_Messages
			UnitAddItem(hero, shield)
			AT_Check(UnitHasItem(hero, shield), "shield with one one-hand refused")
			local a3 = give(hero, "I00G")
			AT_Check(not UnitHasItem(hero, a3), "second one-hand kept with a shield")
			AT_Check(refusedWith(since, "Both hands are full."), "no full hands message for the one-hand")
		end)
	end)

	AT_Test("items_main_hand_once", function()
		withHero(99, function(hero)
			local staff = give(hero, "I02G")
			local since = #AT_Messages
			local branch = give(hero, "I00H")
			AT_Check(UnitHasItem(hero, staff), "first main hand item refused")
			AT_Check(not UnitHasItem(hero, branch), "second main hand item kept")
			AT_Check(refusedWith(since, "Main hand is taken."), "no main hand message")
			RemoveItem(branch)
			RemoveItem(staff)
		end)
	end)

	AT_Test("items_main_hand_with_one_hand", function()
		withHero(99, function(hero)
			local scepter, axe = give(hero, "I031"), give(hero, "I006")
			AT_Check(UnitHasItem(hero, scepter) and UnitHasItem(hero, axe), "main hand + one-hand refused")
			local since = #AT_Messages
			local sword = give(hero, "I00G")
			AT_Check(not UnitHasItem(hero, sword), "third hand item kept")
			AT_Check(refusedWith(since, "Both hands are full."), "no full hands message")
			RemoveItem(sword)
			RemoveItem(axe)
			RemoveItem(scepter)
		end)
	end)

	AT_Test("items_main_hand_with_off_hand", function()
		withHero(99, function(hero)
			local orb, spire = give(hero, "I000"), give(hero, "I03B")
			AT_Check(UnitHasItem(hero, orb) and UnitHasItem(hero, spire), "off hand + main hand refused")
			local since = #AT_Messages
			local shield = give(hero, "I009")
			AT_Check(not UnitHasItem(hero, shield), "second off hand item kept")
			AT_Check(refusedWith(since, "Off hand is taken."), "no off hand message")
			RemoveItem(shield)
			RemoveItem(spire)
			RemoveItem(orb)
		end)
	end)

	AT_Test("items_arrows_once", function()
		withHero(99, function(hero)
			local bow, arrows = give(hero, "I01Q"), give(hero, "I01P")
			AT_Check(UnitHasItem(hero, bow) and UnitHasItem(hero, arrows), "bow + arrows refused")
			local since = #AT_Messages
			local more = give(hero, "I01R")
			AT_Check(not UnitHasItem(hero, more), "second arrows kept")
			AT_Check(refusedWith(since, "Main hand is taken."), "no main hand message for arrows")
			RemoveItem(more)
			RemoveItem(arrows)
			RemoveItem(bow)
		end)
	end)

	AT_Test("items_hero_class", function()
		withHero(99, function(hero)
			local since = #AT_Messages
			local amulet = give(hero, "I013")
			AT_Check(not UnitHasItem(hero, amulet), "Druid amulet kept by H001")
			AT_Check(AT_MessagesSince(since, "only be equipped by") ~= nil, "no hero class message")
		end)
	end)

	AT_Test("items_pet_carries_what_hero_cannot", function()
		withHero(99, function(hero)
			local x, y = spot()
			local pet = CreateUnit(P, FourCC("U002"), x, y, 0)
			SetHeroLevel(pet, 99, false)
			local amulet = give(pet, "I013")
			local rings = {give(pet, "I00A"), give(pet, "I00C"), give(pet, "I00D")}
			AT_Check(UnitHasItem(pet, amulet), "pet refused the Druid amulet")
			for i = 1, 3 do
				AT_Check(UnitHasItem(pet, rings[i]), "pet refused ring " .. i)
			end
			RemoveUnit(pet)
		end)
	end)

	AT_Test("items_dispatch_order", function()
		withHero(1, function(hero)
			captureTexts(function()
				local it = newItem("I00B")
				Items.bind(it, OTHER)
				UnitAddItem(hero, it)
			end)
			AT_Check(textWith("bound* to: ") ~= nil, "bound text missing")
			AT_Check(textWith("Required Level") == nil, "level check ran after a bound rejection")

			local power = Stats.get(hero, "spellPower")
			local branch = give(hero, "I00H")
			AT_Check(not UnitHasItem(hero, branch), "I00H kept at level 1")
			AT_Check(math.abs(Stats.get(hero, "spellPower") - power) < 0.001, "rejected item changed spell power")
			SetHeroLevel(hero, 5, false)
			local seenPower = nil
			local before = changed[hero] or 0
			local unregister = false
			Items.onChanged(function(u)
				if u == hero and not unregister then
					seenPower = Stats.get(hero, "spellPower")
				end
			end)
			UnitAddItem(hero, branch)
			unregister = true
			AT_Check(UnitHasItem(hero, branch), "I00H refused at level 5")
			AT_Check(seenPower ~= nil and math.abs(seenPower - power - 0.01) < 0.001, "onChanged before derived stats: " .. tostring(seenPower))
			AT_Equal((changed[hero] or 0) - before, 1, "notifications for one pickup")
			RemoveItem(branch)
			AT_Check(math.abs(Stats.get(hero, "spellPower") - power) < 0.001, "removed item still counted")

			local skins = give(hero, "I01F", 3)
			local recipe = newItem("I01B")
			Items.bind(recipe, OTHER)
			UnitAddItem(hero, recipe)
			AT_Check(not UnitHasItem(hero, recipe), "bound recipe kept")
			AT_Equal(chargesOf(hero, "I01F"), "3", "rejected recipe item crafted")
			Items.bind(recipe, P)
			UnitAddItem(hero, recipe)
			AT_Equal(chargesOf(hero, "I01F"), "", "ingredients consumed")
			local leather = nil
			for slot = 0, 5 do
				local it = UnitItemInSlot(hero, slot)
				if it ~= nil and GetItemTypeId(it) == FourCC("I01J") then
					leather = it
				end
			end
			AT_Check(leather ~= nil, "craft result missing")
			AT_Check(Items.ownerOf(leather) == P, "craft result not bound to the crafter")
			AT_Check(GetItemTypeId(skins) == 0, "ingredient item not removed")
		end)
	end)

	AT_Test("items_bag_switch_silent", function()
		local x, y = spot()
		local pet = CreateUnit(P, FourCC("U002"), x, y, 0)
		SetHeroLevel(pet, 5, false)
		s__Bag_setBagAmount(pet, 2)
		local helmet = newItem("I027")
		SetWidgetLife(helmet, 99)
		Items.bind(helmet, OTHER)
		s__Bag_setItem(pet, helmet, 1, 0)
		local skins = newItem("I01F", 3)
		local recipe = newItem("I01B")
		s__Bag_setItem(pet, skins, 1, 1)
		s__Bag_setItem(pet, recipe, 1, 2)
		local before = changed[pet] or 0
		captureTexts(function()
			AT_Check(s__Bag_setCurrentBag(pet, 1), "switch to bag 1 failed")
		end)
		AT_Check(UnitHasItem(pet, helmet), "bag switch validated the stored item")
		AT_Check(UnitHasItem(pet, recipe) and GetItemCharges(skins) == 3, "bag switch crafted")
		AT_Equal(#texts, 0, "texts during bag switch")
		AT_Equal((changed[pet] or 0) - before, 1, "notifications per switch")
		AT_Equal(GetUnitAbilityLevel(pet, FourCC("A04Z")), 0, "set tooltip on the pet")
		AT_Check(s__Bag_setCurrentBag(pet, 0), "switch to bag 0 failed")
		AT_Check(not UnitHasItem(pet, helmet), "bag 1 item still carried")
		AT_Equal((changed[pet] or 0) - before, 2, "notifications after two switches")
		RemoveUnit(pet)
		RemoveItem(helmet)
		RemoveItem(skins)
		RemoveItem(recipe)
	end)

	local function clearSlots(u)
		for slot = 0, 5 do
			local it = UnitItemInSlot(u, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
	end

	AT_Test("items_stacking_limits", function()
		withHero(99, function(hero)
			give(hero, "I018", 3)
			give(hero, "I018", 3)
			AT_Equal(chargesOf(hero, "I018"), "5,1", "I018 limit 5")
			clearSlots(hero)
			give(hero, "I017", 2)
			give(hero, "I017", 2)
			AT_Equal(chargesOf(hero, "I017"), "3,1", "I017 limit 3")
			clearSlots(hero)
			give(hero, "I56A", 2)
			give(hero, "I56A", 2)
			AT_Equal(chargesOf(hero, "I56A"), "3,1", "I56A limit 3")
			clearSlots(hero)
			give(hero, "I01F", 20)
			give(hero, "I01F", 10)
			AT_Equal(chargesOf(hero, "I01F"), "25,5", "default limit 25")
		end)
	end)

	local function slotOf(u, it)
		for slot = 0, 5 do
			if UnitItemInSlot(u, slot) == it then
				return slot
			end
		end
		return -1
	end

	AT_Test("items_stack_split_keeps_binding", function()
		withHero(99, function(hero)
			local stack = give(hero, "I01F", 10)
			Items.bind(stack, P)
			IssueTargetOrderById(hero, s__Bag_SLOT_OFFSET + slotOf(hero, stack), stack)
			AT_Equal(chargesOf(hero, "I01F"), "9,1", "split one charge off")
			local piece = UnitItemInSlot(hero, 1)
			AT_Check(piece ~= nil and piece ~= stack, "no split piece")
			AT_Check(Items.ownerOf(piece) == P, "split piece not bound like its stack")
			RemoveItem(piece)
			RemoveItem(stack)
		end)
	end)

	AT_Test("items_stack_other_players_charges_refused", function()
		withHero(99, function(hero)
			local loose = give(hero, "I01F", 5)
			local foreign = newItem("I01F", 10)
			Items.bind(foreign, OTHER)
			captureTexts(function()
				UnitAddItem(hero, foreign)
			end)
			AT_Equal(chargesOf(hero, "I01F"), "5", "another player's stack merged into a loose one")
			AT_Equal(GetItemCharges(foreign), 10, "the foreign stack lost charges")
			AT_Check(not UnitHasItem(hero, foreign) and Items.ownerOf(foreign) == OTHER, "foreign stack kept or rebound")
			AT_Check(Items.ownerOf(loose) == nil, "loose stack took a foreign binding")
			RemoveItem(foreign)
			RemoveItem(loose)
		end)
	end)

	AT_Test("items_stack_loose_takes_binding", function()
		withHero(99, function(hero)
			local loose = give(hero, "I01F", 5)
			local own = newItem("I01F", 3)
			Items.bind(own, P)
			UnitAddItem(hero, own)
			AT_Equal(chargesOf(hero, "I01F"), "8", "own bound stack merged")
			AT_Equal(GetItemTypeId(own), 0, "merged stack removed")
			AT_Check(Items.ownerOf(loose) == P, "the stack holding saved charges is not bound")
			RemoveItem(loose)
		end)
	end)

	AT_Test("items_stack_drag_merge_keeps_pet_bag", function()
		local x, y = spot()
		local pet = CreateUnit(P, FourCC("U002"), x, y, 0)
		SetHeroLevel(pet, 50, false)
		s__Bag_setBagAmount(pet, 2)
		local big = give(pet, "I01F", 20)
		local small = give(pet, "I01F", 10)
		AT_Equal(chargesOf(pet, "I01F"), "25,5", "two stacks")
		SetItemCharges(big, 10)
		local bigSlot, smallSlot = slotOf(pet, big), slotOf(pet, small)
		IssueTargetOrderById(pet, s__Bag_SLOT_OFFSET + bigSlot, small)
		AT_Wait(0.2)
		AT_Equal(GetItemTypeId(big), 0, "the stack dragged onto was not merged")
		AT_Equal(GetItemCharges(small), 15, "merged charges")
		AT_Equal(slotOf(pet, small), bigSlot, "the dragged stack did not move into the slot")
		AT_Check(s__Bag_getItem(pet, 0, bigSlot) == small, "bag mirror lost the merged stack")
		local other = give(pet, "I00A")
		AT_Check(UnitHasItem(pet, other), "pet refused a new item")
		AT_Check(s__Bag_setCurrentBag(pet, 1), "switch to bag 1 failed")
		AT_Check(s__Bag_setCurrentBag(pet, 0), "switch to bag 0 failed")
		AT_Check(UnitHasItem(pet, small) and GetItemCharges(small) == 15, "merged stack lost after a pickup and a bag switch")
		AT_Check(UnitHasItem(pet, other), "new item lost after a bag switch")
		RemoveUnit(pet)
		RemoveItem(small)
		RemoveItem(other)
	end)
end

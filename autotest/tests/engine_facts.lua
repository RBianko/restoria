do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function fact(key, value)
		AT_Log("FACT " .. key .. " = " .. tostring(value))
	end

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
	end

	-- Item Lvl drops items whose life exceeds the carrier's hero level; probes use items unrelated to it.
	local function withoutItemLevelRule(fn)
		local enabled = IsTriggerEnabled(gg_trg_Item_Lvl)
		DisableTrigger(gg_trg_Item_Lvl)
		local ok, err = pcall(fn)
		if enabled then
			EnableTrigger(gg_trg_Item_Lvl)
		end
		if not ok then
			error(err, 0)
		end
	end

	local function carrier()
		local x, y = spot()
		local u = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(u, true)
		return u
	end

	local function giveItem(u, code)
		local it = CreateItem(FourCC(code), GetUnitX(u), GetUnitY(u))
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		AT_Check(UnitAddItem(u, it), "UnitAddItem " .. code .. " failed, inventory size " .. UnitInventorySize(u))
		return it
	end

	local function listen(event, owner, onFire)
		local t = CreateTrigger()
		TriggerRegisterPlayerUnitEvent(t, owner, event, nil)
		TriggerAddAction(t, onFire)
		return t
	end

	AT_Test("fact_remove_item_drop_event", function()
		withoutItemLevelRule(function()
			local u = carrier()
			local it = giveItem(u, "ratc")
			local drops, manipulatedOk = 0, nil
			local t = listen(EVENT_PLAYER_UNIT_DROP_ITEM, P, function()
				if GetTriggerUnit() == u then
					drops = drops + 1
					manipulatedOk = GetManipulatedItem() == it
				end
			end)
			RemoveItem(it)
			local sync = drops
			AT_Wait(0.5)
			fact("RemoveItem(held item) fires DROP_ITEM", drops > 0 and ("yes, synchronously=" .. tostring(sync > 0) .. ", GetManipulatedItem()==item " .. tostring(manipulatedOk)) or "no")
			DestroyTrigger(t)
			RemoveUnit(u)
		end)
	end)

	AT_Test("fact_remove_unit_events", function()
		withoutItemLevelRule(function()
			local u = carrier()
			giveItem(u, "ratc")
			local drops, deaths = 0, 0
			local t1 = listen(EVENT_PLAYER_UNIT_DROP_ITEM, P, function()
				if GetTriggerUnit() == u then drops = drops + 1 end
			end)
			local t2 = listen(EVENT_PLAYER_UNIT_DEATH, P, function()
				if GetTriggerUnit() == u then deaths = deaths + 1 end
			end)
			RemoveUnit(u)
			AT_Wait(0.5)
			fact("RemoveUnit(unit with item) fires DROP_ITEM", drops > 0 and "yes" or "no")
			fact("RemoveUnit fires DEATH", deaths > 0 and "yes" or "no")
			DestroyTrigger(t1)
			DestroyTrigger(t2)
		end)
	end)

	AT_Test("fact_same_event_trigger_order", function()
		local u = carrier()
		PauseUnit(u, false)
		local seen = {}
		local made = {}
		local function make(name)
			local t = CreateTrigger()
			TriggerAddCondition(t, Condition(function()
				if GetTriggerUnit() == u then seen[#seen + 1] = name .. ".cond" end
				return true
			end))
			TriggerAddAction(t, function()
				if GetTriggerUnit() == u then seen[#seen + 1] = name .. ".act" end
			end)
			made[name] = t
		end
		make("A")
		make("B")
		make("C")
		for _, name in ipairs({"C", "A", "B"}) do
			TriggerRegisterPlayerUnitEvent(made[name], P, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, nil)
		end
		IssuePointOrder(u, "move", GetUnitX(u) + 100, GetUnitY(u))
		AT_Wait(0.1)
		fact("same-event order (created A,B,C; registered C,A,B)", table.concat(seen, " "))
		DestroyTrigger(made.A)
		DestroyTrigger(made.B)
		DestroyTrigger(made.C)
		RemoveUnit(u)
	end)

	AT_Test("fact_trigger_event_id_equality", function()
		local u = carrier()
		PauseUnit(u, false)
		local result = nil
		local t = listen(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, P, function()
			if GetTriggerUnit() == u then
				local id = GetTriggerEventId()
				result = "== " .. tostring(id == EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER)
					.. ", rawequal " .. tostring(rawequal(id, EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER))
					.. ", handle ids equal " .. tostring(GetHandleId(id) == GetHandleId(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER))
					.. ", == other event " .. tostring(id == EVENT_PLAYER_UNIT_ISSUED_ORDER)
			end
		end)
		IssuePointOrder(u, "move", GetUnitX(u) + 100, GetUnitY(u))
		AT_Wait(0.1)
		fact("GetTriggerEventId() vs EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER", result)
		DestroyTrigger(t)
		RemoveUnit(u)
	end)

	AT_Test("fact_handle_id_recycling", function()
		local x, y = spot()
		local function probe(label, create, remove)
			local h = create()
			local id = GetHandleId(h)
			remove(h)
			h = nil
			local h2 = create()
			local immediate = GetHandleId(h2) == id
			remove(h2)
			h2 = nil
			AT_Wait(2)
			local reused = false
			local made = {}
			for i = 1, 20 do
				made[i] = create()
				if GetHandleId(made[i]) == id then
					reused = true
				end
			end
			for i = 1, #made do
				remove(made[i])
			end
			fact(label .. " id reused", "immediately " .. tostring(immediate) .. ", within 20 creations after 2 s " .. tostring(reused))
		end
		fact("collectgarbage available", type(collectgarbage) == "function")
		probe("unit after RemoveUnit", function() return CreateUnit(AGGRO, FourCC("hfoo"), x, y, 0) end, RemoveUnit)
		probe("item after RemoveItem", function() return CreateItem(FourCC("ratc"), x, y) end, RemoveItem)
	end)

	AT_Test("fact_nil_handle_natives", function()
		local u = carrier()
		local g = CreateGroup()
		local function try(label, fn)
			local ok, err = pcall(fn)
			fact(label, ok and "no error" or ("throws: " .. tostring(err)))
		end
		try("IsUnitInGroup(u, nil)", function() return IsUnitInGroup(u, nil) end)
		try("IsUnitInGroup(nil, g)", function() return IsUnitInGroup(nil, g) end)
		try("GroupAddUnit(nil, u)", function() return GroupAddUnit(nil, u) end)
		try("GroupAddUnit(g, nil)", function() return GroupAddUnit(g, nil) end)
		try("TimerStart(nil, ...)", function() return TimerStart(nil, 0.01, false, function() end) end)
		try("GetHandleId(nil)", function() return GetHandleId(nil) end)
		DestroyGroup(g)
		RemoveUnit(u)
	end)

	local function abilityIds(u)
		local ids = {}
		local i = 0
		while true do
			local a = BlzGetUnitAbilityByIndex(u, i)
			if a == nil then break end
			ids[BlzGetAbilityId(a)] = true
			i = i + 1
		end
		return ids, i
	end

	AT_Test("fact_item_abilities_listed", function()
		withoutItemLevelRule(function()
			local u = carrier()
			local _, before = abilityIds(u)
			local bonusBefore = Stats.attackBonus(u)
			local it = giveItem(u, "ratc")
			local itemAbility = BlzGetItemAbilityByIndex(it, 0)
			local itemAbilityId = itemAbility and BlzGetAbilityId(itemAbility)
			local ids, after = abilityIds(u)
			fact("BlzGetUnitAbilityByIndex lists item abilities",
				"count " .. before .. " -> " .. after .. ", item ability " .. tostring(itemAbilityId) .. " listed " .. tostring(itemAbilityId ~= nil and ids[itemAbilityId] == true))
			local contributors = {}
			for i = 0, after - 1 do
				local a = BlzGetUnitAbilityByIndex(u, i)
				local id = BlzGetAbilityId(a)
				local level = GetUnitAbilityLevel(u, id)
				local bonus = level > 0 and BlzGetAbilityIntegerLevelField(a, ABILITY_ILF_ATTACK_BONUS, level - 1) or 0
				if bonus ~= 0 then
					contributors[#contributors + 1] = string.pack(">I4", id) .. "=" .. bonus
				end
			end
			fact("ABILITY_ILF_ATTACK_BONUS on H001 + ratc", "non-zero from " .. table.concat(contributors, " ") .. "; Stats.attackBonus before item " .. bonusBefore .. ", with ratc " .. Stats.attackBonus(u))
			RemoveUnit(u)
		end)
	end)

	AT_Test("fact_armor_includes_bonus", function()
		withoutItemLevelRule(function()
			local u = carrier()
			local base = BlzGetUnitArmor(u)
			giveItem(u, "rde1")
			local withItem = BlzGetUnitArmor(u)
			UnitAddAbility(u, FourCC("AId5"))
			local withAbility = BlzGetUnitArmor(u)
			fact("BlzGetUnitArmor includes bonus armor", "base " .. base .. ", +rde1 item " .. withItem .. ", +AId5 ability " .. withAbility)
			RemoveUnit(u)
		end)
	end)
end

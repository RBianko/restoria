do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function fact(key, value)
		AT_Log("FACT " .. key .. " = " .. tostring(value))
	end

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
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
		-- Item life is the required hero level (Items level rule); the probes use a level 1 hero.
		SetWidgetLife(it, 1)
		AT_Check(UnitAddItem(u, it), "UnitAddItem " .. code .. " failed, inventory size " .. UnitInventorySize(u))
		AT_Check(UnitHasItem(u, it), "item " .. code .. " rejected on pickup")
		return it
	end

	local function listen(event, owner, onFire)
		local t = CreateTrigger()
		TriggerRegisterPlayerUnitEvent(t, owner, event, nil)
		TriggerAddAction(t, onFire)
		return t
	end

	AT_Test("fact_remove_item_drop_event", function()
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

	AT_Test("fact_remove_unit_events", function()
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

	local PASSIVE = Player(PLAYER_NEUTRAL_PASSIVE)
	local probe = nil

	Damage.onAfter(function(event)
		if probe and event.target == probe.target then
			probe.seen[#probe.seen + 1] = event.amount
		end
	end)

	-- Boss mechanics probes log what they see and never fail: the verification pass reads them and sets BossFx.USE_IMAGES / Boss.LANDED.
	local function probeFact(name, fn)
		local ok, err = pcall(fn)
		if not ok then
			fact(name .. " probe error", err)
		end
	end

	local function quietSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	AT_Test("fact_image_circle", function()
		probeFact("image circle", function()
			local x, y = spot()
			PanCameraToTimed(x, y, 0.00)
			local img = CreateImage(BossFx.IMAGE, 600.00, 600.00, 0.00, x - 300.00, y - 300.00, 0.00, 0.00, 0.00, 0.00, 2)
			fact("CreateImage SpellAreaOfEffect type 2 handle id", img and GetHandleId(img) or "nil")
			SetImageRenderAlways(img, true)
			SetImageConstantHeight(img, false, 0.00)
			SetImageColor(img, 255, 50, 50, 255)
			ShowImage(img, true)
			AT_Wait(2.00)
			ShowImage(img, false)
			DestroyImage(img)
			fact("image circle (red, radius 300) was shown for 2 s at", string.format("%.0f, %.0f; check it on screen", x, y))
		end)
	end)

	AT_Test("fact_pause_ex_nesting", function()
		probeFact("BlzPauseUnitEx", function()
			local x, y = spot()
			local u = CreateUnit(PASSIVE, FourCC("hfoo"), x, y, 0.00)
			local function moves()
				SetUnitPosition(u, x, y)
				IssuePointOrder(u, "move", x + 400.00, y)
				AT_Wait(1.00)
				local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
				IssueImmediateOrder(u, "stop")
				return math.sqrt(dx * dx + dy * dy) > 50.00
			end
			BlzPauseUnitEx(u, true)
			BlzPauseUnitEx(u, true)
			BlzPauseUnitEx(u, false)
			fact("BlzPauseUnitEx true,true,false: IsUnitPaused / moves", tostring(IsUnitPaused(u)) .. " / " .. tostring(moves()))
			BlzPauseUnitEx(u, false)
			fact("then false again: IsUnitPaused / moves", tostring(IsUnitPaused(u)) .. " / " .. tostring(moves()))
			BlzPauseUnitEx(u, true)
			PauseUnit(u, false)
			fact("BlzPauseUnitEx true then PauseUnit false: IsUnitPaused / moves", tostring(IsUnitPaused(u)) .. " / " .. tostring(moves()))
			BlzPauseUnitEx(u, false)
			RemoveUnit(u)
		end)
	end)

	AT_Test("fact_move_lightning", function()
		probeFact("lightning", function()
			local x, y = spot()
			local u = CreateUnit(PASSIVE, FourCC("hfoo"), x, y, 0.00)
			local bolt = AddLightningEx("SPLK", true, x, y, 60.00, x + 300.00, y, 60.00)
			fact("AddLightningEx SPLK handle id", bolt and GetHandleId(bolt) or "nil")
			IssuePointOrder(u, "move", x + 400.00, y + 400.00)
			local moved = true
			for _ = 1, 10 do
				AT_Wait(0.10)
				moved = moved and MoveLightningEx(bolt, true, GetUnitX(u), GetUnitY(u), BlzGetUnitZ(u) + 60.00, x + 300.00, y, 60.00)
			end
			fact("MoveLightningEx on a walking unit returned true every tick", moved)
			fact("unit walked while the beam followed", string.format("%.0f", math.sqrt((GetUnitX(u) - x) ^ 2 + (GetUnitY(u) - y) ^ 2)))
			fact("DestroyLightning returned", DestroyLightning(bolt))
			RemoveUnit(u)
		end)
	end)

	AT_Test("fact_set_xy_pathing_off_keeps_target", function()
		probeFact("SetUnitX/Y", function()
			local x, y = quietSpot()
			local victim = CreateUnit(P, FourCC("hfoo"), x, y, 0.00)
			SetUnitInvulnerable(victim, false)
			BlzSetUnitMaxHP(victim, 100000)
			SetWidgetLife(victim, 100000)
			PauseUnit(victim, true)
			local hunter = CreateUnit(AGGRO, FourCC("hfoo"), x + 150.00, y, 180.00)
			local attacks = 0
			local t = listen(EVENT_PLAYER_UNIT_ATTACKED, P, function()
				if GetAttacker() == hunter then
					attacks = attacks + 1
				end
			end)
			IssueTargetOrder(hunter, "attack", victim)
			AT_Wait(2.00)
			local before = attacks
			local order = GetUnitCurrentOrder(hunter)
			SetUnitPathing(hunter, false)
			for i = 1, 10 do
				SetUnitX(hunter, x + 150.00 + 30.00 * i)
				SetUnitY(hunter, y + 20.00 * i)
				AT_Wait(0.03)
			end
			SetUnitPathing(hunter, true)
			local orderAfter = GetUnitCurrentOrder(hunter)
			AT_Wait(3.00)
			fact("SetUnitX/Y with pathing off: order before / after, attacks before / 3 s after", order .. " / " .. orderAfter .. ", " .. before .. " / " .. (attacks - before))
			DestroyTrigger(t)
			RemoveUnit(hunter)
			RemoveUnit(victim)
		end)
	end)

	AT_Test("fact_elemental_landed_on_hero", function()
		probeFact("landed elemental", function()
			local x, y = quietSpot()
			local hero = CreateUnit(P, FourCC("H001"), x, y, 0.00)
			SetUnitInvulnerable(hero, false)
			PauseUnit(hero, true)
			local aggro = CreateUnit(AGGRO, FourCC("hfoo"), x + 200.00, y, 0.00)
			PauseUnit(aggro, true)
			local passive = CreateUnit(PASSIVE, FourCC("hfoo"), x - 200.00, y, 0.00)
			local function measure(source, kind)
				SetWidgetLife(hero, BlzGetUnitMaxHP(hero))
				probe = {target = hero, seen = {}}
				local before = GetWidgetLife(hero)
				Damage.deal(source, hero, 100.00, kind)
				local lost = before - GetWidgetLife(hero)
				local seen = probe.seen[#probe.seen]
				probe = nil
				return string.format("life lost %.2f, event amount %s", lost, seen and string.format("%.2f", seen) or "none")
			end
			fact("hero H001 max HP / armor", BlzGetUnitMaxHP(hero) .. " / " .. string.format("%.1f", BlzGetUnitArmor(hero)))
			fact("Damage.deal 100 ELEMENTAL from Neutral Passive", measure(passive, Damage.ELEMENTAL))
			fact("Damage.deal 100 ELEMENTAL from Neutral Aggressive", measure(aggro, Damage.ELEMENTAL))
			fact("Damage.deal 100 PHYSICAL from Neutral Passive", measure(passive, Damage.PHYSICAL))
			fact("IsPlayerEnemy(aggressive, P0) / (passive, P0)", tostring(IsPlayerEnemy(AGGRO, P)) .. " / " .. tostring(IsPlayerEnemy(PASSIVE, P)))
			fact("Difficulty.current / hostileDamage factor / Boss.LANDED", Difficulty.current() .. " / " .. Difficulty.factor("hostileDamage", Difficulty.current()) .. " / " .. Boss.LANDED)
			RemoveUnit(hero)
			RemoveUnit(aggro)
			RemoveUnit(passive)
		end)
	end)

	AT_Test("fact_armor_includes_bonus", function()
		local u = carrier()
		local base = BlzGetUnitArmor(u)
		giveItem(u, "rde1")
		local withItem = BlzGetUnitArmor(u)
		UnitAddAbility(u, FourCC("AId5"))
		local withAbility = BlzGetUnitArmor(u)
		fact("BlzGetUnitArmor includes bonus armor", "base " .. base .. ", +rde1 item " .. withItem .. ", +AId5 ability " .. withAbility)
		RemoveUnit(u)
	end)
end

Items = {}

do
	local PET = FourCC("U002")
	local GOLD = "|cffffcc00"
	local SWEEP_PERIOD = 30.0

	local EQUIPMENT_SLOTS = {
		{slot = "helmet", itemType = ITEM_TYPE_PERMANENT, level = 0},
		{slot = "chest", itemType = ITEM_TYPE_PERMANENT, level = 1},
		{slot = "boots", itemType = ITEM_TYPE_PERMANENT, level = 2},
		{slot = "cloak", itemType = ITEM_TYPE_CHARGED, level = 0},
		{slot = "oneHand", itemType = ITEM_TYPE_CHARGED, level = 1},
		{slot = "shield", itemType = ITEM_TYPE_CHARGED, level = 2},
		{slot = "twoHand", itemType = ITEM_TYPE_CHARGED, level = 3},
		{slot = "mainHand", itemType = ITEM_TYPE_CHARGED, level = 4},
		{slot = "gloves", itemType = ITEM_TYPE_POWERUP, level = 0},
		{slot = "ring", itemType = ITEM_TYPE_POWERUP, level = 1},
		{slot = "amulet", itemType = ITEM_TYPE_POWERUP, level = 2},
		{slot = "belt", itemType = ITEM_TYPE_POWERUP, level = 3},
	}

	-- Counts include the picked item; the first rule whose counts are all reached rejects it.
	-- "hands" counts main hand, one-hand and shield items (a two-hand weapon is not among them).
	local EQUIPMENT_RULES = {
		helmet = {{need = {{"helmet", 2}}, message = "|cffffcc00You can only equip one type of this item. (Helmet)|r"}},
		chest = {{need = {{"chest", 2}}, message = "|cffffcc00Only one type of this item can be equipped. (Chest)|r"}},
		boots = {{need = {{"boots", 2}}, message = "|cffffcc00Only one type of this item can be equipped. (Boots)|r"}},
		cloak = {{need = {{"cloak", 2}}, message = "|cffffcc00You can only equip one type of this item. (Cloak)|r"}},
		mainHand = {
			{need = {{"twoHand", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
			{need = {{"mainHand", 2}}, message = "|cffffcc00You can only equip one type of this item. (Right hand)|r"},
			{need = {{"hands", 3}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
		},
		oneHand = {
			{need = {{"twoHand", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
			{need = {{"hands", 3}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
		},
		twoHand = {
			{need = {{"twoHand", 2}}, message = "|cffffcc00You can only equip one type of this item. (Right and left hand)|r"},
			{need = {{"hands", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right and left hand)|r"},
		},
		shield = {
			{need = {{"twoHand", 1}}, message = "|cffffcc00You can only equip one type of this item. (Left hand)|r"},
			{need = {{"shield", 2}}, message = "|cffffcc00You can only equip one type of this item. (Left hand)|r"},
			{need = {{"hands", 3}}, message = "|cffffcc00You can only equip one type of this item. (Left hand)|r"},
		},
		gloves = {{need = {{"gloves", 2}}, message = "|cffffcc00You can only equip one type of this item. (Gloves)|r"}},
		ring = {{need = {{"ring", 3}}, message = "|cffffcc00Only two types of this item can be equipped. (Ring)|r"}},
		amulet = {{need = {{"amulet", 2}}, message = "|cffffcc00You can only equip one type of this item. (Amulet)|r"}},
		belt = {{need = {{"belt", 2}}, message = "|cffffcc00You can only equip one type of this item. (Belt)|r"}},
	}

	local HERO_ONLY_ITEMS = {
		{item = "I013", hero = "H00G", heroName = "Druid"},
	}

	-- A hero carries at most one of these in its slots.
	local UNIQUE_ITEMS = {"I03W", "I03X", "I03Y", "I520", "I521", "I522", "I597", "I598", "I599", "I59A", "I59B", "I02P"}

	local heroOnly = nil
	local unique = nil
	local boundTo = {}
	local boundItems = {}
	local switching = {}
	local rejecting = {}
	local changedHandlers = {}

	local function heroOnlyItems()
		if heroOnly == nil then
			heroOnly = {}
			for i = 1, #HERO_ONLY_ITEMS do
				local entry = HERO_ONLY_ITEMS[i]
				heroOnly[FourCC(entry.item)] = {hero = FourCC(entry.hero), heroName = entry.heroName}
			end
		end
		return heroOnly
	end

	local function slotOf(item)
		local itemType, level = GetItemType(item), GetItemLevel(item)
		for i = 1, #EQUIPMENT_SLOTS do
			local entry = EQUIPMENT_SLOTS[i]
			if entry.level == level and entry.itemType == itemType then
				return entry.slot
			end
		end
		return nil
	end

	local function floatingText(unit, text)
		local tag = CreateTextTagUnitBJ(text, unit, 0, 10, 100.00, 100, 100.00, 0)
		SetTextTagVelocityBJ(tag, 32.00, GetRandomDirectionDeg())
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 3.00)
		SetTextTagFadepoint(tag, 1.50)
	end

	local function reject(unit, item, show)
		rejecting[item] = true
		UnitRemoveItem(unit, item)
		rejecting[item] = nil
		show()
	end

	local function requiredLevel(item)
		return R2I(GetWidgetLife(item))
	end

	local function showRequiredLevel(unit, item)
		floatingText(unit, GOLD .. "Required Level: |cFFD70000" .. I2S(requiredLevel(item)))
	end

	local function boundText(unit, item)
		local owner = boundTo[item]
		floatingText(unit, GOLD .. "This item *bound* to: " .. udg_PlayerColor[GetConvertedPlayerId(owner)] .. GetPlayerName(owner) .. "|r")
	end

	local function boundToOther(unit, item)
		local owner = boundTo[item]
		return owner ~= nil and owner ~= GetOwningPlayer(unit)
	end

	local function checkBound(unit, item)
		if not boundToOther(unit, item) then
			return true
		end
		reject(unit, item, function()
			boundText(unit, item)
		end)
		return false
	end

	local function checkLevel(unit, item)
		if GetHeroLevel(unit) >= requiredLevel(item) then
			return true
		end
		reject(unit, item, function()
			showRequiredLevel(unit, item)
		end)
		return false
	end

	local function checkEquipmentSlots(unit, item)
		local owner = GetOwningPlayer(unit)
		if unit ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] then
			return true
		end
		local rules = EQUIPMENT_RULES[slotOf(item) or ""]
		if rules == nil then
			return true
		end
		local counts = {}
		for i = 0, bj_MAX_INVENTORY - 1 do
			local held = UnitItemInSlot(unit, i)
			local slot = held ~= nil and slotOf(held) or nil
			if slot ~= nil then
				counts[slot] = (counts[slot] or 0) + 1
			end
		end
		counts.hands = (counts.mainHand or 0) + (counts.oneHand or 0) + (counts.shield or 0)
		for i = 1, #rules do
			local rule = rules[i]
			local reached = true
			for j = 1, #rule.need do
				if (counts[rule.need[j][1]] or 0) < rule.need[j][2] then
					reached = false
				end
			end
			if reached then
				reject(unit, item, function()
					DisplayTimedTextToPlayer(owner, 0, 0, 5.00, rule.message)
				end)
				return false
			end
		end
		return true
	end

	local function checkHeroClass(unit, item)
		local entry = heroOnlyItems()[GetItemTypeId(item)]
		if entry == nil or GetUnitTypeId(unit) == PET or GetUnitTypeId(unit) == entry.hero then
			return true
		end
		reject(unit, item, function()
			DisplayTextToPlayer(GetOwningPlayer(unit), 0, 0, "This item can only be equipped by " .. GOLD .. entry.heroName)
		end)
		return false
	end

	function Items.isUnique(typeId)
		if unique == nil then
			unique = {}
			for i = 1, #UNIQUE_ITEMS do
				unique[FourCC(UNIQUE_ITEMS[i])] = true
			end
		end
		return unique[typeId] == true
	end

	local function checkUnique(unit, item)
		local owner = GetOwningPlayer(unit)
		if unit ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] or not Items.isUnique(GetItemTypeId(item)) then
			return true
		end
		for i = 0, bj_MAX_INVENTORY - 1 do
			local held = UnitItemInSlot(unit, i)
			if held ~= nil and held ~= item and Items.isUnique(GetItemTypeId(held)) then
				reject(unit, item, function()
					DisplayTextToPlayer(owner, 0, 0, GOLD .. "You can equip only one |cffff8000Unique|r" .. GOLD .. " item.|r")
				end)
				return false
			end
		end
		return true
	end

	local VALIDATORS = {checkBound, checkLevel, checkEquipmentSlots, checkHeroClass, checkUnique}

	local function notify(unit, leaving)
		Stats.refresh(unit, leaving)
		ItemSets.refresh(unit, leaving)
		for i = 1, #changedHandlers do
			SafeCall(changedHandlers[i], unit, leaving)
		end
	end

	local function onPickup(unit)
		local item = GetManipulatedItem()
		if switching[unit] ~= nil then
			return
		end
		-- A charged item fully merged into a stack is already removed here; it still may complete a recipe.
		-- Item rules are for players; a respawned boss keeps the items Boss gives it.
		if UnitHasItem(unit, item) and GetPlayerController(GetOwningPlayer(unit)) == MAP_CONTROL_USER then
			for i = 1, #VALIDATORS do
				if not VALIDATORS[i](unit, item) then
					return
				end
			end
		end
		Craft.run(unit)
		GoldCoin_OnPickup(unit, item)
		notify(unit)
	end

	local function onDrop(unit)
		local item = GetManipulatedItem()
		if switching[unit] ~= nil or rejecting[item] then
			return
		end
		notify(unit, item)
	end

	-- FullInventory stores an item straight into a closed bag without a pickup event; it asks here first.
	function Items.admitsToBag(unit, item)
		if GetPlayerController(GetOwningPlayer(unit)) ~= MAP_CONTROL_USER then
			return true
		end
		if boundToOther(unit, item) then
			boundText(unit, item)
			return false
		end
		if GetHeroLevel(unit) < requiredLevel(item) then
			showRequiredLevel(unit, item)
			return false
		end
		return true
	end

	-- handler(unit, leaving): on a drop the leaving item is still in its slot.
	function Items.onChanged(handler)
		assert(type(handler) == "function", "Items.onChanged: handler must be a function")
		changedHandlers[#changedHandlers + 1] = handler
	end

	function Items.bind(item, owner)
		if item == nil or owner == nil then
			return
		end
		if boundTo[item] == nil then
			boundItems[#boundItems + 1] = item
		end
		boundTo[item] = owner
	end

	function Items.ownerOf(item)
		if item == nil then
			return nil
		end
		return boundTo[item]
	end

	-- Charges of a bound item never move into an item another player could keep: a load restores them from the code.
	function Items.mayStack(player, held, incoming)
		local owner = boundTo[incoming]
		if owner == nil then
			return true
		end
		return owner == player and (boundTo[held] == nil or boundTo[held] == owner)
	end

	function Items.stacked(held, incoming)
		if boundTo[held] == nil and boundTo[incoming] ~= nil then
			Items.bind(held, boundTo[incoming])
		end
	end

	function Items.boundTo(player)
		local list = {}
		for i = 1, #boundItems do
			local item = boundItems[i]
			if boundTo[item] == player and GetItemTypeId(item) ~= 0 then
				list[#list + 1] = item
			end
		end
		return list
	end

	-- A removed item reads as type 0; holding it in boundItems keeps its handle id from being recycled meanwhile.
	function Items.forgetRemoved()
		local kept = 0
		for i = 1, #boundItems do
			local item = boundItems[i]
			if GetItemTypeId(item) ~= 0 then
				kept = kept + 1
				boundItems[kept] = item
			else
				boundTo[item] = nil
			end
		end
		for i = #boundItems, kept + 1, -1 do
			boundItems[i] = nil
		end
		return kept
	end

	-- The Bag library drops and re-adds every item on a switch; only the derived item stats follow the open bag.
	function Items.whileSwitchingBags(unit, fn)
		switching[unit] = (switching[unit] or 0) + 1
		local ok, err = pcall(fn)
		switching[unit] = switching[unit] - 1
		if switching[unit] == 0 then
			switching[unit] = nil
		end
		if not ok then
			error(err, 0)
		end
		if switching[unit] == nil then
			notify(unit)
		end
	end

	function Items.switchingBags(unit)
		return switching[unit] ~= nil
	end

	-- Call after a unit becomes (or stops being) the player's hero, so its set bonuses follow.
	function Items.refresh(unit)
		notify(unit)
	end

	function Items.init()
		TimerStart(CreateTimer(), SWEEP_PERIOD, true, Items.forgetRemoved)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_PICKUP_ITEM, onPickup)
	Events.onUnit(EVENT_PLAYER_UNIT_DROP_ITEM, onDrop)
	Events.onUnit(EVENT_PLAYER_UNIT_SELL_ITEM, function()
		Items.bind(GetSoldItem(), GetOwningPlayer(GetBuyingUnit()))
	end)
end

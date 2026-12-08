ItemSets = {}

do
	-- tiers[n] (one ability or a list) and stats[n] (Stats values) are granted from n distinct pieces up (cumulative);
	-- buffs[n] is the tooltip aura's buff at tooltip level n.
	local SETS = {
		{name = "Bandit", tooltip = "A04Z", buffs = {"B01I", "B01K", "B01J"}, items = {"I027", "I028", "I026"}, tiers = {[2] = "A03K", [3] = "A03L"}},
		{name = "Sage", tooltip = "A02G", buffs = {"B01L", "B01M", "B01N"}, items = {"I02M", "I02N", "I02O"},
			tiers = {[2] = "A045", [3] = "A044"}, stats = {[2] = {spellPower = 0.02}}},
		{name = "Warlord", tooltip = "A054", buffs = {"B01H", "B01P", "B01O"}, items = {"I01E", "I02B", "I021"}, tiers = {[2] = "A03T", [3] = "A03R"}},
		{name = "Huntress", tooltip = "A058", buffs = {"B01Q", "B01R", "B01S"}, items = {"I01Q", "I024", "I01R"}, tiers = {[2] = "A03J", [3] = "A05C"}},
		{name = "Frostbound", tooltip = "A06V", buffs = {"B01T", "B01U", "B01V"}, items = {"I03N", "I03O", "I03P"},
			tiers = {[2] = {"A06M", "A06N"}, [3] = {"A06O", "A06P"}}},
		{name = "Askara's", tooltip = "A06W", buffs = {"B01W", "B01X", "B01Y"}, items = {"I03Q", "I03R", "I03S"},
			tiers = {[2] = {"A06Q"}}, stats = {[2] = {spellPower = 0.05}, [3] = {spellPower = 0.04, healPower = 0.04}}},
		{name = "Packleader's", tooltip = "A06X", buffs = {"B01Z", "B020", "B021"}, items = {"I03T", "I03U", "I03V"},
			tiers = {[2] = {"A06R", "A06S"}, [3] = {"A06T", "A06U"}}},
		{name = "Gravewatch Bulwark", tooltip = "A5IR", buffs = {"B5I0", "B5I1", "B5I2"}, items = {"I510", "I511", "I512"},
			tiers = {[2] = {"A5IG", "A5IH"}, [3] = {"A5II", "A5IJ"}}, stats = {[3] = {parry = 0.05}}},
		{name = "Mourning Weave", tooltip = "A5IS", buffs = {"B5I3", "B5I4", "B5I5"}, items = {"I513", "I514", "I515"},
			tiers = {[3] = {"A5IL", "A5IM"}}, stats = {[2] = {spellPower = 0.05, healPower = 0.05}}},
		{name = "Ghoulhide", tooltip = "A5IT", buffs = {"B5I6", "B5I7", "B5I8"}, items = {"I516", "I517", "I518"},
			tiers = {[2] = {"A5IN"}, [3] = {"A5IP", "A5IQ"}}, stats = {[2] = {critDamage = 0.25}}},
		{name = "Roadwarden", tooltip = "A599", buffs = {"B590", "B591", "B592"}, items = {"I588", "I58D", "I590"},
			tiers = {[2] = {"A590", "A591"}, [3] = {"A592", "A593"}}},
		{name = "Exile's", tooltip = "A59A", buffs = {"B593", "B594", "B595"}, items = {"I58A", "I58B", "I591"},
			tiers = {[2] = {"A594"}}, stats = {[2] = {healPower = 0.04}, [3] = {spellPower = 0.03, healPower = 0.03}}},
		-- A598 is +8: item move speed bonuses take the highest, so it adds 3 over the Softsteps' 5.
		{name = "Highwayman's", tooltip = "A59B", buffs = {"B596", "B597", "B598"}, items = {"I589", "I58C", "I592"},
			tiers = {[2] = {"A595", "A596"}, [3] = {"A597", "A598"}}},
	}

	ItemSets.ROWS = SETS

	local sets = {}
	local bonuses = {}
	local granted = {}

	local function compile()
		local itemOwner, tooltipOwner, isBonus = {}, {}, {}
		for i = 1, #SETS do
			local row = SETS[i]
			if #row.buffs ~= #row.items then
				error("ItemSets: " .. row.name .. " needs one buff per piece count", 2)
			end
			if tooltipOwner[row.tooltip] ~= nil then
				error("ItemSets: tooltip " .. row.tooltip .. " used by " .. tooltipOwner[row.tooltip] .. " and " .. row.name, 2)
			end
			tooltipOwner[row.tooltip] = row.name
			local set = {name = row.name, tooltip = FourCC(row.tooltip), buffs = {}, items = {}, tiers = {}, stats = {}}
			for j = 1, #row.items do
				local code = row.items[j]
				if itemOwner[code] ~= nil then
					error("ItemSets: " .. code .. " is in " .. itemOwner[code] .. " and " .. row.name, 2)
				end
				itemOwner[code] = row.name
				set.items[j] = FourCC(code)
				set.buffs[j] = FourCC(row.buffs[j])
			end
			local tierCount = 0
			for pieces = 1, #row.items do
				local codes = row.tiers[pieces]
				if type(codes) == "string" then
					codes = {codes}
				end
				if codes ~= nil then
					tierCount = tierCount + 1
					for k = 1, #codes do
						local id = FourCC(codes[k])
						set.tiers[#set.tiers + 1] = {pieces = pieces, ability = id}
						if not isBonus[id] then
							isBonus[id] = true
							bonuses[#bonuses + 1] = id
						end
					end
				end
				local stats = (row.stats or {})[pieces]
				if stats ~= nil then
					tierCount = tierCount + 1
					for stat, value in pairs(stats) do
						if not Stats.isStat(stat) or type(value) ~= "number" then
							error("ItemSets: " .. row.name .. " has a bad stat " .. tostring(stat), 2)
						end
					end
					set.stats[#set.stats + 1] = {pieces = pieces, values = stats}
				end
			end
			for _ in pairs(row.tiers) do
				tierCount = tierCount - 1
			end
			for _ in pairs(row.stats or {}) do
				tierCount = tierCount - 1
			end
			if tierCount ~= 0 then
				error("ItemSets: " .. row.name .. " has a tier above its piece count", 2)
			end
			sets[i] = set
		end
	end
	compile()

	local function isHero(unit)
		return unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function heldTypes(unit, leaving)
		local held = {}
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and item ~= leaving then
				held[GetItemTypeId(item)] = true
			end
		end
		return held
	end

	local function setTooltip(unit, state, set, level)
		local current = state.tooltips[set.tooltip] or 0
		if level == current then
			return
		end
		-- The old level's aura buff lingers after a level change unless removed.
		if current > 0 then
			UnitRemoveAbility(unit, set.buffs[current])
		end
		if level == 0 then
			UnitRemoveAbility(unit, set.tooltip)
			state.tooltips[set.tooltip] = nil
			return
		end
		if current == 0 then
			UnitAddAbility(unit, set.tooltip)
		end
		SetUnitAbilityLevel(unit, set.tooltip, level)
		state.tooltips[set.tooltip] = level
	end

	function ItemSets.pieces(unit, leaving)
		local counts = {}
		local held = isHero(unit) and heldTypes(unit, leaving) or {}
		for i = 1, #sets do
			local set = sets[i]
			local pieces = 0
			for j = 1, #set.items do
				if held[set.items[j]] then
					pieces = pieces + 1
				end
			end
			counts[set.name] = pieces
		end
		return counts
	end

	-- Only the player's hero counts; any other unit loses what it was granted.
	function ItemSets.refresh(unit, leaving)
		local state = granted[unit]
		if state == nil then
			if not isHero(unit) then
				return
			end
			state = {abilities = {}, tooltips = {}}
			granted[unit] = state
		end
		local counts = ItemSets.pieces(unit, leaving)
		local wanted = {}
		for i = 1, #sets do
			local set = sets[i]
			local pieces = counts[set.name]
			setTooltip(unit, state, set, pieces)
			for j = 1, #set.tiers do
				if pieces >= set.tiers[j].pieces then
					wanted[set.tiers[j].ability] = true
				end
			end
		end
		local retry = false
		for i = 1, #bonuses do
			local id = bonuses[i]
			if wanted[id] and not state.abilities[id] then
				-- Fails while an item gives the same ability; a leaving item takes it away right after this event.
				if UnitAddAbility(unit, id) then
					state.abilities[id] = true
				elseif leaving ~= nil then
					retry = true
				end
			elseif not wanted[id] and state.abilities[id] then
				UnitRemoveAbility(unit, id)
				state.abilities[id] = nil
			end
		end
		if next(state.abilities) == nil and next(state.tooltips) == nil then
			granted[unit] = nil
		end
		if retry then
			local timer = CreateTimer()
			TimerStart(timer, 0.0, false, function()
				DestroyTimer(timer)
				ItemSets.refresh(unit)
			end)
		end
	end

	-- Stats values of the set tiers, read by Stats on every recompute.
	function ItemSets.addStats(unit, totals, leaving)
		local counts = ItemSets.pieces(unit, leaving)
		for i = 1, #sets do
			local set = sets[i]
			for j = 1, #set.stats do
				if counts[set.name] >= set.stats[j].pieces then
					for stat, value in pairs(set.stats[j].values) do
						totals[stat] = totals[stat] + value
					end
				end
			end
		end
	end

	Stats.addSource(ItemSets.addStats)

	function ItemSets.init()
		for i = 1, #sets do
			for p = 0, bj_MAX_PLAYER_SLOTS - 1 do
				SetPlayerAbilityAvailable(Player(p), sets[i].tooltip, false)
			end
		end
		OnUnitDeindex(function()
			granted[GetIndexedUnit()] = nil
		end)
	end
end

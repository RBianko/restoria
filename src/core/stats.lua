Stats = {
	-- Mirrors StrAttackBonus in map/war3mapMisc.txt; natives cannot read gameplay constants.
	PRIMARY_ATTRIBUTE_DAMAGE = 0.5,
}

do
	local STATS = {
		"spellPower", "healPower", "critChance", "critDamage", "spellCritChance", "spellCritDamage", "castingSpeed", "dodge", "parry",
		"blockChance", "blockAmount",
	}
	local isStat = {}
	for i = 1, #STATS do
		isStat[STATS[i]] = true
	end

	local itemStats = {}
	local sources = {}
	local liveSources = {}
	local live = {}
	local cache = {}

	-- ABILITY_ILF_ATTACK_BONUS reads the first data field of any ability, so only Item Damage Bonus based ones (AItg family) count.
	local attackBonusAbilities = {
		"AItg", "AIth", "AIti", "AItj", "AItk", "AItl", "AItn", "AItc", "AItf", "AIt6", "AIt9", "AItx",
		"A01V", "A02K", "A02V", "A02W", "A03J", "A03K", "A05K", "A05V", "A06C", "A06K", "A06R", "A079",
		"A5I9", "A5IA", "A5IN", "A595", "A3U2", "A3V0", "A3V1", "A3V2",
	}
	local isAttackBonus = nil

	local function attackBonusSet()
		if isAttackBonus == nil then
			isAttackBonus = {}
			for i = 1, #attackBonusAbilities do
				isAttackBonus[FourCC(attackBonusAbilities[i])] = true
			end
		end
		return isAttackBonus
	end

	local function isHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function compute(unit, leaving)
		local totals = {}
		for i = 1, #STATS do
			totals[STATS[i]] = 0.0
		end
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			local values = item ~= nil and item ~= leaving and itemStats[GetItemTypeId(item)] or nil
			if values ~= nil then
				for stat, value in pairs(values) do
					totals[stat] = totals[stat] + value
				end
			end
		end
		for i = 1, #sources do
			sources[i](unit, totals, leaving)
		end
		return totals
	end

	function Stats.define(itemCode, values)
		local id = FourCC(itemCode)
		if itemStats[id] ~= nil then
			error("Stats.define: " .. itemCode .. " defined twice", 2)
		end
		for stat in pairs(values) do
			if not isStat[stat] then
				error("Stats.define: unknown stat " .. tostring(stat) .. " for " .. itemCode, 2)
			end
		end
		itemStats[id] = values
	end

	function Stats.isStat(stat)
		return isStat[stat] == true
	end

	-- opts.live: the source runs on every read and is never cached (skill levels, attributes); it must not read Stats itself.
	function Stats.addSource(source, opts)
		assert(type(source) == "function", "Stats.addSource: source must be a function")
		if opts ~= nil and opts.live then
			liveSources[#liveSources + 1] = source
		else
			sources[#sources + 1] = source
		end
	end

	-- The drop event fires while the item is still in its slot, so the dispatcher passes it as leaving.
	function Stats.refresh(unit, leaving)
		cache[unit] = compute(unit, leaving)
	end

	-- Only the player's hero has these stats; pets and other units read 0.
	function Stats.get(unit, stat)
		if not isStat[stat] then
			error("Stats.get: unknown stat " .. tostring(stat), 2)
		end
		if not isHero(unit) then
			return 0.0
		end
		local totals = cache[unit]
		if totals == nil then
			totals = compute(unit, nil)
			cache[unit] = totals
		end
		if #liveSources == 0 then
			return totals[stat]
		end
		for i = 1, #STATS do
			live[STATS[i]] = 0.0
		end
		for i = 1, #liveSources do
			liveSources[i](unit, live, nil)
		end
		return totals[stat] + live[stat]
	end

	function Stats.init()
		OnUnitDeindex(function()
			cache[GetIndexedUnit()] = nil
		end)
	end

	function Stats.primaryAttributeDamage(unit)
		if not IsUnitType(unit, UNIT_TYPE_HERO) then
			return 0.0
		end
		local primary = BlzGetUnitIntegerField(unit, UNIT_IF_PRIMARY_ATTRIBUTE)
		local value = 0
		if primary == 1 then
			value = GetHeroStr(unit, true)
		elseif primary == 2 then
			value = GetHeroInt(unit, true)
		elseif primary == 3 then
			value = GetHeroAgi(unit, true)
		end
		return value * Stats.PRIMARY_ATTRIBUTE_DAMAGE
	end

	function Stats.attackBonus(unit)
		local known = attackBonusSet()
		local bonus = 0
		local i = 0
		while true do
			local ability = BlzGetUnitAbilityByIndex(unit, i)
			if ability == nil then
				break
			end
			local id = BlzGetAbilityId(ability)
			if known[id] then
				local level = GetUnitAbilityLevel(unit, id)
				if level > 0 then
					bonus = bonus + BlzGetAbilityIntegerLevelField(ability, ABILITY_ILF_ATTACK_BONUS, level - 1)
				end
			end
			i = i + 1
		end
		return bonus
	end

	-- BlzGetUnitBaseDamage already includes the primary attribute bonus (verified in game).
	function Stats.attackDamage(unit)
		local dice = BlzGetUnitDiceNumber(unit, 0)
		local sides = BlzGetUnitDiceSides(unit, 0)
		return BlzGetUnitBaseDamage(unit, 0) + dice * (sides + 1) / 2.0 + Stats.attackBonus(unit)
	end
end

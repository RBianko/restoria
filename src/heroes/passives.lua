HeroPassives = {
	TICK = 1.00,
	BLOCK_CHANCE = 25,
	BLOCK_MINIMUM = 3.00,
}

do
	local SPIRIT_OF_STRUGGLE = {0.08, 0.10, 0.12, 0.14, 0.16}
	local DRUID_BLOCK = {5.0, 7.5, 10.0, 12.5, 15.0}

	function HeroPassives.spiritBonus(level, baseStr)
		return math.floor(SPIRIT_OF_STRUGGLE[level] * baseStr + 0.5)
	end

	function HeroPassives.steelArmor(level, str)
		return level + HeroPassives.steelArmorFromStr(str)
	end

	function HeroPassives.steelArmorFromStr(str)
		return 0.04 * str
	end

	function HeroPassives.courage(level, str)
		return math.floor(level + 1 + 0.02 * str + 0.5)
	end

	function HeroPassives.druidBlock(level, str)
		return DRUID_BLOCK[level] + 0.10 * str
	end

	function HeroPassives.blocked(amount, block, minimum)
		if amount <= minimum then
			return amount
		end
		return math.max(amount - block, minimum)
	end

	-- In this order: Spirit of Struggle changes STR, the others (and Steel Armor after them) read it. Base STR keeps the bonus from feeding itself.
	local FIELDS = {
		{code = "A01E", field = "Istr", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.spiritBonus(level, GetHeroStr(hero, false))
		end},

		{code = "A00Q", field = "Roa2", int = true, value = function(hero, level)
			return HeroPassives.courage(level, GetHeroStr(hero, true))
		end},
	}
	for i = 1, #FIELDS do
		FIELDS[i].id = FourCC(FIELDS[i].code)
	end
	local DRUID_ARMOUR = FourCC("A01B")
	local STEEL_ARMOR = FourCC("A008")

	local applied = {}

	-- A stat bonus takes a new field value only when the ability level changes, so step away and back.
	local function reapply(hero, id, level)
		local other = level < 5 and level + 1 or level - 1
		SetUnitAbilityLevel(hero, id, other)
		SetUnitAbilityLevel(hero, id, level)
	end

	-- Steel Armor's aura reads its object data (the flat part, level), never a per-unit field, so the STR part goes into
	-- the unit's base defense; only the part added here is ever taken back.
	local function refreshSteelArmor(hero, state)
		local level = GetUnitAbilityLevel(hero, STEEL_ARMOR)
		local bonus = level > 0 and HeroPassives.steelArmorFromStr(GetHeroStr(hero, true)) or 0.00
		local old = state.steelArmor or 0.00
		if bonus ~= old then
			BlzSetUnitRealField(hero, UNIT_RF_DEFENSE, BlzGetUnitRealField(hero, UNIT_RF_DEFENSE) - old + bonus)
			state.steelArmor = bonus
		end
	end

	function HeroPassives.refresh(hero)
		if hero == nil or GetUnitTypeId(hero) == 0 then
			return
		end
		local state = applied[hero]
		if state == nil then
			state = {}
			applied[hero] = state
		end
		for i = 1, #FIELDS do
			local row = FIELDS[i]
			local level = GetUnitAbilityLevel(hero, row.id)
			if level > 0 then
				local value = row.value(hero, level)
				local last = state[row.code]
				if last == nil or last.level ~= level or last.value ~= value then

					local ability = BlzGetUnitAbility(hero, row.id)
					if row.int then
						BlzSetAbilityIntegerLevelField(ability, row.handle, level - 1, value)
					else
						BlzSetAbilityRealLevelField(ability, row.handle, level - 1, value)
					end
					if row.reapply then
						reapply(hero, row.id, level)
					end

					state[row.code] = {level = level, value = value}
				end
			end
		end
		refreshSteelArmor(hero, state)
	end

	local function onBeforeDamage(event)
		if not event.isAttack or event.target == nil then
			return
		end
		local level = GetUnitAbilityLevel(event.target, DRUID_ARMOUR)
		if level == 0 or GetRandomInt(1, 100) > HeroPassives.BLOCK_CHANCE then
			return
		end
		event.amount = HeroPassives.blocked(event.amount, HeroPassives.druidBlock(level, GetHeroStr(event.target, true)), HeroPassives.BLOCK_MINIMUM)
	end

	local function refreshHeroes()
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and UnitAlive(hero) then
				HeroPassives.refresh(hero)
			end
		end
	end

	function HeroPassives.init()
		for i = 1, #FIELDS do
			local row = FIELDS[i]
			if row.int then
				row.handle = ConvertAbilityIntegerLevelField(FourCC(row.field))
			else
				row.handle = ConvertAbilityRealLevelField(FourCC(row.field))
			end
		end
		Damage.onBefore(onBeforeDamage)
		Items.onChanged(HeroPassives.refresh)
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, HeroPassives.refresh)
		OnUnitDeindex(function()
			applied[GetIndexedUnit()] = nil
		end)
		TimerStart(CreateTimer(), HeroPassives.TICK, true, refreshHeroes)
	end
end

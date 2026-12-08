HeroPassives = {
	TICK = 1.00,
	DRUID_BLOCK_CHANCE = 0.25,
	RAGE_CRIT_CHANCE = 0.20,
	RAGE_CRIT_DAMAGE = 0.25,
	STEEL_ARMOR_PARRY = 0.01,
	MAGIC_CASTING_SPEED = 0.03,
}

do
	local SPIRIT_OF_STRUGGLE = {0.08, 0.10, 0.12, 0.14, 0.16}
	local DRUID_BLOCK = {5.0, 7.5, 10.0, 12.5, 15.0}
	local BRAND_OF_LIGHT = {0.04, 0.05, 0.06, 0.07, 0.08}

	function HeroPassives.spiritBonus(level, baseStr)
		return math.floor(SPIRIT_OF_STRUGGLE[level] * baseStr + 0.5)
	end

	function HeroPassives.brandBonus(level, base)
		return math.floor(BRAND_OF_LIGHT[level] * base + 0.5)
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

	-- Druid Armour A01B: block chance and amount.
	function HeroPassives.druidArmour(level, str)
		if level <= 0 then
			return 0.00, 0.00
		end
		return HeroPassives.DRUID_BLOCK_CHANCE, HeroPassives.druidBlock(level, str)
	end

	-- Rage Strike A012: x1.5 / 1.75 / 2 / 2.25 / 2.5 at 20 %, as the engine crit it replaced.
	function HeroPassives.rageStrike(level)
		if level <= 0 then
			return 0.00, 0.00
		end
		return HeroPassives.RAGE_CRIT_CHANCE, HeroPassives.RAGE_CRIT_DAMAGE * (level - 1)
	end

	function HeroPassives.steelArmorParry(level)
		return HeroPassives.STEEL_ARMOR_PARRY * level
	end

	-- Bulwark replaces Steel Armor on promotion: only one of them ever gives Parry.
	function HeroPassives.armorParry(steelLevel, bulwarkLevel)
		if bulwarkLevel > 0 then
			return Defender.bulwarkParry(bulwarkLevel)
		end
		return HeroPassives.steelArmorParry(steelLevel)
	end

	function HeroPassives.magicCastingSpeed(level)
		return HeroPassives.MAGIC_CASTING_SPEED * level
	end

	-- In this order: Spirit of Struggle and Brand of Light change stats, the others (and Steel Armor after them) read them. Base stats keep a bonus from feeding itself.
	local FIELDS = {
		{code = "A01E", field = "Istr", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.spiritBonus(level, GetHeroStr(hero, false))
		end},
		{code = "A2L3", field = "Istr", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.brandBonus(level, GetHeroStr(hero, false))
		end},
		{code = "A2L3", field = "Iint", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.brandBonus(level, GetHeroInt(hero, false))
		end},

		{code = "A00Q", field = "Roa2", int = true, value = function(hero, level)
			return HeroPassives.courage(level, GetHeroStr(hero, true))
		end},
	}
	for i = 1, #FIELDS do
		FIELDS[i].id = FourCC(FIELDS[i].code)
	end
	local DRUID_ARMOUR = FourCC("A01B")
	local RAGE_STRIKE = FourCC("A012")
	local STEEL_ARMOR = FourCC("A008")
	local BULWARK = FourCC("A2D1")
	local REGENERATION_OF_MAGIC = FourCC("A018")

	local applied = {}

	-- A stat bonus takes a new field value only when the ability level changes, so step away and back.
	local function reapply(hero, id, level)
		local other = level < 5 and level + 1 or level - 1
		SetUnitAbilityLevel(hero, id, other)
		SetUnitAbilityLevel(hero, id, level)
	end

	-- Steel Armor's aura reads its object data (the flat part, level), never a per-unit field, so the STR part goes into
	-- the unit's base defense as a tracked delta.
	local function refreshSteelArmor(hero)
		local level = GetUnitAbilityLevel(hero, STEEL_ARMOR)
		local bonus = level > 0 and HeroPassives.steelArmorFromStr(GetHeroStr(hero, true)) or 0.00
		UnitDeltas.set(hero, "A008", "armor", bonus)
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
				local key = row.code .. row.field
				local last = state[key]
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

					state[key] = {level = level, value = value}
				end
			end
		end
		refreshSteelArmor(hero)
		Defender.refreshBulwark(hero)
		Fallen.refresh(hero)
		SoulWarden.refresh(hero)
	end

	local function druidArmourStats(unit, totals)
		local level = GetUnitAbilityLevel(unit, DRUID_ARMOUR)
		if level == 0 then
			return
		end
		local chance, amount = HeroPassives.druidArmour(level, GetHeroStr(unit, true))
		totals.blockChance = totals.blockChance + chance
		totals.blockAmount = totals.blockAmount + amount
	end

	local function rageStrikeStats(unit, totals)
		local chance, damage = HeroPassives.rageStrike(GetUnitAbilityLevel(unit, RAGE_STRIKE))
		totals.critChance = totals.critChance + chance
		totals.critDamage = totals.critDamage + damage
	end

	local function armorParryStats(unit, totals)
		totals.parry = totals.parry + HeroPassives.armorParry(GetUnitAbilityLevel(unit, STEEL_ARMOR), GetUnitAbilityLevel(unit, BULWARK))
	end

	local function magicRegenStats(unit, totals)
		totals.castingSpeed = totals.castingSpeed + HeroPassives.magicCastingSpeed(GetUnitAbilityLevel(unit, REGENERATION_OF_MAGIC))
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
		Stats.addSource(rageStrikeStats, {live = true})
		Stats.addSource(druidArmourStats, {live = true})
		Stats.addSource(armorParryStats, {live = true})
		Stats.addSource(magicRegenStats, {live = true})
		Items.onChanged(HeroPassives.refresh)
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, HeroPassives.refresh)
		OnUnitDeindex(function()
			applied[GetIndexedUnit()] = nil
		end)
		TimerStart(CreateTimer(), HeroPassives.TICK, true, refreshHeroes)
	end
end

Stats = {
	-- Mirrors StrAttackBonus in map/war3mapMisc.txt; natives cannot read gameplay constants.
	PRIMARY_ATTRIBUTE_DAMAGE = 0.5,
}

do
	local ydhtKeys = {
		spellPower = 0x7A49924C,
		healPower = 0x8AD50ED0,
	}

	-- ABILITY_ILF_ATTACK_BONUS reads the first data field of any ability, so only Item Damage Bonus based ones (AItg family) count.
	local attackBonusAbilities = {
		"AItg", "AIth", "AIti", "AItj", "AItk", "AItl", "AItn", "AItc", "AItf", "AIt6", "AIt9", "AItx",
		"A01V", "A02K", "A02V", "A02W", "A03J", "A03K", "A04O", "A04S", "A05K",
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

	function Stats.get(unit, stat)
		local key = ydhtKeys[stat]
		if key == nil then
			error("Stats.get: unknown stat " .. tostring(stat), 2)
		end
		return LoadReal(YDHT, GetHandleId(unit), key)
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

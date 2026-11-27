PRIMARY_ATTRIBUTE_DAMAGE = 0.5

function UnitPrimaryAttributeDamage(u)
	if not IsUnitType(u, UNIT_TYPE_HERO) then return 0.0 end
	local primary = BlzGetUnitIntegerField(u, UNIT_IF_PRIMARY_ATTRIBUTE)
	local value = 0
	if primary == 1 then value = GetHeroStr(u, true)
	elseif primary == 2 then value = GetHeroInt(u, true)
	elseif primary == 3 then value = GetHeroAgi(u, true) end
	return value * PRIMARY_ATTRIBUTE_DAMAGE
end

function UnitBonusAttackDamage(u)
	local bonus = 0
	local i = 0
	while true do
		local ability = BlzGetUnitAbilityByIndex(u, i)
		if ability == nil then break end
		local level = GetUnitAbilityLevel(u, BlzGetAbilityId(ability))
		if level > 0 then
			bonus = bonus + BlzGetAbilityIntegerLevelField(ability, ABILITY_ILF_ATTACK_BONUS, level - 1)
		end
		i = i + 1
	end
	return bonus
end

function UnitAverageAttackDamage(u)
	return BlzGetUnitBaseDamage(u, 0) + BlzGetUnitDiceNumber(u, 0) * (BlzGetUnitDiceSides(u, 0) + 1) / 2.0 + UnitPrimaryAttributeDamage(u) + UnitBonusAttackDamage(u)
end


Spells.register("A001", function(caster, target, level)
	local base = GetHeroInt(caster, true) + 10.00 * level
	Damage.deal(caster, target, base * (Stats.get(caster, "spellPower") + 1.00), Damage.ELEMENTAL)
end)

Spells.register("A000", function(caster, target, level)
	Heal.apply(caster, target, GetHeroInt(caster, true) + 10.00 * level)
end)

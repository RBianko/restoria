Spells.register("A00T", function(caster, target, level)
	local base = GetHeroInt(caster, true) * (0.50 + 0.50 * level) + 50.00 + 50.00 * level
	Damage.deal(caster, target, base * (Stats.get(caster, "spellPower") + 1.00), Damage.ELEMENTAL)
end)

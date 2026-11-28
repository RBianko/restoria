Spells.register("A01K", function(caster, target, level)
	Heal.apply(caster, caster, 50.00 + 25.00 * level)
end)

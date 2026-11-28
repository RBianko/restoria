-- Holy Light base: the engine also lets enemy undead be targeted; the spell only heals, so they are left alone.
Spells.register("A016", function(caster, target, level)
	if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
		return
	end
	Heal.apply(caster, target, 75.00 + 25.00 * level)
end)

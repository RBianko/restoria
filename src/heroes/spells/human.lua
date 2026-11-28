Spells.register("A005", function(caster, target)
	Damage.deal(caster, target, BlzGetUnitArmor(caster) * 10, Damage.PHYSICAL)
end)

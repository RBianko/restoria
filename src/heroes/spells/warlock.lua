-- Death Coil object data deals half its 150/200/250 to living targets; the trigger adds the other half the tooltip promises.
Spells.register("A01K", function(caster, target, level)
	local amount = 50.00 + 25.00 * level
	if target ~= nil and target ~= caster and IsUnitEnemy(target, GetOwningPlayer(caster)) then
		Damage.deal(caster, target, amount, Damage.ELEMENTAL)
	end
	Heal.apply(caster, caster, amount)
end)

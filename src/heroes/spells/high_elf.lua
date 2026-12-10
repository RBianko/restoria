do
	local BOLT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local HEAL = "Abilities\\Spells\\Orc\\HealingWave\\HealingWaveTarget.mdl"

	Spells.register("A001", function(caster, target, level)
		local base = 0.45 * GetHeroInt(caster, true) + level
		DestroyEffect(AddSpecialEffectTarget(BOLT, target, "origin"))
		Damage.deal(caster, target, base * (Stats.get(caster, "spellPower") + 1.00), Damage.ELEMENTAL)
	end, {castTime = 1.00, label = "Magic Strike", filler = true})

	Spells.register("A000", function(caster, target, level)
		DestroyEffect(AddSpecialEffectTarget(HEAL, target, "origin"))
		Heal.apply(caster, target, 0.45 * GetHeroInt(caster, true) + level)
	end, {castTime = 1.00, label = "Weak Healing", filler = true})
end

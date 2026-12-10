Spells.register("A01S", function(caster, target, level)
	Damage.deal(caster, target, Stats.attackDamage(caster) * (1.75 + 0.25 * level), Damage.PHYSICAL)
end)

-- Missile (800/s) and 0.1 s stun come from the dummy A3E1; a cast under the filler stun lock has neither and hits at once.
Spells.register("A003", function(caster, target, level)
	local stats = GetHeroStr(caster, true) + GetHeroAgi(caster, true) + GetHeroInt(caster, true)
	local damage = stats * (0.40 + 0.02 * level) * (Stats.get(caster, "spellPower") + 1.00)
	if not Cast.takeControl(caster, target) then
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Weapons\\Bolt\\BoltImpact.mdl", target, "origin"))
		Damage.deal(caster, target, damage, Damage.ELEMENTAL)
		return
	end
	local dx = GetUnitX(target) - GetUnitX(caster)
	local dy = GetUnitY(target) - GetUnitY(caster)
	DummyCast.target(caster, "A3E1", level, "thunderbolt", target)
	local hit = CreateTimer()
	TimerStart(hit, SquareRoot(dx * dx + dy * dy) / 800.00, false, function()
		DestroyTimer(hit)
		Damage.deal(caster, target, damage, Damage.ELEMENTAL)
	end)
end, {castTime = 1.00, label = "Nature Strike", filler = true})

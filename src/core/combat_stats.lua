CombatStats = {
	CRIT_BASE = 1.50,
}

do
	function CombatStats.random()
		return GetRandomReal(0.00, 1.00)
	end

	function CombatStats.critPair(kind)
		if kind == Damage.ELEMENTAL or kind == "heal" then
			return "spellCritChance", "spellCritDamage"
		end
		return "critChance", "critDamage"
	end

	-- No roll is made when the chance is 0, so units without the stat never use the random stream.
	function CombatStats.critFactor(chance, bonus, forced, random)
		if forced or (chance > 0 and random() < chance) then
			return CombatStats.CRIT_BASE + bonus
		end
		return nil
	end

	local function crit(source, kind, forced)
		local chanceStat, damageStat = CombatStats.critPair(kind)
		return CombatStats.critFactor(Stats.get(source, chanceStat), Stats.get(source, damageStat), forced, CombatStats.random)
	end

	function CombatStats.install()
		Damage.rules.crit = function(event, forced)
			return crit(event.source, event.kind, forced)
		end
		Heal.rules.crit = function(source)
			return crit(source, "heal", false)
		end
	end
end

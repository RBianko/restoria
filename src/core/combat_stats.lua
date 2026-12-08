CombatStats = {
	CRIT_BASE = 1.50,
	AVOID_CAP = 0.50,
	BLOCK_MINIMUM = 3.00,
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

	-- Scales both chances by one factor so that 1 - (1 - dodge)(1 - parry) is at most the cap.
	function CombatStats.avoidChances(dodge, parry, cap)
		cap = cap or CombatStats.AVOID_CAP
		dodge, parry = math.max(0.00, dodge), math.max(0.00, parry)
		if 1.00 - (1.00 - dodge) * (1.00 - parry) <= cap then
			return dodge, parry
		end
		local sum, product = dodge + parry, dodge * parry
		local k
		if product <= 0 then
			k = cap / sum
		else
			k = (sum - math.sqrt(sum * sum - 4.00 * product * cap)) / (2.00 * product)
		end
		return dodge * k, parry * k
	end

	-- Dodge rolls first, parry only when dodge failed; block runs later, on what is left.
	function CombatStats.avoid(dodge, parry, random)
		dodge, parry = CombatStats.avoidChances(dodge, parry)
		if dodge > 0 and random() < dodge then
			return "dodge"
		end
		if parry > 0 and random() < parry then
			return "parry"
		end
		return nil
	end

	-- A hit of the minimum or less is untouched, a bigger one never drops below it.
	function CombatStats.blocked(amount, block, minimum)
		minimum = minimum or CombatStats.BLOCK_MINIMUM
		if amount <= minimum then
			return amount
		end
		return math.max(amount - block, minimum)
	end

	function CombatStats.blockChance(chance)
		return math.max(0.00, math.min(1.00, chance))
	end

	-- Returns the amount left; not part of the avoidance cap.
	function CombatStats.block(amount, chance, block, random)
		chance = CombatStats.blockChance(chance)
		if chance <= 0 or amount <= 0 or block <= 0 then
			return amount
		end
		if chance < 1.00 and random() >= chance then
			return amount
		end
		return CombatStats.blocked(amount, block)
	end

	local function crit(source, kind, forced)
		local chanceStat, damageStat = CombatStats.critPair(kind)
		return CombatStats.critFactor(Stats.get(source, chanceStat), Stats.get(source, damageStat), forced, CombatStats.random)
	end

	function CombatStats.install()
		Damage.rules.crit = function(event, forced)
			return crit(event.source, event.kind, forced)
		end
		Damage.rules.avoid = function(event)
			return CombatStats.avoid(Stats.get(event.target, "dodge"), Stats.get(event.target, "parry"), CombatStats.random)
		end
		Damage.rules.block = function(event)
			return CombatStats.block(event.amount, Stats.get(event.target, "blockChance"), Stats.get(event.target, "blockAmount"), CombatStats.random)
		end
		Heal.rules.crit = function(source)
			return crit(source, "heal", false)
		end
	end
end

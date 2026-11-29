SkillScaling = {}

do
	local ROWS = {
		{code = "A009", kind = "damage", shape = "nuke", stat = "STR", damage = "physical", flat = {50, 70, 85, 100, 120}, k = {1.15, 1.30, 1.40, 1.45, 1.45}},
		{code = "A01J", kind = "damage", shape = "nuke", stat = "INT", flat = {40, 55, 70, 85, 95}, k = {0.85, 0.95, 1.00, 1.05, 1.05}},
		{code = "A01K", kind = "damage", shape = "drain", stat = "INT", flat = {45, 65, 80, 95, 115}, k = {0.95, 1.05, 1.15, 1.20, 1.20}, selfHeal = 0.5},
		{code = "A01I", kind = "damage", shape = "dot", stat = "INT", flat = {35, 50, 65, 75, 90}, k = {0.75, 0.85, 0.90, 0.95, 1.00}, duration = 3, ticks = 3},
		{code = "A00T", kind = "damage", shape = "nuke", stat = "INT", flat = {35, 50, 65, 80, 90}, k = {0.75, 0.85, 0.90, 0.95, 1.00}},
		{code = "A01H", kind = "damage", shape = "nuke", stat = "INT", flat = {30, 45, 55, 70, 80}, k = {0.65, 0.75, 0.80, 0.85, 0.90}},
		{code = "A00W", kind = "damage", shape = "dot", stat = "INT", flat = {55, 80, 100, 130, 150}, k = {1.20, 1.40, 1.50, 1.55, 1.65}, duration = 5, ticks = 5},
		{code = "A01M", kind = "damage", shape = "dot", stat = "INT", flat = {45, 65, 85, 105, 120}, k = {1.00, 1.15, 1.20, 1.25, 1.30}, duration = 3, ticks = 3},
		{code = "A01G", kind = "damage", shape = "nuke", stat = "INT", flat = {40, 55, 75, 90, 105}, k = {0.90, 1.00, 1.05, 1.10, 1.15}},
		{code = "A01F", kind = "damage", shape = "dot", stat = "AGI", damage = "physical", flat = {45, 65, 85, 105, 120}, k = {1.15, 1.35, 1.45, 1.55, 1.65}, duration = 1.5, ticks = 3},
		{code = "A01N", kind = "damage", shape = "aoe", stat = "AGI", damage = "physical", flat = {20, 25, 35, 40, 50}, k = {0.45, 0.55, 0.60, 0.65, 0.65}, maxTargets = {3, 4, 5, 6, 7}},
		{code = "A01D", kind = "damage", shape = "aoe", stat = "STR", damage = "physical", flat = {35, 50, 70, 80, 100}, k = {0.70, 0.85, 0.85, 0.90, 0.85}},
		{code = "A01C", kind = "damage", shape = "aoe", stat = "INT", flat = {25, 35, 50, 60, 70}, k = {0.55, 0.65, 0.65, 0.70, 0.70}},
		{code = "A05T", kind = "damage", shape = "backstab", stat = "INT", damage = "physical", flat = {40, 55, 75, 90, 105}, k = {0.95, 1.10, 1.15, 1.20, 1.25}},
		{code = "A016", kind = "heal", shape = "heal", stat = "INT", flat = {45, 60, 80, 95, 110}, k = {0.95, 1.10, 1.15, 1.20, 1.25}},
		{code = "A01O", kind = "heal", shape = "chain", stat = "INT", flat = {85, 125, 160, 190, 225}, k = {1.95, 2.15, 2.30, 2.40, 2.45}, targets = 3, growth = 1.2},
		{code = "A00R", kind = "heal", shape = "hot", stat = "INT", flat = {90, 120, 155, 190, 225}, k = {1.90, 2.15, 2.30, 2.40, 2.45}, duration = 7, ticks = 7},
		{code = "A01R", kind = "heal", shape = "hot", stat = "INT", flat = {65, 95, 125, 155, 180}, k = {1.45, 1.65, 1.75, 1.85, 1.95}, duration = 10, ticks = 10},
	}

	local STATS = {STR = true, AGI = true, INT = true}
	local byCode = {}
	for i = 1, #ROWS do
		local row = ROWS[i]
		assert(byCode[row.code] == nil, "SkillScaling: " .. row.code .. " listed twice")
		assert(STATS[row.stat], "SkillScaling: " .. row.code .. " has no stat")
		assert(#row.flat == 5 and #row.k == 5, "SkillScaling: " .. row.code .. " needs 5 levels")
		assert(row.shape ~= "dot" and row.shape ~= "hot" or (row.duration and row.ticks), "SkillScaling: " .. row.code .. " needs duration and ticks")
		byCode[row.code] = row
	end

	SkillScaling.ROWS = ROWS

	function SkillScaling.row(code)
		return byCode[code]
	end

	-- Heals return the base amount: Heal.apply adds heal power itself.
	function SkillScaling.compute(row, level, statValue, spellPower)
		local amount = row.flat[level] + row.k[level] * statValue
		if row.kind == "damage" then
			amount = amount * (1.00 + (spellPower or 0.00))
		end
		return amount
	end

	function SkillScaling.statOf(unit, stat)
		if stat == "STR" then
			return GetHeroStr(unit, true)
		elseif stat == "AGI" then
			return GetHeroAgi(unit, true)
		end
		return GetHeroInt(unit, true)
	end

	function SkillScaling.amount(caster, row, level)
		local power = row.kind == "damage" and Stats.get(caster, "spellPower") or 0.00
		return SkillScaling.compute(row, level, SkillScaling.statOf(caster, row.stat), power)
	end

	-- Shares of a chain heal: each target gets growth times the previous one, all of them sum to the total.
	function SkillScaling.chainShares(total, targets, growth)
		local weights, sum = {}, 0.00
		for i = 1, targets do
			weights[i] = growth ^ (i - 1)
			sum = sum + weights[i]
		end
		for i = 1, targets do
			weights[i] = total * weights[i] / sum
		end
		return weights
	end
end

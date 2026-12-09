SkillScaling = {
	LEVELS = 5,
}

do
	local ROWS = {
		{code = "A009", kind = "damage", shape = "nuke", stat = "STR", damage = "physical", flat = {50, 70, 85, 100, 120}, k = {1.15, 1.30, 1.40, 1.45, 1.45}},
		{code = "A01J", kind = "damage", shape = "nuke", stat = "INT", flat = {20, 30, 35, 45, 50}, k = {0.45, 0.50, 0.50, 0.55, 0.55}, castTime = 1.75, label = "Magic of Darkness", filler = true},
		{code = "A01K", kind = "damage", shape = "drain", stat = "INT", flat = {70, 100, 120, 145, 175}, k = {1.45, 1.60, 1.75, 1.80, 1.80}, selfHeal = 0.5},
		{code = "A01I", kind = "damage", shape = "dot", stat = "INT", flat = {55, 75, 100, 115, 135}, k = {1.15, 1.30, 1.35, 1.45, 1.50}, duration = 3, ticks = 3},
		{code = "A00T", kind = "damage", shape = "nuke", stat = "INT", flat = {25, 35, 45, 55, 60}, k = {0.50, 0.60, 0.60, 0.65, 0.70}, castTime = 1.5, label = "Lightning Strike", filler = true},
		{code = "A01H", kind = "damage", shape = "nuke", stat = "INT", flat = {20, 30, 40, 45, 55}, k = {0.45, 0.50, 0.55, 0.60, 0.60}, castTime = 1.5, label = "Storm Magic", filler = true},
		{code = "A00W", kind = "damage", shape = "dot", stat = "INT", flat = {85, 120, 150, 195, 225}, k = {1.80, 2.10, 2.25, 2.35, 2.50}, duration = 5, ticks = 5},
		{code = "A01M", kind = "damage", shape = "dot", stat = "INT", flat = {105, 145, 190, 235, 265}, k = {2.20, 2.55, 2.65, 2.80, 2.85}, duration = 3, ticks = 3, castTime = 2.0, label = "Fire Magic"},
		{code = "A01G", kind = "damage", shape = "nuke", stat = "INT", flat = {35, 50, 70, 80, 95}, k = {0.80, 0.90, 0.95, 0.95, 1.00}, castTime = 1.5, label = "Ice Magic", filler = true},
		{code = "A01F", kind = "damage", shape = "dot", stat = "AGI", damage = "physical", flat = {70, 100, 130, 160, 180}, k = {1.75, 2.05, 2.20, 2.35, 2.50}, duration = 1.5, ticks = 3},
		{code = "A01N", kind = "damage", shape = "aoe", stat = "AGI", damage = "physical", flat = {30, 40, 55, 60, 75}, k = {0.70, 0.85, 0.90, 1.00, 1.00}, maxTargets = {3, 4, 5, 6, 7}},
		{code = "A01D", kind = "damage", shape = "aoe", stat = "STR", damage = "physical", flat = {35, 50, 70, 80, 100}, k = {0.70, 0.85, 0.85, 0.90, 0.85}},
		{code = "A01C", kind = "damage", shape = "aoe", stat = "INT", flat = {40, 55, 75, 90, 105}, k = {0.85, 1.00, 1.00, 1.05, 1.05}},
		{code = "A05T", kind = "damage", shape = "backstab", stat = "INT", damage = "physical", flat = {60, 85, 115, 135, 160}, k = {1.45, 1.65, 1.75, 1.80, 1.90}},
		{code = "A016", kind = "heal", shape = "heal", stat = "INT", flat = {20, 25, 35, 45, 50}, k = {0.45, 0.50, 0.50, 0.55, 0.55}, castTime = 1.5, label = "Magic of Light", filler = true},
		{code = "A01O", kind = "heal", shape = "chain", stat = "INT", flat = {85, 125, 160, 190, 225}, k = {1.95, 2.15, 2.30, 2.40, 2.45}, targets = 3, growth = 1.2, castTime = 2.0, label = "Stream of Light"},
		{code = "A00R", kind = "heal", shape = "hot", stat = "INT", flat = {90, 120, 155, 190, 225}, k = {1.90, 2.15, 2.30, 2.40, 2.45}, duration = 7, ticks = 7},
		{code = "A01R", kind = "heal", shape = "hot", stat = "INT", flat = {65, 95, 125, 155, 180}, k = {1.45, 1.65, 1.75, 1.85, 1.95}, duration = 10, ticks = 10},
		-- Tier 2: levels 1-2 as designed, 3-5 by the tier-2 curve (a list where level 2 is off the curve).
		{code = "A2R1", tier = 2, kind = "damage", shape = "momentum", stat = "STR", damage = "physical", flat = 40, k = {0.40, 0.45, 0.50, 0.55, 0.60}},
		{code = "A2R2", tier = 2, kind = "damage", shape = "trample", stat = "STR", damage = "physical", flat = 95, k = 0.80,
			armor = {-4, -5, -6, -7, -8}, shred = 6, perStack = 0.10},
		{code = "A2S1", tier = 2, kind = "damage", shape = "flamestrike", stat = "INT", flat = 140, k = 1.20, castTime = 1.5,
			second = {kind = "damage", stat = "INT", flat = 80, k = 0.65}},
		{code = "A2S2", tier = 2, kind = "damage", shape = "burst", stat = "INT", flat = 200, k = 1.65},
		{code = "A2S3", tier = 2, kind = "damage", shape = "nova", stat = "INT", flat = {45, 50, 55, 60, 65}, k = {0.35, 0.35, 0.40, 0.40, 0.40}, castTime = 1.5, label = "Frost Nova", filler = true},
		{code = "A2D3", tier = 2, kind = "damage", shape = "charge", stat = "ARMOR", damage = "physical", flat = 160, k = 3.5},
		{code = "A2D5", tier = 2, kind = "damage", shape = "slam", stat = "ARMOR", damage = "physical", flat = 120, k = 3.0},
		{code = "A2D4", tier = 2, kind = "damage", shape = "retribution", stat = "STR", flat = {15, 17, 19, 21, 23}, k = {0.10, 0.12, 0.14, 0.16, 0.18}},
		{code = "A2P1", tier = 2, kind = "heal", shape = "sanctuary", stat = "INT", flat = {20, 22, 24, 26, 28}, k = {0.20, 0.22, 0.24, 0.26, 0.28}},
		{code = "A2P4", tier = 2, kind = "damage", shape = "holynova", stat = "INT", flat = 80, k = 0.70,
			second = {kind = "heal", stat = "INT", flat = 120, k = 1.00}},
		{code = "A2F1", tier = 2, kind = "damage", shape = "darkstrike", stat = "ATK", damage = "physical", flat = {145, 165, 180, 195, 215}, k = 0.95,
			second = {kind = "heal", stat = "STR", flat = 40, k = {0.40, 0.45, 0.50, 0.55, 0.60}}},
		{code = "A2L1", tier = 2, kind = "damage", shape = "holyshock", stat = "STR", flat = 95, k = 0.80,
			second = {kind = "heal", stat = "INT", flat = 125, k = 1.75}},
		{code = "A2L2", tier = 2, kind = "damage", shape = "seal", stat = "STR", flat = 125, k = 1.05, duration = 6, ticks = 6,
			second = {kind = "heal", stat = "INT", flat = 190, k = 2.60}},
		{code = "A2L3", tier = 2, kind = "heal", shape = "brand", stat = "INT", flat = {30, 35, 40, 45, 50}, k = {0.50, 0.55, 0.60, 0.65, 0.70}},
		{code = "A2L4", tier = 2, levels = 3, kind = "heal", shape = "aegis", stat = "INT", flat = {300, 350, 400}, k = {3.0, 3.1, 3.2}},
		{code = "A2O1", tier = 2, kind = "damage", shape = "siphon", stat = "INT", flat = {145, 160, 180, 195, 210}, k = {1.20, 1.20, 1.25, 1.25, 1.30}, filler = true},
		{code = "A2O2", tier = 2, kind = "damage", shape = "hex", stat = "INT", flat = 275, k = 2.30, duration = 12, ticks = 12},
		{code = "A2O3", tier = 2, kind = "damage", shape = "radiance", stat = "INT", flat = {10, 11, 12, 13, 14}, k = {0.08, 0.09, 0.10, 0.11, 0.12}},
		{code = "A2W2", tier = 2, kind = "damage", shape = "cloud", stat = "INT", flat = {20, 25, 30, 35, 40}, k = {0.20, 0.25, 0.30, 0.35, 0.40}},
		{code = "A2E1", tier = 2, kind = "damage", shape = "chainlightning", stat = "INT", flat = {60, 70, 75, 85, 90}, k = {0.50, 0.55, 0.55, 0.55, 0.55}, castTime = 1.5, filler = true},
		{code = "A2E2", tier = 2, kind = "damage", shape = "earthsplitter", stat = "INT", flat = 170, k = 1.40},
		{code = "A2E3", tier = 2, kind = "damage", shape = "stormshield", stat = "INT", flat = {10, 11, 12, 13, 14}, k = {0.08, 0.09, 0.10, 0.11, 0.12}},
		{code = "A2E4", tier = 2, kind = "damage", shape = "stormtotem", stat = "INT", flat = {20, 22, 24, 26, 28}, k = {0.15, 0.17, 0.19, 0.21, 0.23}},
		{code = "A2U1", tier = 2, kind = "damage", shape = "leap", stat = "S", damage = "physical", flat = 130, k = 1.10},
		{code = "A2U2", tier = 2, kind = "damage", shape = "maul", stat = "S", damage = "physical", flat = 130, k = 1.05},
		{code = "A2K1", tier = 2, kind = "heal", shape = "lifebloom", stat = "INT", flat = 105, k = 0.85,
			second = {kind = "heal", stat = "INT", flat = 50, k = {0.40, 0.45, 0.50, 0.55, 0.60}}},
		{code = "A2K2", tier = 2, levels = 3, kind = "heal", shape = "grove", stat = "INT", flat = {10, 12, 14}, k = {0.10, 0.12, 0.14}, castTime = 2.0,
			second = {kind = "heal", stat = "INT", flat = {150, 150, 150}, k = {1.50, 1.50, 1.50}}},
		{code = "A2K5", tier = 2, kind = "damage", shape = "swarm", stat = "INT", flat = 180, k = 1.50, duration = 6, ticks = 6},
		{code = "A2K3", tier = 2, kind = "damage", shape = "thornbind", stat = "INT", flat = {65, 75, 80, 90, 100}, k = {0.55, 0.60, 0.60, 0.60, 0.65}, castTime = 1.5, filler = true},
		{code = "A2H1", tier = 2, kind = "damage", shape = "ambush", stat = "AGI", damage = "physical", flat = 170, k = 1.00,
			terms = {{stat = "ATK", k = 0.50}}},
		{code = "A2N1", tier = 2, kind = "damage", shape = "piercing", stat = "AGI", damage = "physical", flat = 250, k = 2.05},
		{code = "A2N2", tier = 2, kind = "damage", shape = "fallback", stat = "AGI", damage = "physical", flat = 190, k = 1.55},
		{code = "A2N3", tier = 2, kind = "damage", shape = "hawk", stat = "AGI", damage = "physical", flat = {15, 17, 19, 21, 23}, k = {0.25, 0.27, 0.29, 0.31, 0.33}},
		{code = "A2M1", tier = 2, kind = "damage", shape = "brand", stat = "INT", flat = 50, k = {0.45, 0.50, 0.55, 0.60, 0.65}},
		{code = "A2M2", tier = 2, kind = "damage", shape = "spirit_drain", stat = "INT", flat = 275, k = 2.30},
		-- Ultimates have 3 levels; levels 4-5 repeat level 3 only to keep the row shape.
		{code = "A2O4", tier = 2, kind = "damage", shape = "plague", stat = "INT", flat = {400, 460, 520, 520, 520}, k = {3.0, 3.1, 3.2, 3.2, 3.2}, castTime = 2.0},
		{code = "A2E5", tier = 2, kind = "damage", shape = "maelstrom", stat = "INT", flat = {45, 50, 55, 55, 55}, k = {0.40, 0.45, 0.50, 0.50, 0.50}, castTime = 2.0},
		{code = "A2R4", tier = 2, kind = "damage", shape = "whirlwind", stat = "STR", damage = "physical", flat = {50, 56, 62, 62, 62}, k = {0.45, 0.50, 0.55, 0.55, 0.55}},
		{code = "A2S5", tier = 2, kind = "damage", shape = "meteor", stat = "INT", flat = {450, 510, 570, 570, 570}, k = {3.6, 3.7, 3.8, 3.8, 3.8}, castTime = 2.0},
		{code = "A2N5", tier = 2, kind = "damage", shape = "deadeye", stat = "AGI", flat = {500, 575, 650, 650, 650}, k = {4.0, 4.1, 4.2, 4.2, 4.2}},
	}

	-- S is the higher of STR and AGI (Soul Warden).
	local STATS = {STR = true, AGI = true, INT = true, ATK = true, ARMOR = true, S = true}
	-- Attack damage and armor grow on their own, so their coefficients stay flat over the levels.
	local GROWS_ALONE = {ATK = true, ARMOR = true}
	local KINDS = {damage = true, heal = true}

	local function round5(x)
		return math.floor(x / 5 + 0.5) * 5
	end

	local function round2(x)
		return math.floor(x * 100 + 0.5) / 100
	end

	-- Tier-2 levels after the first: flat +12 % of level 1 each (rounded to 5), k +0.05 each (+0.01 below 0.5).
	function SkillScaling.curveFlat(flat1)
		local out = {}
		for n = 1, SkillScaling.LEVELS do
			out[n] = n == 1 and flat1 or round5(flat1 * (1 + 0.12 * (n - 1)))
		end
		return out
	end

	function SkillScaling.curveK(k1, stat)
		local step = GROWS_ALONE[stat] and 0 or (k1 >= 0.5 and 0.05 or 0.01)
		local out = {}
		for n = 1, SkillScaling.LEVELS do
			out[n] = round2(k1 + step * (n - 1))
		end
		return out
	end

	function SkillScaling.linear(v1, v2)
		local out = {}
		for n = 1, SkillScaling.LEVELS do
			out[n] = v1 + (v2 - v1) * (n - 1)
		end
		return out
	end

	-- A number for flat or k is its level 1 value; the tier-2 curve gives the rest. Ultimates list their 3 levels.
	local function compileSet(set, name, levels)
		if not KINDS[set.kind] then
			error(name .. ": kind must be damage or heal", 3)
		end
		if not STATS[set.stat] then
			error(name .. ": unknown stat " .. tostring(set.stat), 3)
		end
		if type(set.flat) == "number" then
			set.flat = SkillScaling.curveFlat(set.flat)
		end
		if type(set.k) == "number" then
			set.k = SkillScaling.curveK(set.k, set.stat)
		end
		if type(set.flat) ~= "table" or type(set.k) ~= "table" or #set.flat ~= levels or #set.k ~= levels then
			error(name .. ": needs " .. levels .. " levels", 3)
		end
		set.terms = set.terms or {}
		for i = 1, #set.terms do
			local term = set.terms[i]
			if not STATS[term.stat] then
				error(name .. ": term " .. i .. " has an unknown stat " .. tostring(term.stat), 3)
			end
			if type(term.k) == "number" then
				term.k = SkillScaling.curveK(term.k, term.stat)
			end
			if type(term.k) ~= "table" or #term.k ~= levels then
				error(name .. ": term " .. i .. " needs " .. levels .. " levels", 3)
			end
		end
	end

	function SkillScaling.compile(rows)
		local byCode = {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "SkillScaling: " .. tostring(row.code)
			if byCode[row.code] ~= nil then
				error(name .. " listed twice", 2)
			end
			local levels = row.levels or SkillScaling.LEVELS
			compileSet(row, name, levels)
			if row.second ~= nil then
				compileSet(row.second, name .. " second set", levels)
			end
			if (row.shape == "dot" or row.shape == "hot") and not (row.duration and row.ticks) then
				error(name .. " needs duration and ticks", 2)
			end
			byCode[row.code] = row
		end
		return byCode
	end

	local byCode = SkillScaling.compile(ROWS)

	SkillScaling.ROWS = ROWS

	function SkillScaling.row(code)
		return byCode[code]
	end

	-- Heals return the base amount: Heal.apply adds heal power itself.
	function SkillScaling.compute(set, level, statValue, spellPower, termValues)
		local amount = set.flat[level] + set.k[level] * statValue
		local terms = set.terms
		if terms ~= nil then
			for i = 1, #terms do
				amount = amount + terms[i].k[level] * termValues[i]
			end
		end
		if set.kind == "damage" then
			amount = amount * (1.00 + (spellPower or 0.00))
		end
		return amount
	end

	function SkillScaling.statOf(unit, stat)
		if stat == "STR" then
			return GetHeroStr(unit, true)
		elseif stat == "AGI" then
			return GetHeroAgi(unit, true)
		elseif stat == "ATK" then
			return Stats.attackDamage(unit)
		elseif stat == "ARMOR" then
			return BlzGetUnitArmor(unit)
		elseif stat == "S" then
			return math.max(GetHeroStr(unit, true), GetHeroAgi(unit, true))
		end
		return GetHeroInt(unit, true)
	end

	function SkillScaling.amount(caster, row, level, which)
		local set = which ~= nil and row[which] or row
		local power = set.kind == "damage" and Stats.get(caster, "spellPower") or 0.00
		local termValues = nil
		if #set.terms > 0 then
			termValues = {}
			for i = 1, #set.terms do
				termValues[i] = SkillScaling.statOf(caster, set.terms[i].stat)
			end
		end
		return SkillScaling.compute(set, level, SkillScaling.statOf(caster, set.stat), power, termValues)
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

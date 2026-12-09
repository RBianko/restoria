StatPanelRules = {
	-- Mirror war3mapMisc.txt (StrHitPointBonus, IntManaBonus, StrRegenBonus, IntRegenBonus, AgiAttackSpeedBonus).
	STR_LIFE = 15,
	INT_MANA = 5,
	STR_REGEN = 0.02,
	INT_REGEN = 0.04,
	AGI_SPEED = 0.01,
	-- DefenseArmor is not in war3mapMisc.txt, so the engine default holds (damage_armor_types: armor 10 takes 62.5 %).
	ARMOR = 0.06,
	-- Mirrors Cast.SPEED_CAP.
	CASTING_SPEED_CAP = 0.50,
	SPEED_MIN = 0.20,
	SPEED_MAX = 5.00,
	DASH = "-",
	GREEN = "|cff40ff40",
	WHITE = "|cffffffff",
	STATS = {"critChance", "critDamage", "spellCritChance", "spellCritDamage", "castingSpeed", "dodge", "parry", "spellPower", "healPower",
		"blockChance", "blockAmount"},
}

do
	local R = StatPanelRules

	local function round(x)
		return math.tointeger(math.floor(x + 0.5)) or math.floor(x + 0.5)
	end

	-- The engine gives some heroes armor -0.0 (H00H); the panel shows 0.
	local function oneDecimal(x)
		local text = string.format("%.1f", x)
		return text == "-0.0" and "0.0" or text
	end

	local function trim(x)
		return (oneDecimal(x):gsub("%.0$", ""))
	end

	function R.integer(x)
		return tostring(round(x))
	end

	function R.decimal(x)
		return oneDecimal(x)
	end

	function R.seconds(x)
		return string.format("%.2f s", x)
	end

	function R.percent(x)
		return oneDecimal(x * 100) .. " %"
	end

	function R.castingSpeed(x)
		if x > R.CASTING_SPEED_CAP + 1e-9 then
			return R.percent(R.CASTING_SPEED_CAP) .. " (cap " .. trim(R.CASTING_SPEED_CAP * 100) .. " %)"
		end
		return R.percent(x)
	end

	function R.multiplier(x)
		return trim(x * 100) .. " %"
	end

	function R.armor(x)
		return trim(x)
	end

	function R.block(pair)
		if pair[1] > 0 then
			return R.percent(pair[1]) .. " (" .. R.integer(pair[2]) .. ")"
		end
		return R.percent(0)
	end

	function R.range(pair)
		return R.integer(pair[1]) .. "-" .. R.integer(pair[2])
	end

	function R.reduction(armor)
		if armor >= 0 then
			return armor * R.ARMOR / (1 + armor * R.ARMOR)
		end
		return (1 - R.ARMOR) ^ (-armor) - 1
	end

	function R.interval(cooldown, agi, bonus)
		local factor = math.max(R.SPEED_MIN, math.min(R.SPEED_MAX, 1 + R.AGI_SPEED * agi + bonus))
		return cooldown / factor
	end

	function R.primaryBonus(value)
		return math.floor(value * Stats.PRIMARY_ATTRIBUTE_DAMAGE)
	end

	function R.values(input)
		local s = input.stats
		local dodge, parry = CombatStats.avoidChances(s.dodge, s.parry)
		local low = input.damageBase + input.dice + input.attackBonus
		local high = input.damageBase + input.dice * input.sides + input.attackBonus
		return {
			str = input.str,
			agi = input.agi,
			int = input.int,
			life = input.life,
			mana = input.mana,
			lifeRegen = input.lifeRegenRate + R.STR_REGEN * input.str + input.lifeRegenFlat,
			manaRegen = (input.manaRegenRate + R.INT_REGEN * input.int) * (1 + input.manaRegenPercent),
			damage = {low, high},
			interval = R.interval(input.cooldown, input.agi, input.attackSpeed),
			critChance = s.critChance,
			critDamage = CombatStats.CRIT_BASE + s.critDamage,
			armor = input.armor,
			reduction = R.reduction(input.armor),
			dodge = dodge,
			parry = parry,
			block = {CombatStats.blockChance(s.blockChance), s.blockChance > 0 and s.blockAmount or 0},
			moveSpeed = input.moveSpeed,
			spellPower = s.spellPower,
			healPower = s.healPower,
			spellCritChance = s.spellCritChance,
			spellCritDamage = CombatStats.CRIT_BASE + s.spellCritDamage,
			castingSpeed = s.castingSpeed,
		}
	end

	local function primaryOf(input, base)
		if input.primary == 1 then
			return base and input.strBase or input.str
		elseif input.primary == 2 then
			return base and input.intBase or input.int
		elseif input.primary == 3 then
			return base and input.agiBase or input.agi
		end
		return 0
	end

	-- The hero with no items and no sources; without input.own (R.own) only the attribute part of life and mana is taken off.
	function R.base(input)
		local own = input.own or {}
		local stats = {}
		for i = 1, #R.STATS do
			stats[R.STATS[i]] = 0
		end
		return {
			str = input.strBase,
			agi = input.agiBase,
			int = input.intBase,
			life = own.life ~= nil and own.life + R.STR_LIFE * input.strBase or input.life - R.STR_LIFE * (input.str - input.strBase),
			mana = own.mana ~= nil and own.mana + R.INT_MANA * input.intBase or input.mana - R.INT_MANA * (input.int - input.intBase),
			lifeRegenRate = input.lifeRegenRate,
			manaRegenRate = input.manaRegenRate,
			lifeRegenFlat = 0,
			manaRegenPercent = 0,
			damageBase = input.damageBase - input.damageDelta - R.primaryBonus(primaryOf(input, false)) + R.primaryBonus(primaryOf(input, true)),
			dice = input.dice,
			sides = input.sides,
			attackBonus = 0,
			cooldown = input.baseCooldown,
			attackSpeed = 0,
			armor = own.armor ~= nil and own.armor or input.armor,
			moveSpeed = input.defaultMoveSpeed,
			stats = stats,
		}
	end

	-- The unit type's own part of life, mana and armor, read from a hero with no items and no sources.
	function R.own(input)
		return {
			life = input.life - R.STR_LIFE * input.str,
			mana = input.mana - R.INT_MANA * input.int,
			armor = input.armor,
		}
	end

	local function higher(a, b)
		return a > b + 1e-6
	end

	local function lower(a, b)
		return a < b - 1e-6
	end

	R.BLOCKS = {
		{title = "Base Stats", rows = {
			{key = "str", label = "Strength", format = R.integer},
			{key = "agi", label = "Agility", format = R.integer},
			{key = "int", label = "Intellect", format = R.integer},
			{key = "life", label = "HP", format = R.integer},
			{key = "mana", label = "MP", format = R.integer},
			{key = "lifeRegen", label = "HP/s", format = R.decimal},
			{key = "manaRegen", label = "MP/s", format = R.decimal},
		}},
		{title = "Physical", rows = {
			{key = "damage", label = "Damage", format = R.range, better = function(a, b) return higher(a[1], b[1]) or higher(a[2], b[2]) end},
			{key = "interval", label = "Attack Speed", format = R.seconds, better = lower},
			{key = "critChance", label = "Critical Chance", format = R.percent},
			{key = "critDamage", label = "Critical Damage", format = R.multiplier},
		}},
		{title = "Defenses", rows = {
			{key = "armor", label = "Armor", format = R.armor},
			{key = "reduction", label = "Damage Reduction", format = R.percent},
			{key = "dodge", label = "Dodge", format = R.percent},
			{key = "parry", label = "Parry", format = R.percent},
			{key = "block", label = "Block", format = R.block, better = function(a, b) return higher(a[1], b[1]) or higher(a[2], b[2]) end},
			{key = "moveSpeed", label = "Move Speed", format = R.integer},
		}},
		{title = "Spell", rows = {
			{key = "spellPower", label = "Spell Power", format = R.percent},
			{key = "healPower", label = "Heal Power", format = R.percent},
			{key = "spellCritChance", label = "Spell Critical Chance", format = R.percent},
			{key = "spellCritDamage", label = "Spell Critical Damage", format = R.multiplier},
			{key = "castingSpeed", label = "Casting Speed", format = R.castingSpeed},
		}},
	}

	-- A row is green when its value beats the hero's own (R.base) and the difference shows in the text.
	function R.model(input)
		local now = input ~= nil and R.values(input) or nil
		local base = input ~= nil and R.values(R.base(input)) or nil
		local blocks = {}
		for b = 1, #R.BLOCKS do
			local def = R.BLOCKS[b]
			local rows = {}
			for i = 1, #def.rows do
				local row = def.rows[i]
				local text, green = R.DASH, false
				if now ~= nil then
					text = row.format(now[row.key])
					green = (row.better or higher)(now[row.key], base[row.key]) and text ~= row.format(base[row.key])
				end
				rows[i] = {key = row.key, label = row.label, text = text, green = green, value = now and now[row.key]}
			end
			blocks[b] = {title = def.title, rows = rows}
		end
		return {blocks = blocks}
	end

	function R.find(model, key)
		for b = 1, #model.blocks do
			local rows = model.blocks[b].rows
			for i = 1, #rows do
				if rows[i].key == key then
					return rows[i]
				end
			end
		end
		return nil
	end

	function R.colored(row)
		return (row.green and R.GREEN or R.WHITE) .. row.text .. "|r"
	end
end

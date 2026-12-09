local root = arg[1] or "."

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local function equal(actual, expected, message)
	if actual ~= expected then
		error(message .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

dofile(root .. "/src/core/stats.lua")
dofile(root .. "/src/core/combat_stats.lua")
dofile(root .. "/src/systems/stat_panel_rules.lua")

local R = StatPanelRules
local tests = {}
local function test(name, fn)
	tests[#tests + 1] = {name = name, fn = fn}
end

test("negative zero reads as zero", function()
	equal(R.armor(-0.0), "0", "armor -0.0")
	equal(R.armor(-0.04), "0", "armor -0.04")
	equal(R.armor(-1.5), "-1.5", "negative armor")
	equal(R.decimal(-0.0), "0.0", "decimal -0.0")
	equal(R.percent(-0.0001), "0.0 %", "percent -0.01 %")
end)

local function stats(values)
	local s = {}
	for i = 1, #R.STATS do
		s[R.STATS[i]] = values and values[R.STATS[i]] or 0
	end
	return s
end

local function bare(overrides)
	local h = {
		str = 71, agi = 41, int = 24, strBase = 71, agiBase = 41, intBase = 24, primary = 1,
		life = 1 + 15 * 71, mana = 5 * 24,
		lifeRegenRate = 0.25, manaRegenRate = 0.01, lifeRegenFlat = 0, manaRegenPercent = 0,
		damageBase = 20 + 35, damageDelta = 0, dice = 2, sides = 6, attackBonus = 0,
		cooldown = 2.2, baseCooldown = 2.2, attackSpeed = 0,
		armor = 3, moveSpeed = 270, defaultMoveSpeed = 270,
		stats = stats(),
	}
	h.own = R.own(h)
	for k, v in pairs(overrides or {}) do
		h[k] = v
	end
	return h
end

local function geared(overrides)
	local h = bare({
		str = 79, agi = 49, int = 32,
		life = 1 + 15 * 79, mana = 5 * 32,
		lifeRegenFlat = 5, manaRegenPercent = 1.0,
		damageBase = 20 + 39, attackBonus = 15, attackSpeed = 0.03,
		armor = 8.5, moveSpeed = 290,
		stats = stats({critChance = 0.2, critDamage = 0.25, castingSpeed = 0.1, dodge = 0.4, parry = 0.3, spellPower = 0.06, blockChance = 0.25, blockAmount = 12.4}),
	})
	for k, v in pairs(overrides or {}) do
		h[k] = v
	end
	return h
end

local function row(model, key)
	local r = R.find(model, key)
	check(r ~= nil, "no row " .. key)
	return r
end

local function expect(model, key, text, green)
	local r = row(model, key)
	equal(r.text, text, key .. " text")
	equal(r.green, green, key .. " green")
end

test("four blocks in the owner's order with his labels", function()
	local m = R.model(bare())
	local titles, labels = {}, {}
	for b = 1, #m.blocks do
		titles[#titles + 1] = m.blocks[b].title
		for i = 1, #m.blocks[b].rows do
			labels[#labels + 1] = m.blocks[b].rows[i].label
		end
	end
	equal(table.concat(titles, ","), "Base Stats,Physical,Defenses,Spell", "titles")
	equal(table.concat(labels, ","),
		"Strength,Agility,Intellect,HP,MP,HP/s,MP/s,Damage,Attack Speed,Critical Chance,Critical Damage,"
		.. "Armor,Damage Reduction,Dodge,Parry,Block,Move Speed,Spell Power,Heal Power,Spell Critical Chance,Spell Critical Damage,Casting Speed",
		"labels")
end)

test("geared hero: every row's value and format", function()
	local m = R.model(geared())
	expect(m, "str", "79", true)
	expect(m, "agi", "49", true)
	expect(m, "int", "32", true)
	expect(m, "life", "1186", true)
	expect(m, "mana", "160", true)
	expect(m, "lifeRegen", "6.8", true)
	expect(m, "manaRegen", "2.6", true)
	expect(m, "damage", "76-86", true)
	expect(m, "interval", "1.45 s", true)
	expect(m, "critChance", "20.0 %", true)
	expect(m, "critDamage", "175 %", true)
	expect(m, "armor", "8.5", true)
	expect(m, "reduction", "33.8 %", true)
	expect(m, "dodge", "33.3 %", true)
	expect(m, "parry", "25.0 %", true)
	expect(m, "block", "25.0 % (12)", true)
	expect(m, "moveSpeed", "290", true)
	expect(m, "spellPower", "6.0 %", true)
	expect(m, "healPower", "0.0 %", false)
	expect(m, "spellCritChance", "0.0 %", false)
	expect(m, "spellCritDamage", "150 %", false)
	expect(m, "castingSpeed", "10.0 %", true)
end)

test("casting speed above the 50 % cap shows the cap", function()
	local s = stats({castingSpeed = 0.7})
	expect(R.model(geared({stats = s})), "castingSpeed", "50.0 % (cap 50 %)", true)
	expect(R.model(geared({stats = stats({castingSpeed = 0.5})})), "castingSpeed", "50.0 %", true)
	equal(R.castingSpeed(0.24), "24.0 %", "below the cap")
end)

test("bare hero: own values, nothing green", function()
	local m = R.model(bare())
	expect(m, "str", "71", false)
	expect(m, "life", "1066", false)
	expect(m, "mana", "120", false)
	expect(m, "lifeRegen", "1.7", false)
	expect(m, "manaRegen", "1.0", false)
	expect(m, "damage", "57-67", false)
	expect(m, "interval", "1.56 s", false)
	expect(m, "critDamage", "150 %", false)
	expect(m, "armor", "3", false)
	expect(m, "reduction", "15.3 %", false)
	expect(m, "dodge", "0.0 %", false)
	expect(m, "block", "0.0 %", false)
	expect(m, "moveSpeed", "270", false)
	for b = 1, #m.blocks do
		for _, r in ipairs(m.blocks[b].rows) do
			check(not r.green, r.key .. " green on a bare hero")
		end
	end
end)

test("the base of a geared hero is the bare hero", function()
	local g, b = geared(), bare()
	local base, plain = R.values(R.base(g)), R.values(b)
	for _, key in ipairs({"str", "agi", "int", "life", "mana", "lifeRegen", "manaRegen", "interval", "armor", "moveSpeed", "critDamage"}) do
		check(math.abs(base[key] - plain[key]) < 1e-9, key .. ": base " .. base[key] .. ", bare " .. plain[key])
	end
	equal(base.block[1], plain.block[1], "block chance")
	equal(base.block[2], plain.block[2], "block amount")
	equal(base.damage[1], plain.damage[1], "damage low")
	equal(base.damage[2], plain.damage[2], "damage high")
end)

test("own part of life, mana and armor comes from a bare hero", function()
	local own = R.own(bare())
	equal(own.life, 1, "life")
	equal(own.mana, 0, "mana")
	equal(own.armor, 3, "armor")
end)

test("without the own part, the attribute bonus still turns life and mana green", function()
	local h = geared({own = false})
	h.own = nil
	local m = R.model(h)
	expect(m, "life", "1186", true)
	expect(m, "mana", "160", true)
	expect(m, "armor", "8.5", false)
	local life = geared({own = false, str = 71, life = 1 + 15 * 71 + 300})
	life.own = nil
	expect(R.model(life), "life", "1366", false)
end)

test("dodge and parry are the effective chances after the cap", function()
	local m = R.model(geared({stats = stats({dodge = 0.3, parry = 0.2})}))
	expect(m, "dodge", "30.0 %", true)
	expect(m, "parry", "20.0 %", true)
	m = R.model(geared({stats = stats({dodge = 0.6, parry = 0.6})}))
	local d, p = row(m, "dodge").value, row(m, "parry").value
	check(math.abs(1 - (1 - d) * (1 - p) - CombatStats.AVOID_CAP) < 1e-9, "combined chance at the cap")
	expect(m, "dodge", "29.3 %", true)
	expect(m, "parry", "29.3 %", true)
	m = R.model(geared({stats = stats({dodge = 0.8})}))
	expect(m, "dodge", "50.0 %", true)
	expect(m, "parry", "0.0 %", false)
end)

test("block: chance with the amount in brackets, capped at 100 %", function()
	expect(R.model(bare({stats = stats({blockChance = 0.33, blockAmount = 42.5})})), "block", "33.0 % (43)", true)
	expect(R.model(bare({stats = stats({blockChance = 0.25, blockAmount = 7.4})})), "block", "25.0 % (7)", true)
	expect(R.model(bare({stats = stats({blockChance = 0.4, blockAmount = 50})})), "block", "40.0 % (50)", true)
	expect(R.model(bare({stats = stats({blockChance = 1.3, blockAmount = 5})})), "block", "100.0 % (5)", true)
	expect(R.model(bare({stats = stats({blockAmount = 5})})), "block", "0.0 %", false)
	expect(R.model(bare()), "block", "0.0 %", false)
	equal(R.block({0.25, 12.5}), "25.0 % (13)", "amount rounded")
end)

test("dodge includes every source the stat sums", function()
	expect(R.model(bare({stats = stats({dodge = 0.12})})), "dodge", "12.0 %", true)
	expect(R.model(bare({stats = stats({dodge = 0.62})})), "dodge", "50.0 %", true)
end)

test("critical damage is the total multiplier", function()
	expect(R.model(geared({stats = stats({critDamage = 0.337, spellCritDamage = 1.0})})), "critDamage", "183.7 %", true)
	expect(R.model(geared({stats = stats({spellCritDamage = 1.0})})), "spellCritDamage", "250 %", true)
	expect(R.model(bare()), "spellCritDamage", "150 %", false)
end)

test("damage reduction follows the armor formula, negative armor adds damage", function()
	local m = R.model(bare({armor = 10, own = {life = 1, mana = 0, armor = 10}}))
	expect(m, "reduction", "37.5 %", false)
	m = R.model(bare({armor = -5, own = {life = 1, mana = 0, armor = -5}}))
	expect(m, "armor", "-5", false)
	expect(m, "reduction", "-26.6 %", false)
	expect(R.model(bare({armor = 0, own = {life = 1, mana = 0, armor = 0}})), "reduction", "0.0 %", false)
end)

test("attack interval: agility and item speed, clamped like the engine", function()
	equal(R.seconds(R.interval(2.0, 0, 0)), "2.00 s", "no bonus")
	equal(R.seconds(R.interval(2.0, 100, 0)), "1.00 s", "100 agility")
	equal(R.seconds(R.interval(2.0, 0, 9.0)), "0.40 s", "capped at +400 %")
	equal(R.seconds(R.interval(2.0, 0, -2.0)), "10.00 s", "floored at -80 %")
end)

test("a faster cooldown from a script delta is green, a slow and a lower speed are not", function()
	expect(R.model(bare({cooldown = 1.76})), "interval", "1.25 s", true)
	expect(R.model(bare({attackSpeed = -0.3})), "interval", "1.98 s", false)
	expect(R.model(bare({moveSpeed = 189})), "moveSpeed", "189", false)
end)

test("damage: primary bonus of the base attribute and script deltas", function()
	local h = geared({damageDelta = 10, damageBase = 69, attackBonus = 0})
	expect(R.model(h), "damage", "71-81", true)
	local int = bare({primary = 2, str = 71, int = 40, intBase = 24, mana = 200, damageBase = 20 + 20})
	local m = R.model(int)
	expect(m, "damage", "42-52", true)
	equal(R.values(R.base(int)).damage[1], 20 + 12 + 2, "base damage uses floor(0.5 x base INT)")
end)

test("a difference too small to show is not green", function()
	local m = R.model(bare({lifeRegenFlat = 0.01}))
	expect(m, "lifeRegen", "1.7", false)
	m = R.model(bare({stats = stats({spellPower = 0.0001})}))
	expect(m, "spellPower", "0.0 %", false)
end)

test("no hero: dashes everywhere", function()
	local m = R.model(nil)
	local n = 0
	for b = 1, #m.blocks do
		for _, r in ipairs(m.blocks[b].rows) do
			equal(r.text, "-", r.key)
			equal(r.green, false, r.key .. " green")
			n = n + 1
		end
	end
	equal(n, 22, "rows")
end)

test("colour codes", function()
	equal(R.colored({text = "79", green = true}), "|cff40ff4079|r", "green")
	equal(R.colored({text = "-", green = false}), "|cffffffff-|r", "white")
end)

local failed = 0
for _, t in ipairs(tests) do
	local ok, err = pcall(t.fn)
	if not ok then
		failed = failed + 1
		print("FAIL " .. t.name .. ": " .. tostring(err))
	end
end
if failed > 0 then
	os.exit(1)
end
print(#tests .. " stat panel tests passed")

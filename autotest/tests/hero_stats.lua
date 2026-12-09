HeroStatsTemplate = {}

do
	local P = Player(0)
	local STATS = {"STR", "AGI", "INT"}
	-- code = {upra, base S / A / I, gain S / A / I, armour, move speed, umpm}
	local HEROES = {
		H004 = {"STR", {13, 9, 3}, {1, 1, 0.25}, 2, 250, 20},
		H001 = {"STR", {12, 5, 8}, {1, 0.5, 0.75}, 2, 250, 20},
		H002 = {"INT", {9, 9, 9}, {0.75, 0.75, 0.75}, 2, 250, 20},
		H00K = {"INT", {9, 6, 13}, {0.75, 0.5, 1}, 0, 250, 20},
		H00A = {"STR", {19, 4, 12}, {1.25, 0.3, 0.7}, 5, 240, 0},
		H00B = {"STR", {22, 17, 6}, {1, 1, 0.25}, 1, 260, 0},
		H00D = {"STR", {19, 13, 8}, {1, 0.8, 0.45}, 3, 250, 0},
		H00I = {"AGI", {13, 21, 10}, {0.7, 1.2, 0.35}, 0, 250, 0},
		H00F = {"INT", {12, 4, 17}, {0.8, 0.3, 1.15}, 3, 250, 0},
		H00J = {"INT", {11, 4, 19}, {0.75, 0.3, 1.2}, 0, 250, 100},
		H00H = {"INT", {12, 8, 24}, {0.65, 0.35, 1.25}, 0, 250, 0},
		H00G = {"INT", {14, 7, 19}, {0.85, 0.45, 0.95}, 0, 265, 0},
		H00E = {"INT", {13, 5, 20}, {0.85, 0.3, 1.1}, 0, 260, 40},
		H00L = {"INT", {18, 5, 21}, {1, 0.25, 1}, 0, 250, 0},
		H00C = {"INT", {13, 8, 16}, {0.8, 0.45, 1}, 2, 280, 0},
		H00M = {"STR", {19, 5, 10}, {1.75, 0.35, 0.9}, 6, 230, 0},
		H000 = {"STR", {24, 11, 9}, {1.8, 0.65, 0.55}, 2, 250, 0},
		H00P = {"STR", {20, 7, 13}, {1.3, 0.4, 1.3}, 4, 235, 0},
		H00N = {"STR", {11, 16, 9}, {1.4, 1.05, 0.55}, 2, 280, 0},
		H00X = {"INT", {14, 11, 9}, {1.4, 1, 0.6}, 3, 250, 60},
		H00Q = {"AGI", {13, 21, 9}, {1, 1.45, 0.55}, 1, 270, 0},
		H00W = {"AGI", {12, 19, 9}, {0.75, 1.7, 0.55}, 0, 265, 0},
		H003 = {"INT", {12, 4, 18}, {0.9, 0.35, 1.75}, 0, 250, 100},
		H00U = {"INT", {11, 8, 25}, {0.8, 0.4, 1.8}, 0, 250, 0},
		H00S = {"INT", {13, 4, 16}, {0.9, 0.4, 1.7}, 3, 250, 0},
		H2W0 = {"INT", {13, 5, 15}, {1.15, 0.45, 1.4}, 3, 250, 0},
		H00T = {"INT", {14, 7, 19}, {1, 0.6, 1.4}, 0, 265, 0},
		H00V = {"INT", {13, 5, 19}, {1.1, 0.3, 1.6}, 0, 260, 40},
		H02L = {"INT", {16, 5, 18}, {1.25, 0.3, 1.45}, 0, 270, 0},
	}
	local RACE_HEROES = {"H004", "H001", "H002", "H00K"}
	local BASE_LIFE = {H004 = 65, H001 = 70, H002 = 50, H00K = 30}
	local LEAD = {H00X = "STR"}
	local ROLE_LOWERED = {H000 = {INT = true}, H00Q = {INT = true}}
	local PRIMARY_ID = {STR = 1, INT = 2, AGI = 3}
	local HP_PER_STR = 15
	local MANA_PER_INT = 5

	function HeroStatsTemplate.primary(code)
		return HEROES[code][1]
	end

	function HeroStatsTemplate.lead(code)
		return LEAD[code] or HEROES[code][1]
	end

	function HeroStatsTemplate.armor(code)
		return HEROES[code][4]
	end

	function HeroStatsTemplate.moveSpeed(code)
		return HEROES[code][5]
	end

	function HeroStatsTemplate.baseMana(code)
		return HEROES[code][6]
	end

	function HeroStatsTemplate.stats(code, _tier, level)
		local row = HEROES[code]
		local out = {}
		for i, stat in ipairs(STATS) do
			out[stat] = math.floor(row[2][i] + row[3][i] * (level - 1) + 0.0001)
		end
		return out
	end

	local function remoteSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function read(hero, bonus)
		return {STR = GetHeroStr(hero, bonus), AGI = GetHeroAgi(hero, bonus), INT = GetHeroInt(hero, bonus)}
	end

	local function show(s)
		return s.STR .. "/" .. s.AGI .. "/" .. s.INT
	end

	local function rows(tier)
		local out = {}
		for i = 1, #Professions.list do
			if Professions.list[i].tier == tier then
				out[#out + 1] = Professions.list[i]
			end
		end
		return out
	end

	local function checkHero(code, levels)
		AT_Check(HEROES[code] ~= nil, code .. " has no row in the hero table")
		local x, y = remoteSpot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		local ok, err = pcall(function()
			AT_Equal(BlzGetUnitIntegerField(hero, UNIT_IF_PRIMARY_ATTRIBUTE), PRIMARY_ID[HeroStatsTemplate.primary(code)], code .. " primary attribute")
			for _, level in ipairs(levels) do
				if level > 1 then
					SetHeroLevel(hero, level, false)
				end
				local got, want = read(hero, false), HeroStatsTemplate.stats(code, nil, level)
				AT_Log("INFO " .. code .. " level " .. level .. ": STR/AGI/INT " .. show(got) .. ", HP " .. BlzGetUnitMaxHP(hero) .. ", mana " .. BlzGetUnitMaxMana(hero)
					.. ", armor " .. string.format("%.2f", BlzGetUnitArmor(hero)) .. ", move " .. string.format("%.0f", GetUnitDefaultMoveSpeed(hero)))
				for _, stat in ipairs(STATS) do
					AT_Equal(got[stat], want[stat], code .. " " .. stat .. " at level " .. level)
				end
				AT_Equal(BlzGetUnitMaxHP(hero), (BASE_LIFE[code] or 1) + HP_PER_STR * GetHeroStr(hero, true), code .. " max HP at level " .. level)
				AT_Equal(BlzGetUnitMaxMana(hero), HeroStatsTemplate.baseMana(code) + MANA_PER_INT * GetHeroInt(hero, true), code .. " max mana at level " .. level)
				AT_Check(math.abs(BlzGetUnitArmor(hero) - HeroStatsTemplate.armor(code)) < 0.01, code .. " armor " .. BlzGetUnitArmor(hero) .. " at level " .. level .. ", object data " .. HeroStatsTemplate.armor(code))
				AT_Equal(GetUnitDefaultMoveSpeed(hero), HeroStatsTemplate.moveSpeed(code), code .. " default move speed")
			end
		end)
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function checkTemplate(tier, levels)
		local list = rows(tier)
		AT_Check(#list > 0, "no tier " .. tier .. " rows")
		for _, profession in ipairs(list) do
			checkHero(profession.code, levels)
		end
	end

	AT_Test("hero_stats_race_heroes", function()
		for _, code in ipairs(RACE_HEROES) do
			checkHero(code, {1, 10})
		end
	end)

	AT_Test("hero_stats_tier1_template", function()
		checkTemplate(1, {10, 40})
	end)

	AT_Test("hero_stats_tier2_template", function()
		checkTemplate(2, {40, 60})
	end)

	local function withPlayerHero(code, level, fn)
		local x, y = remoteSpot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		for _, u in ipairs({current, hero}) do
			if u ~= nil and u ~= previous and GetUnitTypeId(u) ~= 0 then
				for slot = 0, 5 do
					local it = UnitItemInSlot(u, slot)
					if it ~= nil then
						RemoveItem(it)
					end
				end
				RemoveUnit(u)
			end
		end
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("hero_stats_tier1_swap", function()
		for _, profession in ipairs(rows(1)) do
			withPlayerHero(profession.from[1], profession.minLevel, function(old)
				local before = read(old, false)
				local hero = Professions.swap(old, profession)
				AT_Equal(GetUnitTypeId(hero), profession.toId, profession.id .. " swapped hero")
				AT_Equal(GetHeroLevel(hero), profession.minLevel, profession.id .. " level kept")
				local after = read(hero, false)
				AT_Log("INFO swap " .. profession.id .. " at " .. profession.minLevel .. ": " .. show(before) .. " -> " .. show(after))
				local want = HeroStatsTemplate.stats(profession.code, 1, profession.minLevel)
				for _, stat in ipairs(STATS) do
					AT_Equal(after[stat], want[stat], profession.id .. " " .. stat .. " after the swap")
				end
				local lead = HeroStatsTemplate.lead(profession.code)
				AT_Check(after[lead] > before[lead], profession.id .. " primary " .. lead .. " did not rise")
				AT_Check(after.STR + after.AGI + after.INT > before.STR + before.AGI + before.INT, profession.id .. " total did not rise")
			end)
		end
	end)

	AT_Test("hero_stats_tier2_swap", function()
		for _, profession in ipairs(rows(2)) do
			withPlayerHero(profession.from[1], profession.minLevel, function(old)
				local it = CreateItem(FourCC("I03E"), GetUnitX(old), GetUnitY(old))
				Items.bind(it, P)
				UnitAddItem(old, it)
				AT_Check(UnitHasItem(old, it), profession.from[1] .. " refused I03E")
				AT_Wait(0.1)
				local before, beforeBonus = read(old, false), read(old, true)
				local hero = Professions.swap(old, profession)
				AT_Wait(0.1)
				AT_Equal(GetUnitTypeId(hero), profession.toId, profession.id .. " swapped hero")
				AT_Equal(GetHeroLevel(hero), profession.minLevel, profession.id .. " level kept")
				AT_Check(UnitHasItem(hero, it), profession.id .. " lost I03E on the swap")
				local after, afterBonus = read(hero, false), read(hero, true)
				AT_Log("INFO swap " .. profession.id .. " at " .. profession.minLevel .. ": " .. show(before) .. " -> " .. show(after)
					.. ", with I03E " .. show(beforeBonus) .. " -> " .. show(afterBonus))
				local want = HeroStatsTemplate.stats(profession.code, 2, profession.minLevel)
				local lowered = ROLE_LOWERED[profession.code] or {}
				for _, stat in ipairs(STATS) do
					AT_Equal(after[stat], want[stat], profession.id .. " " .. stat .. " after the swap")
					if lowered[stat] then
						AT_Check(after[stat] < before[stat], profession.id .. " " .. stat .. " is listed as lowered by the role but did not drop")
					else
						AT_Check(after[stat] >= before[stat], profession.id .. " " .. stat .. " dropped on the swap: " .. before[stat] .. " -> " .. after[stat])
					end
					-- Brand of Light, granted on the swap, adds its own STR and INT bonus.
					if profession.code ~= "H00P" then
						AT_Equal(afterBonus[stat] - after[stat], beforeBonus[stat] - before[stat], profession.id .. " item bonus to " .. stat .. " carried once")
					end
				end
			end)
		end
	end)
end

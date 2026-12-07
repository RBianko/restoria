HeroStatsTemplate = {}

do
	local P = Player(0)
	local STATS = {"STR", "AGI", "INT"}
	local ORDER = {
		STR = {"STR", "AGI", "INT"},
		TANK = {"STR", "INT", "AGI"},
		AGI = {"AGI", "STR", "INT"},
		INT = {"INT", "STR", "AGI"},
		PALADIN = {"STR", "INT", "AGI"},
	}
	local BASE = {21, 14, 9}
	local GAINS = {{1.0, 0.75, 0.5}, {1.5, 0.9, 0.6}}
	local PALADIN_GAINS = {1.2, 1.2, 0.6}
	local ROLE = {
		H00B = "STR", H00F = "INT", H00J = "INT", H00A = "TANK", H00D = "STR", H00G = "INT",
		H00H = "INT", H00E = "INT", H00I = "AGI", H00L = "INT", H00C = "INT",
		H00N = "STR", H00M = "TANK", H000 = "STR", H00P = "PALADIN", H003 = "INT", H2W0 = "INT",
		H00S = "INT", H00X = "STR", H00T = "INT", H00U = "INT", H00V = "INT", H00W = "AGI",
		H02L = "INT", H00Q = "AGI",
	}
	local ROLE_LOWERED = {H000 = {INT = true}, H00Q = {INT = true}}
	local PRIMARY_ID = {STR = 1, INT = 2, AGI = 3}
	local PRIMARY = {H00X = "INT"}
	local HP_PER_STR = 15

	function HeroStatsTemplate.role(code)
		return ROLE[code]
	end

	function HeroStatsTemplate.primary(code)
		return PRIMARY[code] or ORDER[ROLE[code]][1]
	end

	function HeroStatsTemplate.stats(code, tier, level)
		local role = ROLE[code]
		local gains = role == "PALADIN" and PALADIN_GAINS or GAINS[tier]
		local out = {}
		for rank, stat in ipairs(ORDER[role]) do
			out[stat] = math.floor(BASE[rank] + gains[rank] * (level - 1) + 0.0001)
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

	local function checkTemplate(tier, levels)
		local list = rows(tier)
		AT_Check(#list > 0, "no tier " .. tier .. " rows")
		local x, y = remoteSpot()
		for _, profession in ipairs(list) do
			local code = profession.code
			AT_Check(ROLE[code] ~= nil, code .. " has no role in the template")
			local hero = CreateUnit(P, profession.toId, x, y, 0)
			local ok, err = pcall(function()
				AT_Equal(BlzGetUnitIntegerField(hero, UNIT_IF_PRIMARY_ATTRIBUTE), PRIMARY_ID[HeroStatsTemplate.primary(code)], code .. " primary attribute")
				for _, level in ipairs(levels) do
					SetHeroLevel(hero, level, false)
					local got, want = read(hero, false), HeroStatsTemplate.stats(code, tier, level)
					AT_Log("INFO " .. code .. " level " .. level .. ": STR/AGI/INT " .. show(got) .. ", HP " .. BlzGetUnitMaxHP(hero) .. ", mana " .. BlzGetUnitMaxMana(hero))
					for _, stat in ipairs(STATS) do
						AT_Equal(got[stat], want[stat], code .. " " .. stat .. " at level " .. level)
					end
					AT_Equal(BlzGetUnitMaxHP(hero), 1 + HP_PER_STR * GetHeroStr(hero, true), code .. " max HP at level " .. level)
				end
			end)
			RemoveUnit(hero)
			if not ok then
				error(err, 0)
			end
		end
	end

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
				local primary = HeroStatsTemplate.primary(profession.code)
				AT_Check(after[primary] > before[primary], profession.id .. " primary " .. primary .. " did not rise")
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

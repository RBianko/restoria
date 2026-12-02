do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local CASES = {
		{id = "spider_venom", giver = "priestess", from = 10, to = 20, kill = "n00D", count = 3, gold = 450, firstItem = "I02E"},
		{id = "sowuh_energy", giver = "rilai", from = 15, to = 27, kill = "n006", count = 5, gold = 650, firstItem = "I01S"},
		{id = "owl_rage", giver = "garr", from = 15, to = 27, kill = "n003", count = 8, gold = 650, firstItem = "I022"},
	}

	local function withRow(id, fn)
		local q = QuestKit.get(id)
		local state, random = q.state, QuestKit.random
		q.state, q.kills = QuestKit.IDLE, 0
		local ok, err = pcall(fn, q)
		QuestKit.random = random
		q.state, q.kills = state, 0
		if not ok then
			error(err, 0)
		end
	end

	local function killNear(hero, code, n)
		local x, y = GetUnitX(hero), GetUnitY(hero)
		for _ = 1, n do
			local u = CreateUnit(AGGRO, FourCC(code), x + 300, y, 0)
			AT_Check(u ~= nil, "unit type " .. code .. " does not exist")
			PauseUnit(u, true)
			UnitDamageTarget(hero, u, 100000, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			AT_Check(AT_WaitUntil(function() return not UnitAlive(u) end, 2), code .. " did not die")
		end
	end

	for _, case in ipairs(CASES) do
		AT_Test("ms_quest_" .. case.id, function()
			AT_Check(QuestKit.giverUnit(case.giver) ~= nil, case.giver .. " is not on the map")
			withRow(case.id, function(q)
				for _, level in ipairs({case.from - 1, case.to + 1}) do
					FV_WithHero(level, function(hero)
						QuestKit.approach(case.giver, hero)
						AT_Equal(q.state, QuestKit.IDLE, case.id .. " taken at level " .. level)
					end)
				end
				AT_Equal(QuestKit.giverMark(case.giver), "war3mapImported\\QuestYellow0.mdx", case.id .. " giver shows no available mark")
				FV_WithHero(case.from, function(hero)
					QuestKit.approach(case.giver, hero)
					AT_Equal(q.state, QuestKit.ACTIVE, case.id .. " not taken at level " .. case.from .. " with no chain quest")
					AT_Equal(q.total, case.count + udg_PlayersCount, case.id .. " kill count")
					killNear(hero, case.kill, q.total)
					AT_Equal(q.state, QuestKit.DONE, case.id .. " objective after " .. q.total .. " kills")
					AT_Equal(QuestKit.giverMark(case.giver), "war3mapImported\\QuestYellow1.mdx", case.id .. " ready mark")
					QuestKit.random = function() return 0 end
					local before = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
					local x, y = GetUnitX(hero), GetUnitY(hero)
					local rolled = DT_NewItems(x, y, 150, function()
						QuestKit.approach(case.giver, hero)
					end)
					AT_Equal(q.state, QuestKit.IDLE, case.id .. " not back to idle after the turn-in")
					AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD) - before, case.gold, case.id .. " gold reward")
					AT_Equal(rolled, case.firstItem, case.id .. " a roll of 0 gives the first legacy reward")
					AT_Check(GetHeroLevel(hero) <= case.to, case.id .. " the reward lifted the hero out of the window")
					QuestKit.approach(case.giver, hero)
					AT_Equal(q.state, QuestKit.ACTIVE, case.id .. " not taken again")
					AT_Equal(q.kills, 0, case.id .. " kills not reset on repeat")
				end)
			end)
			QuestKit.refreshAll()
		end)
	end
end

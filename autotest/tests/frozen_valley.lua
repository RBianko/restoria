do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local CREEPS = {
		{code = "ngh2", level = 35, hp = 525, damage = 93, armor = 4, count = 17},
		{code = "ndmu", level = 37, hp = 800, damage = 68, armor = 7, count = 16},
		{code = "n019", level = 40, hp = 670, damage = 120, armor = 6, count = 9},
		{code = "n01A", level = 42, hp = 1025, damage = 88, armor = 9, count = 6},
	}

	local function unitsOf(code)
		local result = {}
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, AGGRO, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(code) and UnitAlive(u) then
				result[#result + 1] = u
			end
		end)
		DestroyGroup(g)
		return result
	end

	local function checkRespawn(code)
		local u = unitsOf(code)[1]
		local slot = CreepRespawnSlot[u]
		AT_Check(slot ~= nil, code .. " has no creep respawn slot")
		local x, y = GetUnitX(u), GetUnitY(u)
		local fog = PK_TestCommandsFog and PK_TestCommandsFog[0]
		if fog then
			FogModifierStop(fog)
		end
		KillUnit(u)
		AT_Check(udg_Respmob_baza_timer_life[slot] > 0, code .. " death not registered by creep respawn")
		-- Skip the level-based delay; the system still has to pass its visibility check and tick.
		udg_Respmob_baza_timer_life[slot] = math.max(udg_Respmob_gametime, 0.01)
		local respawned = AT_WaitUntil(function()
			local n = udg_Respmob_baza_unit[slot]
			return n ~= u and UnitAlive(n) and GetUnitTypeId(n) == FourCC(code)
		end, 15)
		if fog then
			FogModifierStart(fog)
		end
		AT_Check(respawned, code .. " not respawned")
		local n = udg_Respmob_baza_unit[slot]
		AT_Check(math.abs(GetUnitX(n) - x) < 1 and math.abs(GetUnitY(n) - y) < 1, code .. " respawned away from its spot")
		AT_Equal(GetOwningPlayer(n), AGGRO, code .. " respawn owner")
	end

	AT_Test("frozen_valley_creeps", function()
		for _, c in ipairs(CREEPS) do
			local units = unitsOf(c.code)
			AT_Equal(#units, c.count, c.code .. " count")
			local u = units[1]
			AT_Equal(GetUnitLevel(u), c.level, c.code .. " level")
			AT_Equal(BlzGetUnitMaxHP(u), c.hp, c.code .. " max HP")
			AT_Equal(BlzGetUnitBaseDamage(u, 0), c.damage, c.code .. " base damage")
			local armor = BlzGetUnitArmor(u)
			AT_Log("INFO " .. c.code .. " armor " .. string.format("%.2f", armor))
			AT_Check(math.abs(armor - c.armor) < 0.5, c.code .. " armor " .. armor)
		end
		checkRespawn("n019")
	end)

	local P = Player(0)
	local GIVER = "frozen_valley"

	local function withQuestHero(fn)
		local h = udg_HeroPlayer[1]
		local level, x, y = GetHeroLevel(h), GetUnitX(h), GetUnitY(h)
		local gold = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
		if level < 40 then
			SetHeroLevel(h, 40, false)
		end
		local ok, err = pcall(fn, h)
		if GetHeroLevel(h) > level then
			UnitStripHeroLevel(h, GetHeroLevel(h) - level)
		end
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, gold)
		SetUnitPosition(h, x, y)
		if not ok then
			error(err, 0)
		end
	end

	-- Sets quest states (passes, zones) for one test and puts them back.
	local function withChain(states, zones, fn)
		local saved, closed = {}, {}
		for id, state in pairs(states) do
			saved[id] = QuestKit.get(id).state
			QuestKit.get(id).state = state
		end
		for _, zone in ipairs(zones) do
			if Chain.open(zone) then
				closed[#closed + 1] = zone
			end
		end
		local ok, err = pcall(fn)
		for id, state in pairs(saved) do
			QuestKit.get(id).state = state
		end
		for _, zone in ipairs(closed) do
			Chain.close(zone)
		end
		if not ok then
			error(err, 0)
		end
	end

	local function approach(h, q, wanted)
		local giver = QuestKit.giverUnit(q.giverDef.id)
		local gx, gy = GetUnitX(giver), GetUnitY(giver)
		SetUnitPosition(h, gx + 700, gy)
		AT_Wait(0.5)
		local before = q.state
		SetUnitPosition(h, gx + 100, gy)
		AT_WaitUntil(function() return q.state == wanted end, 3)
		return q.state ~= before
	end

	local function take(h, id)
		local q = QuestKit.get(id)
		for _ = 1, 5 do
			if q.state == QuestKit.ACTIVE then
				break
			end
			approach(h, q, QuestKit.ACTIVE)
		end
		AT_Equal(q.state, QuestKit.ACTIVE, id .. " not taken")
		return q
	end

	local function killAsHero(h, code)
		local giver = QuestKit.giverUnit(GIVER)
		local u = CreateUnit(AGGRO, FourCC(code), GetUnitX(giver) + 400, GetUnitY(giver) - 300, 0)
		PauseUnit(u, true)
		SetWidgetLife(u, 1)
		UnitDamageTarget(h, u, 100000, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(AT_WaitUntil(function() return not UnitAlive(u) end, 2), code .. " did not die")
	end

	local function turnIn(h, q, gold, after)
		local goldBefore = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
		local xpBefore = GetHeroXP(h)
		AT_Check(approach(h, q, after), q.id .. " not turned in")
		AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD) - goldBefore, gold, q.id .. " gold reward")
		AT_Log("INFO " .. q.id .. " xp +" .. (GetHeroXP(h) - xpBefore))
		AT_Check(GetHeroXP(h) > xpBefore, q.id .. " no XP reward")
	end

	AT_Test("frozen_valley_quest_askara", function()
		withChain({fv_road = QuestKit.COMPLETED}, {}, function() withQuestHero(function(h)
			AT_Log("INFO giver " .. GetUnitName(QuestKit.giverUnit(GIVER)))
			local q = take(h, "askara")
			AT_Equal(q.total, 1, "askara kill count")
			local mark = #AT_Messages
			killAsHero(h, "ndqp")
			AT_Equal(q.state, QuestKit.DONE, "askara objective")
			AT_Check(AT_MessagesSince(mark, "1/1") ~= nil, "kill progress message")
			AT_Equal(QuestKit.giverMark(GIVER), "war3mapImported\\QuestYellow1.mdx", "ready mark")
			turnIn(h, q, 1300, QuestKit.COMPLETED)
			approach(h, q, QuestKit.ACTIVE)
			AT_Equal(q.state, QuestKit.COMPLETED, "askara quest is one-shot")
		end) end)
	end)

	AT_Test("frozen_valley_quest_ghosts", function()
		withChain({}, {"frozen_valley"}, function() withQuestHero(function(h)
			local q = take(h, "fv_ghosts")
			AT_Equal(q.total, 8 + udg_PlayersCount, "ghost kill count")
			for i = 1, q.total do
				killAsHero(h, i % 2 == 0 and "n019" or "ngh2")
			end
			AT_Equal(q.kills, q.total, "ghost kills")
			AT_Equal(q.state, QuestKit.DONE, "ghost objective")
			turnIn(h, q, 900, QuestKit.IDLE)
			AT_Equal(q.kills, 0, "ghost kills reset")
			AT_Check(approach(h, q, QuestKit.ACTIVE), "ghost quest not retaken")
			killAsHero(h, "n019")
			AT_Equal(q.kills, 1, "retaken quest counts again")
		end) end)
	end)

	AT_Test("frozen_valley_quest_balar", function()
		withChain({askara = QuestKit.COMPLETED, cronk = QuestKit.COMPLETED}, {}, function() withQuestHero(function(h)
			local q = take(h, "balar")
			killAsHero(h, "nfov")
			AT_Equal(q.state, QuestKit.DONE, "balar objective")
			local mark = #AT_Messages
			turnIn(h, q, 1800, QuestKit.COMPLETED)
			AT_Check(AT_MessagesSince(mark, "Alpha test completed") == nil, "alpha message moved to Grif")
		end) end)
	end)
end

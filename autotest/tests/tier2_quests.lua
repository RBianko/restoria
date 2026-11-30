do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local function remoteSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function clearItemsNear(x, y, radius)
		local r = Rect(x - radius, y - radius, x + radius, y + radius)
		EnumItemsInRect(r, nil, function()
			RemoveItem(GetEnumItem())
		end)
		RemoveRect(r)
	end

	local function withHero(code, level, fn)
		local x, y = remoteSpot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		Professions.grantSkills(hero)
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1], udg_PetHero[1] = previous, previousPet
		for _, u in ipairs({hero, current}) do
			if u ~= previous then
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

	-- The in-range event fires on entering, so every visit starts outside the range.
	local function visitMentor(unit, profession)
		local mentor = Professions.mentorOf(profession)
		AT_Check(mentor ~= nil, "no mentor unit for " .. profession.id)
		SetUnitPosition(unit, remoteSpot())
		AT_Wait(0.2)
		SetUnitPosition(unit, GetUnitX(mentor) + 100, GetUnitY(mentor))
		AT_Wait(0.5)
	end

	local function tier2Rows()
		local out = {}
		for i = 1, #Professions.list do
			local profession = Professions.list[i]
			if profession.tier == 2 then
				out[#out + 1] = profession
			end
		end
		return out
	end

	local function rowById(id)
		for i = 1, #Professions.list do
			if Professions.list[i].id == id then
				return Professions.list[i]
			end
		end
		return nil
	end

	AT_Test("tier2_quest_every_row_gated", function()
		local rows = tier2Rows()
		AT_Check(#rows > 0, "no tier-2 rows")
		for _, profession in ipairs(rows) do
			AT_Check(profession.questDone ~= nil, profession.id .. ": no quest gate")
			AT_Check(Tier2Quests.get(profession.id) ~= nil, profession.id .. ": no transition quest")
		end
	end)

	for _, profession in ipairs(tier2Rows()) do
		AT_Test("tier2_quest_gate_" .. profession.id, function()
			Tier2Quests.reset(P, profession.id)
			withHero(profession.from[1], profession.minLevel, function(old)
				local quest = Tier2Quests.get(profession.id)
				local since = #AT_Messages
				visitMentor(old, profession)
				AT_Equal(udg_HeroPlayer[1], old, "swapped before the quest")
				local record = Tier2Quests.record(P, profession.id)
				AT_Check(record ~= nil and not record.completed, "quest not started at the mentor")
				AT_Check(AT_MessagesSince(since, quest.startText) ~= nil, "no start text")
				AT_Check(AT_MessagesSince(since, Professions.message("quest", profession)) ~= nil, "no quest refusal message")
				visitMentor(old, profession)
				AT_Equal(udg_HeroPlayer[1], old, "swapped with the quest open")
				AT_Equal(GetUnitTypeId(old), profession.fromIds[1], "the tier-1 hero kept")
				Tier2Quests.complete(P, profession.id)
				visitMentor(old, profession)
				AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3), "no swap after the quest")
				AT_Equal(GetUnitTypeId(udg_HeroPlayer[1]), profession.toId, "tier-2 hero")
			end)
			Tier2Quests.reset(P, profession.id)
		end)
	end

	AT_Test("tier2_quest_level40_notice", function()
		local berserk = rowById("berserk")
		local next = Professions.nextOf(berserk.toId)
		AT_Check(#next > 0, "no tier-2 row after Berserk")
		withHero("H00B", 39, function(hero)
			local since = #AT_Messages
			SetHeroLevel(hero, 40, false)
			AT_Wait(0.2)
			for _, profession in ipairs(next) do
				local ready = Professions.message("ready", profession, berserk.mentorId)
				AT_Check(AT_MessagesSince(since, ready) ~= nil, "no level-40 notice '" .. ready .. "'")
			end
		end)
	end)

	AT_Test("tier2_quest_sorcerer_played", function()
		local sorcerer = rowById("sorcerer")
		local quest = Tier2Quests.get("sorcerer")
		Tier2Quests.reset(P, "sorcerer")
		withHero("H00H", 40, function(old)
			visitMentor(old, sorcerer)
			local record = Tier2Quests.record(P, "sorcerer")
			AT_Check(record ~= nil, "quest not started")
			local x, y = remoteSpot()
			SetUnitPosition(old, x, y)
			local goal = quest.objectives[1].count
			for n = 1, goal - 1 do
				local sowuh = CreateUnit(AGGRO, FourCC(n % 2 == 0 and "n003" or "n006"), x + 200, y, 0)
				KillUnit(sowuh)
				if n % 10 == 0 then
					AT_Wait(0.1)
				end
			end
			AT_Wait(0.3)
			AT_Equal(record.progress.counts[1], goal - 1, "deaths near the hero")
			local far = CreateUnit(AGGRO, FourCC("n006"), x + 2500, y, 0)
			KillUnit(far)
			local other = CreateUnit(AGGRO, FourCC("n001"), x + 200, y, 0)
			KillUnit(other)
			AT_Wait(0.3)
			AT_Equal(record.progress.counts[1], goal - 1, "a far death or another type counted")
			local since = #AT_Messages
			visitMentor(old, sorcerer)
			AT_Equal(udg_HeroPlayer[1], old, "swapped one kill short")
			AT_Check(AT_MessagesSince(since, "(" .. (goal - 1) .. "/" .. goal .. ")") ~= nil, "no progress line at the mentor")
			SetUnitPosition(old, x, y)
			KillUnit(CreateUnit(AGGRO, FourCC("n006"), x + 200, y, 0))
			AT_Wait(0.3)
			AT_Equal(record.progress.counts[1], goal, "last kill")
			since = #AT_Messages
			visitMentor(old, sorcerer)
			AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3), "no swap after the quest")
			AT_Equal(GetUnitTypeId(udg_HeroPlayer[1]), sorcerer.toId, "Sorcerer hero")
			AT_Check(record.completed and AT_MessagesSince(since, quest.endText) ~= nil, "quest completed with its end text")
			clearItemsNear(x, y, 3000)
		end)
		Tier2Quests.reset(P, "sorcerer")
	end)

	-- A placed boss would start its respawn and loot; a credited death of a spawned Askara proves the quest path.
	AT_Test("tier2_quest_defender_played", function()
		local defender = rowById("defender")
		Tier2Quests.reset(P, "defender")
		withHero("H00A", 40, function(old)
			visitMentor(old, defender)
			local record = Tier2Quests.record(P, "defender")
			AT_Check(record ~= nil, "quest not started")
			local x, y = remoteSpot()
			SetUnitPosition(old, x, y)
			local guardian = CreateUnit(AGGRO, FourCC("ndmu"), x + 300, y, 0)
			Tier2Quests.onDeath(guardian, nil)
			RemoveUnit(guardian)
			AT_Equal(record.progress.counts[1], 0, "another creep counted")
			local askara = CreateUnit(AGGRO, FourCC("ndqp"), x + 300, y, 0)
			PauseUnit(askara, true)
			Tier2Quests.onDeath(askara, old)
			RemoveUnit(askara)
			AT_Equal(record.progress.counts[1], 1, "Askara counted")
			visitMentor(old, defender)
			AT_Check(AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3), "no swap after the quest")
			AT_Equal(GetUnitTypeId(udg_HeroPlayer[1]), defender.toId, "Defender hero")
		end)
		Tier2Quests.reset(P, "defender")
	end)

	AT_Test("tier2_quest_dev_command", function()
		local rider = {id = "rider", tier = 2, mentorId = FourCC("h2M1")}
		Tier2Quests.reset(P, "rider")
		withHero("H00B", 40, function(hero)
			Tier2Quests.atMentor(rider, hero)
			AT_Check(not Tier2Quests.record(P, "rider").completed, "started, not done")
			AT_Check(AT_Chat(P, "-t2q") > 0, "-t2q not registered")
			AT_Check(Tier2Quests.record(P, "rider").completed, "-t2q finished the open quest")
			AT_Equal(Tier2Quests.atMentor(rider, hero), true, "gate open")
		end)
		Tier2Quests.reset(P, "rider")
	end)

	AT_Test("tier2_quest_collect_hand_in", function()
		local keeper = {id = "keeper", tier = 2, mentorId = FourCC("h2M1")}
		Tier2Quests.reset(P, "keeper")
		withHero("H00G", 40, function(hero)
			AT_Equal(Tier2Quests.atMentor(keeper, hero), false, "first visit starts the quest")
			local function give(code, charges)
				local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
				SetItemCharges(it, charges)
				Items.bind(it, P)
				UnitAddItem(hero, it)
				-- A stack that merges into one the hero holds is removed at once (type 0).
				AT_Check(UnitHasItem(hero, it) or GetItemTypeId(it) == 0, "refused " .. code)
				return it
			end
			local a = give("I03I", 4)
			AT_Equal(Tier2Quests.atMentor(keeper, hero), false, "4 of 10 shards")
			AT_Equal(GetItemCharges(a), 4, "nothing taken when short")
			local b = give("I03I", 9)
			local total = GetItemCharges(a) + (UnitHasItem(hero, b) and b ~= a and GetItemCharges(b) or 0)
			AT_Equal(total, 13, "setup: 13 shards")
			AT_Equal(Tier2Quests.atMentor(keeper, hero), true, "handed in and finished on one visit")
			local left = 0
			for slot = 0, 5 do
				local it = UnitItemInSlot(hero, slot)
				if it ~= nil and GetItemTypeId(it) == FourCC("I03I") then
					left = left + GetItemCharges(it)
				end
			end
			AT_Equal(left, 3, "shards left")
		end)
		Tier2Quests.reset(P, "keeper")
	end)
end

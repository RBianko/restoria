QuestKit = {}

do
	local RANGE = 150.00
	local LEVEL_WINDOW = 20
	local MARK_AVAILABLE = "war3mapImported\\QuestYellow0.mdx"
	local MARK_ACTIVE = "war3mapImported\\QuestYellow1_Portrait.mdx"
	local MARK_READY = "war3mapImported\\QuestYellow1.mdx"
	local REWARD_TEXT = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	local NEW_QUEST = "|cffffcc00New Quest|r"
	local COME_BACK = "|cFF999999Come back for your reward.|r"
	local COME_BACK_ITEM = "Come back for your reward"
	local QUEST_DONE = "|cff00ff00Quest completed!|r"
	local LEVEL_WRONG = "|cFF77BBFFYour level is outside this quest's range.|r"
	local LEVEL_WRONG_REWARD = "|cFF77BBFFYour level is outside this quest's range, no reward.|r"

	QuestKit.IDLE, QuestKit.ACTIVE, QuestKit.DONE, QuestKit.COMPLETED = 0, 1, 2, 3

	local givers = {}
	local giverById = {}
	local quests = {}
	local questById = {}

	function QuestKit.giver(def)
		assert(type(def.id) == "string" and giverById[def.id] == nil, "QuestKit.giver: missing or duplicate id " .. tostring(def.id))
		def.quests = {}
		givers[#givers + 1] = def
		giverById[def.id] = def
		return def
	end

	function QuestKit.define(def)
		assert(type(def.id) == "string" and questById[def.id] == nil, "QuestKit.define: missing or duplicate id " .. tostring(def.id))
		local giver = giverById[def.giver]
		assert(giver, "QuestKit.define " .. def.id .. ": unknown giver " .. tostring(def.giver))
		assert(type(def.count) == "number" and type(def.kill) == "table", "QuestKit.define " .. def.id .. ": needs count and kill")
		def.giverDef = giver
		def.killIds = {}
		for i = 1, #def.kill do
			def.killIds[FourCC(def.kill[i])] = true
		end
		def.state = QuestKit.IDLE
		def.kills = 0
		def.total = 0
		giver.quests[#giver.quests + 1] = def
		quests[#quests + 1] = def
		questById[def.id] = def
		return def
	end

	local function title(q)
		return q.name .. " [" .. q.tag .. "]"
	end

	local function inWindow(q, hero)
		local level = GetHeroLevel(hero)
		return level >= q.level - LEVEL_WINDOW and level <= q.level
	end

	local function levelLine(q)
		return "(Level |cffffcc00" .. (q.level - LEVEL_WINDOW) .. "-" .. q.level .. "|r) " .. title(q)
	end

	local function refreshMark(giver)
		if giver.mark then
			DestroyEffect(giver.mark)
			giver.mark = nil
		end
		local ready, available, active = false, false, false
		for i = 1, #giver.quests do
			local state = giver.quests[i].state
			ready = ready or state == QuestKit.DONE
			available = available or state == QuestKit.IDLE
			active = active or state == QuestKit.ACTIVE
		end
		local model = (ready and MARK_READY) or (available and MARK_AVAILABLE) or (active and MARK_ACTIVE) or nil
		if model and giver.unit then
			giver.mark = AddSpecialEffectTarget(model, giver.unit, "overhead")
		end
		giver.markModel = model
	end

	local function start(q, hero)
		q.state = QuestKit.ACTIVE
		q.kills = 0
		q.total = q.count + (q.perPlayer and udg_PlayersCount or 0)
		if q.handle then
			DestroyQuest(q.handle)
		end
		q.handle = CreateQuest()
		QuestSetTitle(q.handle, title(q))
		QuestSetDescription(q.handle, REWARD_TEXT)
		QuestSetIconPath(q.handle, q.icon)
		QuestSetRequired(q.handle, false)
		QuestSetDiscovered(q.handle, true)
		q.item = QuestCreateItem(q.handle)
		QuestItemSetDescription(q.item, q.objective)
		FlashQuestDialogButton()
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, q.startText)
		QuestMessageAllies(GetOwningPlayer(hero), bj_QUESTMESSAGE_DISCOVERED, NEW_QUEST .. ": " .. title(q))
	end

	local function reward(q, hero)
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, q.endText)
		QuestSetCompleted(q.handle, true)
		QuestItemSetCompleted(q.item, true)
		QuestMessageAllies(GetOwningPlayer(hero), bj_QUESTMESSAGE_UPDATED, QUEST_DONE)
		-- Shared progress: every playing hero in the level window is paid, wherever it is (same as the GUI quests).
		for i = 1, 7 do
			local p = Player(i - 1)
			if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
				local h = udg_HeroPlayer[i]
				if h and inWindow(q, h) then
					SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + q.gold)
					AddHeroXP(h, q.exp, true)
				else
					QuestMessageBJ(QuestPlayerForce(p), bj_QUESTMESSAGE_DISCOVERED, levelLine(q))
					DisplayTextToForce(QuestPlayerForce(p), LEVEL_WRONG_REWARD)
				end
			end
		end
		if q.repeatable then
			q.state = QuestKit.IDLE
			q.kills = 0
		else
			q.state = QuestKit.COMPLETED
		end
		if q.onComplete then
			q.onComplete(q, hero)
		end
	end

	-- One action per approach: turn in everything that is done, otherwise start the first open quest.
	function QuestKit.approach(giverId, hero)
		local giver = giverById[giverId]
		local turnedIn = false
		for i = 1, #giver.quests do
			local q = giver.quests[i]
			if q.state == QuestKit.DONE then
				reward(q, hero)
				turnedIn = true
			end
		end
		if not turnedIn then
			for i = 1, #giver.quests do
				local q = giver.quests[i]
				if q.state == QuestKit.IDLE then
					if inWindow(q, hero) then
						start(q, hero)
					else
						local force = QuestPlayerForce(GetOwningPlayer(hero))
						QuestMessageBJ(force, bj_QUESTMESSAGE_DISCOVERED, levelLine(q))
						DisplayTextToForce(force, LEVEL_WRONG)
					end
					break
				end
			end
		end
		refreshMark(giver)
	end

	function QuestKit.onDeath(dying, killer)
		local typeId = GetUnitTypeId(dying)
		for i = 1, #quests do
			local q = quests[i]
			if q.state == QuestKit.ACTIVE and q.killIds[typeId] and q.kills < q.total then
				q.kills = q.kills + 1
				local owner = killer and GetOwningPlayer(killer)
				if owner then
					DisplayTextToAllies(owner, "|cffffcc00You killed|r " .. q.kills .. "/" .. q.total .. " " .. q.creep)
				end
				if q.kills == q.total then
					q.state = QuestKit.DONE
					QuestItemSetCompleted(q.item, true)
					q.item = QuestCreateItem(q.handle)
					QuestItemSetDescription(q.item, COME_BACK_ITEM)
					if owner then
						QuestMessageAllies(owner, bj_QUESTMESSAGE_UPDATED, COME_BACK)
					end
					refreshMark(q.giverDef)
				end
			end
		end
	end

	function QuestKit.get(id)
		return questById[id]
	end

	function QuestKit.giverUnit(id)
		return giverById[id].unit
	end

	function QuestKit.giverMark(id)
		return giverById[id].markModel
	end

	local function findGiver(giver)
		local best, bestDistance = nil, 64.00
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, giver.x, giver.y, bestDistance, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(giver.type) then
				local dx, dy = GetUnitX(u) - giver.x, GetUnitY(u) - giver.y
				local d = math.sqrt(dx * dx + dy * dy)
				if d <= bestDistance then
					best, bestDistance = u, d
				end
			end
		end)
		DestroyGroup(g)
		return best
	end

	function QuestKit.init()
		for i = 1, #givers do
			local giver = givers[i]
			giver.unit = findGiver(giver)
			assert(giver.unit, "QuestKit: giver " .. giver.id .. " (" .. giver.type .. ") not found")
			local t = CreateTrigger()
			TriggerRegisterUnitInRange(t, giver.unit, RANGE, nil)
			TriggerAddAction(t, function()
				local hero = GetTriggerUnit()
				if IsUnitType(hero, UNIT_TYPE_HERO) and GetUnitTypeId(hero) ~= FourCC("U002") then
					QuestKit.approach(giver.id, hero)
				end
			end)
			refreshMark(giver)
		end
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(dying)
			QuestKit.onDeath(dying, GetKillingUnit())
		end)
	end
end

Tier2Quests = {}

do
	local CREDIT_RANGE = 1500.00
	local TEXT_TIME = 30.00
	local NEW_QUEST = "|cffffcc00New Quest|r"
	local QUEST_DONE = "|cff00ff00Quest completed!|r"

	local DRAENEI = {"ndrf", "ndrw", "ndrs", "ndrd", "ndrp", "ndrm", "ndrh"}
	local BANDITS = {"n00J", "n00K"}

	-- Keyed by profession id; a row whose profession is not on the map is never used.
	local QUESTS = {
		{id = "fallen", name = "Into the Frost", icon = "ReplaceableTextures\\CommandButtons\\BTNRevenant.blp",
			objectives = {{kill = {"n019", "n01A"}, count = 20, label = "Frost Wraiths or Frostbound Guardians"}},
			startText = "Strength that fears its own end is no strength at all. Walk among the frozen dead of the Frozen Valley and break 20 Frost Wraiths or Frostbound Guardians. Come back when the cold no longer frightens you.",
			endText = "You have walked with the dead and returned. Take the oath of the Fallen."},
		{id = "defender", name = "Shield Against the Silence", icon = "ReplaceableTextures\\CommandButtons\\BTNSilence.blp",
			objectives = {{kill = {"ndqp"}, count = 1, label = "Askara"}},
			startText = "A Defender stands where others fall. Askara silences every voice in the Frozen Valley and calls the dead to her side. Stand before her, take her blows, and bring her down.",
			endText = "Askara is silent forever, and you are still standing. That is the whole lesson. You are a Defender now."},
		{id = "paladin", name = "Light in the Valley", icon = "ReplaceableTextures\\CommandButtons\\BTNHolyBolt.blp",
			objectives = {
				{kill = {"ngh2"}, count = 10, label = "Cold Ghosts"},
				{kill = {"ndmu"}, count = 15, label = "Fallen Guardians"},
			},
			startText = "Light that only heals is half a blessing. The Frozen Valley is full of restless souls: lay 10 Cold Ghosts and 15 Fallen Guardians to rest, and return to me.",
			endText = "The valley is a little warmer for your passing. Rise as a Paladin."},
		{id = "overlord", name = "The Seers' Secrets", icon = "ReplaceableTextures\\CommandButtons\\BTNDeathCoil.blp",
			objectives = {{kill = {"ndrs"}, count = 5, label = "Draenei Seers"}},
			startText = "The draenei seers guard secrets an Overlord must own. Hunt down 5 Draenei Seers and take what they know. Their kin will return to their camp, so be patient.",
			endText = "Their secrets are yours now. Use them well, Overlord."},
		{id = "warcrafter", name = "The Runebound Pact", icon = "ReplaceableTextures\\CommandButtons\\BTNAmuletOftheWild.blp",
			objectives = {{collect = "I033", count = 1, label = "Runebound Amulet"}},
			startText = "A Warcrafter seals every pact with runes. Buy a Runebound Amulet and bring it to me, and I will bind your spirit to the war drums.",
			endText = "The runes accept you. The drums of war answer to a Warcrafter now."},
		{id = "seer", name = "Visions of the Draenei", icon = "ReplaceableTextures\\CommandButtons\\BTNOrbOfLightning.blp",
			objectives = {{kill = DRAENEI, count = 35, label = "Draenei"}},
			startText = "The draenei see the storm before it comes. Break 35 of them, any you find, and their visions will flow to you. Return when the sky speaks to you.",
			endText = "You see the lightning before it falls. Welcome, Seer."},
		{id = "rider", name = "Run with the Pack", icon = "ReplaceableTextures\\CommandButtons\\BTNSpiritWolf.blp",
			objectives = {{kill = {"nsw3"}, count = 1, label = "Cronk"}},
			startText = "A Rider leads the charge, and a leader must beat the strongest of the pack. Hunt Cronk, the Hound of the Hounds, in the Frozen Valley and come back to me.",
			endText = "The pack has a new leader. Mount up, Rider."},
		{id = "soul_warden", name = "Spirits of the Road", icon = "ReplaceableTextures\\CommandButtons\\BTNSpiritOfVengeance.blp",
			objectives = {{kill = BANDITS, count = 30, label = "Bandits or Burgals"}},
			startText = "Every robbed traveller leaves a restless spirit on the road. Strike down 30 Bandits or Burgals at the Bandit Camps, and their victims will follow you as a Soul Warden.",
			endText = "The spirits of the road follow you now. Guard them well, Soul Warden."},
		{id = "keeper", name = "Shards of Winter", icon = "ReplaceableTextures\\CommandButtons\\BTNGlacier.blp",
			objectives = {{collect = "I03I", count = 10, label = "Frost Shards"}},
			startText = "A Keeper tends life even where winter rules. Bring me 10 Frost Shards from the Frozen Valley, and I will teach you to make them bloom.",
			endText = "Even ice can grow under your hands. You are a Keeper now."},
		{id = "sorcerer", name = "Wild Energy", icon = "ReplaceableTextures\\CommandButtons\\BTNWispSplode.blp",
			objectives = {{kill = {"n006", "n003"}, count = 50, label = "Sowuh or Wild Owls"}},
			startText = "The owls of the Magic Grove hold wild energy that a Sorcerer must learn to master. Destroy 50 Sowuh or Wild Owls and feel their power flow into you. They return to their woods quickly.",
			endText = "The wild energy obeys you. You are a Sorcerer now."},
		{id = "herald", name = "The Dawnlight Chalice", icon = "ReplaceableTextures\\CommandButtons\\BTNPotionOfRestoration.blp",
			objectives = {{collect = "I032", count = 1, label = "Dawnlight Chalice"}},
			startText = "Every Herald carries the light of dawn. Buy a Dawnlight Chalice and bring it to me, and the first light will travel with you.",
			endText = "The dawn walks beside you. Go, Herald."},
		{id = "prophet", name = "The Bandit Lord", icon = "ReplaceableTextures\\CommandButtons\\BTNHeroBlademaster.blp",
			objectives = {{kill = {"n000"}, count = 1, label = "Cospar"}},
			startText = "A Prophet sees the end of every tyrant. Cospar, the Bandits Lord, still rules his camp. Gather your companions, bring his end about and return to me.",
			endText = "You saw his end, and it came. You are a Prophet now."},
		{id = "sniper", name = "Marksman's Mark", icon = "ReplaceableTextures\\CommandButtons\\BTNMarksmanship.blp",
			objectives = {{kill = {"n00K"}, count = 20, label = "Burgals"}},
			startText = "A Sniper never misses twice. The Burgals of the Bandit Camps are your practice: take down 20 of them and come back with a steady hand.",
			endText = "Twenty marks, twenty hits. You are a Sniper now."},
		{id = "damned", name = "Cold Company", icon = "ReplaceableTextures\\CommandButtons\\BTNBansheeRanger.blp",
			objectives = {{kill = {"ngh2"}, count = 25, label = "Cold Ghosts"}},
			startText = "The Damned keep company with the dead. Free 25 Cold Ghosts in the Frozen Valley and bind their cold to your curse.",
			endText = "Their cold is yours to command. You are one of the Damned now."},
	}

	local byId = {}

	function Tier2Quests.compile(rows)
		local list, ids = {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Tier2Quests: row " .. i .. " (" .. tostring(row.id) .. ")"
			assert(type(row.id) == "string" and ids[row.id] == nil, name .. ": missing or duplicate id")
			assert(type(row.name) == "string" and type(row.icon) == "string", name .. ": needs name and icon")
			assert(type(row.startText) == "string" and type(row.endText) == "string", name .. ": needs startText and endText")
			local quest = {id = row.id, name = row.name, icon = row.icon, startText = row.startText, endText = row.endText,
				objectives = QuestKit.compileObjectives(row.objectives, name)}
			ids[row.id] = quest
			list[i] = quest
		end
		return list, ids
	end

	Tier2Quests.list, byId = Tier2Quests.compile(QUESTS)

	function Tier2Quests.get(id)
		return byId[id]
	end

	-- records[pid][profession id] = {progress, completed, handle, items}
	local records = {}

	local function recordOf(player, id)
		local pid = GetPlayerId(player)
		local own = records[pid]
		if own == nil then
			own = {}
			records[pid] = own
		end
		return own, own[id]
	end

	function Tier2Quests.record(player, id)
		return select(2, recordOf(player, id))
	end

	local function line(quest, i, count)
		local o = quest.objectives[i]
		local verb = o.typeId ~= nil and "Bring" or "Kill"
		return verb .. " |cffffcc00" .. o.label .. "|r (" .. count .. "/" .. o.count .. ")"
	end

	local function say(player, text)
		DisplayTimedTextToPlayer(player, 0, 0, TEXT_TIME, text)
	end

	local function speaker(profession)
		return GetObjectName(profession.mentorId) .. ": "
	end

	local function openLog(player, quest, record)
		local handle = CreateQuest()
		QuestSetTitle(handle, quest.name .. " [|cFFC22700Transition|r]")
		QuestSetDescription(handle, "|cffffcc00Reward|r: a new profession")
		QuestSetIconPath(handle, quest.icon)
		QuestSetRequired(handle, false)
		QuestSetDiscovered(handle, true)
		-- Quest handles are global; the entry is shown only on its owner's screen.
		QuestSetEnabled(handle, GetLocalPlayer() == player)
		record.handle = handle
		record.items = {}
		for i = 1, #quest.objectives do
			record.items[i] = QuestCreateItem(handle)
			QuestItemSetDescription(record.items[i], line(quest, i, 0))
		end
		if GetLocalPlayer() == player then
			FlashQuestDialogButton()
		end
	end

	local function refreshItem(quest, record, i)
		if record.items ~= nil and record.items[i] ~= nil then
			QuestItemSetDescription(record.items[i], line(quest, i, record.progress.counts[i]))
			QuestItemSetCompleted(record.items[i], record.progress.counts[i] >= quest.objectives[i].count)
		end
	end

	local function start(player, quest, profession)
		local own = recordOf(player, quest.id)
		local record = {progress = QuestKit.newProgress(quest.objectives), completed = false}
		own[quest.id] = record
		openLog(player, quest, record)
		say(player, speaker(profession) .. quest.startText)
		say(player, NEW_QUEST .. ": " .. quest.name)
		for i = 1, #quest.objectives do
			say(player, line(quest, i, 0))
		end
		return record
	end

	local function finish(player, quest, record, profession)
		record.completed = true
		if record.handle ~= nil then
			QuestSetCompleted(record.handle, true)
		end
		say(player, speaker(profession) .. quest.endText)
		say(player, QUEST_DONE)
	end

	local function slotsOf(hero)
		local slots = {}
		local function add(unit)
			if unit == nil then
				return
			end
			for slot = 0, bj_MAX_INVENTORY - 1 do
				local item = UnitItemInSlot(unit, slot)
				if item ~= nil then
					slots[#slots + 1] = {typeId = GetItemTypeId(item), charges = GetItemCharges(item), item = item}
				end
			end
		end
		add(hero)
		add(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(hero))])
		return slots
	end

	local function handIn(player, quest, record, hero)
		local plans, handed = QuestKit.handInObjectives(quest.objectives, record.progress, slotsOf(hero))
		for i = 1, #plans do
			local step = plans[i]
			if step.remove then
				RemoveItem(step.slot.item)
			else
				SetItemCharges(step.slot.item, GetItemCharges(step.slot.item) - step.take)
			end
		end
		for i = 1, #handed do
			refreshItem(quest, record, handed[i])
			say(player, "|cffffcc00Handed in|r: " .. quest.objectives[handed[i]].label)
		end
	end

	-- The profession's questDone hook, called at the tier-2 mentor once base, level and book checks pass.
	function Tier2Quests.atMentor(profession, hero)
		local player = GetOwningPlayer(hero)
		local quest = byId[profession.id]
		if quest == nil then
			return false
		end
		local _, record = recordOf(player, quest.id)
		if record == nil then
			start(player, quest, profession)
			return false
		end
		if record.completed then
			return true
		end
		handIn(player, quest, record, hero)
		if QuestKit.objectivesDone(quest.objectives, record.progress) then
			finish(player, quest, record, profession)
			return true
		end
		for i = 1, #quest.objectives do
			if record.progress.counts[i] < quest.objectives[i].count then
				say(player, line(quest, i, record.progress.counts[i]))
			end
		end
		return false
	end

	local function credit(player, typeId)
		local own = records[GetPlayerId(player)]
		if own == nil then
			return
		end
		for q = 1, #Tier2Quests.list do
			local quest = Tier2Quests.list[q]
			local record = own[quest.id]
			if record ~= nil and not record.completed then
				local i = QuestKit.creditKill(quest.objectives, record.progress, typeId)
				if i ~= nil then
					refreshItem(quest, record, i)
					say(player, "|cffffcc00" .. quest.name .. "|r: " .. line(quest, i, record.progress.counts[i]))
					if QuestKit.objectivesDone(quest.objectives, record.progress) then
						say(player, "|cFF999999Return to your mentor.|r")
					end
				end
			end
		end
	end

	-- Party credit: the killer's owner and every player whose hero is alive within CREDIT_RANGE of the death.
	function Tier2Quests.onDeath(dying, killer)
		if IsUnitHidden(dying) then
			return
		end
		local typeId = GetUnitTypeId(dying)
		local x, y = GetUnitX(dying), GetUnitY(dying)
		local killerOwner = killer ~= nil and GetOwningPlayer(killer) or nil
		for pid = 0, bj_MAX_PLAYERS - 1 do
			local player = Player(pid)
			if records[pid] ~= nil then
				local hero = udg_HeroPlayer[pid + 1]
				local near = false
				if hero ~= nil and UnitAlive(hero) then
					local dx, dy = GetUnitX(hero) - x, GetUnitY(hero) - y
					near = dx * dx + dy * dy <= CREDIT_RANGE * CREDIT_RANGE
				end
				if near or killerOwner == player then
					credit(player, typeId)
				end
			end
		end
	end

	-- Test and dev bypass: the quest counts as finished for this player.
	function Tier2Quests.complete(player, id)
		local own = recordOf(player, id)
		local record = own[id]
		if record == nil then
			local quest = byId[id]
			record = {progress = QuestKit.newProgress(quest ~= nil and quest.objectives or {}), completed = true}
			own[id] = record
		end
		record.completed = true
		if record.handle ~= nil then
			QuestSetCompleted(record.handle, true)
		end
	end

	function Tier2Quests.reset(player, id)
		local own, record = recordOf(player, id)
		if record ~= nil and record.handle ~= nil then
			DestroyQuest(record.handle)
		end
		own[id] = nil
	end

	-- Gates every tier-2 or higher row once; a row with its own questDone keeps it.
	function Tier2Quests.install(professions)
		local gated = 0
		for i = 1, #professions do
			local profession = professions[i]
			if profession.tier >= 2 and profession.questDone == nil then
				profession.questDone = function(hero)
					return Tier2Quests.atMentor(profession, hero)
				end
				gated = gated + 1
			end
		end
		return gated
	end

	Tier2Quests.install(Professions.list)

	function Tier2Quests.unknownItems(probe)
		local unknown = {}
		for q = 1, #Tier2Quests.list do
			local objectives = Tier2Quests.list[q].objectives
			for i = 1, #objectives do
				if objectives[i].typeId ~= nil and not probe(objectives[i].typeId) then
					unknown[#unknown + 1] = objectives[i].code
				end
			end
		end
		return unknown
	end

	function Tier2Quests.init()
		local unknown = Tier2Quests.unknownItems(function(typeId)
			local item = CreateItem(typeId, 0, 0)
			if item == nil then
				return false
			end
			RemoveItem(item)
			return true
		end)
		assert(#unknown == 0, "Tier2Quests: unknown item types " .. table.concat(unknown, ", "))
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(dying)
			Tier2Quests.onDeath(dying, GetKillingUnit())
		end)
		if not DEV_MODE then
			return
		end
		local trig = CreateTrigger()
		for i = 0, bj_MAX_PLAYERS - 1 do
			TriggerRegisterPlayerChatEvent(trig, Player(i), "-t2q", true)
		end
		TriggerAddAction(trig, function()
			local player = GetTriggerPlayer()
			local own = records[GetPlayerId(player)] or {}
			for q = 1, #Tier2Quests.list do
				local id = Tier2Quests.list[q].id
				if own[id] ~= nil and not own[id].completed then
					Tier2Quests.complete(player, id)
					say(player, "|cffffcc00" .. Tier2Quests.list[q].name .. "|r: done (dev)")
				end
			end
		end)
	end
end

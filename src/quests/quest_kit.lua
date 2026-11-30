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

	local ROW_KEYS = {
		id = true, plan = true, giver = true, name = true, tag = true, objective = true, icon = true, creep = true,
		kill = true, count = true, visit = true, collect = true, perPlayer = true, repeatable = true,
		level = true, minLevel = true, gold = true, exp = true, items = true, startText = true, endText = true, onComplete = true,
		heroItem = true,
	}
	local COLLECT_KEYS = {item = true, count = true, from = true, chance = true}

	local givers = {}
	local giverById = {}
	local quests = {}
	local questById = {}

	QuestKit.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	local function isCode(code)
		return type(code) == "string" and code:match("^%w%w%w%w$") ~= nil
	end

	local function isChance(chance)
		return type(chance) == "number" and chance > 0 and chance <= 100
	end

	function QuestKit.giver(def)
		assert(type(def.id) == "string" and giverById[def.id] == nil, "QuestKit.giver: missing or duplicate id " .. tostring(def.id))
		def.quests = {}
		def.visits = {}
		givers[#givers + 1] = def
		giverById[def.id] = def
		return def
	end

	local function compileCollect(c, name)
		assert(type(c) == "table", name .. ": collect must be a table")
		for key in pairs(c) do
			assert(COLLECT_KEYS[key], name .. ": unknown collect field " .. tostring(key))
		end
		assert(isCode(c.item), name .. ": collect item " .. tostring(c.item) .. " is not a rawcode")
		assert(math.type(c.count) == "integer" and c.count >= 1, name .. ": collect count must be a positive integer")
		local from = nil
		if c.from ~= nil then
			assert(type(c.from) == "table" and #c.from > 0, name .. ": collect from must list unit types")
			assert(isChance(c.chance), name .. ": collect chance must be above 0 and at most 100")
			from = {}
			for i = 1, #c.from do
				assert(isCode(c.from[i]), name .. ": collect from " .. tostring(c.from[i]) .. " is not a rawcode")
				from[FourCC(c.from[i])] = true
			end
		else
			assert(c.chance == nil, name .. ": collect chance needs from")
		end
		return {code = c.item, typeId = FourCC(c.item), count = c.count, from = from, chance = c.chance}
	end

	local function compileItems(items, name)
		assert(type(items) == "table" and #items > 0, name .. ": items must list {item, chance} entries")
		local list, sum = {}, 0
		for i = 1, #items do
			local entry = items[i]
			assert(type(entry) == "table" and isCode(entry[1]), name .. ": items entry " .. i .. " is not an item rawcode")
			assert(isChance(entry[2]) and entry[3] == nil, name .. ": items entry " .. i .. " chance must be above 0 and at most 100")
			sum = sum + entry[2]
			list[i] = {code = entry[1], typeId = FourCC(entry[1]), chance = entry[2]}
		end
		assert(sum <= 100, name .. ": items chances add up to more than 100")
		return list
	end

	function QuestKit.define(def)
		assert(type(def.id) == "string" and questById[def.id] == nil, "QuestKit.define: missing or duplicate id " .. tostring(def.id))
		local name = "QuestKit.define " .. def.id
		for key in pairs(def) do
			assert(ROW_KEYS[key], name .. ": unknown field " .. tostring(key))
		end
		local giver = giverById[def.giver]
		assert(giver, name .. ": unknown giver " .. tostring(def.giver))
		local objectives = (def.kill ~= nil and 1 or 0) + (def.visit ~= nil and 1 or 0) + (def.collect ~= nil and 1 or 0)
		assert(objectives == 1, name .. ": needs exactly one of kill, visit, collect")
		assert(math.type(def.level) == "integer", name .. ": level must be an integer")
		def.minLevel = def.minLevel or def.level - LEVEL_WINDOW
		assert(math.type(def.minLevel) == "integer" and def.minLevel <= def.level, name .. ": minLevel must be an integer not above level")
		def.killIds = {}
		if def.kill ~= nil then
			assert(type(def.count) == "number" and type(def.kill) == "table", name .. ": needs count and kill")
			for i = 1, #def.kill do
				def.killIds[FourCC(def.kill[i])] = true
			end
		else
			assert(def.count == nil, name .. ": count belongs to kill quests")
		end
		if def.visit ~= nil then
			local target = giverById[def.visit]
			assert(target and target ~= giver, name .. ": visit must name another giver, not " .. tostring(def.visit))
			assert(not def.perPlayer, name .. ": perPlayer does not apply to visit")
			target.visits[#target.visits + 1] = def
		end
		if def.collect ~= nil then
			def.collectRow = compileCollect(def.collect, name)
		end
		if def.items ~= nil then
			def.rewardItems = compileItems(def.items, name)
		end
		if def.heroItem ~= nil then
			assert(isCode(def.heroItem), name .. ": heroItem " .. tostring(def.heroItem) .. " is not an item rawcode")
			def.heroItemId = FourCC(def.heroItem)
		end
		def.giverDef = giver
		def.state = QuestKit.IDLE
		def.kills = 0
		def.total = 0
		giver.quests[#giver.quests + 1] = def
		quests[#quests + 1] = def
		questById[def.id] = def
		return def
	end

	-- One random number over the summed chances: at most one item, exactly the listed chance each.
	function QuestKit.rollItem(list, random)
		if list == nil then
			return nil
		end
		local r, upTo = random(), 0
		for i = 1, #list do
			upTo = upTo + list[i].chance
			if r <= upTo then
				return list[i]
			end
		end
		return nil
	end

	-- Charges are taken in slot order; an item with 0 charges counts as one.
	function QuestKit.takePlan(slots, typeId, count)
		local held, plan = 0, {}
		for i = 1, #slots do
			local entry = slots[i]
			if entry.typeId == typeId then
				local units = math.max(entry.charges, 1)
				local take = math.min(units, count - held)
				if take > 0 then
					plan[#plan + 1] = {slot = entry, take = take, remove = take == units}
				end
				held = held + units
			end
		end
		return held >= count and plan or nil, held
	end

	local OBJECTIVE_KEYS = {kill = true, collect = true, count = true, label = true}

	-- Objectives of a personal quest, all tracked at once: kill = {types} or collect = "<item>", count, label.
	function QuestKit.compileObjectives(list, name)
		assert(type(list) == "table" and #list > 0, name .. ": objectives must be a non-empty list")
		local out = {}
		for i = 1, #list do
			local o = list[i]
			local where = name .. ": objective " .. i
			assert(type(o) == "table", where .. " must be a table")
			for key in pairs(o) do
				assert(OBJECTIVE_KEYS[key], where .. ": unknown field " .. tostring(key))
			end
			assert(type(o.label) == "string" and o.label ~= "", where .. ": label must be a non-empty string")
			assert(math.type(o.count) == "integer" and o.count >= 1, where .. ": count must be a positive integer")
			assert((o.kill ~= nil) ~= (o.collect ~= nil), where .. ": needs exactly one of kill, collect")
			local entry = {label = o.label, count = o.count}
			if o.kill ~= nil then
				assert(type(o.kill) == "table" and #o.kill > 0, where .. ": kill must list unit types")
				entry.killIds = {}
				for j = 1, #o.kill do
					assert(isCode(o.kill[j]), where .. ": kill " .. tostring(o.kill[j]) .. " is not a rawcode")
					entry.killIds[FourCC(o.kill[j])] = true
				end
			else
				assert(isCode(o.collect), where .. ": collect " .. tostring(o.collect) .. " is not a rawcode")
				entry.code = o.collect
				entry.typeId = FourCC(o.collect)
			end
			out[i] = entry
		end
		return out
	end

	function QuestKit.newProgress(objectives)
		local counts = {}
		for i = 1, #objectives do
			counts[i] = 0
		end
		return {counts = counts}
	end

	-- One death counts once: for the first unfinished kill objective that lists its type. Returns that index.
	function QuestKit.creditKill(objectives, progress, typeId)
		for i = 1, #objectives do
			local o = objectives[i]
			if o.killIds ~= nil and o.killIds[typeId] and progress.counts[i] < o.count then
				progress.counts[i] = progress.counts[i] + 1
				return i
			end
		end
		return nil
	end

	-- Hands in every collect objective the slots fully cover; returns the removal plans and the handed-in indices.
	function QuestKit.handInObjectives(objectives, progress, slots)
		local plans, handed = {}, {}
		for i = 1, #objectives do
			local o = objectives[i]
			if o.typeId ~= nil and progress.counts[i] < o.count then
				local plan = QuestKit.takePlan(slots, o.typeId, o.count)
				if plan ~= nil then
					progress.counts[i] = o.count
					handed[#handed + 1] = i
					for j = 1, #plan do
						plans[#plans + 1] = plan[j]
						plan[j].slot.charges = math.max(plan[j].slot.charges, 1) - plan[j].take
						if plan[j].remove then
							plan[j].slot.typeId = nil
						end
					end
				end
			end
		end
		return plans, handed
	end

	function QuestKit.objectivesDone(objectives, progress)
		for i = 1, #objectives do
			if progress.counts[i] < objectives[i].count then
				return false
			end
		end
		return true
	end

	local function title(q)
		return q.name .. " [" .. q.tag .. "]"
	end

	local function inWindow(q, hero)
		local level = GetHeroLevel(hero)
		return level >= q.minLevel and level <= q.level
	end

	local function levelLine(q)
		return "(Level |cffffcc00" .. q.minLevel .. "-" .. q.level .. "|r) " .. title(q)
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
			available = available or (state == QuestKit.IDLE and not giver.quests[i].blocked)
			active = active or state == QuestKit.ACTIVE
		end
		for i = 1, #giver.visits do
			ready = ready or giver.visits[i].state == QuestKit.ACTIVE
		end
		local model = (ready and MARK_READY) or (available and MARK_AVAILABLE) or (active and MARK_ACTIVE) or nil
		if model and giver.unit then
			giver.mark = AddSpecialEffectTarget(model, giver.unit, "overhead")
		end
		giver.markModel = model
	end

	local function goal(q)
		local base = (q.visit and 1) or (q.collectRow and q.collectRow.count) or q.count
		return base + (q.perPlayer and udg_PlayersCount or 0)
	end

	local function start(q, hero)
		q.state = QuestKit.ACTIVE
		q.kills = 0
		q.total = goal(q)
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
					if q.heroItemId ~= nil then
						local it = CreateItem(q.heroItemId, GetUnitX(h), GetUnitY(h))
						Items.bind(it, p)
						UnitAddItem(h, it)
					end
				else
					QuestMessageBJ(QuestPlayerForce(p), bj_QUESTMESSAGE_DISCOVERED, levelLine(q))
					DisplayTextToForce(QuestPlayerForce(p), LEVEL_WRONG_REWARD)
				end
			end
		end
		local won = QuestKit.rollItem(q.rewardItems, QuestKit.random)
		if won then
			Items.bind(CreateItem(won.typeId, GetUnitX(hero), GetUnitY(hero)), GetOwningPlayer(hero))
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

	local function addSlots(slots, unit)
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

	-- The turning-in hero's slots, then its pet's open bag (as Craft counts them).
	local function handIn(q, hero)
		local owner = GetOwningPlayer(hero)
		local slots = {}
		addSlots(slots, hero)
		addSlots(slots, udg_Pet[GetConvertedPlayerId(owner)])
		local plan, held = QuestKit.takePlan(slots, q.collectRow.typeId, q.total)
		if plan == nil then
			DisplayTextToAllies(owner, "|cffffcc00You have|r " .. held .. "/" .. q.total .. " " .. q.creep)
			return false
		end
		for i = 1, #plan do
			local step = plan[i]
			if step.remove then
				RemoveItem(step.slot.item)
			else
				SetItemCharges(step.slot.item, GetItemCharges(step.slot.item) - step.take)
			end
		end
		q.kills = q.total
		return true
	end

	-- A visit to a giver that is not on the map could never be turned in, so such a quest is never offered.
	function QuestKit.blockUnreachable()
		for i = 1, #quests do
			local q = quests[i]
			q.blocked = q.visit ~= nil and giverById[q.visit].unit == nil or nil
		end
	end

	-- One-shot rows before repeatables, so a repeatable never blocks a chain; the first one in the hero's window starts.
	local function nextQuest(giver, hero)
		local first = nil
		for pass = 1, 2 do
			for i = 1, #giver.quests do
				local q = giver.quests[i]
				if q.state == QuestKit.IDLE and not q.blocked and (q.repeatable == true) == (pass == 2) then
					first = first or q
					if inWindow(q, hero) then
						return q
					end
				end
			end
		end
		return nil, first
	end

	-- One action per approach: turn in everything that is done, otherwise start the next open quest.
	function QuestKit.approach(giverId, hero)
		local giver = giverById[giverId]
		local touched = {giver}
		local turnedIn = false
		for i = 1, #giver.visits do
			local q = giver.visits[i]
			if q.state == QuestKit.ACTIVE then
				q.kills = q.total
				reward(q, hero)
				turnedIn = true
				touched[#touched + 1] = q.giverDef
			end
		end
		for i = 1, #giver.quests do
			local q = giver.quests[i]
			if q.state == QuestKit.DONE or (q.state == QuestKit.ACTIVE and q.collectRow and handIn(q, hero)) then
				reward(q, hero)
				turnedIn = true
			end
		end
		if not turnedIn then
			local q, outside = nextQuest(giver, hero)
			if q then
				start(q, hero)
				if q.visit then
					touched[#touched + 1] = giverById[q.visit]
				end
			elseif outside then
				local force = QuestPlayerForce(GetOwningPlayer(hero))
				QuestMessageBJ(force, bj_QUESTMESSAGE_DISCOVERED, levelLine(outside))
				DisplayTextToForce(force, LEVEL_WRONG)
			end
		end
		for i = 1, #touched do
			refreshMark(touched[i])
		end
	end

	function QuestKit.onDeath(dying, killer)
		local typeId = GetUnitTypeId(dying)
		for i = 1, #quests do
			local q = quests[i]
			local c = q.collectRow
			if q.state == QuestKit.ACTIVE and c and c.from and c.from[typeId] and not IsUnitHidden(dying) and QuestKit.random() <= c.chance then
				CreateItem(c.typeId, GetUnitX(dying), GetUnitY(dying))
			end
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

	local function findByType(code)
		local found = nil
		local g = CreateGroup()
		GroupEnumUnitsInRect(g, bj_mapInitialPlayableArea, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if found == nil and GetUnitTypeId(u) == FourCC(code) then
				found = u
			end
		end)
		DestroyGroup(g)
		return found
	end

	-- Without coordinates the giver is the unit of its type anywhere on the map (one NPC per type).
	local function findGiver(giver)
		if giver.x == nil then
			return findByType(giver.type)
		end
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

	function QuestKit.unknownItems(probe)
		local unknown, checked = {}, {}
		local function check(entry)
			if not checked[entry.code] then
				checked[entry.code] = true
				if not probe(entry.typeId) then
					unknown[#unknown + 1] = entry.code
				end
			end
		end
		for i = 1, #quests do
			local q = quests[i]
			if q.collectRow then
				check(q.collectRow)
			end
			for j = 1, #(q.rewardItems or {}) do
				check(q.rewardItems[j])
			end
			if q.heroItemId ~= nil then
				check({code = q.heroItem, typeId = q.heroItemId})
			end
		end
		return unknown
	end

	function QuestKit.init()
		local unknown = QuestKit.unknownItems(function(typeId)
			local item = CreateItem(typeId, 0, 0)
			if item == nil then
				return false
			end
			RemoveItem(item)
			return true
		end)
		assert(#unknown == 0, "QuestKit: unknown item types " .. table.concat(unknown, ", "))
		local missing = {}
		for i = 1, #givers do
			local giver = givers[i]
			giver.unit = findGiver(giver)
			if giver.unit == nil then
				missing[#missing + 1] = giver.id .. " (" .. giver.type .. ")"
			else
				local t = CreateTrigger()
				TriggerRegisterUnitInRange(t, giver.unit, RANGE, nil)
				TriggerAddAction(t, function()
					local hero = GetTriggerUnit()
					if IsUnitType(hero, UNIT_TYPE_HERO) and GetUnitTypeId(hero) ~= FourCC("U002") then
						QuestKit.approach(giver.id, hero)
					end
				end)
			end
		end
		QuestKit.blockUnreachable()
		for i = 1, #givers do
			refreshMark(givers[i])
		end
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(dying)
			QuestKit.onDeath(dying, GetKillingUnit())
		end)
		if #missing > 0 then
			error("QuestKit: givers not found, their quests are off: " .. table.concat(missing, ", "))
		end
	end
end

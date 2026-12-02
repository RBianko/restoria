Chain = {}

do
	Chain.GATES = {
		{zone = "bandit_camps", type = "LTg3", x = -9920.0, y = -5504.0, guide = "King Alred"},
		{zone = "frozen_valley", type = "ITg2", x = -12832.0, y = -7904.0, guide = "King Alred"},
		{zone = "the_deadly_way", type = "DTg3", x = -6848.0, y = -2176.0, guide = "the Dark Wizard"},
	}

	-- quest = the boss quest of the step, next = the first quest its trophy opens.
	Chain.STEPS = {
		{id = "wolfern", boss = "vulfern", trophy = "I02L", quest = {legacy = 3}, next = {legacy = 4}},
		{id = "bernaoz", boss = "bernaoz", trophy = "I02K", quest = {legacy = 6}, next = {legacy = 7}},
		{id = "amatista", boss = "amatista", trophy = "I02J", quest = {legacy = 7}, next = {legacy = 9}},
		{id = "noaru", boss = "noaru", trophy = "I580", quest = {legacy = 9}, next = {quest = "bc_orders"}},
		{id = "cospar", boss = "cospar", trophy = "I581", quest = {quest = "bc_cospar"}, next = {quest = "fv_road"}},
		{id = "askara", boss = "askara", trophy = "I582", quest = {quest = "askara"}, next = {quest = "cronk"}},
		{id = "cronk", boss = "cronk", trophy = "I583", quest = {quest = "cronk"}, next = {quest = "balar"}},
		{id = "balar", boss = "balar", trophy = "I584", quest = {quest = "balar"}, next = {quest = "dw_road"}},
	}

	local stepById = {}
	for i = 1, #Chain.STEPS do
		stepById[Chain.STEPS[i].id] = Chain.STEPS[i]
	end
	local gateByZone = {}
	for i = 1, #Chain.GATES do
		gateByZone[Chain.GATES[i].zone] = Chain.GATES[i]
	end

	local opened = {}
	local gates = {}

	function Chain.step(id)
		return stepById[id]
	end

	-- The pass of the step after `id`: that step's boss quest completed, or its trophy.
	function Chain.pass(id)
		local s = assert(stepById[id], "Chain.pass: unknown step " .. tostring(id))
		return {quest = s.quest.quest, legacy = s.quest.legacy, trophy = s.trophy}
	end

	function Chain.legacyIdle(n)
		return udg_Quest_Part[udg_Quest_Index[n]] == 0
	end

	function Chain.legacyDone(n)
		local q = udg_Quest[udg_Quest_Index[n]]
		return q ~= nil and IsQuestCompleted(q)
	end

	function Chain.idle(ref)
		if ref.legacy then
			return Chain.legacyIdle(ref.legacy)
		end
		local q = QuestKit.get(ref.quest)
		return q ~= nil and q.state == QuestKit.IDLE
	end

	function Chain.done(ref)
		if ref.legacy then
			return Chain.legacyDone(ref.legacy)
		end
		local q = QuestKit.get(ref.quest)
		return q ~= nil and q.state == QuestKit.COMPLETED
	end

	-- A trophy that opens nothing does not drop.
	function Chain.trophyDrops(id)
		local s = stepById[id]
		return Chain.idle(s.quest) and Chain.idle(s.next)
	end

	-- Legacy givers: the trophy is a pass when carried by the hero or its pet; it is used up only when needed.
	function Chain.carries(hero, code)
		return QuestKit.carries(hero, FourCC(code))
	end

	function Chain.useTrophy(hero, code, alreadyPassed)
		if not alreadyPassed then
			QuestKit.takeOne(hero, FourCC(code))
		end
	end

	function Chain.isOpen(zone)
		return opened[zone] == true
	end

	function Chain.gate(zone)
		return gates[zone]
	end

	function Chain.zoneName(zone)
		local z = WorldZones.get(zone)
		return z and z.name or zone
	end

	function Chain.closedText(zone)
		local g = gateByZone[zone]
		return "|cFF77BBFFThe road to " .. Chain.zoneName(zone) .. " is closed. " .. (g and g.guide or "Someone") .. " knows the way.|r"
	end

	local function changed()
		if Trig_Teleport_InitActions ~= nil then
			Trig_Teleport_InitActions()
		end
		QuestKit.refreshAll()
	end

	function Chain.open(zone)
		if opened[zone] then
			return false
		end
		opened[zone] = true
		local d = gates[zone]
		if d ~= nil then
			SetDestructableInvulnerable(d, false)
			ModifyGateBJ(bj_GATEOPERATION_OPEN, d)
		end
		DisplayTimedTextToForce(GetPlayersAll(), 15.00, "|cffffcc00The gate to " .. Chain.zoneName(zone) .. " is open.|r")
		changed()
		return true
	end

	local function shut(d)
		ModifyGateBJ(bj_GATEOPERATION_CLOSE, d)
		SetDestructableInvulnerable(d, true)
	end

	function Chain.close(zone)
		opened[zone] = nil
		if gates[zone] ~= nil then
			shut(gates[zone])
		end
		changed()
	end

	local function find(def)
		local found = nil
		local r = Rect(def.x - 64.0, def.y - 64.0, def.x + 64.0, def.y + 64.0)
		EnumDestructablesInRect(r, nil, function()
			local d = GetEnumDestructable()
			if GetDestructableTypeId(d) == FourCC(def.type) then
				found = d
			end
		end)
		RemoveRect(r)
		return found
	end

	function Chain.init()
		local missing = {}
		for i = 1, #Chain.GATES do
			local def = Chain.GATES[i]
			local d = find(def)
			gates[def.zone] = d
			if d == nil then
				missing[#missing + 1] = def.type .. " (" .. def.zone .. ") at (" .. def.x .. ", " .. def.y .. ")"
			elseif not opened[def.zone] then
				shut(d)
			end
		end
		if #missing > 0 then
			error("Chain: gates not placed, those zones stay open on foot: " .. table.concat(missing, ", "))
		end
	end
end

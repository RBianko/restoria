do
	local P = Player(0)

	local function itemCode(id)
		return string.char((id >> 24) & 255, (id >> 16) & 255, (id >> 8) & 255, id & 255)
	end

	local function itemsNear(x, y)
		local found = {}
		local r = Rect(x - 600, y - 600, x + 600, y + 600)
		EnumItemsInRect(r, nil, function()
			found[#found + 1] = GetEnumItem()
		end)
		RemoveRect(r)
		return found
	end

	local function held(hero, code)
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				return it
			end
		end
		return nil
	end

	-- Quest states and zones are global: every test puts back what it changed.
	local function isolated(ids, zones, fn)
		local states, wasOpen = {}, {}
		for _, id in ipairs(ids) do
			states[id] = QuestKit.get(id).state
		end
		for _, zone in ipairs(zones) do
			wasOpen[zone] = Chain.isOpen(zone)
			Chain.close(zone)
		end
		local h = udg_HeroPlayer[1]
		local level, x, y = GetHeroLevel(h), GetUnitX(h), GetUnitY(h)
		local gold = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
		local ok, err = pcall(fn, h)
		if GetHeroLevel(h) > level then
			UnitStripHeroLevel(h, GetHeroLevel(h) - level)
		elseif GetHeroLevel(h) < level then
			SetHeroLevel(h, level, false)
		end
		SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, gold)
		SetUnitPosition(h, x, y)
		for id, state in pairs(states) do
			local q = QuestKit.get(id)
			q.state, q.kills = state, 0
		end
		for _, zone in ipairs(zones) do
			if wasOpen[zone] then
				Chain.open(zone)
			else
				Chain.close(zone)
			end
		end
		if not ok then
			error(err, 0)
		end
	end

	local function setLevel(h, level)
		if GetHeroLevel(h) < level then
			SetHeroLevel(h, level, false)
		elseif GetHeroLevel(h) > level then
			UnitStripHeroLevel(h, GetHeroLevel(h) - level)
		end
	end

	AT_Test("chain_givers_renamed", function()
		local spirits, watch = QuestKit.giverUnit("fv_spirits"), QuestKit.giverUnit("fv_watch")
		AT_Check(spirits ~= nil and watch ~= nil, "Frozen Valley givers not found")
		AT_Equal(GetUnitName(spirits), "Spirit Warden", "npn5 name")
		AT_Equal(GetHeroProperName(watch), "Watch Keeper", "Efur proper name")
	end)

	AT_Test("chain_gates_placed", function()
		for _, def in ipairs(Chain.GATES) do
			local d = Chain.gate(def.zone)
			AT_Check(d ~= nil, def.type .. " gate of " .. def.zone .. " not found")
			AT_Check(Chain.isOpen(def.zone) or GetDestructableLife(d) > 0, def.zone .. " gate is not standing while the zone is closed")
		end
	end)

	AT_Test("chain_gate_opens_on_accept", function()
		isolated({"bc_orders", "bc_cospar", "fv_road"}, {"bandit_camps"}, function(h)
			local gate = Chain.gate("bandit_camps")
			AT_Check(GetDestructableLife(gate) > 0, "gate not closed after Chain.close")
			AT_Check(udg_TeleportDbT2[1] == nil, "Bandit Camps button shown while the gate is closed")
			setLevel(h, 30)
			QuestKit.get("bc_orders").state = QuestKit.IDLE
			QuestKit.approach("king_alred", h)
			AT_Equal(QuestKit.get("bc_orders").state, QuestKit.IDLE, "Sealed Orders started without a pass")
			local trophy = CreateItem(FourCC("I580"), GetUnitX(h), GetUnitY(h))
			UnitAddItem(h, trophy)
			AT_Check(held(h, "I580") ~= nil, "the Noaru trophy was not picked up")
			local mark = #AT_Messages
			QuestKit.approach("king_alred", h)
			AT_Equal(QuestKit.get("bc_orders").state, QuestKit.ACTIVE, "Sealed Orders not started with the Noaru trophy")
			AT_Check(held(h, "I580") == nil, "the trophy was not used up")
			AT_Check(Chain.isOpen("bandit_camps"), "zone not open after the accept")
			AT_Check(GetDestructableLife(gate) <= 0, "gate destructable still standing")
			AT_Check(udg_TeleportDbT2[1] ~= nil, "no Bandit Camps button after the gate opened")
			AT_Check(AT_MessagesSince(mark, "The gate to Bandit Camps is open.") ~= nil, "no gate message")
			Chain.close("bandit_camps")
			AT_Check(GetDestructableLife(gate) > 0 and udg_TeleportDbT2[1] == nil, "close did not restore the gate and drop the button")
		end)
	end)

	AT_Test("chain_mob_quest_waits_for_zone", function()
		isolated({"bc_draenei"}, {"bandit_camps"}, function(h)
			setLevel(h, 30)
			local q = QuestKit.get("bc_draenei")
			q.state = QuestKit.IDLE
			local mark = #AT_Messages
			QuestKit.approach("prince_noah", h)
			AT_Equal(q.state, QuestKit.IDLE, "a Bandit Camps quest started while the gate is closed")
			AT_Check(AT_MessagesSince(mark, "is closed") ~= nil, "no closed road line")
			Chain.open("bandit_camps")
			QuestKit.approach("prince_noah", h)
			AT_Equal(q.state, QuestKit.ACTIVE, "Hired Blades not offered once the zone is open")
		end)
	end)

	AT_Test("chain_trophy_drops_when_idle", function()
		isolated({"cronk", "balar"}, {}, function()
			local def = Boss.get("cronk")
			if def.state == Boss.DEAD then
				Boss.respawn("cronk")
				AT_Wait(0.5)
			end
			local native = Drops.random
			local function kill()
				local boss = Boss.unit("cronk")
				local x, y = GetUnitX(boss), GetUnitY(boss)
				local before = {}
				for _, it in ipairs(itemsNear(x, y)) do
					before[it] = true
				end
				BT_Kill("cronk")
				AT_Wait(1)
				local trophies = 0
				for _, it in ipairs(itemsNear(x, y)) do
					if not before[it] then
						if itemCode(GetItemTypeId(it)) == "I583" then
							trophies = trophies + 1
						end
						RemoveItem(it)
					end
				end
				AT_Check(Boss.respawn("cronk") ~= nil, "cronk not respawned")
				AT_Wait(0.5)
				return trophies
			end
			Drops.random = function()
				return 100
			end
			local ok, err = pcall(function()
				QuestKit.get("cronk").state, QuestKit.get("balar").state = QuestKit.IDLE, QuestKit.IDLE
				AT_Equal(kill(), 1, "the Cronk trophy drops at 100 % while Pack Leader and Heart of Winter are idle")
				QuestKit.get("cronk").state = QuestKit.ACTIVE
				AT_Equal(kill(), 0, "no trophy while Pack Leader is taken")
				QuestKit.get("cronk").state, QuestKit.get("balar").state = QuestKit.IDLE, QuestKit.ACTIVE
				AT_Equal(kill(), 0, "no trophy once Heart of Winter is taken")
			end)
			Drops.random = native
			BT_Leave()
			AT_Check(ok, err)
		end)
	end)

	AT_Test("chain_trophy_opens_next", function()
		isolated({"askara", "cronk", "balar", "dw_road", "fv_road"}, {}, function(h)
			setLevel(h, 40)
			for _, id in ipairs({"askara", "cronk", "balar", "dw_road", "fv_road"}) do
				QuestKit.get(id).state = QuestKit.IDLE
			end
			local balar = QuestKit.get("balar")
			QuestKit.approach("frozen_valley", h)
			AT_Equal(balar.state, QuestKit.IDLE, "Heart of Winter started without a pass")
			local trophy = CreateItem(FourCC("I583"), GetUnitX(h), GetUnitY(h))
			UnitAddItem(h, trophy)
			QuestKit.approach("frozen_valley", h)
			AT_Equal(balar.state, QuestKit.ACTIVE, "the Cronk trophy did not open Heart of Winter")
			AT_Check(held(h, "I583") == nil, "the trophy was not used up")
			balar.state = QuestKit.IDLE
			QuestKit.get("cronk").state = QuestKit.COMPLETED
			trophy = CreateItem(FourCC("I583"), GetUnitX(h), GetUnitY(h))
			UnitAddItem(h, trophy)
			QuestKit.approach("frozen_valley", h)
			AT_Equal(balar.state, QuestKit.ACTIVE, "Heart of Winter not offered after Pack Leader")
			AT_Check(held(h, "I583") ~= nil, "a trophy not needed was taken")
			RemoveItem(trophy)
		end)
	end)
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local ROWS = {"bc_orders", "bc_cospar", "fv_road", "bc_draenei", "bc_wanted", "bc_road", "bc_goods", "bc_burgal", "bc_powder"}

	local function held(hero, code)
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil and GetItemTypeId(it) == FourCC(code) then
				return it
			end
		end
		return nil
	end

	-- Quest states and the Bandit Camps gate are global: every test puts them back.
	local function isolated(states, fn)
		local saved, random = {}, QuestKit.random
		for _, id in ipairs(ROWS) do
			local q = QuestKit.get(id)
			saved[id] = q.state
			q.state, q.kills = states[id] or QuestKit.IDLE, 0
		end
		local wasOpen = Chain.isOpen("bandit_camps")
		Chain.open("bandit_camps")
		local ok, err = pcall(fn)
		QuestKit.random = random
		for _, id in ipairs(ROWS) do
			local q = QuestKit.get(id)
			q.state, q.kills = saved[id], 0
		end
		if not wasOpen then
			Chain.close("bandit_camps")
		end
		QuestKit.refreshAll()
		if not ok then
			error(err, 0)
		end
	end

	local function kill(hero, code)
		local u = CreateUnit(AGGRO, FourCC(code), GetUnitX(hero) + 300, GetUnitY(hero), 0)
		AT_Check(u ~= nil, "unit type " .. code .. " does not exist")
		PauseUnit(u, true)
		local x, y = GetUnitX(u), GetUnitY(u)
		local got = DT_NewItems(x, y, 200, function()
			UnitDamageTarget(hero, u, 100000, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			AT_Check(AT_WaitUntil(function() return not UnitAlive(u) end, 2), code .. " did not die")
			AT_Wait(0.2)
		end)
		return got
	end

	AT_Test("bc_quest_powder_run", function()
		isolated({bc_goods = QuestKit.COMPLETED, bc_burgal = QuestKit.COMPLETED}, function()
			FV_WithHero(25, function(hero)
				local q = QuestKit.get("bc_powder")
				QuestKit.approach("erida", hero)
				AT_Equal(q.state, QuestKit.ACTIVE, "Powder Run not taken at level 25")
				AT_Equal(q.total, 15, "pouches needed")
				QuestKit.random = function() return 0 end
				for _, code in ipairs({"n00J", "n00K"}) do
					local got = kill(hero, code)
					AT_Check(got:find("I587", 1, true) ~= nil, code .. " did not drop Black Powder: " .. got)
				end
				QuestKit.random = function() return 101 end
				local got = kill(hero, "n00J")
				AT_Check(got:find("I587", 1, true) == nil, "Black Powder dropped above its chance: " .. got)
				local powder = CreateItem(FourCC("I587"), GetUnitX(hero), GetUnitY(hero))
				SetItemCharges(powder, 14)
				UnitAddItem(hero, powder)
				AT_Check(held(hero, "I587") ~= nil, "Black Powder not picked up")
				QuestKit.approach("erida", hero)
				AT_Equal(q.state, QuestKit.ACTIVE, "turned in with 14 pouches")
				SetItemCharges(held(hero, "I587"), 15)
				local before = GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD)
				QuestKit.approach("erida", hero)
				AT_Equal(q.state, QuestKit.IDLE, "Powder Run not turned in with 15 pouches")
				AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD) - before, 600, "Powder Run gold")
				AT_Check(held(hero, "I587") == nil, "pouches not taken")
				QuestKit.approach("erida", hero)
				AT_Equal(q.state, QuestKit.ACTIVE, "Powder Run not taken again")
			end)
		end)
	end)
end

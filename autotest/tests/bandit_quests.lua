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

	local REWARD_ITEMS = {
		{code = "I588", level = 30, armor = 4, life = 150, parry = 0.05},
		{code = "I589", level = 30, attack = 20, critChance = 0.04, critDamage = 0.20, absent = {"A06D", "A06B"}},
		{code = "I58A", level = 30, int = 10, spellPower = 0.03, healPower = 0.03, spellCritChance = 0.04},
		{code = "I58B", level = 30, int = 10, life = 100, abilities = {"A05N"}, absent = {"A069", "A00L"},
			manaRegen = {ability = "A05N", fraction = 1.5}},
		{code = "I58C", level = 30, life = 100, critChance = 0.08, abilities = {"A06B"}, absent = {"A06E", "A02I", "A06D"}},
		{code = "I58D", level = 30, armor = 3, life = 200, parry = 0.05, abilities = {"A00Z"}, absent = {"A581", "A06I"}},
	}

	-- The village fountain restores around the test spot, so regeneration is measured out in the open.
	local QUIET_X, QUIET_Y = 3500, -10000

	local function moveToQuietSpot(hero)
		SetUnitX(hero, QUIET_X)
		SetUnitY(hero, QUIET_Y)
		local g, others = CreateGroup(), 0
		GroupEnumUnitsInRange(g, QUIET_X, QUIET_Y, 1500, nil)
		ForGroup(g, function()
			if GetEnumUnit() ~= hero then
				others = others + 1
			end
		end)
		DestroyGroup(g)
		AT_Equal(others, 0, "units near the regeneration spot")
	end

	local function manaRegained(hero, seconds)
		SetUnitState(hero, UNIT_STATE_MANA, 0)
		AT_Wait(seconds)
		return GetUnitState(hero, UNIT_STATE_MANA)
	end

	AT_Test("bc_reward_items_level_and_stats", function()
		for _, spec in ipairs(REWARD_ITEMS) do
			FV_WithHero(spec.level - 1, function(hero)
				local it = CreateItem(FourCC(spec.code), GetUnitX(hero), GetUnitY(hero))
				AT_Check(it ~= nil, spec.code .. " does not exist")
				AT_Equal(R2I(GetWidgetLife(it)), spec.level, spec.code .. " required level")
				UnitAddItem(hero, it)
				AT_Check(not UnitHasItem(hero, it), spec.code .. " kept below its level")
				SetHeroLevel(hero, spec.level, false)
				local rates = FV_AttributeRates(hero)
				local before = FV_Snapshot(hero)
				UnitAddItem(hero, it)
				AT_Check(UnitHasItem(hero, it), spec.code .. " refused at its level")
				FV_CheckGains(hero, before, spec, rates, spec.code)
				if spec.manaRegen then
					local regen = spec.manaRegen
					local field = BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, FourCC(regen.ability)), ABILITY_RLF_MANA_REGENERATION_BONUS_AS_FRACTION_OF_NORMAL, 0)
					AT_Check(math.abs(field - regen.fraction) < 0.001, spec.code .. " mana regeneration field " .. field)
					moveToQuietSpot(hero)
					local withAbility = manaRegained(hero, 3)
					UnitRemoveAbility(hero, FourCC(regen.ability))
					local without = manaRegained(hero, 3)
					AT_Log("INFO " .. spec.code .. " mana over 3 s: with " .. regen.ability .. " " .. withAbility .. ", without " .. without, true)
					AT_Check(without > 0 and math.abs(withAbility / without - (1 + regen.fraction)) <= 0.08 * (1 + regen.fraction),
						spec.code .. " " .. regen.ability .. " multiplies mana regeneration by " .. (withAbility / math.max(without, 0.001)) .. ", expected " .. (1 + regen.fraction))
				end
				RemoveItem(it)
			end)
		end
	end)

	-- Turns a started kill quest in with a forced roll; returns the item that appeared at the hero's feet.
	local function turnInRolled(giverId, hero, q, roll)
		q.kills, q.state = q.total, QuestKit.DONE
		QuestKit.random = function() return roll end
		local x, y = GetUnitX(hero), GetUnitY(hero)
		local before = {}
		local r = Rect(x - 150, y - 150, x + 150, y + 150)
		EnumItemsInRect(r, nil, function() before[GetEnumItem()] = true end)
		QuestKit.approach(giverId, hero)
		local found = {}
		EnumItemsInRect(r, nil, function()
			if not before[GetEnumItem()] then
				found[#found + 1] = GetEnumItem()
			end
		end)
		RemoveRect(r)
		AT_Check(#found <= 1, q.id .. " gave " .. #found .. " items")
		return found[1]
	end

	AT_Test("bc_quest_reward_roll", function()
		isolated({bc_orders = QuestKit.COMPLETED}, function()
			FV_WithHero(30, function(hero)
				local q = QuestKit.get("bc_cospar")
				for _, case in ipairs({{0, "I588"}, {15, "I589"}, {25, "I58A"}, {31, nil}}) do
					q.state = QuestKit.IDLE
					QuestKit.approach("king_alred", hero)
					AT_Equal(q.state, QuestKit.ACTIVE, "The Bandit Lord not taken")
					local it = turnInRolled("king_alred", hero, q, case[1])
					AT_Equal(q.state, QuestKit.COMPLETED, "The Bandit Lord not turned in")
					if case[2] == nil then
						AT_Check(it == nil, "a roll of 31 gave an item")
					else
						AT_Check(it ~= nil and GetItemTypeId(it) == FourCC(case[2]), "a roll of " .. case[1] .. " did not give " .. case[2])
						AT_Equal(Items.ownerOf(it), P, case[2] .. " not bound to the turning-in player")
						RemoveItem(it)
					end
				end
				local blades = QuestKit.get("bc_draenei")
				QuestKit.approach("prince_noah", hero)
				AT_Equal(blades.state, QuestKit.ACTIVE, "Hired Blades not taken")
				local it = turnInRolled("prince_noah", hero, blades, 0)
				AT_Check(it ~= nil and GetItemTypeId(it) == FourCC("I58B"), "Hired Blades did not give Exile's Vestments")
				RemoveItem(it)
			end)
		end)
	end)

	AT_Test("bc_quest_repeatables_after_one_shots", function()
		isolated({}, function()
			FV_WithHero(30, function(hero)
				local blades, wanted, road = QuestKit.get("bc_draenei"), QuestKit.get("bc_wanted"), QuestKit.get("bc_road")
				QuestKit.approach("prince_noah", hero)
				QuestKit.approach("prince_noah", hero)
				AT_Equal(blades.state, QuestKit.ACTIVE, "Hired Blades not taken")
				AT_Equal(wanted.state, QuestKit.ACTIVE, "Wanted Road Bandits not taken")
				QuestKit.approach("prince_noah", hero)
				AT_Equal(road.state, QuestKit.IDLE, "Road Bounty taken while the one-shots are open")
				AT_Equal(QuestKit.giverMark("prince_noah"), "war3mapImported\\QuestYellow1_Portrait.mdx", "Noah mark with the one-shots open")
				AT_Check(turnInRolled("prince_noah", hero, blades, 101) == nil, "Hired Blades gave an item at a roll of 101")
				AT_Equal(blades.state, QuestKit.COMPLETED, "Hired Blades not turned in")
				QuestKit.approach("prince_noah", hero)
				AT_Equal(road.state, QuestKit.IDLE, "Road Bounty taken with Wanted Road Bandits still open")
				turnInRolled("prince_noah", hero, wanted, 101)
				AT_Equal(wanted.state, QuestKit.COMPLETED, "Wanted Road Bandits not turned in")
				AT_Equal(QuestKit.giverMark("prince_noah"), "war3mapImported\\QuestYellow0.mdx", "Noah does not show Road Bounty as available")
				QuestKit.approach("prince_noah", hero)
				AT_Equal(road.state, QuestKit.ACTIVE, "Road Bounty not offered after both one-shots")

				local goods, burgal, powder = QuestKit.get("bc_goods"), QuestKit.get("bc_burgal"), QuestKit.get("bc_powder")
				QuestKit.approach("erida", hero)
				AT_Equal(goods.state, QuestKit.ACTIVE, "Recovered Goods not taken")
				QuestKit.approach("erida", hero)
				AT_Check(burgal.state == QuestKit.IDLE and powder.state == QuestKit.IDLE, "an Erida repeatable taken before Recovered Goods was completed")
				local it = CreateItem(FourCC("I586"), GetUnitX(hero), GetUnitY(hero))
				SetItemCharges(it, 6)
				UnitAddItem(hero, it)
				QuestKit.random = function() return 101 end
				QuestKit.approach("erida", hero)
				AT_Equal(goods.state, QuestKit.COMPLETED, "Recovered Goods not turned in with 6 goods")
				QuestKit.approach("erida", hero)
				AT_Equal(burgal.state, QuestKit.ACTIVE, "Burgal Bounty not offered after Recovered Goods")
				QuestKit.approach("erida", hero)
				AT_Equal(powder.state, QuestKit.ACTIVE, "Powder Run not offered after Recovered Goods")
			end)
		end)
	end)

	AT_Test("bc_quest_collect_progress", function()
		isolated({}, function()
			FV_WithHero(30, function(hero)
				local q = QuestKit.get("bc_goods")
				QuestKit.approach("erida", hero)
				AT_Equal(q.state, QuestKit.ACTIVE, "Recovered Goods not taken")
				AT_Equal(q.logText, "Collect |cffffcc00Stolen Goods|r 0/6", "log text at accept")
				local mark = #AT_Messages
				for n = 1, 2 do
					UnitAddItem(hero, CreateItem(FourCC("I586"), GetUnitX(hero), GetUnitY(hero)))
					AT_Wait(0.1)
					AT_Check(AT_MessagesSince(mark, "Stolen Goods|r " .. n .. "/6") ~= nil, "no " .. n .. "/6 line after pickup " .. n
						.. " (lines: " .. table.concat(AT_Messages, " | ", mark + 1, #AT_Messages) .. "; held " .. GetItemCharges(held(hero, "I586")) .. ")")
					AT_Equal(q.logText, "Collect |cffffcc00Stolen Goods|r " .. n .. "/6", "log text after pickup " .. n)
				end
				mark = #AT_Messages
				while held(hero, "I586") ~= nil do
					local it = held(hero, "I586")
					UnitRemoveItem(hero, it)
					RemoveItem(it)
				end
				AT_Wait(0.1)
				AT_Equal(q.logText, "Collect |cffffcc00Stolen Goods|r 0/6", "log text after the goods left")
				AT_Check(AT_MessagesSince(mark, "Stolen Goods|r 0/6") == nil, "a drop printed a count line")
			end)
		end)
	end)

	AT_Test("bc_quest_powder_run", function()
		isolated({bc_goods = QuestKit.COMPLETED, bc_burgal = QuestKit.COMPLETED}, function()
			FV_WithHero(25, function(hero)
				local q = QuestKit.get("bc_powder")
				QuestKit.random = function() return 0 end
				local idle = kill(hero, "n00J")
				AT_Check(idle:find("I587", 1, true) == nil, "Black Powder dropped before Powder Run was taken: " .. idle)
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
				local stacks = {}
				for _, charges in ipairs({20, 10}) do
					local it = CreateItem(FourCC("I587"), GetUnitX(hero), GetUnitY(hero))
					SetItemCharges(it, charges)
					UnitAddItem(hero, it)
				end
				for slot = 0, 5 do
					local it = UnitItemInSlot(hero, slot)
					if it ~= nil and GetItemTypeId(it) == FourCC("I587") then
						stacks[#stacks + 1] = GetItemCharges(it)
						RemoveItem(it)
					end
				end
				AT_Equal(table.concat(stacks, ","), "25,5", "Black Powder stack limit")
			end)
		end)
	end)
end

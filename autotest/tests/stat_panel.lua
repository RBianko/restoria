do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local R = StatPanelRules
	local QUIET_X, QUIET_Y = 3500, -10000

	local function opened()
		return StatPanel.isOpen(P) and StatPanelPanel.isShown()
	end

	local function closed()
		return not StatPanel.isOpen(P) and not StatPanelPanel.isShown()
	end

	local function close()
		if StatPanel.isOpen(P) then
			StatPanel.hide(P)
		end
	end

	local function stat(hero, name)
		return Stats.get(hero, name)
	end

	-- The rows as the natives and Stats read them right now.
	local function expected(hero)
		local lifeFlat, manaPercent, speed = StatPanel.itemBonuses(hero)
		local str, agi, int = GetHeroStr(hero, true), GetHeroAgi(hero, true), GetHeroInt(hero, true)
		local base, dice, sides, bonus = BlzGetUnitBaseDamage(hero, 0), BlzGetUnitDiceNumber(hero, 0), BlzGetUnitDiceSides(hero, 0), Stats.attackBonus(hero)
		local dodge, parry = CombatStats.avoidChances(stat(hero, "dodge"), stat(hero, "parry"))
		local armor = BlzGetUnitArmor(hero)
		return {
			str = tostring(str),
			agi = tostring(agi),
			int = tostring(int),
			life = tostring(BlzGetUnitMaxHP(hero)),
			mana = tostring(BlzGetUnitMaxMana(hero)),
			lifeRegen = R.decimal(BlzGetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE) + R.STR_REGEN * str + lifeFlat),
			manaRegen = R.decimal((BlzGetUnitRealField(hero, UNIT_RF_MANA_REGENERATION) + R.INT_REGEN * int) * (1 + manaPercent)),
			damage = R.range({base + dice + bonus, base + dice * sides + bonus}),
			interval = R.seconds(R.interval(BlzGetUnitAttackCooldown(hero, 0), agi, speed)),
			critChance = R.percent(stat(hero, "critChance")),
			critDamage = R.multiplier(1.5 + stat(hero, "critDamage")),
			armor = R.armor(armor),
			reduction = R.percent(R.reduction(armor)),
			dodge = R.percent(dodge),
			parry = R.percent(parry),
			block = R.percent(StatPanel.blockChance(hero)),
			moveSpeed = R.integer(GetUnitMoveSpeed(hero)),
			spellPower = R.percent(stat(hero, "spellPower")),
			healPower = R.percent(stat(hero, "healPower")),
			spellCritChance = R.percent(stat(hero, "spellCritChance")),
			spellCritDamage = R.multiplier(1.5 + stat(hero, "spellCritDamage")),
			castingSpeed = R.percent(stat(hero, "castingSpeed")),
		}
	end

	local function describe(model)
		local parts = {}
		for b = 1, #model.blocks do
			for _, row in ipairs(model.blocks[b].rows) do
				parts[#parts + 1] = row.key .. "=" .. row.text .. (row.green and "+" or "")
			end
		end
		return table.concat(parts, " ")
	end

	local function matches(hero, label)
		local model = StatPanel.model(P)
		AT_Check(model ~= nil, label .. ": no model")
		AT_Log("INFO " .. label .. ": " .. describe(model))
		local want = expected(hero)
		local n = 0
		for b = 1, #model.blocks do
			for _, row in ipairs(model.blocks[b].rows) do
				AT_Equal(row.text, want[row.key], label .. ": " .. row.label)
				local shown = StatPanelPanel.text(row.key)
				AT_Check(shown == R.colored(row) or shown == row.text, label .. ": panel shows " .. tostring(shown) .. " for " .. row.label .. ", model " .. R.colored(row))
				n = n + 1
			end
		end
		AT_Equal(n, 22, label .. ": rows")
		return model
	end

	local function green(model, key)
		return R.find(model, key).green
	end

	local function give(hero, code)
		local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		Items.bind(it, P)
		UnitAddItem(hero, it)
		return it, UnitHasItem(hero, it)
	end

	local function withPlayerHero(code, level, x, y, fn)
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		close()
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		for _, u in ipairs({current, hero}) do
			if u ~= nil and u ~= previous and GetUnitTypeId(u) ~= 0 then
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

	local function remote()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	AT_Test("stat_panel_command_toggles", function()
		close()
		AT_Check(closed(), "panel open before the command")
		AT_Check(AT_Chat(P, "-stats") > 0, "-stats reached no trigger")
		AT_Check(opened(), "-stats did not open the panel")
		AT_Check(StatPanel.model(P) ~= nil, "no rows after opening")
		AT_Chat(P, "-stats")
		AT_Check(closed(), "-stats did not close the panel")
	end)

	AT_Test("stat_panel_rows_match_natives", function()
		local picked = udg_HeroPlayer[1]
		AT_Check(picked ~= nil and GetUnitTypeId(picked) ~= 0, "no picked hero")
		StatPanel.show(P)
		matches(picked, "picked hero")
		close()

		local profession = nil
		for _, row in ipairs(Professions.list) do
			if row.tier == 2 then
				profession = row
				break
			end
		end
		AT_Check(profession ~= nil, "no tier-2 profession")
		local x, y = remote()
		withPlayerHero(profession.from[1], profession.minLevel - 1, x, y, function(hero)
			AT_Check(StatPanel.own(hero) ~= nil, "no own values captured when the hero was created")
			StatPanel.show(P)
			local bare = matches(hero, "bare " .. profession.from[1])
			for b = 1, #bare.blocks do
				for _, row in ipairs(bare.blocks[b].rows) do
					AT_Check(not row.green, "green on a hero without items: " .. row.label .. " " .. row.text)
				end
			end

			local before = R.find(bare, "str").value
			local count = StatPanel.refreshes(P)
			local _, kept = give(hero, "I03E")
			AT_Check(kept, "I03E refused")
			AT_Check(AT_WaitUntil(function() return StatPanel.refreshes(P) > count end, 0.5, 0.05), "no refresh after the pickup")
			local geared = matches(hero, "with I03E")
			AT_Equal(R.find(geared, "str").value, before + 8, "strength with I03E")
			for _, key in ipairs({"str", "agi", "int", "life", "mana", "lifeRegen"}) do
				AT_Check(green(geared, key), key .. " not green with I03E")
			end
			AT_Check(not green(geared, "critChance"), "crit chance green without a source")

			count = StatPanel.refreshes(P)
			SetHeroLevel(hero, profession.minLevel, true)
			AT_Check(AT_WaitUntil(function() return StatPanel.refreshes(P) > count end, 0.5, 0.05), "no refresh after the level up")
			local leveled = matches(hero, "level " .. profession.minLevel)
			AT_Check(R.find(leveled, "life").value > R.find(geared, "life").value, "max HP did not rise with the level")

			AT_Tier2QuestDone(hero, profession)
			local new = Professions.swap(hero, profession)
			AT_Check(new ~= nil and new ~= hero and udg_HeroPlayer[1] == new, "no new hero")
			AT_Check(StatPanel.own(new) ~= nil, "no own values captured for the tier-2 hero")
			AT_Wait(0.1)
			local swapped = matches(new, "tier 2 " .. profession.id)
			AT_Check(green(swapped, "str") and green(swapped, "life"), "the carried I03E is not green on the tier-2 hero")
		end)
	end)

	AT_Test("stat_panel_button_toggles", function()
		close()
		local _, _, closeButton, button = StatPanelPanel.frames()
		AT_Check(button ~= nil and closeButton ~= nil, "no buttons")
		AT_Check(BlzFrameIsVisible(button), "the stats button is hidden")
		BlzFrameClick(button)
		AT_Check(AT_WaitUntil(opened, 1.00, 0.05), "the stats button did not open the panel")
		BlzFrameClick(button)
		AT_Check(AT_WaitUntil(closed, 1.00, 0.05), "the stats button did not close the panel")
		BlzFrameClick(button)
		AT_Check(AT_WaitUntil(opened, 1.00, 0.05), "the stats button did not open the panel again")
		BlzFrameClick(closeButton)
		AT_Check(AT_WaitUntil(closed, 1.00, 0.05), "the close button did not close the panel")
	end)

	AT_Test("stat_panel_closed_runs_no_refresh", function()
		local x, y = remote()
		withPlayerHero("H001", 35, x, y, function(hero)
			close()
			AT_Wait(0.1)
			local count = StatPanel.refreshes(P)
			local it = give(hero, "I03E")
			AT_Wait(0.1)
			SetHeroLevel(hero, 36, true)
			RemoveItem(it)
			AT_Wait(2.5)
			AT_Equal(StatPanel.refreshes(P), count, "refreshes while closed")
			StatPanel.show(P)
			AT_Equal(StatPanel.refreshes(P), count + 1, "refreshes on opening")
			AT_Wait(2.1)
			AT_Check(StatPanel.refreshes(P) >= count + 3, "no refresh each second while open: " .. (StatPanel.refreshes(P) - count))
			close()
		end)
	end)

	local listening = false
	local swings = {}

	AT_Test("stat_panel_measured_rates", function()
		if not listening then
			listening = true
			Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function()
				local list = swings[GetAttacker()]
				if list ~= nil then
					list[#list + 1] = Clock.now()
				end
			end)
		end
		withPlayerHero("H001", 35, QUIET_X, QUIET_Y, function(hero)
			for _, code in ipairs({"I03E", "I597", "I031"}) do
				local _, kept = give(hero, code)
				AT_Log("INFO measured rates: " .. code .. (kept and " held" or " refused"))
			end
			StatPanel.show(P)
			AT_Wait(0.1)
			local model = matches(hero, "measured hero")

			SetWidgetLife(hero, BlzGetUnitMaxHP(hero) * 0.5)
			SetUnitState(hero, UNIT_STATE_MANA, 0)
			local life = GetWidgetLife(hero)
			AT_Wait(2.0)
			local lifeRate = (GetWidgetLife(hero) - life) / 2.0
			local manaRate = GetUnitState(hero, UNIT_STATE_MANA) / 2.0
			local wantLife, wantMana = R.find(model, "lifeRegen").value, R.find(model, "manaRegen").value
			AT_Log(string.format("FACT stat panel HP/s %.2f measured %.2f, MP/s %.2f measured %.2f", wantLife, lifeRate, wantMana, manaRate))
			AT_Check(math.abs(lifeRate - wantLife) <= math.max(0.15, wantLife * 0.08), "HP/s on the panel differs from the measured rate")
			AT_Check(math.abs(manaRate - wantMana) <= math.max(0.15, wantMana * 0.08), "MP/s on the panel differs from the measured rate")

			local target = CreateUnit(AGGRO, FourCC("hfoo"), GetUnitX(hero) + 90, GetUnitY(hero), 180)
			BlzSetUnitMaxHP(target, 1000000)
			SetWidgetLife(target, 1000000)
			PauseUnit(target, true)
			swings[hero] = {}
			AT_Check(IssueTargetOrder(hero, "attack", target), "attack order rejected")
			local wantInterval = R.find(model, "interval").value
			AT_WaitUntil(function() return #swings[hero] >= 7 end, wantInterval * 9 + 3, 0.05)
			local list = swings[hero]
			swings[hero] = nil
			RemoveUnit(target)
			AT_Check(#list >= 7, "only " .. #list .. " swings")
			local measured = (list[#list] - list[2]) / (#list - 2)
			AT_Log(string.format("FACT stat panel attack interval %.3f s measured %.3f s over %d swings (cooldown %.2f, AGI %d)",
				wantInterval, measured, #list - 2, BlzGetUnitAttackCooldown(hero, 0), GetHeroAgi(hero, true)))
			AT_Check(math.abs(measured - wantInterval) <= wantInterval * 0.04, "attack interval on the panel differs from the measured one")
		end)
	end)

	AT_Test("stat_panel_screenshot", function()
		withPlayerHero("H001", 35, QUIET_X, QUIET_Y, function(hero)
			for _, code in ipairs({"I03E", "I597", "I031"}) do
				give(hero, code)
			end
			SelectUnitForPlayerSingle(hero, P)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			StatPanel.show(P)
			AT_Wait(0.3)
			AT_Check(opened(), "panel not shown")
			matches(hero, "screenshot hero")
			ClearTextMessages()
			AT_Log("INFO SCREENSHOT stat_panel")
			AT_Wait(0.60)
		end)
		AT_Check(closed(), "panel left open")
	end)
end

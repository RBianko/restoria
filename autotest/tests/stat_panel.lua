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
			block = R.block({CombatStats.blockChance(stat(hero, "blockChance")), stat(hero, "blockAmount")}),
			moveSpeed = R.integer(GetUnitMoveSpeed(hero)),
			spellPower = R.percent(stat(hero, "spellPower")),
			healPower = R.percent(stat(hero, "healPower")),
			spellCritChance = R.percent(stat(hero, "spellCritChance")),
			spellCritDamage = R.multiplier(1.5 + stat(hero, "spellCritDamage")),
			castingSpeed = R.castingSpeed(stat(hero, "castingSpeed")),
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
		AT_Log("FACT stat panel BlzFrameGetText of the Strength value: " .. tostring(StatPanelPanel.text("str")):gsub("|", "!"))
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
		local own = StatPanel.own(hero)
		AT_Log("FACT stat panel OnUnitIndex inside CreateUnit of " .. code .. ": " .. (own ~= nil and string.format("own life %d mana %d armor %.1f", own.life, own.mana, own.armor) or "not yet"))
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

	local function defenses(hero, label, dodge, block)
		StatPanel.refresh(P)
		local model = matches(hero, label)
		local dodgeRow, blockRow = R.find(model, "dodge"), R.find(model, "block")
		AT_Equal(dodgeRow.text, dodge, label .. ": Dodge")
		AT_Equal(blockRow.text, block, label .. ": Block")
		AT_Equal(dodgeRow.green, dodge ~= "0.0 %", label .. ": Dodge green")
		AT_Equal(blockRow.green, block ~= "0.0 %", label .. ": Block green")
	end

	AT_Test("stat_panel_block_and_dodge_passives", function()
		local x, y = remote()
		withPlayerHero("H00D", 20, x, y, function(hero)
			StatPanel.show(P)
			defenses(hero, "Battle Druid without Druid Armour", "0.0 %", "0.0 %")
			UnitAddAbility(hero, FourCC("A01B"))
			SetUnitAbilityLevel(hero, FourCC("A01B"), 2)
			local amount = R.integer(HeroPassives.druidBlock(2, GetHeroStr(hero, true)))
			defenses(hero, "Battle Druid, Druid Armour 2", "0.0 %", "25.0 % (" .. amount .. ")")
		end)
		withPlayerHero("H00X", 45, x, y, function(hero)
			Professions.grantSkills(hero)
			HeroPassives.refresh(hero)
			StatPanel.show(P)
			AT_Equal(SoulWarden.mode(hero), "bear", "Soul Warden starts in Bear mode")
			defenses(hero, "Soul Warden in Bear mode", "0.0 %", "25.0 % (" .. R.integer(SoulWarden.block(GetHeroStr(hero, true))) .. ")")
			SetHeroAgi(hero, GetHeroStr(hero, true) + 20, true)
			HeroPassives.refresh(hero)
			AT_Equal(SoulWarden.mode(hero), "wolf", "Wolf mode")
			defenses(hero, "Soul Warden in Wolf mode", "8.0 %", "0.0 %")
			SetUnitAbilityLevel(hero, FourCC("A2U4"), 5)
			defenses(hero, "Soul Warden in Wolf mode, Primal Balance 5", "12.0 %", "0.0 %")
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

	AT_Test("panel_borders_follow_visibility", function()
		close()
		local _, plate, _, _, border = StatPanelPanel.frames()
		AT_Check(border ~= nil, "the stat panel has no border frame")
		AT_Check(not BlzFrameIsVisible(border), "the stat panel border shows on a closed panel")
		StatPanel.show(P)
		AT_Check(opened() and BlzFrameIsVisible(border), "the stat panel border did not show with the panel")
		AT_Check(math.abs(BlzFrameGetWidth(border) - BlzFrameGetWidth(plate) - 2 * PanelBorder.OUTSET) < 0.0005, "the stat panel border does not wrap the plate")
		StatPanel.hide(P)
		AT_Check(closed() and not BlzFrameIsVisible(border), "the stat panel border stayed after closing")

		local rec = BossMeter.new("askara", 0, "Askara", 0.00)
		for i = 1, 3 do
			BossMeter.addDamage(rec, i - 1, 1000 * i, 1e9)
		end
		local summary = BossMeter.finish(rec, 60.0, function(id)
			return "Player " .. id, "|CFFFF0303"
		end)
		local _, meterPlate, _, _, _, meterBorder = BossMeterPanel.frames()
		AT_Check(meterBorder ~= nil, "the boss meter has no border frame")
		BossMeter.publish(summary)
		AT_Check(BossMeterPanel.isShown() and BlzFrameIsVisible(meterBorder), "the boss meter border did not show with the meter")
		AT_Check(math.abs(BlzFrameGetHeight(meterBorder) - BlzFrameGetHeight(meterPlate) - 2 * PanelBorder.OUTSET) < 0.0005, "the boss meter border does not follow the plate's height")
		BossMeter.hide(P)
		AT_Check(not BossMeterPanel.isShown() and not BlzFrameIsVisible(meterBorder), "the boss meter border stayed after closing")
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

	local function measure(hero, label)
		StatPanel.show(P)
		AT_Wait(0.1)
		local model = matches(hero, label)

		SetWidgetLife(hero, BlzGetUnitMaxHP(hero) * 0.5)
		SetUnitState(hero, UNIT_STATE_MANA, 0)
		local life = GetWidgetLife(hero)
		AT_Wait(3.0)
		local lifeRate = (GetWidgetLife(hero) - life) / 3.0
		local manaRate = GetUnitState(hero, UNIT_STATE_MANA) / 3.0
		local wantLife, wantMana = R.find(model, "lifeRegen").value, R.find(model, "manaRegen").value
		AT_Log(string.format("FACT stat panel %s: HP/s %.2f measured %.2f, MP/s %.2f measured %.2f", label, wantLife, lifeRate, wantMana, manaRate))
		AT_Check(math.abs(lifeRate - wantLife) <= math.max(0.15, wantLife * 0.08), label .. ": HP/s on the panel differs from the measured rate")
		AT_Check(math.abs(manaRate - wantMana) <= math.max(0.15, wantMana * 0.08), label .. ": MP/s on the panel differs from the measured rate")

		local source = CreateUnit(AGGRO, FourCC("hfoo"), GetUnitX(hero) - 120, GetUnitY(hero), 0)
		PauseUnit(source, true)
		SetUnitInvulnerable(hero, false)
		local armor = BlzGetUnitArmor(hero)
		local function hit()
			SetWidgetLife(hero, BlzGetUnitMaxHP(hero))
			local before = GetWidgetLife(hero)
			Damage.deal(source, hero, 200, Damage.PHYSICAL)
			return before - GetWidgetLife(hero)
		end
		local armored = hit()
		BlzSetUnitArmor(hero, 0)
		local bare = hit()
		BlzSetUnitArmor(hero, armor)
		SetUnitInvulnerable(hero, true)
		RemoveUnit(source)
		AT_Equal(BlzGetUnitArmor(hero), armor, label .. ": armor restored")
		local wantReduction = R.find(model, "reduction").value
		local reduction = 1 - armored / bare
		AT_Log(string.format("FACT stat panel %s: armor %.1f reduction %.4f measured %.4f (200 physical: %.2f lost, %.2f at armor 0)", label, armor, wantReduction, reduction, armored, bare))
		AT_Check(math.abs(reduction - wantReduction) <= 0.005, label .. ": damage reduction on the panel differs from the measured one")

		local target = CreateUnit(AGGRO, FourCC("hfoo"), GetUnitX(hero) + 90, GetUnitY(hero), 180)
		BlzSetUnitMaxHP(target, 1000000)
		SetWidgetLife(target, 1000000)
		PauseUnit(target, true)
		swings[hero] = {}
		AT_Check(IssueTargetOrder(hero, "attack", target), label .. ": attack order rejected")
		local wantInterval = R.find(model, "interval").value
		AT_WaitUntil(function() return #swings[hero] >= 7 end, wantInterval * 9 + 3, 0.05)
		local list = swings[hero]
		swings[hero] = nil
		IssueImmediateOrder(hero, "stop")
		RemoveUnit(target)
		AT_Check(#list >= 7, label .. ": only " .. #list .. " swings")
		local measured = (list[#list] - list[2]) / (#list - 2)
		AT_Log(string.format("FACT stat panel %s: attack interval %.3f s measured %.3f s over %d swings (cooldown %.2f, AGI %d)",
			label, wantInterval, measured, #list - 2, BlzGetUnitAttackCooldown(hero, 0), GetHeroAgi(hero, true)))
		AT_Check(math.abs(measured - wantInterval) <= wantInterval * 0.04, label .. ": attack interval on the panel differs from the measured one")
		close()
	end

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
			measure(hero, "bare H001")
			for _, code in ipairs({"I03E", "I030", "I031"}) do
				local _, kept = give(hero, code)
				AT_Log("INFO measured rates: " .. code .. (kept and " held" or " refused"))
			end
			AT_Wait(0.1)
			measure(hero, "geared H001")
		end)
	end)

	local SHOT_BUFFS = {
		{"shot_blessing", "Blessing of Light", "BTNHolyBolt.blp", "Health Regeneration increased by 6.", 185},
		{"shot_inspired", "Inspired", "BTNCommand.blp", "Attack Speed increased by 5% per stack.", 45},
	}

	AT_Test("stat_panel_screenshot", function()
		withPlayerHero("H001", 35, QUIET_X, QUIET_Y, function(hero)
			for _, code in ipairs({"I03E", "I030", "I031"}) do
				give(hero, code)
			end
			local icons = "ReplaceableTextures\\CommandButtons\\"
			for _, b in ipairs(SHOT_BUFFS) do
				BuffBar.show(hero, b[1], {name = b[2], icon = icons .. b[3], tip = b[4], duration = b[5]})
			end
			SelectUnitForPlayerSingle(hero, P)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			local ok, err = pcall(function()
				AT_Wait(0.6)
				AT_Check(BuffBarPanel.shown(1) >= 1, "no buff on the bar")
				close()
				ClearTextMessages()
				AT_Log("INFO SCREENSHOT stat_panel_button")
				AT_Wait(0.60)
				StatPanel.show(P)
				AT_Wait(0.3)
				AT_Check(opened(), "panel not shown")
				matches(hero, "screenshot hero")
				ClearTextMessages()
				AT_Log("INFO SCREENSHOT stat_panel_border")
				AT_Wait(0.60)
				SetCameraPosition(-11028, -16372)
				AT_Wait(1.0)
				AT_Log("INFO SCREENSHOT stat_panel_snow")
				AT_Wait(0.60)
			end)
			for _, b in ipairs(SHOT_BUFFS) do
				BuffBar.hide(hero, b[1])
			end
			AT_Check(ok, err)
		end)
		AT_Check(closed(), "panel left open")
	end)

	AT_Test("stat_panel_druid_screenshot", function()
		withPlayerHero("H00D", 35, QUIET_X, QUIET_Y, function(hero)
			UnitAddAbility(hero, FourCC("A01B"))
			SetUnitAbilityLevel(hero, FourCC("A01B"), 2)
			local held = 0
			for _, code in ipairs({"I039", "I03A", "I03D", "I043", "I03C", "I03G"}) do
				local _, kept = give(hero, code)
				AT_Log("INFO stat_panel_druid: " .. code .. (kept and " held" or " refused"))
				held = held + (kept and 1 or 0)
			end
			AT_Check(held >= 3, "the druid held only " .. held .. " items")
			SelectUnitForPlayerSingle(hero, P)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			AT_Wait(0.6)
			StatPanel.show(P)
			AT_Wait(0.3)
			AT_Check(opened(), "panel not shown")
			local model = matches(hero, "druid screenshot")
			local amount = R.integer(HeroPassives.druidBlock(2, GetHeroStr(hero, true)))
			AT_Equal(R.find(model, "block").text, "25.0 % (" .. amount .. ")", "Block row")
			ClearTextMessages()
			AT_Log("INFO SCREENSHOT stat_panel_druid")
			AT_Wait(0.60)
		end)
		AT_Check(closed(), "panel left open")
	end)

	AT_Test("stat_panel_caster_screenshot", function()
		withPlayerHero("H00H", 50, QUIET_X, QUIET_Y, function(hero)
			for _, code in ipairs({"I513", "I514", "I515"}) do
				local _, kept = give(hero, code)
				AT_Check(kept, "the mage refused " .. code)
			end
			SelectUnitForPlayerSingle(hero, P)
			SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
			AT_Wait(0.6)
			StatPanel.show(P)
			AT_Wait(0.3)
			AT_Check(opened(), "panel not shown")
			local model = matches(hero, "caster screenshot")
			AT_Log("INFO stat_panel_caster MP/s row " .. R.find(model, "manaRegen").text .. ", HP/s row " .. R.find(model, "lifeRegen").text
				.. ", armor " .. string.format("%.2f", BlzGetUnitArmor(hero)) .. " row " .. R.find(model, "armor").text)
			AT_Check(R.find(model, "armor").text ~= "-0", "the armor row shows a negative zero")
			ClearTextMessages()
			AT_Log("INFO SCREENSHOT items2_panel_caster")
			AT_Wait(0.60)
		end)
		AT_Check(closed(), "panel left open")
	end)

	local extraSpeed = {}
	Stats.addSource(function(unit, totals)
		if extraSpeed[unit] ~= nil then
			totals.castingSpeed = totals.castingSpeed + extraSpeed[unit]
		end
	end, {live = true})

	AT_Test("stat_panel_casting_cap_screenshot", function()
		withPlayerHero("H00H", 50, QUIET_X, QUIET_Y, function(hero)
			extraSpeed[hero] = 0.80
			local ok, err = pcall(function()
				SelectUnitForPlayerSingle(hero, P)
				SetCameraPosition(GetUnitX(hero), GetUnitY(hero))
				AT_Wait(0.6)
				StatPanel.show(P)
				AT_Wait(0.3)
				AT_Check(opened(), "panel not shown")
				local model = matches(hero, "casting cap screenshot")
				AT_Equal(R.find(model, "castingSpeed").text, "50.0 % (cap 50 %)", "Casting Speed row above the cap")
				ClearTextMessages()
				AT_Log("INFO SCREENSHOT stat_panel_casting_cap")
				AT_Wait(1.50)
			end)
			extraSpeed[hero] = nil
			if not ok then
				error(err, 0)
			end
		end)
		AT_Check(closed(), "panel left open")
	end)
end

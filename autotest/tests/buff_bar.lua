do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local SPOT_X, SPOT_Y = 256.0, -11334.0
	local ID = "vulfern"

	local function hero()
		return udg_HeroPlayer[1]
	end

	local function fmt(x)
		return x and string.format("%.2f", x) or "nil"
	end

	local function find(row, key)
		local list = BuffBar.rows(P)[row]
		for i = 1, #list do
			if list[i].key == key then
				return list[i], i
			end
		end
		return nil
	end

	local function left(e)
		return e ~= nil and e.expires ~= nil and e.expires - Clock.now() or nil
	end

	local function waitFor(row, key, timeout)
		local e = nil
		AT_WaitUntil(function()
			e = find(row, key)
			return e ~= nil
		end, timeout or 1.00, 0.05)
		return e
	end

	local function waitGone(row, key, timeout)
		return AT_WaitUntil(function() return find(row, key) == nil end, timeout, 0.05)
	end

	local function has(u, buff)
		return GetUnitAbilityLevel(u, FourCC(buff)) > 0
	end

	-- The player's hero on open ground, vulnerable (stock buffs skip invulnerable units) but guarded, unpaused.
	local function withHero(fn)
		local h = hero()
		local x, y = GetUnitX(h), GetUnitY(h)
		SetUnitPosition(h, SPOT_X, SPOT_Y)
		SetUnitInvulnerable(h, false)
		PauseUnit(h, false)
		UnitRemoveBuffs(h, true, true)
		BT_Full(h)
		BT_Guarded[h] = true
		AT_Wait(0.30)
		local ok, err = pcall(fn, h)
		PauseUnit(h, false)
		UnitRemoveBuffs(h, true, true)
		SetUnitInvulnerable(h, true)
		BT_Guarded[h] = nil
		SetUnitPosition(h, x, y)
		AT_Wait(0.30)
		if not ok then
			error(err, 0)
		end
	end

	local function creepSource(h)
		local u = CreateUnit(AGGRO, FourCC("hfoo"), GetUnitX(h) + 250, GetUnitY(h), 180.0)
		PauseUnit(u, true)
		SetUnitInvulnerable(u, true)
		return u
	end

	local function slowHero(h, source)
		local ok = DummyCast.target(source, "A2N4", 1, "slow", h)
		AT_Check(ok, "creep slow A2N4 refused")
	end

	AT_Test("buff_bar_data", function()
		local T = BuffBarRules.TUNING
		AT_Equal(T.POLL, 0.25, "poll interval")
		AT_Equal(T.MAX, 12, "icons per row")
		AT_Equal(T.FLICKER, 3.00, "flicker window")
		AT_Check(BuffBar.registrySize() > 150, "registry size " .. BuffBar.registrySize())
		local link = BuffBar.linkOf("A2N4")
		AT_Check(link ~= nil and link.buffs[1] == "Bslo", "A2N4 not linked to Bslo")
		AT_Check(BuffBar.linkOf("A02O") ~= nil, "A02O not linked")
		for row = 1, 2 do
			for i = 1, T.MAX do
				local s = BuffBarPanel.slot(row, i)
				AT_Check(s ~= nil and s.root ~= nil and s.icon ~= nil and s.time ~= nil and s.tip ~= nil, "slot " .. row .. "/" .. i .. " missing")
			end
		end
		AT_Check(BuffBar.isEnabled(P), "bar off at start")
		local L = BuffBarPanel.LAYOUT
		AT_Log("INFO buff_bar: registry " .. BuffBar.registrySize() .. ", templated frames " .. tostring(BuffBarPanel.templated())
			.. ", layout x " .. L.x .. " y " .. L.y .. " size " .. L.size)
	end)

	AT_Test("buff_bar_self_buff_timer_refresh", function()
		withHero(function(h)
			local id = FourCC("A02O")
			UnitAddAbility(h, id)
			local point = nil
			Spells.onCast(function(caster, ability, _, _, x, y)
				if ability == id and caster == h and point == nil then
					point = string.format("%.0f, %.0f (caster %.0f, %.0f)", x or -1, y or -1, GetUnitX(h), GetUnitY(h))
				end
			end)
			local ok, err = pcall(function()
				AT_Check(IssueImmediateOrder(h, "berserk"), "berserk order refused")
				local e = waitFor("buffs", "B00W", 1.00)
				AT_Check(e ~= nil, "Fury B00W not on the bar (buff on hero: " .. tostring(has(h, "B00W")) .. ")")
				local first = left(e)
				AT_Log("INFO buff_bar self buff: B00W first seen with " .. fmt(first) .. " s left")
				AT_Log("INFO buff_bar no-target spell target point: " .. tostring(point))
				AT_Check(first ~= nil and first > 4.20 and first <= 5.01, "timer " .. fmt(first) .. ", ability 5 s")
				local _, index = find("buffs", "B00W")
				AT_Check(BlzFrameIsVisible(BuffBarPanel.slot(1, index).root), "icon frame not visible")
				AT_Wait(1.50)
				local before = left(find("buffs", "B00W"))
				BlzEndUnitAbilityCooldown(h, id)
				IssueImmediateOrder(h, "stop")
				AT_Check(IssueImmediateOrder(h, "berserk"), "recast refused")
				local recast = Clock.now()
				AT_Check(AT_WaitUntil(function()
					local x = left(find("buffs", "B00W"))
					return x ~= nil and x > before + 1.00
				end, 1.00, 0.05), "recast did not refresh the timer (" .. fmt(before) .. " s left before)")
				AT_Log("INFO buff_bar refresh: " .. fmt(before) .. " -> " .. fmt(left(find("buffs", "B00W"))) .. " s left")
				AT_Check(AT_WaitUntil(function() return not has(h, "B00W") end, 6.00, 0.05), "Fury did not end")
				local lasted = Clock.now() - recast
				AT_Check(waitGone("buffs", "B00W", 0.40), "icon outlived the buff by 0.4 s")
				AT_Log("INFO buff_bar self buff: lasted " .. fmt(lasted) .. " s after the recast")
				AT_Check(lasted > 4.30 and lasted < 5.60, "Fury lasted " .. fmt(lasted) .. " s after the recast")
			end)
			UnitRemoveAbility(h, id)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("buff_bar_creep_debuff", function()
		withHero(function(h)
			local source = creepSource(h)
			local ok, err = pcall(function()
				slowHero(h, source)
				local e = waitFor("debuffs", "Bslo", 1.00)
				AT_Check(e ~= nil, "slow Bslo not in the debuff row (buff on hero: " .. tostring(has(h, "Bslo")) .. ")")
				AT_Check(find("buffs", "Bslo") == nil, "slow in the buff row")
				AT_Check(e.harmful, "slow not harmful")
				local first = left(e)
				AT_Log("INFO buff_bar creep debuff: Bslo first seen with " .. fmt(first) .. " s left")
				AT_Check(first ~= nil and first > 1.30 and first <= 2.01, "timer " .. fmt(first) .. ", ability 2 s")
				AT_Check(BuffBarPanel.shown(2) >= 1, "no icon in the debuff row")
				AT_Check(waitGone("debuffs", "Bslo", 2.60), "slow still shown 2.6 s later")
				AT_Check(not has(h, "Bslo"), "slow still on the hero")
			end)
			RemoveUnit(source)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("buff_bar_stock_buff_name", function()
		withHero(function(h)
			local source = creepSource(h)
			local ok, err = pcall(function()
				slowHero(h, source)
				AT_Check(waitFor("debuffs", "Bslo", 1.00) ~= nil, "slow not on the bar")
				AT_Wait(0.10)
				local _, index = find("debuffs", "Bslo")
				local title = BlzFrameGetText(BuffBarPanel.slot(2, index).title)
				AT_Log("INFO buff_bar stock buff Bslo title '" .. tostring(title) .. "' (Aslo '" .. tostring(GetObjectName(FourCC("Aslo")))
					.. "', A2N4 '" .. tostring(GetObjectName(FourCC("A2N4"))) .. "')")
				AT_Check(title ~= nil and title ~= "" and title ~= "Bslo", "stock buff title " .. tostring(title))
			end)
			RemoveUnit(source)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("buff_bar_aura_without_timer", function()
		withHero(function(h)
			local banner = CreateUnit(P, FourCC("hfoo"), GetUnitX(h) + 150, GetUnitY(h), 0.0)
			PauseUnit(banner, true)
			SetUnitInvulnerable(banner, true)
			UnitAddAbility(banner, FourCC("A2W4"))
			local ok, err = pcall(function()
				local e = waitFor("buffs", "B2W1", 3.00)
				AT_Check(e ~= nil, "aura B2W1 not on the bar (buff on hero: " .. tostring(has(h, "B2W1")) .. ")")
				AT_Check(e.expires == nil, "aura shows a timer")
				AT_Equal(BuffBarRules.shortTime(left(e)), "", "aura time text")
				SetUnitPosition(h, SPOT_X + 2500, SPOT_Y)
				local gone = AT_WaitUntil(function() return find("buffs", "B2W1") == nil end, 6.00, 0.10)
				AT_Check(gone, "aura still shown 6 s after leaving (buff on hero: " .. tostring(has(h, "B2W1")) .. ")")
			end)
			RemoveUnit(banner)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("buff_bar_dispel", function()
		withHero(function(h)
			AT_Check(DummyCast.target(h, "A2W7", 1, "bloodlust", h), "War Drums A2W7 refused")
			local e = waitFor("buffs", "B8W1", 1.00)
			AT_Check(e ~= nil, "War Drums B8W1 not on the bar")
			AT_Log("INFO buff_bar dispel: B8W1 first seen with " .. fmt(left(e)) .. " s left")
			AT_Check(left(e) ~= nil and left(e) > 11.20 and left(e) <= 12.01, "timer " .. fmt(left(e)) .. ", ability 12 s")
			UnitRemoveAbility(h, FourCC("B8W1"))
			AT_Check(waitGone("buffs", "B8W1", 0.40), "icon kept 0.4 s after UnitRemoveAbility of the buff")
			AT_Check(DummyCast.target(h, "A2W7", 1, "bloodlust", h), "second War Drums refused")
			AT_Check(waitFor("buffs", "B8W1", 1.00) ~= nil, "second War Drums not on the bar")
			UnitRemoveBuffs(h, true, false)
			AT_Check(waitGone("buffs", "B8W1", 0.40), "icon kept 0.4 s after UnitRemoveBuffs")
			SetUnitInvulnerable(h, true)
			DummyCast.target(h, "A2W7", 1, "bloodlust", h)
			AT_Wait(1.00)
			AT_Log("INFO buff_bar: War Drums on an invulnerable hero landed " .. tostring(has(h, "B8W1")))
			AT_Equal(find("buffs", "B8W1") ~= nil, has(h, "B8W1"), "bar agrees with the hero on an invulnerable hero")
		end)
	end)

	AT_Test("buff_bar_paused_hero", function()
		withHero(function(h)
			local source = creepSource(h)
			local exPaused = false
			local ok, err = pcall(function()
				slowHero(h, source)
				AT_Check(waitFor("debuffs", "Bslo", 1.00) ~= nil, "slow not on the bar")
				PauseUnit(h, true)
				AT_Wait(2.60)
				local kept = has(h, "Bslo")
				local e = find("debuffs", "Bslo")
				AT_Log("INFO buff_bar paused: slow kept on the paused hero " .. tostring(kept) .. ", entry " .. tostring(e ~= nil) .. ", time " .. fmt(left(e)))
				AT_Equal(e ~= nil, kept, "bar agrees with the paused hero")
				if e ~= nil then
					AT_Check(e.expires == nil, "a buff past its timer still shows a time")
				end
				PauseUnit(h, false)
				AT_Check(AT_WaitUntil(function() return not has(h, "Bslo") end, 3.00, 0.05), "slow did not end after the unpause")
				AT_Check(waitGone("debuffs", "Bslo", 0.40), "icon outlived the slow")
				slowHero(h, source)
				AT_Check(waitFor("debuffs", "Bslo", 1.00) ~= nil, "second slow not on the bar")
				BlzPauseUnitEx(h, true)
				exPaused = true
				AT_Wait(2.60)
				local keptEx = has(h, "Bslo")
				local ex = find("debuffs", "Bslo")
				AT_Log("INFO buff_bar BlzPauseUnitEx: slow kept " .. tostring(keptEx) .. ", entry " .. tostring(ex ~= nil) .. ", time " .. fmt(left(ex)))
				AT_Equal(ex ~= nil, keptEx, "bar agrees with the BlzPauseUnitEx hero")
				BlzPauseUnitEx(h, false)
				exPaused = false
				AT_Check(AT_WaitUntil(function() return not has(h, "Bslo") end, 3.00, 0.05), "second slow did not end")
			end)
			PauseUnit(h, false)
			if exPaused then
				BlzPauseUnitEx(h, false)
			end
			RemoveUnit(source)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("buff_bar_scripted_api", function()
		withHero(function(h)
			BuffBar.show(h, "test_api", {name = "Test Mark", icon = "ReplaceableTextures\\CommandButtons\\BTNCurse.blp",
				tip = "A test entry.", duration = 1.50, stacks = 3, harmful = true})
			local e = waitFor("debuffs", "test_api", 0.30)
			AT_Check(e ~= nil, "API entry not in the debuff row")
			AT_Equal(e.stacks, 3, "stacks")
			AT_Check(left(e) > 1.20 and left(e) <= 1.50, "timer " .. fmt(left(e)))
			local _, index = find("debuffs", "test_api")
			AT_Wait(0.10)
			local s = BuffBarPanel.slot(2, index)
			AT_Equal(BlzFrameGetText(s.stacks), "3", "stack text")
			BuffBar.refresh(h, "test_api", {stacks = 4})
			AT_Wait(0.10)
			AT_Equal(BlzFrameGetText(s.stacks), "4", "stack text after refresh")
			AT_Check(waitGone("debuffs", "test_api", 2.00), "API entry outlived its duration by 0.5 s")
			BuffBar.show(h, "test_api_permanent", {name = "Test Aura"})
			AT_Check(waitFor("buffs", "test_api_permanent", 0.30) ~= nil, "permanent API entry not in the buff row")
			AT_Wait(0.50)
			AT_Check(find("buffs", "test_api_permanent").expires == nil, "permanent entry has a timer")
			local petShow = udg_PetShow[1]
			KillUnit(h)
			AT_Wait(0.30)
			local rows = BuffBar.rows(P)
			AT_Check(#rows.buffs == 0 and #rows.debuffs == 0, "a dead hero shows entries")
			AT_Check(BuffBar.entry(h, "test_api_permanent") ~= nil, "death removed a scripted entry")
			AT_Check(ReviveHero(h, SPOT_X, SPOT_Y, false), "ReviveHero refused")
			Respawn.revived(h)
			udg_PetShow[1] = petShow
			AT_Check(waitFor("buffs", "test_api_permanent", 0.40) ~= nil, "the scripted entry is not back after the revive")
			BuffBar.hide(h, "test_api_permanent")
			AT_Check(waitGone("buffs", "test_api_permanent", 0.20), "hidden entry still shown")
			local footman = CreateUnit(P, FourCC("hfoo"), SPOT_X, SPOT_Y - 200, 0.0)
			BuffBar.show(footman, "test_api_other", {name = "Other"})
			AT_Check(BuffBar.entry(footman, "test_api_other") == nil, "an entry was kept for a unit that is not a hero")
			RemoveUnit(footman)
		end)
	end)

	AT_Test("buff_bar_boss_toolkit", function()
		BT_MechanicsFight(ID, {}, {}, function(def)
			local h = BT_Hero()
			PauseUnit(def.unit, true)
			SetUnitInvulnerable(def.unit, false)
			local since = #BT_Events
			Damage.deal(h, def.unit, 100, Damage.PHYSICAL)
			AT_Check(BT_WaitEvent(since, ID, "start", 1) ~= nil, "no fight start")
			local fight = def.fight
			local slow = fight:slow{unit = h, by = 0.40, seconds = 1.50}
			local shield = fight:shield{unit = h, amount = 300}
			fight:pause(h, 1.00)
			AT_Wait(0.10)
			local s = find("debuffs", "boss_slow")
			AT_Check(s ~= nil and s.name == "Slowed", "boss slow not shown")
			AT_Equal(s.tip, "Movement speed reduced by 40%.", "slow text")
			AT_Check(left(s) > 1.20 and left(s) <= 1.50, "slow timer " .. fmt(left(s)))
			AT_Check(find("debuffs", "boss_hold") ~= nil, "boss hold not shown")
			local sh = find("buffs", "boss_shield")
			AT_Check(sh ~= nil and sh.expires == nil, "boss shield not shown as a permanent buff")
			AT_Equal(sh.tip, "Absorbs 300 more damage.", "shield text")
			Damage.deal(def.unit, h, 100, Damage.ELEMENTAL)
			local rest = BossFx.shieldLeft(h)
			AT_Check(rest < 300, "the hit did not reach the shield")
			AT_Equal(find("buffs", "boss_shield").tip, "Absorbs " .. math.floor(rest + 0.5) .. " more damage.", "shield text after a hit")
			AT_Check(waitGone("debuffs", "boss_hold", 1.20), "hold still shown")
			AT_Check(waitGone("debuffs", "boss_slow", 0.80), "slow still shown")
			shield:remove()
			AT_Check(waitGone("buffs", "boss_shield", 0.20), "shield still shown after remove")
			slow:remove()
		end)
	end)

	AT_Test("buff_bar_follows_profession_swap", function()
		local profession = nil
		for i = 1, #Professions.list do
			local row = Professions.list[i]
			if row.tier == 1 and row.from[1] == "H001" then
				profession = row
				break
			end
		end
		AT_Check(profession ~= nil, "no tier-1 profession from H001")
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		local old = CreateUnit(P, FourCC("H001"), SPOT_X, SPOT_Y - 300, 0.0)
		SetUnitInvulnerable(old, true)
		SetHeroLevel(old, profession.minLevel, false)
		udg_HeroPlayer[1] = old
		udg_PetHero[1] = old
		local ok, err = pcall(function()
			BuffBar.show(old, "test_swap", {name = "Before", duration = 30})
			AT_Wait(0.35)
			AT_Check(BuffBar.view(P).hero == old, "bar not on the old hero")
			AT_Check(find("buffs", "test_swap") ~= nil, "entry on the old hero not shown")
			local new = Professions.swap(old, profession)
			AT_Check(new ~= nil and new ~= old and udg_HeroPlayer[1] == new, "no new hero")
			AT_Wait(0.35)
			AT_Check(BuffBar.view(P).hero == new, "bar did not follow the swap")
			AT_Check(find("buffs", "test_swap") == nil, "the old hero's entry is still shown")
			SetUnitInvulnerable(new, false)
			AT_Check(DummyCast.target(new, "A2W7", 1, "bloodlust", new), "War Drums on the new hero refused")
			AT_Check(waitFor("buffs", "B8W1", 1.00) ~= nil, "a buff on the new hero is not shown")
		end)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		for _, u in ipairs({current, old}) do
			if u ~= nil and u ~= previous and GetUnitTypeId(u) ~= 0 then
				RemoveUnit(u)
			end
		end
		AT_Wait(0.35)
		AT_Check(ok, err)
		AT_Equal(BuffBar.view(P).hero, previous, "bar back on the player's hero")
	end)

	AT_Test("buff_bar_toggle_command", function()
		local h = hero()
		BuffBar.show(h, "test_toggle", {name = "Toggle"})
		local ok, err = pcall(function()
			AT_Wait(0.10)
			AT_Check(BuffBar.isEnabled(P) and BuffBarPanel.isShown(), "bar not shown before -buffs")
			AT_Check(AT_Chat(P, "-buffs") > 0, "-buffs reached no trigger")
			AT_Wait(0.10)
			AT_Check(not BuffBar.isEnabled(P) and not BuffBarPanel.isShown(), "bar shown after -buffs")
			AT_Chat(P, "-buffs")
			AT_Wait(0.10)
			AT_Check(BuffBar.isEnabled(P) and BuffBarPanel.isShown(), "bar not back after a second -buffs")
		end)
		if not BuffBar.isEnabled(P) then
			BuffBar.toggle(P)
		end
		BuffBar.hide(h, "test_toggle")
		AT_Check(ok, err)
	end)

	local function firstOn(u, ids)
		for _, id in ipairs(ids) do
			if has(u, id) then
				return id
			end
		end
		return nil
	end

	local function carried(u, ids)
		local parts = {}
		for _, id in ipairs(ids) do
			parts[#parts + 1] = id .. "=" .. tostring(has(u, id))
		end
		return table.concat(parts, " ")
	end

	-- UnitRemoveBuffs sorts by the engine's own polarity, the one the stock status shows.
	local function logEngineSide(h, ids, label)
		local function removedBy(positive)
			if not AT_WaitUntil(function() return firstOn(h, ids) ~= nil end, 2.00, 0.02) then
				return "buff not seen"
			end
			UnitRemoveBuffs(h, positive, not positive)
			return tostring(firstOn(h, ids) == nil)
		end
		local positive = removedBy(true)
		local negative = removedBy(false)
		AT_Log("INFO buff_bar " .. label .. " engine side: removed as positive " .. positive .. ", as negative " .. negative)
	end

	-- A debuff entry of one of the ids, with its slot's title and description as drawn.
	-- A per-strike buff can blink off between strikes, so the entry must still be there after a draw.
	local function debuffOf(ids, timeout)
		local deadline = AT_Now() + timeout
		local function look()
			for _, id in ipairs(ids) do
				local e, index = find("debuffs", id)
				if e ~= nil then
					return e, index
				end
			end
			return nil
		end
		while AT_Now() < deadline do
			if look() ~= nil then
				AT_Wait(0.10)
				local e, index = look()
				if e ~= nil then
					local s = BuffBarPanel.slot(2, index)
					return e, index, BlzFrameGetText(s.title), BlzFrameGetText(s.value)
				end
			else
				AT_Wait(0.05)
			end
		end
		return nil
	end

	local function capture(h, row, index, name)
		ClearSelection()
		SelectUnit(h, true)
		SetCameraPosition(GetUnitX(h), GetUnitY(h))
		BuffBarPanel.showTooltip(row, index, true)
		ClearTextMessages()
		local shown = {}
		for _, kind in ipairs({"buffs", "debuffs"}) do
			for _, e in ipairs(BuffBar.rows(P)[kind]) do
				shown[#shown + 1] = kind .. ":" .. tostring(e.key) .. "=" .. tostring(e.row and e.row.icon)
			end
		end
		AT_Log("INFO " .. name .. " bar entries " .. table.concat(shown, ", "))
		AT_Log("INFO SCREENSHOT " .. name)
		AT_Wait(0.60)
		BuffBarPanel.showTooltip(row, index, false)
		ClearSelection()
	end

	local CLOUD = {"B3M0", "B3M1"}

	AT_Test("buff_bar_toxic_cloud_debuff", function()
		BT_MechanicsFight("amatista", {eggDelay = {600.00, 600.00}, poisonEvery = 600.00, markChance = 0}, {}, function(def)
			local h = BT_Hero()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.ACTIVE end, 1, 0.05), "Amatista fight did not start")
			PauseUnit(h, false)
			IssueImmediateOrder(h, "holdposition")
			UnitRemoveBuffs(h, true, true)
			Amatista.poison(def.fight)
			local e, index, title, value = debuffOf(CLOUD, 3.00)
			local dummy = nil
			for _, u in ipairs(BT_UnitsOf(AGGRO, "h01T")) do
				if BT_Distance(u, GetUnitX(h), GetUnitY(h)) < 50 then
					dummy = u
				end
			end
			local ids = {"B3M0", "B3M1", "BEim", "BEia"}
			AT_Log("INFO buff_bar toxic cloud: hero " .. carried(h, ids) .. "; dummy " .. (dummy and carried(dummy, ids) or "not found"))
			AT_Check(e ~= nil, "Toxic Cloud not in the debuff row (" .. carried(h, ids) .. ")")
			AT_Check(e.harmful, "Toxic Cloud entry not harmful")
			for _, id in ipairs(CLOUD) do
				AT_Check(find("buffs", id) == nil, id .. " in the buff row")
			end
			AT_Equal(title, "Toxic Cloud", "bar title")
			local tip = "Loses life every second while near the cloud."
			AT_Check(value ~= nil and value:sub(1, #tip) == tip, "bar description '" .. tostring(value) .. "'")
			AT_Equal(e.row.icon, "ReplaceableTextures\\CommandButtons\\BTNOrbOfVenom.blp", "bar icon")
			capture(h, 2, index, "buff_bar_toxic_cloud")
			Amatista.poison(def.fight)
			logEngineSide(h, CLOUD, "toxic cloud")
		end)
	end)

	AT_Test("buff_bar_own_immolation_stays_buff", function()
		withHero(function(h)
			local id = FourCC("A2F2")
			UnitAddAbility(h, id)
			local ok, err = pcall(function()
				AT_Check(IssueImmediateOrder(h, "immolation"), "Wrath Stance order refused")
				local e = waitFor("buffs", "B2F1", 1.50)
				AT_Check(e ~= nil, "Wrath B2F1 not in the buff row (on hero: " .. tostring(has(h, "B2F1")) .. ")")
				AT_Check(not e.harmful, "Wrath entry harmful")
				AT_Check(find("debuffs", "B2F1") == nil, "Wrath in the debuff row")
				AT_Check(find("debuffs", "BEim") == nil and find("buffs", "BEim") == nil, "stock Immolation buff shown")
				IssueImmediateOrder(h, "unimmolation")
				AT_Check(waitGone("buffs", "B2F1", 1.50), "Wrath still shown after leaving the stance")
			end)
			AT_Wait(0.20)
			UnitRemoveAbility(h, id)
			AT_Check(ok, err)
		end)
	end)

	-- ACpu is the Purge of Sowuh (n006), the first add of Noaru's ultimate wave.
	AT_Test("buff_bar_enemy_purge_debuff", function()
		withHero(function(h)
			local source = creepSource(h)
			local ok, err = pcall(function()
				local speed = GetUnitMoveSpeed(h)
				AT_Check(DummyCast.target(source, "ACpu", 1, "purge", h), "creep purge ACpu refused")
				local e = waitFor("debuffs", "Bprg", 1.50)
				AT_Check(e ~= nil, "Purge Bprg not in the debuff row (buff on hero: " .. tostring(has(h, "Bprg")) .. ")")
				AT_Check(e.harmful, "Purge entry not harmful")
				AT_Check(find("buffs", "Bprg") == nil, "Purge in the buff row")
				AT_Log("FACT purge_on_hero move speed " .. fmt(speed) .. " -> " .. fmt(GetUnitMoveSpeed(h)))
			end)
			RemoveUnit(source)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("buff_bar_starfall_debuff", function()
		BT_NoaruFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local since = #BT_Events
			BT_DamageTo("noaru", def.phases[1].atLife)
			AT_Check(BT_WaitEvent(since, "noaru", "banish", 1.50) ~= nil, "Banish did not land")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(boss, FourCC("A02T")) > 0 end, 1.00, 0.05), "no Starfall on the boss")
			SetUnitPosition(h, GetUnitX(boss) + 250, GetUnitY(boss))
			SetUnitInvulnerable(h, false)
			BT_Guarded[h] = true
			PauseUnit(h, false)
			IssueImmediateOrder(h, "holdposition")
			UnitRemoveBuffs(h, true, true)
			local ok, err = pcall(function()
				local e, index, title, value = debuffOf({"AEsd"}, 8.00)
				local ids = {"AEsd", "BHbn", "XEsf"}
				AT_Log("INFO buff_bar starfall: hero " .. carried(h, ids) .. "; boss " .. carried(boss, ids))
				AT_Check(e ~= nil, "Starfall AEsd not in the debuff row (" .. carried(h, ids) .. ")")
				AT_Check(e.harmful, "Starfall entry not harmful")
				AT_Check(find("buffs", "AEsd") == nil, "Starfall in the buff row")
				AT_Equal(title, "Starfall", "bar title")
				AT_Equal(value, "Falling stars hit everyone near Noaru.", "bar description (no time: the channel is held by script)")
				AT_Equal(e.row.icon, "ReplaceableTextures\\CommandButtons\\BTNStarfall.blp", "bar icon")
				capture(h, 2, index, "buff_bar_starfall")
				logEngineSide(h, {"AEsd"}, "starfall")
			end)
			SetUnitInvulnerable(h, true)
			BT_Guarded[h] = nil
			UnitRemoveBuffs(h, true, true)
			AT_Check(ok, err)
		end, {waveStep = 30.00})
	end)

	AT_Test("buff_bar_screenshot", function()
		withHero(function(h)
			local banner = CreateUnit(P, FourCC("hfoo"), GetUnitX(h) - 150, GetUnitY(h), 0.0)
			PauseUnit(banner, true)
			SetUnitInvulnerable(banner, true)
			UnitAddAbility(banner, FourCC("A2W4"))
			local source = creepSource(h)
			local ok, err = pcall(function()
				DummyCast.target(h, "A2W7", 1, "bloodlust", h)
				local icons = "ReplaceableTextures\\CommandButtons\\"
				BuffBar.show(h, "shot_shield", {name = "Bone Shield", icon = icons .. "BTNNeutralManaShield.blp", tip = "Absorbs 420 more damage.", duration = 25})
				BuffBar.show(h, "shot_blessing", {name = "Blessing of Light", icon = icons .. "BTNHolyBolt.blp", tip = "Health Regeneration increased by 6.", duration = 185})
				BuffBar.show(h, "shot_inspired", {name = "Inspired", icon = icons .. "BTNCommand.blp", tip = "Attack Speed increased by 5% per stack.", duration = 45, stacks = 3})
				BuffBar.show(h, "shot_ward", {name = "Ward of the Grove", icon = icons .. "BTNThornShield.blp", tip = "Returns 10% of melee damage taken."})
				BuffBar.show(h, "shot_bleed", {name = "Bleeding", icon = icons .. "BTNCriticalStrike.blp", tip = "Loses 25 Health per second.", duration = 8, stacks = 2, harmful = true})
				BuffBar.show(h, "shot_weak", {name = "Weakened", icon = icons .. "BTNCripple.blp", tip = "Deals 20% less damage.", duration = 2.6, harmful = true})
				AT_Check(waitFor("buffs", "B2W1", 3.00) ~= nil, "aura not on the bar")
				slowHero(h, source)
				AT_Check(waitFor("debuffs", "Bslo", 1.00) ~= nil, "slow not on the bar")
				AT_Check(waitFor("buffs", "B8W1", 0.50) ~= nil, "War Drums not on the bar")
				local rows = BuffBar.rows(P)
				AT_Check(#rows.buffs >= 6 and #rows.debuffs >= 3, "rows " .. #rows.buffs .. " / " .. #rows.debuffs)
				AT_Equal(BuffBarPanel.shown(1), #rows.buffs, "buff icons shown")
				AT_Equal(BuffBarPanel.shown(2), #rows.debuffs, "debuff icons shown")
				SetCameraPosition(GetUnitX(h), GetUnitY(h))
				BuffBarPanel.showTooltip(1, 2, true)
				ClearTextMessages()
				AT_Log("INFO SCREENSHOT buff_bar")
				AT_Wait(0.60)
				BuffBarPanel.showTooltip(1, 2, false)
				BuffBarPanel.showTooltip(2, 1, true)
				AT_Log("INFO SCREENSHOT buff_bar_debuff_tip")
				AT_Wait(0.60)
				BuffBarPanel.showTooltip(2, 1, false)
			end)
			for _, key in ipairs({"shot_shield", "shot_blessing", "shot_inspired", "shot_ward", "shot_bleed", "shot_weak"}) do
				BuffBar.hide(h, key)
			end
			RemoveUnit(banner)
			RemoveUnit(source)
			AT_Check(ok, err)
		end)
	end)
end

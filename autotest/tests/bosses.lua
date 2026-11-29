BT_Events = {}
Boss.onEvent(function(e)
	BT_Events[#BT_Events + 1] = e
end)

function BT_Hero()
	return udg_HeroPlayer[1]
end

function BT_UnitsOf(owner, typeCode)
	local result = {}
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, owner, nil)
	ForGroup(g, function()
		local u = GetEnumUnit()
		if GetUnitTypeId(u) == FourCC(typeCode) and UnitAlive(u) then
			result[#result + 1] = u
		end
	end)
	DestroyGroup(g)
	return result
end

function BT_Distance(u, x, y)
	local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
	return math.sqrt(dx * dx + dy * dy)
end

function BT_Enter(id)
	local def = Boss.get(id)
	if def.arenaRect then
		SetUnitPosition(BT_Hero(), GetRectCenterX(def.arenaRect), GetRectCenterY(def.arenaRect))
	else
		SetUnitPosition(BT_Hero(), GetUnitX(def.unit) + 300, GetUnitY(def.unit))
	end
end

function BT_Leave()
	SetUnitPosition(BT_Hero(), GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
end

function BT_Wipe()
	local h = BT_Hero()
	SetUnitInvulnerable(h, false)
	KillUnit(h)
end

function BT_AwaitRevive()
	local h = BT_Hero()
	AT_Check(AT_WaitUntil(function() return UnitAlive(h) end, 15), "hero not revived in 15 s")
	SetUnitInvulnerable(h, true)
end

-- Life events and phase checks react to damage, so set life just above the target and cross it with a hit.
function BT_DamageTo(id, fraction, source)
	local boss = Boss.unit(id)
	SetUnitInvulnerable(boss, false)
	SetWidgetLife(boss, GetUnitState(boss, UNIT_STATE_MAX_LIFE) * fraction + 5)
	UnitDamageTarget(source or BT_Hero(), boss, 30, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
end

function BT_Kill(id)
	local boss = Boss.unit(id)
	if UnitAlive(boss) then
		SetUnitInvulnerable(boss, false)
		UnitDamageTarget(BT_Hero(), boss, 10000000, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
	end
	AT_Check(AT_WaitUntil(function() return Boss.get(id).state == Boss.DEAD end, 2), id .. " did not die")
end

function BT_Leftovers(typeCodes, x, y, radius)
	local n = 0
	for _, code in ipairs(typeCodes) do
		for _, u in ipairs(BT_UnitsOf(Player(PLAYER_NEUTRAL_AGGRESSIVE), code)) do
			if BT_Distance(u, x, y) <= radius then
				n = n + 1
			end
		end
	end
	return n
end

function BT_EventsSince(index, id, what)
	local found = {}
	for i = index + 1, #BT_Events do
		local e = BT_Events[i]
		if e.id == id and (what == nil or e.what == what) then
			found[#found + 1] = e
		end
	end
	return found
end

function BT_AtHome(id)
	local def = Boss.get(id)
	return BT_Distance(def.unit, def.homeX, def.homeY) < 200
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local bossKillTime = nil

	local function castObserved(u, order)
		local seen = false
		local t = CreateTrigger()
		TriggerRegisterUnitEvent(t, u, EVENT_UNIT_SPELL_EFFECT)
		TriggerAddAction(t, function()
			seen = true
		end)
		SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(u, FourCC("A03P"))
		AT_Check(IssueImmediateOrder(u, order), order .. " order rejected")
		local ok = AT_WaitUntil(function() return seen end, 2)
		DestroyTrigger(t)
		return ok
	end

	local function checkAuraLasts9s(boss)
		AT_Check(GetUnitAbilityLevel(boss, FourCC("A03P")) > 0, "Bernaoz has no A03P")
		AT_Check(castObserved(boss, "berserk"), "Bernaoz did not cast A03P")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(boss, FourCC("A03Q")) > 0 end, 2), "aura not added")
		AT_Wait(7)
		AT_Check(GetUnitAbilityLevel(boss, FourCC("A03Q")) > 0, "aura gone before 9 s")
		AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(boss, FourCC("A03Q")) == 0 end, 4), "aura still there after 9 s")
	end

	local function checkRetargets(boss)
		local x, y = GetUnitX(boss), GetUnitY(boss)
		local extras = {}
		local function add(owner, dx, dy)
			local u = CreateUnit(owner, FourCC("hfoo"), x + dx, y + dy, 0)
			PauseUnit(u, true)
			SetUnitInvulnerable(u, true)
			extras[#extras + 1] = u
			return u
		end
		for i = 1, 3 do
			add(Player(PLAYER_NEUTRAL_PASSIVE), 120 * i, 150)
			add(AGGRO, -120 * i, 150)
		end
		local footman = add(P, 150, -150)
		PauseUnit(footman, false)
		local targets = {}
		local nativeOrder = IssueTargetOrder
		IssueTargetOrder = function(u, order, target)
			if u == boss and order == "attack" then
				targets[#targets + 1] = target
			end
			return nativeOrder(u, order, target)
		end
		local ok, err = pcall(function()
			AT_Check(nativeOrder(footman, "attack", boss), "footman attack order rejected")
			AT_WaitUntil(function() return #targets >= 4 end, 8)
		end)
		IssueTargetOrder = nativeOrder
		for _, u in ipairs(extras) do
			RemoveUnit(u)
		end
		AT_Check(ok, err)
		AT_Check(#targets >= 1, "Vulfern never picked a target")
		for _, t in ipairs(targets) do
			AT_Check(t ~= nil and GetOwningPlayer(t) == P, "Vulfern picked " .. (t and GetUnitName(t) .. " of player " .. GetPlayerId(GetOwningPlayer(t)) or "nil"))
		end
	end

	local function taroAdds()
		return #BT_UnitsOf(AGGRO, "n010"), #BT_UnitsOf(AGGRO, "n00Z")
	end

	local function checkTaroAdds(berserks, shamans, label)
		local b, s = taroAdds()
		AT_Equal(b, berserks, label .. ": troll berserk adds")
		AT_Equal(s, shamans, label .. ": troll shaman adds")
	end

	local function taroPhasesSince(index)
		local ids = {}
		for _, e in ipairs(BT_EventsSince(index, "taro")) do
			if e.what:sub(1, 6) == "phase:" then
				ids[#ids + 1] = e.what:sub(7)
			end
		end
		return table.concat(ids, ",")
	end

	local function taroMaxLife()
		return GetUnitState(Boss.unit("taro"), UNIT_STATE_MAX_LIFE)
	end

	local function taroHitTo(hp)
		local boss = Boss.unit("taro")
		SetWidgetLife(boss, hp + 5)
		UnitDamageTarget(BT_Hero(), boss, 30, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Wait(0.5)
	end

	-- Taro's phases were 1750 and 850 HP of its old 2515 max HP; they are fractions since boss HP scales.
	local function taroAt(hp)
		return taroMaxLife() * hp / 2515
	end

	local function taroStepwise()
		taroHitTo(taroMaxLife() * 0.90)
		taroHitTo(taroAt(1750))
		taroHitTo(taroAt(850))
	end

	local function taroOneHit()
		local boss = Boss.unit("taro")
		SetWidgetLife(boss, taroMaxLife())
		UnitDamageTarget(BT_Hero(), boss, taroMaxLife() - 100, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(UnitAlive(boss) and GetWidgetLife(boss) < taroAt(850), "one hit did not leave the boss below the last phase: " .. GetWidgetLife(boss))
		AT_Wait(0.5)
	end

	local function taroFightUnits()
		local fight = Boss.get("taro").fight
		return fight and {table.unpack(fight.units)} or {}
	end

	-- The hero stands next to the boss but paused, so its own attacks cannot cross thresholds.
	local function taroFight(fn)
		if Boss.get("taro").state == Boss.DEAD then
			Boss.respawn("taro")
		end
		Boss.reset("taro")
		AT_Wait(0.5)
		local h = BT_Hero()
		SetUnitInvulnerable(h, true)
		BT_Enter("taro")
		PauseUnit(h, true)
		local ok, err = pcall(fn)
		PauseUnit(h, false)
		Boss.reset("taro")
		BT_Leave()
		AT_Check(ok, err)
	end

	local function respawnFresh(id)
		BT_Kill(id)
		local old = Boss.unit(id)
		local since = #BT_Events
		local boss = Boss.respawn(id)
		AT_Check(boss ~= nil and boss ~= old and UnitAlive(boss), id .. " not respawned")
		AT_Equal(Boss.unit(id), boss, id .. " unit rebound")
		AT_Equal(Boss.get(id).state, Boss.IDLE, id .. " state after respawn")
		AT_Equal(#BT_EventsSince(since, id, "respawn"), 1, id .. " respawn events")
		AT_Check(BT_AtHome(id), id .. " not at home")
		return boss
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

	local function itemCode(id)
		return string.char((id >> 24) & 255, (id >> 16) & 255, (id >> 8) & 255, id & 255)
	end

	local function carried(u)
		local codes = {}
		for slot = 0, 5 do
			local it = UnitItemInSlot(u, slot)
			if it ~= nil then
				codes[#codes + 1] = itemCode(GetItemTypeId(it))
			end
		end
		return table.concat(codes, ",")
	end

	-- Noaru's carried I013/I007 are not dropped on death; they vanish with the corpse.
	local function killForLoot(id)
		local boss = Boss.unit(id)
		local x, y = GetUnitX(boss), GetUnitY(boss)
		local before = {}
		for _, it in ipairs(itemsNear(x, y)) do
			before[it] = true
		end
		BT_Kill(id)
		AT_Wait(1)
		local codes = {}
		for _, it in ipairs(itemsNear(x, y)) do
			if not before[it] then
				codes[#codes + 1] = itemCode(GetItemTypeId(it))
				RemoveItem(it)
			end
		end
		table.sort(codes)
		return table.concat(codes, ",")
	end

	-- Every RandomDist roll picks its item, and the type-based IDB/Trophy drops are off, so both deaths are deterministic.
	local function checkRespawnLoot(id)
		local def = Boss.get(id)
		AT_Check(def.unit == def.preplaced and UnitAlive(def.unit), id .. ": the preplaced boss is gone; this test must run before the others kill it")
		local natives = {RandomDistReset, RandomDistAddItem, RandomDistChoose}
		local idbOn, trophyOn, gatesOn = IsTriggerEnabled(gg_trg_IDBInit), IsTriggerEnabled(gg_trg_Trophy), IsTriggerEnabled(gg_trg_OpenGates)
		local dist = {}
		RandomDistReset = function()
			dist = {}
		end
		RandomDistAddItem = function(itemId, weight)
			dist[#dist + 1] = itemId
		end
		RandomDistChoose = function()
			for _, itemId in ipairs(dist) do
				if itemId ~= -1 then
					return itemId
				end
			end
			return -1
		end
		DisableTrigger(gg_trg_IDBInit)
		DisableTrigger(gg_trg_Trophy)
		local ok, err = pcall(function()
			BT_Leave()
			local expected = {}
			for _, roll in ipairs(def.loot) do
				expected[#expected + 1] = roll[1]
			end
			table.sort(expected)
			local carry = table.concat(def.carry, ",")
			AT_Equal(carried(def.unit), carry, id .. " preplaced inventory")
			local original = killForLoot(id)
			AT_Log("INFO " .. id .. " preplaced drops: [" .. original .. "]")
			AT_Equal(original, table.concat(expected, ","), id .. " preplaced drops")
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned")
			AT_Wait(0.5)
			AT_Equal(carried(def.unit), carry, id .. " respawned inventory")
			AT_Equal(killForLoot(id), original, id .. " respawned drops")
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned after the second kill")
		end)
		RandomDistReset, RandomDistAddItem, RandomDistChoose = natives[1], natives[2], natives[3]
		if idbOn then
			EnableTrigger(gg_trg_IDBInit)
		end
		if trophyOn then
			EnableTrigger(gg_trg_Trophy)
		end
		if not gatesOn then
			DisableTrigger(gg_trg_OpenGates)
		end
		AT_Check(ok, err)
	end

	for _, id in ipairs({"vulfern", "bernaoz", "taro", "amatista", "noaru"}) do
		AT_Test(id .. "_respawn_drops_loot", function()
			checkRespawnLoot(id)
		end)
	end

	AT_Test("bernaoz_aura_lasts_9s", function()
		checkAuraLasts9s(Boss.unit("bernaoz"))
	end)

	AT_Test("bernaoz_aura_only_boss", function()
		local h = BT_Hero()
		local other = CreateUnit(P, FourCC("hfoo"), GetUnitX(h) + 200, GetUnitY(h), 0)
		SetUnitInvulnerable(other, true)
		UnitAddAbility(other, FourCC("A03P"))
		local ok, err = pcall(function()
			AT_Check(castObserved(other, "berserk"), "footman did not cast A03P")
			AT_Wait(0.5)
			AT_Equal(GetUnitAbilityLevel(other, FourCC("A03Q")), 0, "aura level on a non-boss caster")
		end)
		RemoveUnit(other)
		AT_Check(ok, err)
	end)

	AT_Test("vulfern_retargets_only_player_units", function()
		local since = #BT_Events
		checkRetargets(Boss.unit("vulfern"))
		AT_Equal(#BT_EventsSince(since, "vulfern", "start"), 1, "fight starts on player damage")
		Boss.reset("vulfern")
	end)

	AT_Test("vulfern_leash_reset", function()
		local id = "vulfern"
		local boss = Boss.unit(id)
		local maxLife = GetUnitState(boss, UNIT_STATE_MAX_LIFE)
		local since = #BT_Events
		BT_Enter(id)
		BT_DamageTo(id, 0.7)
		AT_Equal(#BT_EventsSince(since, id, "start"), 1, "fight start events")
		AT_Equal(Boss.get(id).state, Boss.ACTIVE, "state after damage")
		AT_Wait(3)
		AT_Equal(Boss.get(id).state, Boss.ACTIVE, "state with a hero nearby")
		local left = AT_Now()
		BT_Leave()
		AT_Wait(8)
		AT_Equal(Boss.get(id).state, Boss.ACTIVE, "state 8 s after the hero left")
		AT_Check(AT_WaitUntil(function() return Boss.get(id).state == Boss.IDLE end, 5), "no leash reset 13 s after the hero left")
		local resets = BT_EventsSince(since, id, "reset")
		AT_Equal(#resets, 1, "reset events")
		AT_Log("INFO leash reset after " .. string.format("%.1f", AT_Now() - left) .. " s")
		AT_Check(GetWidgetLife(boss) >= maxLife * 0.99, "boss HP not restored: " .. GetWidgetLife(boss) .. "/" .. maxLife)
		AT_Check(BT_AtHome(id), "boss not home")
	end)

	AT_Test("taro_phases_once_in_order", function()
		taroFight(function()
			local since = #BT_Events
			local b0, s0 = taroAdds()
			local steps = {{taroMaxLife() * 0.90, "adds1"}, {taroAt(1750), "adds1,adds2"}, {taroAt(850), "adds1,adds2,adds3"}}
			for i, step in ipairs(steps) do
				taroHitTo(step[1])
				AT_Equal(taroPhasesSince(since), step[2], "phases after step " .. i)
				checkTaroAdds(b0 + i, s0 + i, "step " .. i)
			end
			AT_Equal(#BT_EventsSince(since, "taro", "start"), 1, "fight start events")
			SetWidgetLife(Boss.unit("taro"), taroMaxLife())
			taroStepwise()
			AT_Equal(taroPhasesSince(since), "adds1,adds2,adds3", "phases after heal and re-damage")
			checkTaroAdds(b0 + 3, s0 + 3, "after heal and re-damage")
			AT_Equal(#taroFightUnits(), 6, "adds tracked by the fight")
		end)
	end)

	AT_Test("taro_one_hit_all_phases", function()
		taroFight(function()
			local since = #BT_Events
			local b0, s0 = taroAdds()
			taroOneHit()
			AT_Equal(taroPhasesSince(since), "adds1,adds2,adds3", "phases of one hit")
			checkTaroAdds(b0 + 3, s0 + 3, "one hit")
		end)
	end)

	AT_Test("taro_leash_reset", function()
		taroFight(function()
			local id = "taro"
			local since = #BT_Events
			local b0, s0 = taroAdds()
			taroHitTo(taroAt(1750))
			AT_Equal(taroPhasesSince(since), "adds1,adds2", "phases before leaving")
			local adds = taroFightUnits()
			AT_Equal(#adds, 4, "tracked adds")
			local left = AT_Now()
			BT_Leave()
			AT_Wait(8)
			AT_Equal(Boss.get(id).state, Boss.ACTIVE, "state 8 s after the hero left")
			AT_Check(AT_WaitUntil(function() return Boss.get(id).state == Boss.IDLE end, 6), "no leash reset 14 s after the hero left")
			AT_Wait(0.5)
			AT_Log("INFO taro leash reset after " .. string.format("%.1f", AT_Now() - left) .. " s")
			AT_Equal(#BT_EventsSince(since, id, "reset"), 1, "reset events")
			for i, u in ipairs(adds) do
				AT_Equal(GetUnitTypeId(u), 0, "add " .. i .. " not removed")
			end
			checkTaroAdds(b0, s0, "after reset")
			AT_Check(GetWidgetLife(Boss.unit(id)) >= taroMaxLife() * 0.99, "boss HP not restored: " .. GetWidgetLife(Boss.unit(id)))
			AT_Check(BT_AtHome(id), "boss not home")
			BT_Enter(id)
			local again = #BT_Events
			taroHitTo(taroMaxLife() * 0.90)
			AT_Equal(taroPhasesSince(again), "adds1", "phase 1 re-armed after reset")
		end)
	end)

	AT_Test("taro_second_attempt", function()
		taroFight(function()
			taroOneHit()
			Boss.reset("taro")
			AT_Wait(0.5)
			local since = #BT_Events
			local gen = Boss.get("taro").gen
			local b0, s0 = taroAdds()
			taroStepwise()
			AT_Equal(Boss.get("taro").gen, gen + 1, "second fight generation")
			AT_Equal(#BT_EventsSince(since, "taro", "start"), 1, "second fight start events")
			AT_Equal(taroPhasesSince(since), "adds1,adds2,adds3", "phases of the second attempt")
			checkTaroAdds(b0 + 3, s0 + 3, "second attempt")
			AT_Equal(#taroFightUnits(), 6, "adds tracked by the second fight")
		end)
	end)

	AT_Test("taro_death_stops_and_opens_gate", function()
		local gateWasOn = IsTriggerEnabled(gg_trg_OpenGates)
		DisableTrigger(gg_trg_OpenGates)
		taroFight(function()
			local since = #BT_Events
			taroHitTo(taroMaxLife() * 0.90)
			local adds = taroFightUnits()
			AT_Equal(#adds, 2, "tracked adds")
			BT_Kill("taro")
			AT_Wait(1)
			AT_Equal(taroPhasesSince(since), "adds1", "the lethal hit fires no phase")
			AT_Equal(#BT_EventsSince(since, "taro", "death"), 1, "death events")
			AT_Check(Boss.get("taro").fight == nil, "fight still owned after death")
			AT_Check(IsTriggerEnabled(gg_trg_OpenGates), "OpenGates not enabled by the death")
			for i, u in ipairs(adds) do
				AT_Check(UnitAlive(u), "add " .. i .. " removed by the death (legacy keeps them)")
			end
		end)
		if not gateWasOn then
			DisableTrigger(gg_trg_OpenGates)
		end
	end)

	AT_Test("taro_respawn_rearms_phases", function()
		taroFight(function()
			taroHitTo(taroMaxLife() * 0.90)
			local adds = taroFightUnits()
			BT_Kill("taro")
			AT_Wait(1)
			AT_Check(Boss.respawn("taro") ~= nil, "Taro'zulag not respawned")
			AT_Wait(0.5)
			for i, u in ipairs(adds) do
				AT_Equal(GetUnitTypeId(u), 0, "add " .. i .. " of the dead boss not removed on respawn")
			end
			checkTaroAdds(0, 0, "after respawn")
			BT_Enter("taro")
			local since = #BT_Events
			taroStepwise()
			AT_Equal(#BT_EventsSince(since, "taro", "start"), 1, "respawned boss starts a fight")
			AT_Equal(taroPhasesSince(since), "adds1,adds2,adds3", "phases of the respawned boss")
			checkTaroAdds(3, 3, "respawned boss")
		end)
	end)

	local function killBosses()
		local since = #BT_Events
		for _, id in ipairs({"vulfern", "bernaoz", "taro", "cospar", "askara", "cronk", "balar"}) do
			if Boss.get(id).state == Boss.DEAD then
				Boss.respawn(id)
			end
			BT_Kill(id)
			AT_Equal(#BT_EventsSince(since, id, "death"), 1, id .. " death events")
		end
		AT_Wait(1)
		for _, code in ipairs({"n004", "n00G", "n00N", "n000", "ndqp", "nsw3", "nfov"}) do
			AT_Equal(#BT_UnitsOf(AGGRO, code), 0, code .. " still alive")
		end
		bossKillTime = AT_Now()
	end

	AT_Test("boss_kill", killBosses)

	AT_Test("boss_respawn_240s", function()
		if bossKillTime == nil then
			killBosses()
		end
		local remaining = bossKillTime + 245 - AT_Now()
		if remaining > 0 then
			AT_Log("INFO waiting " .. math.floor(remaining) .. " s for boss respawn")
			AT_Wait(remaining)
		end
		for _, code in ipairs({"n004", "n00G", "n00N"}) do
			AT_Equal(#BT_UnitsOf(AGGRO, code), 1, code .. " respawned count")
		end
		AT_Check(UnitAlive(Boss.unit("taro")), "Boss unit of taro is not the new Taro'zulag")
		checkTaroAdds(0, 0, "after the timed respawn")
		taroFight(function()
			local since = #BT_Events
			taroHitTo(taroMaxLife() * 0.90)
			AT_Equal(taroPhasesSince(since), "adds1", "phases of the timed respawn")
			checkTaroAdds(1, 1, "timed respawn")
		end)
	end, {slow = true})

	AT_Test("vulfern_respawn_rearms", function()
		local boss = respawnFresh("vulfern")
		local since = #BT_Events
		checkRetargets(boss)
		AT_Equal(#BT_EventsSince(since, "vulfern", "start"), 1, "respawned boss starts a fight")
		Boss.reset("vulfern")
		AT_Equal(#BT_EventsSince(since, "vulfern", "reset"), 1, "respawned boss resets")
	end)

	AT_Test("bernaoz_respawn_rearms", function()
		checkAuraLasts9s(respawnFresh("bernaoz"))
	end)

	local function gateKeysOnGround()
		local keys = {}
		EnumItemsInRect(bj_mapInitialPlayableArea, nil, function()
			local it = GetEnumItem()
			if GetItemTypeId(it) == FourCC("I019") then
				keys[#keys + 1] = it
			end
		end)
		return keys
	end

	AT_Test("taro_respawn_drops_key", function()
		if UnitAlive(Boss.unit("taro")) then
			BT_Kill("taro")
		end
		AT_Wait(1)
		for _, it in ipairs(gateKeysOnGround()) do
			RemoveItem(it)
		end
		AT_Check(Boss.respawn("taro") ~= nil, "Taro'zulag not respawned")
		AT_Equal(#BT_UnitsOf(AGGRO, "n00N"), 1, "Taro'zulag count")
		local boss = Boss.unit("taro")
		AT_Check(UnitAlive(boss), "Taro'zulag not alive after respawn")
		local x, y = GetUnitX(boss), GetUnitY(boss)
		BT_Kill("taro")
		AT_Wait(1)
		local keys = gateKeysOnGround()
		AT_Equal(#keys, 1, "I019 keys on the ground")
		local dx, dy = GetItemX(keys[1]) - x, GetItemY(keys[1]) - y
		AT_Check(dx * dx + dy * dy < 400 * 400, "key not at the death point")
	end)
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local SHORT = {eggDelay = {1.00, 1.00}, hatchDelay = {2.00, 2.00}, spiderStep = 1.00, walkTimeout = 20.00, poisonEvery = 9.00, markChance = 10, markTime = 10.00}

	local function amatista()
		return Boss.get("amatista")
	end

	local function events(since, what, gen)
		local found = {}
		for _, e in ipairs(BT_EventsSince(since, "amatista", what)) do
			if gen == nil or e.gen == gen then
				found[#found + 1] = e
			end
		end
		return found
	end

	local function spiderOrder(since, gen)
		local ids = {}
		for _, e in ipairs(events(since, nil, gen)) do
			if e.what:sub(1, 7) == "spider:" then
				ids[#ids + 1] = e.what:sub(8)
			end
		end
		return table.concat(ids, ",")
	end

	local function awaitEvent(since, what, gen, timeout, count)
		return AT_WaitUntil(function() return #events(since, what, gen) >= (count or 1) end, timeout, 0.1)
	end

	local function count(code)
		return #BT_UnitsOf(AGGRO, code)
	end

	local function spiders()
		return count("n014") + count("n015")
	end

	local function inArena(u)
		return RectContainsUnit(gg_rct_AmatistaArea, u)
	end

	local function throughPortal(u)
		SetUnitPosition(u, GetRectCenterX(gg_rct_AmatistaEnter), GetRectCenterY(gg_rct_AmatistaEnter))
	end

	local function enter()
		BT_Enter("amatista")
		AT_Check(AT_WaitUntil(function() return amatista().state == Boss.ACTIVE end, 1, 0.05), "fight did not start on entry")
		return amatista().gen
	end

	-- The hero and its pet would attack eggs and spiders, so the hero is paused and the pet parked in the village.
	local function amatistaFight(fn, tuning)
		local def = amatista()
		if def.state == Boss.DEAD then
			Boss.respawn("amatista")
		end
		Boss.reset("amatista")
		local saved = def.tuning
		def.tuning = {}
		for k, v in pairs(SHORT) do
			def.tuning[k] = (tuning or {})[k] or v
		end
		local pet, petShow = udg_Pet[1], udg_PetShow[1]
		udg_PetShow[1] = 0
		if pet then
			SetUnitPosition(pet, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
			PauseUnit(pet, true)
		end
		local h = BT_Hero()
		BT_Leave()
		SetUnitInvulnerable(h, true)
		PauseUnit(h, true)
		AT_Wait(0.5)
		local dummies = count("h01T")
		local ok, err = pcall(fn, def, dummies)
		Boss.reset("amatista")
		BT_Leave()
		PauseUnit(h, false)
		def.tuning = saved
		if pet then
			PauseUnit(pet, false)
		end
		udg_PetShow[1] = petShow
		AT_Wait(0.5)
		AT_Check(ok, err)
	end

	local function checkClean(fight, dummies, label)
		AT_Equal(#fight.timers, 0, label .. ": fight timers left")
		for i, u in ipairs(fight.units) do
			AT_Equal(GetUnitTypeId(u), 0, label .. ": tracked unit " .. i .. " not removed")
		end
		AT_Equal(count("e002"), 0, label .. ": eggs alive")
		AT_Equal(spiders(), 0, label .. ": spiders alive")
		AT_Equal(count("h01T"), dummies, label .. ": dummies alive")
	end

	local function checkHome(label)
		local boss = Boss.unit("amatista")
		AT_Check(BT_AtHome("amatista"), label .. ": boss not home")
		AT_Equal(GetUnitAbilityLevel(boss, FourCC("A040")), 0, label .. ": A040 level")
		AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, label .. ": boss HP not restored")
	end

	-- Leaves the arena with DestroyEffect recorded, so every effect the fight still owned must be destroyed once.
	local function leaveRecorded(def)
		local fight = def.fight
		local owned = {table.unpack(fight.effects)}
		local destroyed = {}
		local native = DestroyEffect
		DestroyEffect = function(e)
			destroyed[e] = (destroyed[e] or 0) + 1
			return native(e)
		end
		local ok, err = pcall(function()
			BT_Leave()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1, 0.05), "no reset 1 s after leaving")
		end)
		DestroyEffect = native
		AT_Check(ok, err)
		for i, e in ipairs(owned) do
			AT_Equal(destroyed[e], 1, "effect " .. i .. " destroy count")
		end
		return fight
	end

	local function fullCycle(since, gen, label)
		local maxEggs = 0
		local done = AT_WaitUntil(function()
			maxEggs = math.max(maxEggs, count("e002"))
			return #events(since, "egg_dead", gen) > 0
		end, 40, 0.1)
		AT_Check(done, label .. ": egg cycle did not finish in 40 s")
		AT_Equal(maxEggs, 1, label .. ": most eggs alive at once")
		AT_Equal(#events(since, "run", gen), 1, label .. ": egg runs")
		AT_Equal(#events(since, "egg", gen), 1, label .. ": eggs laid")
		AT_Equal(spiderOrder(since, gen), "n014,n015,n014,n015", label .. ": spiders in order")
		local steps = {}
		for _, e in ipairs(events(since, nil, gen)) do
			if e.what:sub(1, 7) == "spider:" then
				steps[#steps + 1] = e.t
			end
		end
		for i = 2, #steps do
			local dt = steps[i] - steps[i - 1]
			AT_Check(dt > 0.8 and dt < 1.4, label .. ": spider step " .. i .. " took " .. dt .. " s")
		end
		AT_Equal(count("e002"), 0, label .. ": egg alive after hatching")
		AT_Equal(spiders(), 4, label .. ": spiders alive")
	end

	AT_Test("amatista_begin_once_two_heroes", function()
		amatistaFight(function(def)
			local since, gen0 = #BT_Events, def.gen
			local h = BT_Hero()
			throughPortal(h)
			AT_Wait(0.3)
			AT_Check(inArena(h), "portal did not move the hero into the arena")
			AT_Equal(#events(since, "start"), 1, "start events after the first hero")
			local mate = CreateUnit(Player(0), FourCC("H001"), GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage), 0)
			SetUnitInvulnerable(mate, true)
			PauseUnit(mate, true)
			local ok, err = pcall(function()
				throughPortal(mate)
				AT_Wait(0.3)
				AT_Check(inArena(mate), "portal did not move the second hero")
				AT_Equal(#events(since, "start"), 1, "start events after the second hero")
				AT_Equal(def.gen, gen0 + 1, "fight generation")
				BT_Leave()
				AT_Wait(0.3)
				AT_Equal(def.state, Boss.ACTIVE, "state with the second hero inside")
				SetUnitPosition(mate, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
				AT_Wait(0.3)
				AT_Equal(def.state, Boss.IDLE, "state after both left")
				AT_Equal(#events(since, "reset"), 1, "reset events")
			end)
			RemoveUnit(mate)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("amatista_egg_cycle_exact", function()
		amatistaFight(function(def)
			local since = #BT_Events
			local gen = enter()
			fullCycle(since, gen, "first cycle")
			local tracked = 0
			for _, u in ipairs(def.fight.units) do
				local id = GetUnitTypeId(u)
				if id == FourCC("n014") or id == FourCC("n015") then
					tracked = tracked + 1
				end
			end
			AT_Equal(tracked, 4, "spiders tracked by the fight")
		end)
	end)

	AT_Test("amatista_egg_killed_early_no_spiders", function()
		amatistaFight(function(def)
			local since = #BT_Events
			local gen = enter()
			AT_Check(awaitEvent(since, "egg", gen, 30), "no egg in 30 s")
			local egg = def.fight.egg
			AT_Check(egg ~= nil and UnitAlive(egg), "egg not alive")
			local eggLife = BossShares.amount(550 / 3150, BlzGetUnitMaxHP(def.unit))
			AT_Equal(BlzGetUnitMaxHP(egg), eggLife, "egg max HP (550 of the old 3150)")
			AT_Check(math.abs(GetWidgetLife(egg) - eggLife) < 1, "egg life " .. GetWidgetLife(egg))
			UnitDamageTarget(BT_Hero(), egg, 100000, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			AT_Check(awaitEvent(since, "egg_dead", gen, 1), "egg death not noticed")
			AT_Equal(def.fight.eggKiller, BT_Hero(), "egg killer")
			AT_Wait(5)
			AT_Equal(spiderOrder(since, gen), "", "spiders after the egg was killed")
			AT_Equal(spiders(), 0, "spiders alive")
			AT_Check(#events(since, "run", gen) >= 2, "the next egg run did not start")
			AT_Check(count("e002") <= 1, "more than one egg alive")
		end, {hatchDelay = {6.00, 6.00}})
	end)

	AT_Test("amatista_mark_heal_share", function()
		amatistaFight(function(def)
			enter()
			local boss = def.unit
			local maxLife = BlzGetUnitMaxHP(boss)
			AT_Equal(maxLife, Boss.baseHp(20), "boss max HP for one player")
			local heal = BossShares.amount(150 / 3150, maxLife)
			SetWidgetLife(boss, maxLife - heal - 1000)
			local life = GetWidgetLife(boss)
			Amatista.drain(boss)
			AT_Log("INFO amatista mark heal " .. (GetWidgetLife(boss) - life) .. " of max " .. maxLife)
			AT_Check(math.abs(GetWidgetLife(boss) - life - heal) < 2, "mark healed " .. (GetWidgetLife(boss) - life) .. ", expected " .. heal)
			AT_Equal(heal, 438, "150 of the old 3150 at 9200 HP")
		end)
	end)

	AT_Test("amatista_reset_mid_run", function()
		amatistaFight(function(def, dummies)
			local since = #BT_Events
			local gen = enter()
			AT_Check(awaitEvent(since, "run", gen, 5), "no egg run in 5 s")
			AT_Wait(0.3)
			AT_Check(GetUnitAbilityLevel(def.unit, FourCC("A040")) > 0, "no A040 during the run")
			local fight = leaveRecorded(def)
			AT_Wait(0.5)
			checkClean(fight, dummies, "after reset")
			checkHome("after reset")
			local after = #BT_Events
			AT_Wait(5)
			AT_Equal(#events(after), 0, "events after the reset")
			checkHome("5 s after reset")
		end)
	end)

	AT_Test("amatista_reset_at_spawn_window", function()
		amatistaFight(function(def, dummies)
			local since = #BT_Events
			local gen = enter()
			AT_Check(awaitEvent(since, "egg", gen, 30), "no egg in 30 s")
			AT_Wait(2.7)
			AT_Equal(spiderOrder(since, gen), "", "spiders before the hatch")
			local fight = leaveRecorded(def)
			AT_Wait(0.5)
			checkClean(fight, dummies, "after reset")
			local again = #BT_Events
			local gen2 = enter()
			fullCycle(again, gen2, "next fight")
			AT_Equal(#events(again, nil, gen), 0, "events of the reset fight")
		end, {hatchDelay = {3.00, 3.00}})
	end)

	AT_Test("amatista_reset_mid_spiders", function()
		amatistaFight(function(def, dummies)
			local since = #BT_Events
			local gen = enter()
			AT_Check(AT_WaitUntil(function() return #spiderOrder(since, gen) >= 9 end, 30, 0.1), "two spiders did not hatch in 30 s")
			AT_Check(#events(since, "poison", gen) > 0 and count("h01T") > dummies, "no poison dummy alive")
			local runaway = nil
			for _, u in ipairs(def.fight.units) do
				if GetUnitTypeId(u) == FourCC("n014") then
					runaway = u
				end
			end
			AT_Check(runaway ~= nil, "no spider tracked")
			SetUnitPosition(runaway, GetRectCenterX(gg_rct_AmatistaEnter), GetRectCenterY(gg_rct_AmatistaEnter))
			AT_Check(not inArena(runaway), "spider still inside the arena")
			local fight = leaveRecorded(def)
			AT_Wait(0.5)
			AT_Equal(GetUnitTypeId(runaway), 0, "spider outside the arena not removed")
			checkClean(fight, dummies, "after reset")
			checkHome("after reset")
			local after = #BT_Events
			AT_Wait(3)
			AT_Equal(#events(after), 0, "events after the reset")
			checkHome("3 s after reset")
			AT_Equal(spiders(), 0, "spiders 3 s after reset")
		end, {poisonEvery = 1.00})
	end)

	AT_Test("amatista_reset_on_wipe", function()
		amatistaFight(function(def, dummies)
			local since = #BT_Events
			local gen = enter()
			AT_Check(awaitEvent(since, "egg", gen, 30), "no egg in 30 s")
			local fight = def.fight
			BT_Wipe()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1), "no reset after the wipe")
			AT_Equal(#events(since, "reset", gen), 1, "reset events")
			AT_Wait(0.5)
			checkClean(fight, dummies, "after the wipe")
			checkHome("after the wipe")
			BT_AwaitRevive()
		end, {hatchDelay = {5.00, 5.00}})
	end)

	AT_Test("amatista_quick_reentry_one_cycle", function()
		amatistaFight(function(def)
			local since = #BT_Events
			local gen1 = enter()
			AT_Wait(0.5)
			BT_Leave()
			AT_Wait(1)
			local gen2 = enter()
			AT_Wait(6)
			AT_Equal(#events(since, "run", gen1), 0, "egg runs of the first fight")
			AT_Equal(#events(since, "run", gen2), 1, "egg runs of the second fight")
			AT_Equal(#events(since, "run"), 1, "egg runs in total")
		end, {eggDelay = {3.00, 3.00}})
	end)

	AT_Test("amatista_second_attempt_full", function()
		amatistaFight(function(def)
			local since = #BT_Events
			local gen1 = enter()
			AT_Check(AT_WaitUntil(function() return #spiderOrder(since, gen1) >= 9 end, 30, 0.1), "two spiders did not hatch in 30 s")
			BT_Leave()
			AT_Wait(0.5)
			local again = #BT_Events
			local gen2 = enter()
			fullCycle(again, gen2, "second attempt")
			AT_Equal(#events(again, nil, gen1), 0, "events of the first attempt after its reset")
		end)
	end)

	AT_Test("amatista_walk_timeout", function()
		amatistaFight(function(def)
			local since = #BT_Events
			local gen = enter()
			AT_Check(awaitEvent(since, "run", gen, 5), "no egg run in 5 s")
			PauseUnit(def.unit, true)
			local ok, err = pcall(function()
				AT_Check(awaitEvent(since, "walk_timeout", gen, 3), "no walk timeout")
				AT_Equal(GetUnitAbilityLevel(def.unit, FourCC("A040")), 0, "A040 after the timeout")
				AT_Equal(#events(since, "egg", gen), 0, "eggs after the timeout")
				AT_Check(awaitEvent(since, "run", gen, 3, 2), "no new egg run after the timeout")
			end)
			PauseUnit(def.unit, false)
			AT_Check(ok, err)
		end, {walkTimeout = 1.50})
	end)

	AT_Test("amatista_ensnare_existing_targets_only", function()
		amatistaFight(function(def, dummies)
			enter()
			local fight = def.fight
			fight.snareTargets = {BT_Hero()}
			Amatista.ensnareMore(fight)
			AT_Equal(count("h01T"), dummies + 1, "ensnare dummies for one enemy")
			AT_Equal(#fight.snareTargets, 0, "enemies left")
			Amatista.ensnareMore(fight)
			AT_Equal(count("h01T"), dummies + 1, "ensnare dummies for no enemy")
			BT_Leave()
			AT_Wait(0.5)
			AT_Equal(count("h01T"), dummies, "ensnare dummy after reset")
		end, {eggDelay = {60.00, 60.00}})
	end)

	AT_Test("amatista_death_stops_everything", function()
		amatistaFight(function(def, dummies)
			local since = #BT_Events
			local gen = enter()
			AT_Check(AT_WaitUntil(function() return #spiderOrder(since, gen) >= 9 end, 30, 0.1), "two spiders did not hatch in 30 s")
			local fight = def.fight
			BT_Kill("amatista")
			AT_Equal(#events(since, "death", gen), 1, "death events")
			AT_Check(def.fight == nil, "fight still owned after death")
			AT_Wait(0.5)
			checkClean(fight, dummies, "after death")
			local after = #BT_Events
			AT_Wait(20)
			AT_Equal(#events(after), 0, "events in 20 s after death")
			AT_Equal(spiders(), 0, "spiders 20 s after death")
			AT_Equal(count("e002"), 0, "eggs 20 s after death")
			AT_Equal(count("h01T"), dummies, "dummies 20 s after death")
			throughPortal(BT_Hero())
			AT_Wait(0.3)
			AT_Check(not inArena(BT_Hero()), "the portal works while the boss is dead")
		end, {poisonEvery = 1.00})
	end)

	AT_Test("amatista_respawn_rearms", function()
		amatistaFight(function(def, dummies)
			if def.state ~= Boss.DEAD then
				enter()
				AT_Check(AT_WaitUntil(function() return count("e002") > 0 end, 30, 0.1), "no egg in 30 s")
				BT_Kill("amatista")
				BT_Leave()
			end
			AT_Wait(0.5)
			local old = def.unit
			local since = #BT_Events
			local boss = Boss.respawn("amatista")
			AT_Check(boss ~= nil and boss ~= old and UnitAlive(boss), "Amatista not respawned")
			AT_Equal(Boss.unit("amatista"), boss, "unit rebound")
			AT_Equal(def.state, Boss.IDLE, "state after respawn")
			AT_Equal(#events(since, "respawn"), 1, "respawn events")
			checkHome("after respawn")
			AT_Equal(spiders(), 0, "spiders before the new fight")
			AT_Equal(count("e002"), 0, "eggs before the new fight")
			throughPortal(BT_Hero())
			AT_Wait(0.3)
			AT_Check(inArena(BT_Hero()), "the portal is closed after the respawn")
			AT_Equal(def.state, Boss.ACTIVE, "state after entering")
			fullCycle(since, def.gen, "respawned boss")
		end)
	end)
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local SHORT = {tpEvery = 60.00, birdEvery = 60.00, waveStep = 1.00, banishWait = 1.00}
	local WAVE_TYPES = {"n006", "n003", "n00W", "n00Y"}

	local function noaru()
		return Boss.get("noaru")
	end

	local function events(since, what, gen)
		local found = {}
		for _, e in ipairs(BT_EventsSince(since, "noaru", what)) do
			if gen == nil or e.gen == gen then
				found[#found + 1] = e
			end
		end
		return found
	end

	local function prefixed(since, prefix, gen)
		local found = {}
		for _, e in ipairs(events(since, nil, gen)) do
			if e.what:sub(1, #prefix) == prefix then
				found[#found + 1] = e
			end
		end
		return found
	end

	local function awaitEvent(since, what, gen, timeout, count)
		return AT_WaitUntil(function() return #events(since, what, gen) >= (count or 1) end, timeout, 0.05)
	end

	local function inArena(code)
		local n = 0
		for _, u in ipairs(BT_UnitsOf(AGGRO, code)) do
			if RectContainsUnit(gg_rct_SovuhArea, u) then
				n = n + 1
			end
		end
		return n
	end

	local function addsInArena()
		local n = 0
		for _, code in ipairs(WAVE_TYPES) do
			n = n + inArena(code)
		end
		return n
	end

	local function center(r)
		return GetRectCenterX(r), GetRectCenterY(r)
	end

	local function corners()
		return {gg_rct________________091, gg_rct________________092, gg_rct________________093, gg_rct________________094, gg_rct________________095}
	end

	function BT_FlyBird(bird)
		AT_Check(bird ~= nil and UnitAlive(bird), "no bird to fly")
		local route = corners()
		route[#route + 1] = gg_rct________________096
		for _, r in ipairs(route) do
			SetUnitPosition(bird, center(r))
			AT_Wait(0.3)
		end
	end

	-- The hero stands paused and invulnerable in the arena and its pet is parked, so nothing hits the boss or its adds by itself.
	function BT_NoaruFight(fn, tuning)
		local def = noaru()
		if def.state == Boss.DEAD then
			Boss.respawn("noaru")
		end
		Boss.reset("noaru")
		local saved = def.tuning
		def.tuning = {}
		for k, v in pairs(SHORT) do
			def.tuning[k] = (tuning or {})[k] or v
		end
		local pet, petShow = udg_Pet[1], udg_PetShow[1]
		udg_PetShow[1] = 0
		if pet then
			SetUnitPosition(pet, center(gg_rct_HeroSpawn1stVillage))
			PauseUnit(pet, true)
		end
		local h = BT_Hero()
		BT_Leave()
		SetUnitInvulnerable(h, true)
		PauseUnit(h, true)
		AT_Wait(0.5)
		local ok, err = pcall(function()
			BT_Enter("noaru")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.ACTIVE end, 1, 0.05), "fight did not start on entry")
			fn(def, def.gen)
		end)
		Boss.reset("noaru")
		BT_Leave()
		PauseUnit(h, false)
		def.tuning = saved
		if pet then
			PauseUnit(pet, false)
		end
		udg_PetShow[1] = petShow
		AT_Wait(0.5)
		AT_Check(ok, err)
	end

	local function hitTo(hp)
		local boss = Boss.unit("noaru")
		SetUnitInvulnerable(boss, false)
		SetWidgetLife(boss, hp + 5)
		UnitDamageTarget(BT_Hero(), boss, 30, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
	end

	local function ultimateHp()
		local def = Boss.get("noaru")
		return def.phases[1].atLife * GetUnitState(def.unit, UNIT_STATE_MAX_LIFE)
	end

	local function ultimate(since, gen)
		hitTo(ultimateHp())
		AT_Check(awaitEvent(since, "phase:ultimate", gen, 1), "no ultimate below 1000 HP")
		AT_Check(awaitEvent(since, "banish", gen, 1.5), "Banish did not land")
	end

	local function waveAdds(fight)
		local adds = {}
		for _, u in ipairs(fight.units) do
			if fight.waveAdds[u] then
				adds[#adds + 1] = u
			end
		end
		return adds
	end

	local function inUltimate(boss)
		return BlzIsUnitInvulnerable(boss) and GetUnitAbilityLevel(boss, FourCC("A02T")) > 0
	end

	local function checkClean(fight, label)
		AT_Equal(#fight.timers, 0, label .. ": fight timers left")
		for i, u in ipairs(fight.units) do
			AT_Equal(GetUnitTypeId(u), 0, label .. ": tracked unit " .. i .. " (" .. tostring(u) .. ") not removed")
		end
		AT_Equal(inArena("n00L"), 0, label .. ": birds in the arena")
		AT_Equal(inArena("n00X"), 0, label .. ": spheres in the arena")
		AT_Equal(addsInArena(), 0, label .. ": adds in the arena")
	end

	local function checkHome(label)
		local boss = Boss.unit("noaru")
		AT_Check(BT_AtHome("noaru"), label .. ": boss not home")
		AT_Check(not BlzIsUnitInvulnerable(boss), label .. ": boss invulnerable")
		AT_Equal(GetUnitAbilityLevel(boss, FourCC("A02T")), 0, label .. ": A02T level")
		AT_Equal(GetUnitAbilityLevel(boss, FourCC("BHbn")), 0, label .. ": Banish buff")
		AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, label .. ": boss HP not restored")
	end

	local function through(u, r)
		SetUnitPosition(u, center(r))
		AT_Wait(0.3)
	end

	AT_Test("noaru_begin_once", function()
		BT_NoaruFight(function(def)
			BT_Leave()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1, 0.05), "no reset after leaving")
			local since, gen0 = #BT_Events, def.gen
			local h = BT_Hero()
			through(h, gg_rct_SovuhEnter)
			AT_Check(RectContainsUnit(gg_rct_SovuhIn, h), "the entry portal did not move the hero to SovuhIn")
			AT_Equal(def.state, Boss.IDLE, "state in the hall")
			through(h, gg_rct_Sovuh1)
			AT_Check(RectContainsUnit(gg_rct________________097, h), "the arena portal did not move the hero to its spot")
			AT_Equal(#events(since, "start"), 1, "start events after the first hero")
			local vx, vy = center(gg_rct_HeroSpawn1stVillage)
			local mate = CreateUnit(Player(0), FourCC("H001"), vx, vy, 0)
			SetUnitInvulnerable(mate, true)
			PauseUnit(mate, true)
			local ok, err = pcall(function()
				through(mate, gg_rct_SovuhEnter)
				through(mate, gg_rct_Sovuh1)
				AT_Check(RectContainsUnit(gg_rct_SovuhArea, mate), "the second hero is not in the arena")
				AT_Equal(#events(since, "start"), 1, "start events after the second hero")
				AT_Equal(def.gen, gen0 + 1, "fight generation")
				through(h, gg_rct_SovuhLeave)
				AT_Check(RectContainsUnit(gg_rct_HeroSpawn1stVillage, h), "the exit portal did not move the hero to the village")
				AT_Equal(def.state, Boss.ACTIVE, "state with the second hero inside")
				through(mate, gg_rct_SovuhLeave)
				AT_Equal(def.state, Boss.IDLE, "state after both left")
				AT_Equal(#events(since, "reset"), 1, "reset events")
			end)
			RemoveUnit(mate)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("noaru_tp_cycle", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			local start = events(0, "start", gen)[1].t
			local boss = def.unit
			AT_Check(awaitEvent(since, "tp", gen, 3), "no teleport in 3 s")
			AT_Check(not RectContainsUnit(gg_rct_SovuhArea, boss), "boss still in the arena while hidden")
			local spheres = inArena("n00X")
			AT_Check(awaitEvent(since, "sphere", gen, 1), "no sphere 1 s after the teleport")
			AT_Wait(0.1)
			AT_Equal(inArena("n00X"), spheres + 1, "spheres in the arena")
			AT_Check(awaitEvent(since, "tp_land", gen, 1.5), "boss did not land")
			local landed = false
			for _, r in ipairs(corners()) do
				landed = landed or RectContainsUnit(r, boss)
			end
			AT_Check(landed, "boss did not land on a corner")
			AT_Check(awaitEvent(since, "tp", gen, 2.5, 2), "no second teleport")
			local tps = events(since, "tp", gen)
			AT_Check(math.abs(tps[1].t - start - 2) < 0.3, "first teleport " .. (tps[1].t - start) .. " s after the start")
			AT_Check(math.abs(tps[2].t - tps[1].t - 2) < 0.3, "teleport period " .. (tps[2].t - tps[1].t) .. " s")
			local tracked = 0
			for _, u in ipairs(def.fight.units) do
				if GetUnitTypeId(u) == FourCC("n00X") then
					tracked = tracked + 1
				end
			end
			AT_Check(tracked >= 1, "spheres not tracked by the fight")
		end, {tpEvery = 2.00})
	end)

	AT_Test("noaru_bird_reaches_end", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			local boss = def.unit
			local maxLife = BlzGetUnitMaxHP(boss)
			local heal = BossShares.amount(500 / 4325, maxLife)
			SetWidgetLife(boss, maxLife - heal - 1000)
			local adds = inArena("n00W") + inArena("n00Y")
			local bird = Noaru.bird(def.fight)
			AT_Check(bird ~= nil, "no bird")
			AT_Log("INFO bird life " .. GetWidgetLife(bird) .. " of " .. GetUnitState(bird, UNIT_STATE_MAX_LIFE) .. ", boss max " .. maxLife)
			AT_Equal(BlzGetUnitMaxHP(bird), BossShares.amount(600 / 4325, maxLife), "bird max HP (600 of the old 4325)")
			AT_Check(math.abs(GetWidgetLife(bird) - BossShares.amount(600 / 4325, maxLife)) < 1, "bird life " .. GetWidgetLife(bird))
			local life = GetWidgetLife(boss)
			BT_FlyBird(bird)
			AT_Check(awaitEvent(since, "bird_end", gen, 1), "the bird did not finish its route")
			AT_Check(math.abs(GetWidgetLife(boss) - life - heal) < 5, "boss healed " .. (GetWidgetLife(boss) - life) .. ", expected " .. heal .. " (500 of the old 4325)")
			AT_Wait(0.5)
			AT_Equal(GetUnitTypeId(bird), 0, "bird not removed")
			AT_Equal(inArena("n00W") + inArena("n00Y"), adds + 1, "bird adds")
			AT_Check(def.fight.bird == nil, "the fight still holds the bird")
			AT_Equal(#events(since, "bird_killed"), 0, "the arrival counted as a kill")
		end)
	end)

	AT_Test("noaru_bird_killed_share", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			local boss = def.unit
			local ult = ultimateHp()
			local loss = BossShares.amount(150 / 4325, BlzGetUnitMaxHP(boss))
			AT_Equal(loss, 416, "150 of the old 4325 at 12000 HP")
			SetWidgetLife(boss, ult + 2000)
			KillUnit(Noaru.bird(def.fight))
			AT_Check(awaitEvent(since, "bird_killed", gen, 1), "bird kill not noticed")
			AT_Check(math.abs(GetWidgetLife(boss) - (ult + 2000 - loss)) < 5, "boss life after the kill " .. GetWidgetLife(boss) .. ", expected " .. (ult + 2000 - loss))
			AT_Wait(0.3)
			AT_Equal(#events(since, "phase:ultimate"), 0, "ultimate above its threshold")
			SetWidgetLife(boss, ult + 100)
			KillUnit(Noaru.bird(def.fight))
			AT_Check(awaitEvent(since, "bird_killed", gen, 1, 2), "second bird kill not noticed")
			AT_Check(awaitEvent(since, "phase:ultimate", gen, 1), "a bird kill crossing 1000 HP did not start the ultimate")
			AT_Check(GetWidgetLife(boss) < ult, "boss life " .. GetWidgetLife(boss))
		end)
	end)

	AT_Test("noaru_one_bird_at_a_time", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			AT_Check(awaitEvent(since, "bird", gen, 1.5), "no bird in 1.5 s")
			local first = def.fight.bird
			PauseUnit(first, true)
			AT_Wait(3.2)
			AT_Equal(#events(since, "bird", gen), 1, "birds while the first one lives")
			AT_Equal(inArena("n00L"), 1, "birds in the arena")
			AT_Equal(def.fight.bird, first, "the fight's bird")
			AT_Check(Noaru.bird(def.fight) == nil, "a bird was summoned next to a living one")
			KillUnit(first)
			AT_Check(awaitEvent(since, "bird", gen, 1.5, 2), "no new bird after the kill")
			local list = events(since, nil, gen)
			local alive = 0
			for _, e in ipairs(list) do
				if e.what == "bird" then
					alive = alive + 1
				elseif e.what == "bird_end" or e.what == "bird_killed" then
					alive = alive - 1
				end
				AT_Check(alive <= 1, "two birds alive at " .. e.t)
			end
		end, {birdEvery = 1.00})
	end)

	AT_Test("noaru_banish_lands", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			local boss = def.unit
			local dummies = #BT_UnitsOf(AGGRO, "h01T")
			hitTo(ultimateHp())
			AT_Check(awaitEvent(since, "phase:ultimate", gen, 1), "no ultimate")
			AT_Check(awaitEvent(since, "banish", gen, 1.5), "Banish did not land: " .. tostring((events(since, "banish_missed", gen)[1] or {}).what))
			local delay = events(since, "banish", gen)[1].t - events(since, "phase:ultimate", gen)[1].t
			AT_Log("INFO Banish landed " .. string.format("%.2f", delay) .. " s after the ultimate started")
			AT_Check(GetUnitAbilityLevel(boss, FourCC("BHbn")) > 0, "no Banish buff on the boss")
			AT_Check(inUltimate(boss), "boss not invulnerable with Starfall")
			AT_Check(BT_Distance(boss, center(gg_rct________________096)) < 100, "boss not in the center")
			AT_Wait(3.5)
			AT_Equal(#BT_UnitsOf(AGGRO, "h01T"), dummies, "Banish dummy left")
			AT_Check(GetUnitAbilityLevel(boss, FourCC("BHbn")) > 0, "Banish wore off within 3.5 s")
		end)
	end)

	AT_Test("noaru_ultimate_once", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			local boss = def.unit
			ultimate(since, gen)
			local started = #BT_Events
			AT_Check(inUltimate(boss), "boss not invulnerable with Starfall")
			AT_Check(AT_WaitUntil(function() return #prefixed(since, "wave:", gen) >= 5 end, 6), "five waves did not come")
			AT_Wait(2)
			AT_Equal(#prefixed(since, "wave:", gen), 5, "waves")
			local waves = prefixed(since, "wave:", gen)
			for i = 2, #waves do
				local dt = waves[i].t - waves[i - 1].t
				AT_Check(dt > 0.8 and dt < 1.3, "wave step " .. i .. " took " .. dt .. " s")
			end
			local adds = waveAdds(def.fight)
			AT_Equal(#adds, 5, "wave adds tracked")
			for i = 1, 4 do
				KillUnit(adds[i])
			end
			AT_Wait(0.3)
			AT_Check(inUltimate(boss), "the ultimate ended before its fifth add died")
			AT_Equal(#events(started, "tp", gen), 0, "teleports during the ultimate")
			AT_Check(#events(started, "tp_skip", gen) >= 1, "no teleport tick skipped during the ultimate")
			AT_Check(BT_Distance(boss, center(gg_rct________________096)) < 100, "boss moved during the ultimate")
			KillUnit(adds[5])
			AT_Check(awaitEvent(since, "ultimate_end", gen, 1), "the ultimate did not end on its fifth add")
			AT_Check(not BlzIsUnitInvulnerable(boss), "boss invulnerable after the ultimate")
			AT_Equal(GetUnitAbilityLevel(boss, FourCC("A02T")), 0, "A02T after the ultimate")
			AT_Equal(GetUnitAbilityLevel(boss, FourCC("BHbn")), 0, "Banish after the ultimate")
			local ended = #BT_Events
			AT_Check(awaitEvent(ended, "tp", gen, 2.5), "teleports did not resume")
			hitTo(500)
			AT_Wait(0.5)
			AT_Equal(#events(since, "phase:ultimate", gen), 1, "ultimates in one fight")
		end, {tpEvery = 2.00})
	end)

	AT_Test("noaru_ultimate_ignores_bird_adds", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			local boss = def.unit
			ultimate(since, gen)
			AT_Check(AT_WaitUntil(function() return #prefixed(since, "wave:", gen) >= 5 end, 6), "five waves did not come")
			BT_FlyBird(Noaru.bird(def.fight))
			AT_Check(awaitEvent(since, "bird_end", gen, 1), "the bird did not finish its route")
			local birdAdds = {}
			for _, u in ipairs(def.fight.units) do
				local id = GetUnitTypeId(u)
				if UnitAlive(u) and not def.fight.waveAdds[u] and (id == FourCC("n00W") or id == FourCC("n00Y")) then
					birdAdds[#birdAdds + 1] = u
				end
			end
			AT_Equal(#birdAdds, 1, "bird adds")
			local adds = waveAdds(def.fight)
			KillUnit(birdAdds[1])
			for i = 1, 4 do
				KillUnit(adds[i])
			end
			AT_Wait(0.3)
			AT_Check(inUltimate(boss), "a bird add ended the ultimate")
			AT_Equal(#events(since, "ultimate_end", gen), 0, "ultimate end events")
			KillUnit(adds[5])
			AT_Check(awaitEvent(since, "ultimate_end", gen, 1), "the ultimate did not end on its own fifth add")
		end)
	end)

	AT_Test("noaru_reset_during_ultimate", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			Noaru.teleport(def.fight)
			AT_Check(awaitEvent(since, "tp_land", gen, 2), "no teleport")
			Noaru.bird(def.fight)
			ultimate(since, gen)
			AT_Check(AT_WaitUntil(function() return #prefixed(since, "wave:", gen) >= 2 end, 5), "two waves did not come")
			local fight = def.fight
			BT_Leave()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1, 0.05), "no reset after leaving")
			AT_Wait(0.5)
			checkClean(fight, "after reset")
			checkHome("after reset")
			local resetAt = #BT_Events
			BT_Enter("noaru")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.ACTIVE end, 1, 0.05), "no new fight")
			AT_Wait(5)
			AT_Equal(#prefixed(resetAt, "wave:"), 0, "waves after the reset and re-entry")
			AT_Equal(#events(resetAt, nil, gen), 0, "events of the reset fight")
			AT_Equal(addsInArena(), 0, "adds in the arena of the new fight")
			AT_Equal(inArena("n00L") + inArena("n00X"), 0, "birds and spheres in the arena of the new fight")
		end, {waveStep = 2.00})
	end)

	AT_Test("noaru_reset_on_death_inside", function()
		BT_NoaruFight(function(def, gen)
			local since, messages = #BT_Events, #AT_Messages
			local boss = def.unit
			local maxLife = GetUnitState(boss, UNIT_STATE_MAX_LIFE)
			SetWidgetLife(boss, maxLife * 0.6)
			BT_Wipe()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1), "no reset after the hero died inside")
			AT_Equal(#events(since, "reset", gen), 1, "reset events")
			AT_Wait(0.5)
			checkHome("after the wipe")
			AT_Check(AT_MessagesSince(messages, "EVADE") == nil, "EVADE debug text shown")
			BT_AwaitRevive()
		end)
	end)

	AT_Test("noaru_second_attempt_ultimate_again", function()
		BT_NoaruFight(function(def, gen1)
			local since = #BT_Events
			ultimate(since, gen1)
			AT_Check(AT_WaitUntil(function() return #prefixed(since, "wave:", gen1) >= 1 end, 2), "no first wave")
			BT_Leave()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1, 0.05), "no reset after leaving")
			AT_Wait(0.5)
			local again = #BT_Events
			BT_Enter("noaru")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.ACTIVE end, 1, 0.05), "no second fight")
			local gen2 = def.gen
			AT_Equal(gen2, gen1 + 1, "second fight generation")
			ultimate(again, gen2)
			AT_Check(AT_WaitUntil(function() return #prefixed(again, "wave:", gen2) >= 5 end, 6), "five waves did not come in the second attempt")
			AT_Wait(1.5)
			AT_Equal(#prefixed(again, "wave:", gen2), 5, "waves of the second attempt")
			AT_Equal(#events(again, nil, gen1), 0, "events of the first attempt after its reset")
		end)
	end)

	AT_Test("noaru_death_stops_everything", function()
		BT_NoaruFight(function(def, gen)
			local since = #BT_Events
			AT_Check(awaitEvent(since, "sphere", gen, 3) and awaitEvent(since, "bird", gen, 3), "no sphere and bird")
			ultimate(since, gen)
			AT_Check(AT_WaitUntil(function() return #prefixed(since, "wave:", gen) >= 2 end, 3), "two waves did not come")
			local fight = def.fight
			-- Banished (ethereal) units take no chaos damage.
			UnitRemoveBuffs(def.unit, true, true)
			BT_Kill("noaru")
			AT_Equal(#events(since, "death", gen), 1, "death events")
			AT_Check(def.fight == nil, "fight still owned after death")
			AT_Wait(0.5)
			checkClean(fight, "after death")
			local after = #BT_Events
			AT_Wait(5)
			AT_Equal(#BT_EventsSince(after, "noaru"), 0, "events in 5 s after death")
			checkClean(fight, "5 s after death")
			local h = BT_Hero()
			BT_Leave()
			through(h, gg_rct_SovuhEnter)
			AT_Check(not RectContainsUnit(gg_rct_SovuhIn, h), "the entry portal works while the boss is dead")
			SetUnitPosition(h, center(gg_rct_SovuhIn))
			through(h, gg_rct_Sovuh1)
			AT_Check(not RectContainsUnit(gg_rct________________097, h), "the arena portal works while the boss is dead")
			through(h, gg_rct_SovuhLeave)
			AT_Check(RectContainsUnit(gg_rct_HeroSpawn1stVillage, h), "the exit portal is closed while the boss is dead")
		end, {tpEvery = 1.00, birdEvery = 1.00})
	end)

	AT_Test("noaru_respawn_rearms", function()
		local def = noaru()
		if def.state ~= Boss.DEAD then
			BT_NoaruFight(function()
				BT_Kill("noaru")
			end)
		end
		AT_Wait(0.5)
		local old = def.unit
		local since = #BT_Events
		local boss = Boss.respawn("noaru")
		AT_Check(boss ~= nil and boss ~= old and UnitAlive(boss), "Noaru not respawned")
		AT_Equal(Boss.unit("noaru"), boss, "unit rebound")
		AT_Equal(def.state, Boss.IDLE, "state after respawn")
		AT_Equal(#events(since, "respawn"), 1, "respawn events")
		checkHome("after respawn")
		BT_NoaruFight(function(_, gen)
			local h = BT_Hero()
			BT_Leave()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 1, 0.05), "no reset after leaving")
			through(h, gg_rct_SovuhEnter)
			AT_Check(RectContainsUnit(gg_rct_SovuhIn, h), "the entry portal is closed after the respawn")
			through(h, gg_rct_Sovuh1)
			AT_Equal(def.state, Boss.ACTIVE, "state after entering")
			local again = #BT_Events
			ultimate(again, def.gen)
			AT_Check(AT_WaitUntil(function() return #prefixed(again, "wave:", def.gen) >= 5 end, 6), "five waves did not come")
		end)
	end)

	AT_Test("noaru_natural_timers", function()
		BT_NoaruFight(function(def, gen)
			local start = events(0, "start", gen)[1].t
			local since = #BT_Events
			AT_WaitUntil(function()
				local bird = def.fight.bird
				if bird and UnitAlive(bird) then
					KillUnit(bird)
				end
				return #events(since, "bird", gen) >= 2 and #events(since, "tp", gen) >= 3
			end, 75, 0.2)
			local tps, birds = events(since, "tp", gen), events(since, "bird", gen)
			AT_Check(#tps >= 3 and #birds >= 2, "teleports " .. #tps .. ", birds " .. #birds .. " in 75 s")
			for i = 1, 3 do
				local dt = tps[i].t - start
				AT_Check(math.abs(dt - 22 * i) < 0.5, "teleport " .. i .. " at " .. dt .. " s")
			end
			for i = 1, 2 do
				local dt = birds[i].t - start
				AT_Check(math.abs(dt - 35 * i) < 0.5, "bird " .. i .. " at " .. dt .. " s")
			end
		end, {tpEvery = 22.00, birdEvery = 35.00, waveStep = 5.00})
	end, {slow = true})
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local ADD_TYPES = {"n00J", "n00K"}

	local function cospar()
		return Boss.get("cospar")
	end

	local function phasesSince(since)
		local n = 0
		for _, e in ipairs(BT_EventsSince(since, "cospar")) do
			if e.what:sub(1, 6) == "phase:" then
				n = n + 1
			end
		end
		return n
	end

	local function nearCount()
		return BT_Leftovers(ADD_TYPES, cospar().homeX, cospar().homeY, 1500)
	end

	local function trackedAdds(fight)
		local found = {}
		for _, u in ipairs(fight and fight.units or {}) do
			local id = GetUnitTypeId(u)
			if id == FourCC("n00J") or id == FourCC("n00K") then
				found[#found + 1] = u
			end
		end
		return found
	end

	local function checkTracked(fight, label)
		local adds = trackedAdds(fight)
		AT_Equal(#adds, 2, label .. ": tracked adds")
		AT_Equal(#fight.units, 2, label .. ": tracked units")
		local bandits, burgals = 0, 0
		for _, u in ipairs(adds) do
			if GetUnitTypeId(u) == FourCC("n00J") then
				bandits = bandits + 1
			else
				burgals = burgals + 1
			end
			AT_Check(BT_Distance(u, GetUnitX(cospar().unit), GetUnitY(cospar().unit)) < 500, label .. ": add spawned away from the boss")
		end
		AT_Equal(bandits, 1, label .. ": n00J adds")
		AT_Equal(burgals, 1, label .. ": n00K adds")
		return adds
	end

	-- The hero stands paused and invulnerable next to the boss and its pet is parked, so nothing damages the boss by itself.
	local function cosparFight(fn)
		local def = cospar()
		if def.state == Boss.DEAD then
			Boss.respawn("cospar")
		end
		Boss.reset("cospar")
		local pet, petShow = udg_Pet[1], udg_PetShow[1]
		udg_PetShow[1] = 0
		if pet then
			SetUnitPosition(pet, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
			PauseUnit(pet, true)
		end
		local h = BT_Hero()
		SetUnitInvulnerable(h, true)
		BT_Enter("cospar")
		PauseUnit(h, true)
		AT_Wait(0.5)
		local ok, err = pcall(fn, def)
		PauseUnit(h, false)
		Boss.reset("cospar")
		BT_Leave()
		if pet then
			PauseUnit(pet, false)
		end
		udg_PetShow[1] = petShow
		AT_Wait(0.5)
		AT_Check(ok, err)
	end

	AT_Test("cospar_phase_adds", function()
		cosparFight(function(def)
			local since = #BT_Events
			local before = nearCount()
			BT_DamageTo("cospar", 0.70)
			AT_Wait(0.5)
			AT_Equal(def.state, Boss.ACTIVE, "state after damage")
			AT_Equal(#BT_EventsSince(since, "cospar", "start"), 1, "fight start events")
			AT_Equal(phasesSince(since), 0, "phases above 50 %")
			AT_Equal(nearCount(), before, "adds above 50 %")
			BT_DamageTo("cospar", 0.50)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "cospar", "phase:adds"), 1, "phase events at 50 %")
			checkTracked(def.fight, "at 50 %")
			AT_Equal(nearCount(), before + 2, "adds near the boss at 50 %")
			BT_DamageTo("cospar", 0.20)
			AT_Wait(0.5)
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("cospar", 0.40)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases after more damage and a heal")
			checkTracked(def.fight, "after more damage")
		end)
	end)

	AT_Test("cospar_reset_clears_adds", function()
		cosparFight(function(def)
			local since = #BT_Events
			local before = nearCount()
			BT_DamageTo("cospar", 0.50)
			AT_Wait(0.5)
			local adds = checkTracked(def.fight, "before leaving")
			local left = AT_Now()
			BT_Leave()
			AT_Wait(8)
			AT_Equal(def.state, Boss.ACTIVE, "state 8 s after the hero left")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 6), "no leash reset 14 s after the hero left")
			AT_Wait(0.5)
			AT_Log("INFO cospar leash reset after " .. string.format("%.1f", AT_Now() - left) .. " s")
			AT_Equal(#BT_EventsSince(since, "cospar", "reset"), 1, "reset events")
			for i, u in ipairs(adds) do
				AT_Equal(GetUnitTypeId(u), 0, "add " .. i .. " not removed")
			end
			AT_Equal(nearCount(), before, "adds near the boss after reset")
			local boss = def.unit
			AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, "boss HP not restored: " .. GetWidgetLife(boss))
			AT_Check(BT_AtHome("cospar"), "boss not home")
			BT_Enter("cospar")
			local again = #BT_Events
			BT_DamageTo("cospar", 0.50)
			AT_Wait(0.5)
			AT_Equal(phasesSince(again), 1, "phase re-armed after reset")
		end)
	end)

	-- Manual Boss.respawn calls follow their death at once, so only a ~240 s gap proves the timer.
	local function timedRespawn()
		local death, pending = nil, false
		for _, e in ipairs(BT_EventsSince(0, "cospar")) do
			if e.what == "death" then
				death, pending = e, true
			elseif e.what == "respawn" and pending then
				pending = false
				local gap = e.t - death.t
				if gap > 238 and gap < 243 then
					return gap, false
				end
			end
		end
		return nil, pending
	end

	AT_Test("cospar_respawn_240s", function()
		local gap, pending = timedRespawn()
		if gap == nil then
			if not pending then
				BT_Kill("cospar")
			end
			AT_Log("INFO waiting up to 250 s for the cospar respawn")
			AT_WaitUntil(function() return cospar().state ~= Boss.DEAD end, 250, 1)
			gap = timedRespawn()
		end
		AT_Check(gap ~= nil, "no cospar respawn about 240 s after its death")
		AT_Log("INFO cospar respawned " .. string.format("%.1f", gap) .. " s after its death")
		AT_Equal(#BT_UnitsOf(AGGRO, "n000"), 1, "n000 respawned count")
		local def = cospar()
		AT_Check(UnitAlive(def.unit) and def.unit ~= def.preplaced, "Boss unit of cospar is not the new Cospar")
		AT_Equal(def.state, Boss.IDLE, "state after the timed respawn")
		AT_Check(BT_AtHome("cospar"), "respawned boss not home")
		cosparFight(function()
			local since = #BT_Events
			BT_DamageTo("cospar", 0.50)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases of the timed respawn")
			checkTracked(def.fight, "timed respawn")
		end)
	end, {slow = true})
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local SILENCE_BUFF = FourCC("BNsi")
	local shieldHero = false

	Damage.onBefore(function(event)
		if shieldHero and event.target == BT_Hero() then
			event.amount = 0
		end
	end)

	local function askara()
		return Boss.get("askara")
	end

	local function phasesSince(since)
		local n = 0
		for _, e in ipairs(BT_EventsSince(since, "askara")) do
			if e.what:sub(1, 6) == "phase:" then
				n = n + 1
			end
		end
		return n
	end

	local function nearCount()
		return BT_Leftovers({"nerw"}, askara().homeX, askara().homeY, 1500)
	end

	local function trackedShades(fight)
		local found = {}
		for _, u in ipairs(fight and fight.units or {}) do
			if GetUnitTypeId(u) == FourCC("nerw") then
				found[#found + 1] = u
			end
		end
		return found
	end

	local function checkShade(fight, label)
		local shades = trackedShades(fight)
		AT_Equal(#shades, 1, label .. ": tracked shades")
		for _, u in ipairs(shades) do
			AT_Equal(GetUnitLevel(u), 40, label .. ": shade level")
			AT_Check(BT_Distance(u, GetUnitX(askara().unit), GetUnitY(askara().unit)) < 500, label .. ": shade spawned away from the boss")
		end
		return shades
	end

	-- The hero stands paused next to the boss, vulnerable so it can be attacked and silenced, but every hit on it is zeroed.
	local function askaraFight(fn, tuning)
		local def = askara()
		if def.state == Boss.DEAD then
			Boss.respawn("askara")
		end
		Boss.reset("askara")
		local saved = def.tuning
		def.tuning = {silenceEvery = 600.00, silenceFor = 3.00}
		for k, v in pairs(tuning or {}) do
			def.tuning[k] = v
		end
		local pet, petShow = udg_Pet[1], udg_PetShow[1]
		udg_PetShow[1] = 0
		if pet then
			SetUnitPosition(pet, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
			PauseUnit(pet, true)
		end
		local h = BT_Hero()
		shieldHero = true
		SetUnitInvulnerable(h, false)
		BT_Enter("askara")
		PauseUnit(h, true)
		AT_Wait(0.5)
		local ok, err = pcall(fn, def)
		PauseUnit(h, false)
		Boss.reset("askara")
		BT_Leave()
		def.tuning = saved
		UnitRemoveBuffs(h, false, true)
		SetUnitInvulnerable(h, true)
		shieldHero = false
		if pet then
			PauseUnit(pet, false)
		end
		udg_PetShow[1] = petShow
		AT_Wait(0.5)
		AT_Check(ok, err)
	end

	AT_Test("askara_stats", function()
		local u = askara().unit
		AT_Equal(GetUnitLevel(u), 37, "level")
		AT_Equal(BlzGetUnitMaxHP(u), Boss.baseHp(37), "max HP")
		AT_Equal(BlzGetUnitBaseDamage(u, 0), 130, "base damage")
		AT_Equal(BlzGetUnitDiceNumber(u, 0), 2, "damage dice")
		AT_Equal(BlzGetUnitDiceSides(u, 0), 9, "damage sides")
		local armor = BlzGetUnitArmor(u)
		AT_Log("INFO askara armor " .. string.format("%.2f", armor))
		AT_Check(math.abs(armor - 16) < 0.5, "armor " .. armor)
	end)

	AT_Test("askara_silences_target", function()
		askaraFight(function(def)
			local h = BT_Hero()
			local since = #BT_Events
			BT_DamageTo("askara", 0.90)
			AT_Check(AT_WaitUntil(function() return def.fight ~= nil and def.fight.target == h end, 6), "boss never attacked the hero")
			AT_Check(AT_WaitUntil(function() return #BT_EventsSince(since, "askara", "silence") > 0 end, 6), "no silence cast")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(h, SILENCE_BUFF) > 0 end, 1.5, 0.05), "silence did not land on the hero")
			local landed = AT_Now()
			AT_Wait(2.5)
			AT_Check(GetUnitAbilityLevel(h, SILENCE_BUFF) > 0, "silence gone before 3 s")
			AT_WaitUntil(function() return GetUnitAbilityLevel(h, SILENCE_BUFF) == 0 end, 1.5, 0.05)
			local lasted = AT_Now() - landed
			AT_Log("INFO askara silence lasted " .. string.format("%.1f", lasted) .. " s")
			AT_Check(lasted < 3.8, "silence still on after 4 s")
		end, {silenceEvery = 5.00, silenceFor = 3.00})
	end)

	AT_Test("askara_phase_shade", function()
		askaraFight(function(def)
			local since = #BT_Events
			local before = nearCount()
			BT_DamageTo("askara", 0.70)
			AT_Wait(0.5)
			AT_Equal(def.state, Boss.ACTIVE, "state after damage")
			AT_Equal(phasesSince(since), 0, "phases above 50 %")
			AT_Equal(nearCount(), before, "shades above 50 %")
			BT_DamageTo("askara", 0.50)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "askara", "phase:shade"), 1, "phase events at 50 %")
			checkShade(def.fight, "at 50 %")
			AT_Equal(nearCount(), before + 1, "shades near the boss at 50 %")
			BT_DamageTo("askara", 0.20)
			AT_Wait(0.5)
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("askara", 0.40)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases after more damage and a heal")
			checkShade(def.fight, "after more damage")
			AT_Equal(nearCount(), before + 1, "shades near the boss after more damage")
		end)
	end)

	AT_Test("askara_reset_clears_shade", function()
		askaraFight(function(def)
			local since = #BT_Events
			local before = nearCount()
			BT_DamageTo("askara", 0.50)
			AT_Wait(0.5)
			local shades = checkShade(def.fight, "before leaving")
			local left = AT_Now()
			BT_Leave()
			AT_Wait(8)
			AT_Equal(def.state, Boss.ACTIVE, "state 8 s after the hero left")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 6), "no leash reset 14 s after the hero left")
			AT_Wait(0.5)
			AT_Log("INFO askara leash reset after " .. string.format("%.1f", AT_Now() - left) .. " s")
			AT_Equal(#BT_EventsSince(since, "askara", "reset"), 1, "reset events")
			for i, u in ipairs(shades) do
				AT_Equal(GetUnitTypeId(u), 0, "shade " .. i .. " not removed")
			end
			AT_Equal(nearCount(), before, "shades near the boss after reset")
			local boss = def.unit
			AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, "boss HP not restored: " .. GetWidgetLife(boss))
			AT_Check(BT_AtHome("askara"), "boss not home")
			BT_Enter("askara")
			local again = #BT_Events
			BT_DamageTo("askara", 0.50)
			AT_Wait(0.5)
			AT_Equal(phasesSince(again), 1, "phase re-armed after reset")
		end)
	end)

	-- Manual Boss.respawn calls follow their death at once, so only a ~240 s gap proves the timer.
	local function timedRespawn()
		local death, pending = nil, false
		for _, e in ipairs(BT_EventsSince(0, "askara")) do
			if e.what == "death" then
				death, pending = e, true
			elseif e.what == "respawn" and pending then
				pending = false
				local gap = e.t - death.t
				if gap > 238 and gap < 243 then
					return gap, false
				end
			end
		end
		return nil, pending
	end

	AT_Test("askara_respawn_240s", function()
		local gap, pending = timedRespawn()
		if gap == nil then
			if not pending then
				BT_Kill("askara")
			end
			AT_Log("INFO waiting up to 250 s for the askara respawn")
			AT_WaitUntil(function() return askara().state ~= Boss.DEAD end, 250, 1)
			gap = timedRespawn()
		end
		AT_Check(gap ~= nil, "no askara respawn about 240 s after its death")
		AT_Log("INFO askara respawned " .. string.format("%.1f", gap) .. " s after its death")
		AT_Equal(#BT_UnitsOf(AGGRO, "ndqp"), 1, "ndqp respawned count")
		local def = askara()
		AT_Check(UnitAlive(def.unit) and def.unit ~= def.preplaced, "Boss unit of askara is not the new Askara")
		AT_Equal(def.state, Boss.IDLE, "state after the timed respawn")
		AT_Check(BT_AtHome("askara"), "respawned boss not home")
		AT_Equal(BlzGetUnitMaxHP(def.unit), Boss.baseHp(37), "respawned max HP")
		askaraFight(function()
			local since = #BT_Events
			BT_DamageTo("askara", 0.50)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases of the timed respawn")
			checkShade(def.fight, "timed respawn")
		end)
	end, {slow = true})
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local WOLF = "nwwd"

	local function cronk()
		return Boss.get("cronk")
	end

	local function phasesSince(since)
		local n = 0
		for _, e in ipairs(BT_EventsSince(since, "cronk")) do
			if e.what:sub(1, 6) == "phase:" then
				n = n + 1
			end
		end
		return n
	end

	local function nearCount()
		return BT_Leftovers({WOLF}, cronk().homeX, cronk().homeY, 1500)
	end

	local function trackedWolves(fight)
		local found = {}
		for _, u in ipairs(fight and fight.units or {}) do
			if GetUnitTypeId(u) == FourCC(WOLF) then
				found[#found + 1] = u
			end
		end
		return found
	end

	local function checkWolves(fight, count, label)
		local wolves = trackedWolves(fight)
		AT_Equal(#wolves, count, label .. ": tracked wolves")
		AT_Equal(#fight.units, count, label .. ": tracked units")
		for _, u in ipairs(wolves) do
			AT_Check(UnitAlive(u), label .. ": wolf dead")
			AT_Equal(BlzGetUnitMaxHP(u), BossShares.amount(1800 / 5000, BlzGetUnitMaxHP(cronk().unit)), label .. ": wolf max HP (1800 of the old 5000)")
			AT_Equal(BlzGetUnitMaxHP(u), 6336, label .. ": wolf max HP for one player")
			AT_Equal(BlzGetUnitBaseDamage(u, 0), 70, label .. ": wolf base damage")
			AT_Check(not IsUnitType(u, UNIT_TYPE_SUMMONED), label .. ": wolf is summoned")
			AT_Check(BT_Distance(u, GetUnitX(cronk().unit), GetUnitY(cronk().unit)) < 600, label .. ": wolf spawned away from the boss")
		end
		return wolves
	end

	-- The hero stands paused and invulnerable next to the boss and its pet is parked, so nothing damages the boss by itself.
	local function cronkFight(fn)
		local def = cronk()
		if def.state == Boss.DEAD then
			Boss.respawn("cronk")
		end
		Boss.reset("cronk")
		local pet, petShow = udg_Pet[1], udg_PetShow[1]
		udg_PetShow[1] = 0
		if pet then
			SetUnitPosition(pet, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
			PauseUnit(pet, true)
		end
		local h = BT_Hero()
		SetUnitInvulnerable(h, true)
		BT_Enter("cronk")
		PauseUnit(h, true)
		AT_Wait(0.5)
		local ok, err = pcall(fn, def)
		PauseUnit(h, false)
		Boss.reset("cronk")
		BT_Leave()
		if pet then
			PauseUnit(pet, false)
		end
		udg_PetShow[1] = petShow
		AT_Wait(0.5)
		AT_Check(ok, err)
	end

	local function checkStats(u)
		AT_Equal(GetUnitLevel(u), 41, "level")
		AT_Equal(BlzGetUnitMaxHP(u), Boss.baseHp(41), "max HP")
		AT_Equal(BlzGetUnitBaseDamage(u, 0), 118, "base damage")
		AT_Equal(BlzGetUnitDiceNumber(u, 0), 2, "damage dice")
		AT_Equal(BlzGetUnitDiceSides(u, 0), 9, "damage sides")
		local armor = BlzGetUnitArmor(u)
		AT_Log("INFO cronk armor " .. string.format("%.2f", armor))
		AT_Check(math.abs(armor - 18) < 0.5, "armor " .. armor)
		local cooldown = BlzGetUnitAttackCooldown(u, 0)
		AT_Log("INFO cronk attack cooldown " .. string.format("%.2f", cooldown))
		AT_Check(math.abs(cooldown - 0.80) < 0.01, "attack cooldown " .. cooldown)
		AT_Check(not IsUnitType(u, UNIT_TYPE_SUMMONED), "cronk is summoned")
	end

	-- A dead Cronk leaves no corpse, so a stand-in is checked while boss_kill's respawn timer runs.
	AT_Test("cronk_stats", function()
		local u, temp = cronk().unit, nil
		if not UnitAlive(u) then
			temp = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("nsw3"), GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage), 0.00)
			u = temp
		end
		local ok, err = pcall(checkStats, u)
		if temp then
			RemoveUnit(temp)
		end
		AT_Check(ok, err)
	end)

	AT_Test("cronk_phase_wolves", function()
		cronkFight(function(def)
			local since = #BT_Events
			local before = nearCount()
			BT_DamageTo("cronk", 0.70)
			AT_Wait(0.5)
			AT_Equal(def.state, Boss.ACTIVE, "state after damage")
			AT_Equal(#BT_EventsSince(since, "cronk", "start"), 1, "fight start events")
			AT_Equal(phasesSince(since), 0, "phases above 66 %")
			AT_Equal(nearCount(), before, "wolves above 66 %")
			BT_DamageTo("cronk", 0.60)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "cronk", "phase:wolves66"), 1, "phase events at 66 %")
			AT_Equal(phasesSince(since), 1, "phases at 66 %")
			checkWolves(def.fight, 2, "at 66 %")
			AT_Equal(nearCount(), before + 2, "wolves near the boss at 66 %")
			BT_DamageTo("cronk", 0.45)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases between 66 % and 33 %")
			checkWolves(def.fight, 2, "between 66 % and 33 %")
			BT_DamageTo("cronk", 0.25)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "cronk", "phase:wolves33"), 1, "phase events at 33 %")
			AT_Equal(phasesSince(since), 2, "phases at 33 %")
			checkWolves(def.fight, 4, "at 33 %")
			AT_Equal(nearCount(), before + 4, "wolves near the boss at 33 %")
			BT_DamageTo("cronk", 0.10)
			AT_Wait(0.5)
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("cronk", 0.20)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 2, "phases after more damage and a heal")
			checkWolves(def.fight, 4, "after more damage")
			AT_Equal(nearCount(), before + 4, "wolves near the boss after more damage")
		end)
	end)

	AT_Test("cronk_reset_clears_wolves", function()
		cronkFight(function(def)
			local since = #BT_Events
			local before = nearCount()
			BT_DamageTo("cronk", 0.25)
			AT_Wait(0.5)
			local wolves = checkWolves(def.fight, 4, "before leaving")
			local left = AT_Now()
			BT_Leave()
			AT_Wait(8)
			AT_Equal(def.state, Boss.ACTIVE, "state 8 s after the hero left")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 6), "no leash reset 14 s after the hero left")
			AT_Wait(0.5)
			AT_Log("INFO cronk leash reset after " .. string.format("%.1f", AT_Now() - left) .. " s")
			AT_Equal(#BT_EventsSince(since, "cronk", "reset"), 1, "reset events")
			for i, u in ipairs(wolves) do
				AT_Equal(GetUnitTypeId(u), 0, "wolf " .. i .. " not removed")
			end
			AT_Equal(nearCount(), before, "wolves near the boss after reset")
			local boss = def.unit
			AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, "boss HP not restored: " .. GetWidgetLife(boss))
			AT_Check(BT_AtHome("cronk"), "boss not home")
			BT_Enter("cronk")
			local again = #BT_Events
			BT_DamageTo("cronk", 0.60)
			AT_Wait(0.5)
			AT_Equal(phasesSince(again), 1, "phase re-armed after reset")
			checkWolves(def.fight, 2, "after reset")
		end)
	end)

	-- Manual Boss.respawn calls follow their death at once, so only a ~240 s gap proves the timer.
	local function timedRespawn()
		local death, pending = nil, false
		for _, e in ipairs(BT_EventsSince(0, "cronk")) do
			if e.what == "death" then
				death, pending = e, true
			elseif e.what == "respawn" and pending then
				pending = false
				local gap = e.t - death.t
				if gap > 238 and gap < 243 then
					return gap, false
				end
			end
		end
		return nil, pending
	end

	AT_Test("cronk_respawn_240s", function()
		local gap, pending = timedRespawn()
		if gap == nil then
			if not pending then
				BT_Kill("cronk")
			end
			AT_Log("INFO waiting up to 250 s for the cronk respawn")
			AT_WaitUntil(function() return cronk().state ~= Boss.DEAD end, 250, 1)
			gap = timedRespawn()
		end
		AT_Check(gap ~= nil, "no cronk respawn about 240 s after its death")
		AT_Log("INFO cronk respawned " .. string.format("%.1f", gap) .. " s after its death")
		AT_Equal(#BT_UnitsOf(AGGRO, "nsw3"), 1, "nsw3 respawned count")
		local def = cronk()
		AT_Check(UnitAlive(def.unit) and def.unit ~= def.preplaced, "Boss unit of cronk is not the new Cronk")
		AT_Equal(def.state, Boss.IDLE, "state after the timed respawn")
		AT_Check(BT_AtHome("cronk"), "respawned boss not home")
		AT_Equal(BlzGetUnitMaxHP(def.unit), Boss.baseHp(41), "respawned max HP")
		cronkFight(function()
			local since = #BT_Events
			BT_DamageTo("cronk", 0.25)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 2, "phases of the timed respawn")
			checkWolves(def.fight, 4, "timed respawn")
		end)
	end, {slow = true})
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local BASE_COOLDOWN = 1.35
	local shieldHero = false
	local heroHits = {}

	-- Runs after the boss module's handlers, so a frost nova dummy hit is seen already zeroed.
	Damage.onBefore(function(event)
		if shieldHero and event.target == BT_Hero() then
			heroHits[#heroHits + 1] = {source = event.source, amount = event.amount, kind = event.kind, isAttack = event.isAttack}
			event.amount = 0
		end
	end)

	local function balar()
		return Boss.get("balar")
	end

	local function phasesSince(since)
		local n = 0
		for _, e in ipairs(BT_EventsSince(since, "balar")) do
			if e.what:sub(1, 6) == "phase:" then
				n = n + 1
			end
		end
		return n
	end

	local function cooldown()
		return BlzGetUnitAttackCooldown(balar().unit, 0)
	end

	local function checkCooldown(expected, label)
		local value = cooldown()
		AT_Check(math.abs(value - expected) < 0.01, label .. ": attack cooldown " .. value .. ", expected " .. expected)
	end

	local function balarFight(fn, tuning)
		local def = balar()
		if def.state == Boss.DEAD then
			Boss.respawn("balar")
		end
		Boss.reset("balar")
		local saved = def.tuning
		def.tuning = {novaEvery = 600.00, novaRange = 800.00, novaDamage = 250.00, enrageSpeed = 1.50}
		for k, v in pairs(tuning or {}) do
			def.tuning[k] = v
		end
		local pet, petShow = udg_Pet[1], udg_PetShow[1]
		udg_PetShow[1] = 0
		if pet then
			SetUnitPosition(pet, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
			PauseUnit(pet, true)
		end
		local h = BT_Hero()
		heroHits = {}
		shieldHero = true
		SetUnitInvulnerable(h, false)
		BT_Enter("balar")
		PauseUnit(h, true)
		AT_Wait(0.5)
		local ok, err = pcall(fn, def)
		PauseUnit(h, false)
		Boss.reset("balar")
		BT_Leave()
		def.tuning = saved
		UnitRemoveBuffs(h, false, true)
		SetUnitInvulnerable(h, true)
		shieldHero = false
		if pet then
			PauseUnit(pet, false)
		end
		udg_PetShow[1] = petShow
		AT_Wait(0.5)
		AT_Check(ok, err)
	end

	local function checkStats(u)
		AT_Equal(GetUnitLevel(u), 45, "level")
		AT_Equal(BlzGetUnitMaxHP(u), Boss.baseHp(45), "max HP")
		AT_Equal(BlzGetUnitBaseDamage(u, 0), 170, "base damage")
		AT_Equal(BlzGetUnitDiceNumber(u, 0), 2, "damage dice")
		AT_Equal(BlzGetUnitDiceSides(u, 0), 9, "damage sides")
		local armor = BlzGetUnitArmor(u)
		AT_Log("INFO balar armor " .. string.format("%.2f", armor))
		AT_Check(math.abs(armor - 22) < 0.5, "armor " .. armor)
		local value = BlzGetUnitAttackCooldown(u, 0)
		AT_Check(math.abs(value - BASE_COOLDOWN) < 0.01, "attack cooldown " .. value)
		for _, code in ipairs({"Acht", "ACce", "ACvp"}) do
			AT_Check(GetUnitAbilityLevel(u, FourCC(code)) > 0, "stock ability " .. code .. " missing")
		end
	end

	AT_Test("balar_stats", function()
		local u, temp = balar().unit, nil
		if not UnitAlive(u) then
			temp = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("nfov"), GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage), 0.00)
			u = temp
		end
		local ok, err = pcall(checkStats, u)
		if temp then
			RemoveUnit(temp)
		end
		AT_Check(ok, err)
	end)

	AT_Test("balar_frost_nova", function()
		balarFight(function(def)
			local h = BT_Hero()
			local since = #BT_Events
			BT_DamageTo("balar", 0.90)
			AT_Check(AT_WaitUntil(function() return #BT_EventsSince(since, "balar", "frostnova") > 0 end, 6), "no frost nova cast")
			AT_Wait(0.5)
			local nova, dummyHits, dummyDamage = nil, 0, 0
			for _, hit in ipairs(heroHits) do
				if hit.source == def.unit and hit.kind == Damage.ELEMENTAL then
					nova = nova or hit
				elseif GetUnitTypeId(hit.source) == FourCC("h01T") then
					dummyHits = dummyHits + 1
					dummyDamage = dummyDamage + hit.amount
				end
			end
			AT_Check(nova ~= nil, "no elemental hit from the boss on the hero")
			AT_Log("INFO balar frost nova dealt " .. string.format("%.1f", nova.amount) .. " of 250 to the hero, dummy hits " .. dummyHits)
			AT_Check(nova.amount >= 100 and nova.amount <= 250, "frost nova damage " .. nova.amount)
			AT_Equal(dummyDamage, 0, "stock nova damage")
			AT_Equal(#BT_EventsSince(since, "balar", "frostnova"), 1, "frost novas in 3.5 s")
		end, {novaEvery = 3.00})
	end)

	AT_Test("balar_enrage_once", function()
		balarFight(function(def)
			local since = #BT_Events
			checkCooldown(BASE_COOLDOWN, "idle")
			BT_DamageTo("balar", 0.35)
			AT_Wait(0.5)
			AT_Equal(def.state, Boss.ACTIVE, "state after damage")
			AT_Equal(phasesSince(since), 0, "phases above 30 %")
			checkCooldown(BASE_COOLDOWN, "above 30 %")
			BT_DamageTo("balar", 0.25)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "balar", "phase:enrage"), 1, "enrage events at 30 %")
			checkCooldown(BASE_COOLDOWN / 1.5, "at 30 %")
			AT_Equal(#def.fight.effects, 2, "enrage effects")
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("balar", 0.20)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases after a heal and more damage")
			checkCooldown(BASE_COOLDOWN / 1.5, "after a heal and more damage")
			BT_Kill("balar")
			Boss.respawn("balar")
			checkCooldown(BASE_COOLDOWN, "respawn after an enraged death")
		end)
	end)

	AT_Test("balar_reset_restores_cooldown", function()
		balarFight(function(def)
			local since = #BT_Events
			BT_DamageTo("balar", 0.25)
			AT_Wait(0.5)
			checkCooldown(BASE_COOLDOWN / 1.5, "enraged")
			local left = AT_Now()
			BT_Leave()
			AT_Wait(8)
			AT_Equal(def.state, Boss.ACTIVE, "state 8 s after the hero left")
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 6), "no leash reset 14 s after the hero left")
			AT_Wait(0.5)
			AT_Log("INFO balar leash reset after " .. string.format("%.1f", AT_Now() - left) .. " s")
			AT_Equal(#BT_EventsSince(since, "balar", "reset"), 1, "reset events")
			checkCooldown(BASE_COOLDOWN, "after reset")
			local boss = def.unit
			AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, "boss HP not restored: " .. GetWidgetLife(boss))
			AT_Check(BT_AtHome("balar"), "boss not home")
			BT_Enter("balar")
			local again = #BT_Events
			BT_DamageTo("balar", 0.25)
			AT_Wait(0.5)
			AT_Equal(phasesSince(again), 1, "enrage re-armed after reset")
			checkCooldown(BASE_COOLDOWN / 1.5, "enraged again after reset")
		end)
	end)

	-- Manual Boss.respawn calls follow their death at once, so only a ~240 s gap proves the timer.
	local function timedRespawn()
		local death, pending = nil, false
		for _, e in ipairs(BT_EventsSince(0, "balar")) do
			if e.what == "death" then
				death, pending = e, true
			elseif e.what == "respawn" and pending then
				pending = false
				local gap = e.t - death.t
				if gap > 238 and gap < 243 then
					return gap, false
				end
			end
		end
		return nil, pending
	end

	AT_Test("balar_respawn_240s", function()
		local gap, pending = timedRespawn()
		if gap == nil then
			if not pending then
				BT_Kill("balar")
			end
			AT_Log("INFO waiting up to 250 s for the balar respawn")
			AT_WaitUntil(function() return balar().state ~= Boss.DEAD end, 250, 1)
			gap = timedRespawn()
		end
		AT_Check(gap ~= nil, "no balar respawn about 240 s after its death")
		AT_Log("INFO balar respawned " .. string.format("%.1f", gap) .. " s after its death")
		AT_Equal(#BT_UnitsOf(AGGRO, "nfov"), 1, "nfov respawned count")
		local def = balar()
		AT_Check(UnitAlive(def.unit) and def.unit ~= def.preplaced, "Boss unit of balar is not the new Balar")
		AT_Equal(def.state, Boss.IDLE, "state after the timed respawn")
		AT_Check(BT_AtHome("balar"), "respawned boss not home")
		AT_Equal(BlzGetUnitMaxHP(def.unit), Boss.baseHp(45), "respawned max HP")
		checkCooldown(BASE_COOLDOWN, "timed respawn")
		balarFight(function()
			local since = #BT_Events
			BT_DamageTo("balar", 0.25)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 1, "phases of the timed respawn")
			checkCooldown(BASE_COOLDOWN / 1.5, "timed respawn enraged")
		end)
	end, {slow = true})
end
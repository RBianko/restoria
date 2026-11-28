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

	local function checkTaroPhase(boss, label)
		local berserks, shamans = #BT_UnitsOf(AGGRO, "n010"), #BT_UnitsOf(AGGRO, "n00Z")
		AT_Log("INFO " .. label .. " taro life=" .. GetWidgetLife(boss) .. "/" .. GetUnitState(boss, UNIT_STATE_MAX_LIFE)
			.. " start enabled=" .. tostring(IsTriggerEnabled(gg_trg_TaroZulagStart)) .. " adds before=" .. berserks .. "/" .. shamans)
		SetWidgetLife(boss, TaroZulag_Phase1Threshold(boss) + 5)
		UnitDamageTarget(BT_Hero(), boss, 30, true, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Wait(1)
		AT_Equal(#BT_UnitsOf(AGGRO, "n010"), berserks + 1, label .. ": troll berserk adds")
		AT_Equal(#BT_UnitsOf(AGGRO, "n00Z"), shamans + 1, label .. ": troll shaman adds")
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

	AT_Test("taro_phase_original", function()
		AT_Check(UnitAlive(gg_unit_n00N_0152), "Taro'zulag not alive")
		AT_Equal(Boss.unit("taro"), gg_unit_n00N_0152, "Boss unit of taro")
		checkTaroPhase(gg_unit_n00N_0152, "original")
	end)

	local function killBosses()
		local since = #BT_Events
		for _, id in ipairs({"vulfern", "bernaoz", "taro"}) do
			BT_Kill(id)
			AT_Equal(#BT_EventsSince(since, id, "death"), 1, id .. " death events")
		end
		AT_Wait(1)
		for _, code in ipairs({"n004", "n00G", "n00N"}) do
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
		AT_Check(UnitAlive(gg_unit_n00N_0152), "gg_unit_n00N_0152 does not point to the new Taro'zulag")
		checkTaroPhase(gg_unit_n00N_0152, "respawned")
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
		local boss = gg_unit_n00N_0152
		AT_Check(UnitAlive(boss) and boss == Boss.unit("taro"), "gg_unit_n00N_0152 does not point to the new Taro'zulag")
		local x, y = GetUnitX(boss), GetUnitY(boss)
		BT_Kill("taro")
		AT_Wait(1)
		local keys = gateKeysOnGround()
		AT_Equal(#keys, 1, "I019 keys on the ground")
		local dx, dy = GetItemX(keys[1]) - x, GetItemY(keys[1]) - y
		AT_Check(dx * dx + dy * dy < 400 * 400, "key not at the death point")
	end)
end

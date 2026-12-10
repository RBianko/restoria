BT_Events = {}
Boss.onEvent(function(e)
	BT_Events[#BT_Events + 1] = e
end)

BT_Lines = {}
Boss.onLine(function(l)
	BT_Lines[#BT_Lines + 1] = l
end)

function BT_LinesSince(index, id, key)
	local found = {}
	for i = index + 1, #BT_Lines do
		local l = BT_Lines[i]
		if l.id == id and (key == nil or l.key == key) then
			found[#found + 1] = l
		end
	end
	return found
end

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

BT_RESPAWN = 5.00
BT_LEASH = 3.00

-- Timer tests shorten only their own boss for their own duration; boss_timer_data pins the production values.
function BT_ShortTimers(id, fn)
	local def = Boss.get(id)
	local respawn, after = def.respawn, def.leash and def.leash.after
	def.respawn = BT_RESPAWN
	if def.leash then
		def.leash.after = BT_LEASH
	end
	local ok, err = pcall(fn, def)
	def.respawn = respawn
	if def.leash then
		def.leash.after = after
	end
	if not ok then
		error(err, 0)
	end
end

function BT_AwaitLeashReset(id)
	BT_ShortTimers(id, function(def)
		local after = def.leash.after
		local left = AT_Now()
		BT_Leave()
		AT_Wait(after - 2)
		AT_Equal(def.state, Boss.ACTIVE, id .. " state " .. (after - 2) .. " s after the hero left")
		AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 4), id .. ": no leash reset " .. (after + 2) .. " s after the hero left")
		local gap = AT_Now() - left
		AT_Log("INFO " .. id .. " leash reset after " .. string.format("%.1f", gap) .. " s")
		AT_Check(gap > after - 1.1 and gap < after + 0.6, id .. " leash reset after " .. gap .. " s, expected about " .. after)
	end)
end

function BT_TimedRespawn(id)
	if Boss.get(id).state == Boss.DEAD then
		Boss.respawn(id)
	end
	BT_ShortTimers(id, function(def)
		local since = #BT_Events
		BT_Kill(id)
		AT_Check(AT_WaitUntil(function() return def.state ~= Boss.DEAD end, BT_RESPAWN + 2, 0.1), "no " .. id .. " respawn by its timer")
		local gap = BT_EventsSince(since, id, "respawn")[1].t - BT_EventsSince(since, id, "death")[1].t
		AT_Log("INFO " .. id .. " respawned " .. string.format("%.1f", gap) .. " s after its death")
		AT_Check(math.abs(gap - BT_RESPAWN) < 0.2, id .. " respawned after " .. gap .. " s, expected " .. BT_RESPAWN)
	end)
end

BT_Guarded = {}
BT_GuardAll = {}
BT_Extras = {}

-- Guarded test heroes take only scripted elemental hits (boss mechanics); attacks and stock spells are zeroed.
Damage.onBefore(function(event)
	local u = event.target
	if BT_GuardAll[u] or (BT_Guarded[u] and event.kind ~= Damage.ELEMENTAL) then
		event.amount = 0
	end
end)

-- A user hero for Player(0), paused and invulnerable unless opts say otherwise; BT_MechanicsFight removes it.
function BT_ExtraHero(typeCode, x, y, opts)
	opts = opts or {}
	local u = CreateUnit(Player(0), FourCC(typeCode or "H001"), x, y, 0.00)
	SetUnitInvulnerable(u, not opts.vulnerable)
	if opts.paused ~= false then
		PauseUnit(u, true)
	end
	BT_Guarded[u] = true
	BT_Extras[#BT_Extras + 1] = u
	return u
end

function BT_RemoveExtraHeroes()
	for _, u in ipairs(BT_Extras) do
		BT_Guarded[u] = nil
		BT_GuardAll[u] = nil
		RemoveUnit(u)
	end
	BT_Extras = {}
end

function BT_Full(u)
	SetWidgetLife(u, BlzGetUnitMaxHP(u))
end

function BT_LostShare(u, before)
	return (before - GetWidgetLife(u)) / BlzGetUnitMaxHP(u)
end

-- A share lands times hostileDamage (0.7 for one player) and the engine's elemental ratio, so the band is wide; the log has the exact value.
function BT_CheckShare(lost, share, label)
	AT_Log("INFO " .. label .. " lost " .. string.format("%.3f", lost) .. " of max HP for share " .. share)
	AT_Check(lost >= share * 0.55 and lost <= share * 1.05, label .. ": lost " .. lost .. " of max HP, expected about " .. share)
end

function BT_DealtTo(index, target, source)
	local found = {}
	for i = index + 1, #AT_Damage do
		local d = AT_Damage[i]
		if d.target == target and (source == nil or d.source == source) then
			found[#found + 1] = d
		end
	end
	return found
end

function BT_LiveFx()
	local counts = {}
	for _, kind in ipairs({"mark", "lightning", "tag", "hold", "modifier", "shield", "slow"}) do
		counts[kind] = BossFx.live(kind)
	end
	return counts
end

function BT_WaitEvent(since, id, what, timeout, match)
	local found = nil
	AT_WaitUntil(function()
		for _, e in ipairs(BT_EventsSince(since, id, what)) do
			if match == nil or match(e) then
				found = e
				return true
			end
		end
		return false
	end, timeout, 0.05)
	return found
end

-- The hero stands paused next to the boss, vulnerable but guarded; tuning = production values, then quiet, then overrides.
function BT_MechanicsFight(id, quiet, overrides, fn)
	local def = Boss.get(id)
	if def.state == Boss.DEAD then
		Boss.respawn(id)
	end
	Boss.reset(id)
	local saved = def.tuning
	local tuning = {}
	for _, source in ipairs({saved, quiet, overrides or {}}) do
		for k, v in pairs(source) do
			tuning[k] = v
		end
	end
	def.tuning = tuning
	local pet, petShow = udg_Pet[1], udg_PetShow[1]
	udg_PetShow[1] = 0
	if pet then
		SetUnitPosition(pet, GetRectCenterX(gg_rct_HeroSpawn1stVillage), GetRectCenterY(gg_rct_HeroSpawn1stVillage))
		PauseUnit(pet, true)
	end
	local h = BT_Hero()
	BT_Guarded[h] = true
	SetUnitInvulnerable(h, false)
	BT_Full(h)
	BT_Enter(id)
	PauseUnit(h, true)
	AT_Wait(0.5)
	local ok, err = pcall(fn, def)
	PauseUnit(h, false)
	PauseUnit(def.unit, false)
	Boss.reset(id)
	BT_Leave()
	BT_RemoveExtraHeroes()
	def.tuning = saved
	UnitRemoveBuffs(h, false, true)
	BT_Full(h)
	SetUnitInvulnerable(h, true)
	BT_Guarded[h] = nil
	BT_GuardAll[h] = nil
	if pet then
		PauseUnit(pet, false)
	end
	udg_PetShow[1] = petShow
	AT_Wait(0.5)
	AT_Check(ok, err)
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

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

	local function tally(totals)
		local out = {}
		for code, n in pairs(totals) do
			out[#out + 1] = n > 1 and (code .. "x" .. n) or code
		end
		table.sort(out)
		return table.concat(out, ",")
	end

	-- Returns "code" or "codexN" per item type (N = items, charges summed) and the item handles per type.
	-- Noaru's carried I013/I007 are not dropped on death; they vanish with the corpse.
	function BT_KillForLoot(id, kill)
		local boss = Boss.unit(id)
		local x, y = GetUnitX(boss), GetUnitY(boss)
		local before = {}
		for _, it in ipairs(itemsNear(x, y)) do
			before[it] = true
		end
		;(kill or BT_Kill)(id)
		AT_Wait(1)
		local totals, handles = {}, {}
		for _, it in ipairs(itemsNear(x, y)) do
			if not before[it] then
				local code = itemCode(GetItemTypeId(it))
				totals[code] = (totals[code] or 0) + math.max(1, GetItemCharges(it))
				handles[code] = (handles[code] or 0) + 1
				RemoveItem(it)
			end
		end
		return tally(totals), handles
	end

	local function killForLoot(id)
		return (BT_KillForLoot(id))
	end

	local function lootRow(id)
		for _, row in ipairs(Drops.bosses) do
			if row.boss == id then
				return row
			end
		end
	end

	-- Roll 0 gives a count range its low end, 100 its high end.
	function BT_RollInt(roll)
		return function(low, high)
			return math.min(high, low + math.floor(roll / 100 * (high - low + 1)))
		end
	end

	function BT_ExpectedLoot(id, players, roll)
		local totals = {}
		for _, hit in ipairs(Drops.rollBoss(lootRow(id).groups, players, function() return roll end, BT_RollInt(roll))) do
			totals[hit.entry.code] = (totals[hit.entry.code] or 0) + hit.count
		end
		return tally(totals)
	end

	function BT_WithLoot(players, roll, fn)
		local random, randomInt, participants = Drops.random, Drops.randomInt, Drops.participants
		Drops.random = function() return roll end
		Drops.randomInt = BT_RollInt(roll)
		Drops.participants = function() return players end
		local ok, err = pcall(fn)
		Drops.random, Drops.randomInt, Drops.participants = random, randomInt, participants
		if not ok then
			error(err, 0)
		end
	end

	local function expectedLoot(id)
		return BT_ExpectedLoot(id, 3, 0)
	end

	-- Random 0 at 3 participants: every slot takes its first entry, every chance group hits; the first kill and a respawn alike.
	local function checkRespawnLoot(id)
		local def = Boss.get(id)
		AT_Check(def.unit == def.preplaced and UnitAlive(def.unit), id .. ": the preplaced boss is gone; this test must run before the others kill it")
		local gatesOn = IsTriggerEnabled(gg_trg_OpenGates)
		local ok, err = pcall(BT_WithLoot, 3, 0, function()
			BT_Leave()
			local carry = table.concat(def.carry or {}, ",")
			AT_Equal(carried(def.unit), carry, id .. " preplaced inventory")
			local expected = expectedLoot(id)
			-- The harness may capture one force message more than once (BJ wrapper and native), so count a probe first.
			local function count(since, text)
				local n = 0
				for i = since + 1, #AT_Messages do
					if AT_Messages[i]:find(text, 1, true) then
						n = n + 1
					end
				end
				return n
			end
			local probe = #AT_Messages
			DisplayTimedTextToForce(GetPlayersAll(), 0.01, "AT drop probe")
			local perMessage = count(probe, "AT drop probe")
			local mark = #AT_Messages
			local original = killForLoot(id)
			AT_Log("INFO " .. id .. " preplaced drops: [" .. original .. "]")
			AT_Equal(original, expected, id .. " preplaced drops")
			AT_Equal(count(mark, "Congratulations! You killed:"), perMessage, id .. " kill announcements")
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned")
			AT_Wait(0.5)
			AT_Equal(carried(def.unit), carry, id .. " respawned inventory")
			AT_Equal(killForLoot(id), expectedLoot(id), id .. " respawned drops")
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned after the second kill")
		end)
		if not gatesOn then
			DisableTrigger(gg_trg_OpenGates)
		end
		AT_Check(ok, err)
	end

	for _, id in ipairs({"vulfern", "bernaoz", "taro", "amatista", "noaru", "askara", "cronk", "balar"}) do
		AT_Test(id .. "_respawn_drops_loot", function()
			checkRespawnLoot(id)
		end)
	end

	local function alive(id)
		if Boss.get(id).state == Boss.DEAD then
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned")
			AT_Wait(0.5)
		end
	end

	-- Random 100: every chance group misses and each slot gives its last entry.
	AT_Test("boss_drops_slots", function()
		local id = "cospar"
		alive(id)
		BT_WithLoot(3, 100, function()
			BT_Leave()
			local loot, handles = BT_KillForLoot(id)
			loot = loot:gsub("I581,?", ""):gsub(",$", "")
			AT_Log("INFO " .. id .. " drops at random 100, 3 participants: [" .. loot .. "]")
			AT_Equal(loot, "I029x4,I038,I58D,I595,I596,I5E2x3", id .. " gives the always group and one item per slot")
			AT_Equal(handles.I029, 4, "four Gold Coins, one item each")
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned after the kill")
			AT_Wait(0.5)
		end)
	end)

	-- Random 0 at 3 participants: stacks are one item with charges, coins separate items, one announce line per hit.
	AT_Test("boss_drops_stacks_and_announce", function()
		local id = "vulfern"
		alive(id)
		for _, code in ipairs({"I029", "I01F"}) do
			local it = CreateItem(FourCC(code), 0, 0)
			AT_Log("FACT create_item_charges " .. code .. " = " .. GetItemCharges(it) .. ", powerup " .. tostring(IsItemPowerup(it)))
			RemoveItem(it)
		end
		BT_WithLoot(3, 0, function()
			BT_Leave()
			local mark = #AT_Messages
			local loot, handles = BT_KillForLoot(id)
			AT_Log("INFO " .. id .. " drops at random 0, 3 participants: [" .. loot .. "]")
			AT_Equal((loot:gsub(",?I02L", "")), "I001,I01B,I01Fx3,I01Hx2,I029x2,I02A,I598", id .. " loot")
			AT_Equal(handles.I01F, 1, "Animal Skin x3 is one stack")
			AT_Equal(handles.I01H, 1, "Torn Cloth x2 is one stack")
			AT_Equal(handles.I029, 2, "two Gold Coins")
			local coins, skins = false, false
			for i = mark + 1, #AT_Messages do
				local line = AT_Messages[i]:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
				coins = coins or line == "Gold Coin x2"
				skins = skins or line == "(Resource) Animal Skin x3"
			end
			AT_Check(coins and skins, "the announce shows Gold Coin x2 and Animal Skin x3: " .. table.concat(AT_Messages, " | ", mark + 1, #AT_Messages))
			SetCameraPosition(GetUnitX(BT_Hero()), GetUnitY(BT_Hero()))
			AT_Log("INFO SCREENSHOT boss_loot_announce")
			AT_Wait(0.60)
			AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned after the kill")
			AT_Wait(0.5)
		end)
	end)

	-- The participant count comes through the Drops.participants hook: 1 sizes slots at 1 item and every count at 1, 5 at 2 items and counts for 5.
	AT_Test("boss_drops_participants_scale", function()
		local id = "vulfern"
		for _, case in ipairs({
			{players = 1, loot = "I001,I01B,I01F,I01H,I029,I02A,I598", coins = 1},
			{players = 5, loot = "I001,I002,I00K,I01B,I01Fx5,I01Hx3,I01Z,I029x3,I02A,I598", coins = 3},
		}) do
			alive(id)
			BT_WithLoot(case.players, 0, function()
				BT_Leave()
				AT_Equal((BT_ExpectedLoot(id, case.players, 0):gsub(",?I02L", "")), case.loot, "rolled loot for " .. case.players)
				local loot, handles = BT_KillForLoot(id)
				AT_Log("INFO " .. id .. " drops for " .. case.players .. " participants: [" .. loot .. "]")
				AT_Equal((loot:gsub(",?I02L", "")), case.loot, id .. " loot for " .. case.players .. " participants")
				AT_Equal(handles.I029, case.coins, "Gold Coins for " .. case.players)
				AT_Equal(handles.I01F, 1, "Animal Skin is one stack for " .. case.players)
				AT_Check(Boss.respawn(id) ~= nil, id .. " not respawned after the kill")
				AT_Wait(0.5)
			end)
		end
	end)

	-- No hook: the count is the players whose units hit the boss in this fight (Player(0)'s hero and a Player(1) footman).
	AT_Test("boss_drops_participants_from_damage", function()
		local id = "vulfern"
		alive(id)
		AT_Check(GetPlayerController(Player(1)) == MAP_CONTROL_USER, "Player(1) is not a user slot, so the meter would not count it")
		local real, random = Drops.participants, Drops.random
		local seen = nil
		Drops.participants = function(def)
			seen = real(def)
			return seen
		end
		Drops.random = function() return 0 end
		local blue = nil
		local ok, err = pcall(function()
			BT_MechanicsFight(id, {}, {}, function(def)
				PauseUnit(def.unit, true)
				SetUnitInvulnerable(def.unit, false)
				local h = BT_Hero()
				blue = CreateUnit(Player(1), FourCC("hfoo"), GetUnitX(def.unit) + 200, GetUnitY(def.unit), 0.00)
				PauseUnit(blue, true)
				local since = #BT_Events
				Damage.deal(h, def.unit, 100, Damage.PHYSICAL)
				AT_Check(BT_WaitEvent(since, id, "start", 1) ~= nil, "no fight start")
				local _, landed = Damage.deal(blue, def.unit, 100, Damage.PHYSICAL)
				AT_Check(landed > 0, "the Player(1) footman's hit did not land")
				AT_Equal(BossMeter.participants(id, def.gen), 2, "participants during the fight")
				local loot = BT_KillForLoot(id)
				AT_Log("INFO " .. id .. " drops for a two-player fight: [" .. loot .. "]")
				AT_Equal(seen, 2, "participants the loot roll saw")
				AT_Equal((loot:gsub(",?I02L", "")), "I001,I01B,I01Fx2,I01H,I029,I02A,I598", id .. " loot for 2 participants")
			end)
		end)
		Drops.participants, Drops.random = real, random
		if blue ~= nil then
			RemoveUnit(blue)
		end
		BossMeter.hide(Player(0))
		alive(id)
		AT_Check(ok, err)
	end)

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
		BT_ShortTimers(id, function()
			AT_Wait(BT_LEASH + 1.5)
			AT_Equal(Boss.get(id).state, Boss.ACTIVE, "state with a hero nearby")
		end)
		BT_AwaitLeashReset(id)
		local resets = BT_EventsSince(since, id, "reset")
		AT_Equal(#resets, 1, "reset events")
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
			BT_AwaitLeashReset(id)
			AT_Wait(0.5)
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
	end

	AT_Test("boss_kill", killBosses)

	AT_Test("boss_timer_data", function()
		for _, id in ipairs({"vulfern", "bernaoz", "taro", "cospar", "askara", "cronk", "balar", "amatista", "noaru"}) do
			AT_Equal(Boss.get(id).respawn, 240, id .. " respawn")
		end
		for _, id in ipairs({"vulfern", "bernaoz", "taro", "cospar", "askara", "cronk", "balar"}) do
			AT_Equal(Boss.get(id).leash.after, 10, id .. " leash")
		end
	end)

	AT_Test("boss_no_mana", function()
		local passive = Player(PLAYER_NEUTRAL_PASSIVE)
		for _, code in ipairs({"n004", "n00G", "n00N", "n000", "ndqp", "nsw3", "nfov", "n5G0", "n00E", "n008", "n00I"}) do
			local u = CreateUnit(passive, FourCC(code), GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098), 0.00)
			AT_Equal(GetUnitState(u, UNIT_STATE_MAX_MANA), 0.00, code .. " max mana")
			AT_Equal(BlzGetUnitRealField(u, UNIT_RF_MANA_REGENERATION), 0.00, code .. " mana regeneration")
			RemoveUnit(u)
		end
		for _, id in ipairs({"vulfern", "bernaoz", "taro", "cospar", "askara", "cronk", "balar", "amatista", "noaru", "grif"}) do
			local def = Boss.get(id)
			if def.state == Boss.DEAD then
				Boss.respawn(id)
			end
			local u = def.unit
			if u ~= nil then
				local i, costly = 0, {}
				while BlzGetUnitAbilityByIndex(u, i) ~= nil do
					local abilityId = BlzGetAbilityId(BlzGetUnitAbilityByIndex(u, i))
					local level = math.max(1, GetUnitAbilityLevel(u, abilityId))
					if BlzGetUnitAbilityManaCost(u, abilityId, level - 1) ~= 0 then
						costly[#costly + 1] = string.pack(">I4", abilityId)
					end
					i = i + 1
				end
				AT_Log("INFO " .. id .. " carries " .. i .. " abilities")
				AT_Equal(table.concat(costly, ","), "", id .. " abilities with a mana cost")
			end
		end
		local wolf = Boss.unit("vulfern")
		SetUnitAbilityLevel(wolf, FourCC("A02S"), 3)
		AT_Equal(BlzGetUnitAbilityManaCost(wolf, FourCC("A02S"), 2), 0, "Big wolf level 3 mana cost")
	end)

	local BOSS_SPELLS = {
		{"vulfern", "A02P", 15}, {"taro", "A3K0", 15}, {"cospar", "A3K1", 80},
		{"noaru", "A3K2", 20}, {"noaru", "A3K3", 15}, {"noaru", "A3K4", 15},
		{"askara", "A3K5", 60}, {"askara", "A3K6", 60}, {"cronk", "A3K7", 30}, {"balar", "A3K8", 60},
	}
	local SHARED_SPELLS = {"ACbl", "ACif", "ACcl", "Aenr", "Ambd", "ACdr", "ACss", "Ambb", "Acht"}

	AT_Test("boss_spell_cooldowns", function()
		for _, row in ipairs(BOSS_SPELLS) do
			local id, code, cooldown = row[1], row[2], row[3]
			local def = Boss.get(id)
			if def.state == Boss.DEAD then
				Boss.respawn(id)
			end
			local u = def.unit
			AT_Check(GetUnitAbilityLevel(u, FourCC(code)) > 0, id .. " has no " .. code)
			local value = BlzGetUnitAbilityCooldown(u, FourCC(code), 0)
			AT_Check(math.abs(value - cooldown) < 0.01, id .. " " .. code .. " cooldown " .. value .. ", expected " .. cooldown)
			AT_Equal(BlzGetUnitAbilityManaCost(u, FourCC(code), 0), 0, id .. " " .. code .. " mana cost")
			for _, shared in ipairs(SHARED_SPELLS) do
				AT_Equal(GetUnitAbilityLevel(u, FourCC(shared)), 0, id .. " carries the shared " .. shared)
			end
		end
	end)

	AT_Test("boss_bloodlust_no_recast", function()
		taroFight(function()
			local boss = Boss.unit("taro")
			local id = FourCC("A3K0")
			local casts = {}
			local t = CreateTrigger()
			TriggerRegisterUnitEvent(t, boss, EVENT_UNIT_SPELL_EFFECT)
			TriggerAddAction(t, function()
				if GetSpellAbilityId() == id then
					casts[#casts + 1] = AT_Now()
				end
			end)
			local ok, err = pcall(function()
				BlzEndUnitAbilityCooldown(boss, id)
				IssueImmediateOrder(boss, "bloodluston")
				AT_Check(IssueTargetOrder(boss, "bloodlust", boss), "bloodlust order rejected")
				AT_Check(AT_WaitUntil(function() return #casts > 0 end, 3, 0.05), "Taro did not cast A3K0")
				local first = casts[1]
				local left = BlzGetUnitAbilityCooldownRemaining(boss, id)
				AT_Check(left > 14 and left < 15.01, "cooldown left after the cast " .. left)
				AT_Wait(1)
				IssueTargetOrder(boss, "bloodlust", boss)
				AT_Wait(math.max(0, first + 14.5 - AT_Now()))
				AT_Equal(#casts, 1, "Bloodlust casts within 14.5 s of the first")
				AT_WaitUntil(function() return #casts > 1 end, 3, 0.1)
				AT_Log("INFO taro bloodlust casts " .. #casts .. (casts[2] and string.format(", the second %.1f s after the first", casts[2] - first) or ", no recast by 17.5 s"))
			end)
			DestroyTrigger(t)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("boss_intro_line", function()
		local h = BT_Hero()
		SetUnitInvulnerable(h, true)
		for _, id in ipairs({"vulfern", "taro"}) do
			local def = Boss.get(id)
			if def.state == Boss.DEAD then
				Boss.respawn(id)
			end
			Boss.reset(id)
			BT_Leave()
			AT_Wait(Boss.LINE_TICK + 0.3)
			AT_Check(not def.greeted, id .. ": intro not re-armed with no hero near")
			local since = #BT_Lines
			BT_Enter(id)
			AT_Check(AT_WaitUntil(function() return #BT_LinesSince(since, id, "intro") > 0 end, Boss.LINE_TICK + 1, 0.1), id .. ": no intro line on approach")
			local line = BT_LinesSince(since, id, "intro")[1]
			AT_Check(line.tag ~= nil, id .. ": intro text tag not created")
			AT_Equal(line.text, def.lines.intro, id .. " intro text")
			AT_Equal(def.state, Boss.IDLE, id .. " state after the intro")
			AT_Wait(Boss.LINE_TICK * 2 + 0.1)
			AT_Equal(#BT_LinesSince(since, id, "intro"), 1, id .. " intros while the hero stays near")
			BT_Leave()
		end
		local since = #BT_Lines
		taroFight(function()
			taroHitTo(taroMaxLife() * 0.90)
			AT_Wait(0.3)
			AT_Equal(#BT_LinesSince(since, "taro", "phase:adds1"), 1, "Taro phase line at 90 %")
		end)
	end)

	AT_Test("boss_respawn_timer", function()
		for _, id in ipairs({"vulfern", "bernaoz", "taro"}) do
			BT_TimedRespawn(id)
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
	end)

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
			local eggLife = BossShares.amount(550 / 9200, BlzGetUnitMaxHP(def.unit))
			AT_Equal(BlzGetUnitMaxHP(egg), eggLife, "egg max HP (550 for one player)")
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
			AT_Equal(BlzGetUnitMaxHP(bird), BossShares.amount(600 / 12000, maxLife), "bird max HP (600 for one player)")
			AT_Check(math.abs(GetWidgetLife(bird) - BossShares.amount(600 / 12000, maxLife)) < 1, "bird life " .. GetWidgetLife(bird))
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

	AT_Test("noaru_timer_cadence", function()
		local TP, BIRD = 5.00, 8.00
		AT_Equal(noaru().tuning.tpEvery, 22, "production teleport period")
		AT_Equal(noaru().tuning.birdEvery, 35, "production bird period")
		BT_NoaruFight(function(def, gen)
			local start = events(0, "start", gen)[1].t
			local since = #BT_Events
			AT_WaitUntil(function()
				local bird = def.fight.bird
				if bird and UnitAlive(bird) then
					KillUnit(bird)
				end
				return #events(since, "bird", gen) >= 2 and #events(since, "tp", gen) >= 3
			end, 20, 0.2)
			local tps, birds = events(since, "tp", gen), events(since, "bird", gen)
			AT_Check(#tps >= 3 and #birds >= 2, "teleports " .. #tps .. ", birds " .. #birds .. " in 20 s")
			for i = 1, 3 do
				local dt = tps[i].t - start
				AT_Check(math.abs(dt - TP * i) < 0.5, "teleport " .. i .. " at " .. dt .. " s")
			end
			for i = 1, 2 do
				local dt = birds[i].t - start
				AT_Check(math.abs(dt - BIRD * i) < 0.5, "bird " .. i .. " at " .. dt .. " s")
			end
		end, {tpEvery = TP, birdEvery = BIRD, waveStep = 5.00})
	end)
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local QUIET = {chargeFirst = 600.00, aimEvery = 600.00, waveFirst = 600.00}
	local SHOOTER = "nass"
	local lastOnBoss = nil

	Damage.onAfter(function(event)
		if event.target == Boss.unit("cospar") and event.source == BT_Hero() then
			lastOnBoss = event.amount
		end
	end)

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

	local function nearShooters()
		return BT_Leftovers({SHOOTER}, cospar().homeX, cospar().homeY, 1500)
	end

	local function shooters(fight)
		local found = {}
		for _, u in ipairs(fight and fight.units or {}) do
			if GetUnitTypeId(u) == FourCC(SHOOTER) and UnitAlive(u) then
				found[#found + 1] = u
			end
		end
		return found
	end

	local function checkShooters(fight, count, label)
		local list = shooters(fight)
		AT_Equal(#list, count, label .. ": tracked shooters")
		local def = cospar()
		for _, u in ipairs(list) do
			local d = BT_Distance(u, def.homeX, def.homeY)
			AT_Check(d > 650 and d < 950, label .. ": shooter " .. string.format("%.0f", d) .. " from home, expected about 800")
			local side = BossGeo.angleDiff(BossGeo.angleTo(def.homeX, def.homeY, GetUnitX(u), GetUnitY(u)), def.facing)
			AT_Check(math.abs(side - 60) < 20, label .. ": shooter " .. string.format("%.0f", side) .. " degrees off the home facing, expected 60")
			AT_Equal(BlzGetUnitMaxHP(u), BossShares.of("cospar", "assassinLife"), label .. ": shooter max HP")
		end
		return list
	end

	local function cosparFight(fn, tuning)
		BT_MechanicsFight("cospar", QUIET, tuning, fn)
	end

	local function withSpots(make, fn)
		local original = Cospar.spots
		Cospar.spots = make
		local ok, err = pcall(fn)
		Cospar.spots = original
		if not ok then
			error(err, 0)
		end
	end

	local function probeHit()
		lastOnBoss = nil
		UnitDamageTarget(BT_Hero(), Boss.unit("cospar"), 100, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(lastOnBoss ~= nil and lastOnBoss > 0, "probe hit on Cospar not seen")
		return lastOnBoss
	end

	local function lineUp(def)
		local h, boss = BT_Hero(), def.unit
		PauseUnit(boss, true)
		local bx, by = GetUnitX(boss), GetUnitY(boss)
		local dir = BossGeo.angleTo(bx, by, GetUnitX(h), GetUnitY(h))
		local sx, sy = BossGeo.polar(bx, by, 500, dir)
		local mx, my = BossGeo.polar(bx, by, 700, dir)
		return h, BT_ExtraHero("H001", sx, sy, {vulnerable = true}), BT_ExtraHero("H001", mx, my, {vulnerable = true}), dir
	end

	local function firedBy(since, gen)
		for _, e in ipairs(BT_EventsSince(since, "cospar", "shockwave_fire")) do
			if e.gen == gen then
				return true
			end
		end
		return false
	end

	AT_Test("cospar_shockwave_data", function()
		local def = cospar()
		local t = def.tuning
		AT_Equal(t.waveFirst, 14, "first Shockwave")
		AT_Equal(t.waveEvery, 13, "Shockwave cadence")
		AT_Equal(t.waveWarn, 2, "Shockwave precast")
		AT_Equal(t.waveGap, 1.5, "Shockwave gap to a volley")
		AT_Equal(t.waveLength, 800, "Shockwave length")
		AT_Equal(t.waveWidth, 125, "Shockwave half width")
		AT_Equal(t.waveShare, 0.30, "Shockwave share")
		AT_Equal(GetUnitAbilityLevel(def.unit, FourCC("ACsh")), 0, "stock Shockwave on Cospar")
	end)

	AT_Test("cospar_shockwave_cadence", function()
		cosparFight(function()
			lineUp(cospar())
			local since = #BT_Events
			BT_DamageTo("cospar", 0.90)
			local start = BT_WaitEvent(since, "cospar", "start", 1)
			AT_Check(start ~= nil, "no fight start")
			AT_Check(AT_WaitUntil(function() return #BT_EventsSince(since, "cospar", "shockwave") >= 2 end, 5, 0.05), "fewer than two Shockwaves in 5 s")
			local waves = BT_EventsSince(since, "cospar", "shockwave")
			local first, gap = waves[1].t - start.t, waves[2].t - waves[1].t
			AT_Log("INFO cospar first Shockwave " .. string.format("%.2f", first) .. " s, next " .. string.format("%.2f", gap) .. " s")
			AT_Check(math.abs(first - 0.5) < 0.2, "first Shockwave after " .. first .. " s, expected 0.5")
			AT_Check(math.abs(gap - 2.5) < 0.2, "Shockwaves " .. gap .. " s apart, expected 2.5")
		end, {waveFirst = 0.50, waveEvery = 2.50, waveWarn = 0.50})
		cosparFight(function()
			lineUp(cospar())
			local since = #BT_Events
			BT_DamageTo("cospar", 0.90)
			local wave = BT_WaitEvent(since, "cospar", "shockwave", 5)
			AT_Check(wave ~= nil, "no Shockwave around a volley")
			local volley = BT_EventsSince(since, "cospar", "charge")[1]
			AT_Check(volley ~= nil and volley.t < wave.t, "the volley did not come first")
			local after = wave.t - volley.t
			AT_Log("INFO cospar Shockwave " .. string.format("%.2f", after) .. " s after a volley")
			AT_Check(math.abs(after - 1.5) < 0.25, "Shockwave " .. after .. " s after a volley, expected 1.5")
		end, {waveFirst = 1.00, waveEvery = 30.00, waveWarn = 0.50, chargeFirst = 2.00, chargeEvery = 30.00, chargeFuse = 30.00})
	end)

	AT_Test("cospar_shockwave_telegraph_hit", function()
		cosparFight(function(def)
			local h, stay, mover, dir = lineUp(def)
			local boss = def.unit
			local marks = BossFx.live("mark")
			local since, dealt, lines = #BT_Events, #AT_Damage, #BT_Lines
			BT_DamageTo("cospar", 0.90)
			local wave = BT_WaitEvent(since, "cospar", "shockwave", 2)
			AT_Check(wave ~= nil, "no Shockwave")
			local d = wave.data
			AT_Check(d.target == h or d.target == stay or d.target == mover, "Shockwave aimed at a stranger")
			local angle = BossGeo.angleTo(d.x1, d.y1, d.x2, d.y2)
			AT_Log("INFO cospar Shockwave line at " .. string.format("%.1f", angle) .. ", heroes placed at " .. string.format("%.1f", dir))
			AT_Equal(BossFx.live("mark"), marks, "ground marks for the wave")
			AT_Equal(#BT_LinesSince(lines, "cospar", "shockwave"), 1, "Shockwave lines")
			local turn = math.abs(BossGeo.angleDiff(GetUnitFacing(boss), angle))
			AT_Log("INFO cospar faces " .. string.format("%.1f", GetUnitFacing(boss)) .. " for a wave at " .. string.format("%.1f", angle))
			AT_Check(turn < 10, "Cospar does not face the wave: " .. turn .. " degrees off")
			AT_Check(BossFx.paused(boss), "Cospar not held during the precast")
			-- Placement pushes units off exact spots, so the test puts them on the locked line by coordinates.
			for _, p in ipairs({{h, 300, 0}, {stay, 500, 0}, {mover, 700, 400}}) do
				local x, y = BossGeo.polar(d.x1, d.y1, p[2], angle)
				x, y = BossGeo.polar(x, y, p[3], angle + 90)
				SetUnitX(p[1], x)
				SetUnitY(p[1], y)
			end
			for _, u in ipairs({h, stay, mover}) do
				BT_Full(u)
			end
			local before = GetWidgetLife(stay)
			local fire = BT_WaitEvent(since, "cospar", "shockwave_fire", 2.5)
			AT_Check(fire ~= nil, "Shockwave did not fire")
			local warn = fire.t - wave.t
			AT_Log("INFO cospar Shockwave precast " .. string.format("%.2f", warn) .. " s")
			AT_Check(math.abs(warn - 2.0) < 0.15, "precast " .. warn .. " s, expected 2")
			AT_Equal(BossFx.live("mark"), marks, "telegraph left after the fire")
			local done = BT_WaitEvent(since, "cospar", "shockwave_end", 1.5)
			AT_Check(done ~= nil, "the wave did not end")
			local first = BT_EventsSince(since, "cospar", "shockwave_hit")[1]
			AT_Check(first ~= nil, "no Shockwave hit")
			local lag = first.t - wave.t
			AT_Log("INFO cospar Shockwave first hit " .. string.format("%.2f", lag) .. " s after the telegraph")
			AT_Check(lag > 1.95 and lag < 2.8, "first hit " .. lag .. " s after the telegraph")
			AT_Equal(#BT_DealtTo(dealt, h, boss), 1, "hits on the hero in front")
			AT_Equal(#BT_DealtTo(dealt, stay, boss), 1, "hits on the hero who stayed on the line")
			AT_Equal(#BT_DealtTo(dealt, mover, boss), 0, "hits on the hero who stepped off")
			AT_Check(GetWidgetLife(mover) >= BlzGetUnitMaxHP(mover) - 1, "the hero who stepped off lost life")
			BT_CheckShare(BT_LostShare(stay, before), 0.30, "Shockwave on the line")
			AT_Equal(done.data.count, 2, "heroes hit by the wave")
			AT_Check(not BossFx.paused(boss), "Cospar still held after the wave")
		end, {waveFirst = 0.50, waveEvery = 30.00})
	end)

	AT_Test("cospar_shockwave_reset_clears", function()
		local tuning = {waveFirst = 0.50, waveEvery = 30.00, waveWarn = 30.00}
		cosparFight(function(def)
			local boss = def.unit
			local fx = BT_LiveFx()
			local since = #BT_Events
			BT_DamageTo("cospar", 0.90)
			AT_Check(BT_WaitEvent(since, "cospar", "shockwave", 2) ~= nil, "no Shockwave")
			AT_Check(BossFx.paused(boss), "no hold before the reset")
			local gen = def.fight.gen
			BT_AwaitLeashReset("cospar")
			AT_Wait(0.5)
			AT_Equal(BossFx.live("mark"), fx.mark, "telegraph left after reset")
			AT_Equal(BossFx.live("hold"), fx.hold, "holds left after reset")
			AT_Check(not BossFx.paused(boss), "Cospar held after reset")
			AT_Check(not firedBy(since, gen), "the reset fight fired its Shockwave")
		end, tuning)
		cosparFight(function(def)
			local fx = BT_LiveFx()
			local since = #BT_Events
			BT_DamageTo("cospar", 0.90)
			AT_Check(BT_WaitEvent(since, "cospar", "shockwave", 2) ~= nil, "no Shockwave before the kill")
			local gen = def.fight.gen
			BT_Kill("cospar")
			AT_Wait(0.5)
			AT_Equal(BossFx.live("mark"), fx.mark, "telegraph left after death")
			AT_Equal(BossFx.live("hold"), fx.hold, "holds left after death")
			AT_Check(not firedBy(since, gen), "the dead fight fired its Shockwave")
			Boss.respawn("cospar")
			AT_Wait(0.5)
		end, tuning)
	end)

	AT_Test("cospar_charges_volley", function()
		cosparFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			local bx, by = GetUnitX(boss), GetUnitY(boss)
			local hx, hy = GetUnitX(h), GetUnitY(h)
			local dir = BossGeo.angleTo(bx, by, hx, hy)
			local inX, inY = BossGeo.polar(hx, hy, 270, dir)
			local emptyX, emptyY = BossGeo.polar(bx, by, 600, dir + 180)
			local ox, oy = BossGeo.polar(hx, hy, 500, dir + 90)
			local other = BT_ExtraHero("H001", ox, oy, {vulnerable = true})
			local asked = nil
			withSpots(function(_, count)
				asked = count
				return {{x = inX, y = inY}, {x = emptyX, y = emptyY}}
			end, function()
				local since, dealt = #BT_Events, #AT_Damage
				BT_DamageTo("cospar", 0.90)
				AT_Check(BT_WaitEvent(since, "cospar", "charge", 2) ~= nil, "no volley")
				AT_Wait(0.05)
				local charges = BT_EventsSince(since, "cospar", "charge")
				AT_Equal(asked, 2, "charges asked for two heroes")
				AT_Equal(#charges, 2, "charges placed")
				BT_Full(h)
				BT_Full(other)
				local before, otherBefore = GetWidgetLife(h), GetWidgetLife(other)
				AT_Check(AT_WaitUntil(function() return #BT_EventsSince(since, "cospar", "charge_blast") >= 2 end, 3, 0.05), "charges did not blow")
				local blasts = BT_EventsSince(since, "cospar", "charge_blast")
				local fuse = blasts[1].t - charges[1].t
				AT_Log("INFO cospar charge fuse " .. string.format("%.2f", fuse) .. " s")
				AT_Check(math.abs(fuse - 2) < 0.3, "fuse " .. fuse .. " s, expected 2")
				AT_Wait(0.1)
				BT_CheckShare(BT_LostShare(h, before), 0.45, "hero inside a circle")
				local hits = BT_DealtTo(dealt, h, boss)
				AT_Equal(#hits, 1, "blast hits on the hero inside")
				AT_Check(math.abs(hits[1].amount * Boss.LANDED - 0.45 * BlzGetUnitMaxHP(h)) < 1, "dealt " .. hits[1].amount .. " for 45 % of " .. BlzGetUnitMaxHP(h))
				AT_Equal(#BT_DealtTo(dealt, other), 0, "hits on the hero outside")
				AT_Check(GetWidgetLife(other) >= otherBefore - 1, "the hero outside lost life")
				AT_Equal(#BT_EventsSince(since, "cospar", "cospar_dazed"), 0, "boss dazed by a far charge")
				AT_Equal(#def.fight.charges, 0, "charges left after the blasts")
			end)
		end, {chargeFirst = 0.50, chargeEvery = 30.00, chargeFuse = 2.00})
	end)

	AT_Test("cospar_charge_defuse", function()
		cosparFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			local bx, by = GetUnitX(boss), GetUnitY(boss)
			local dir = BossGeo.angleTo(bx, by, GetUnitX(h), GetUnitY(h))
			local emptyX, emptyY = BossGeo.polar(bx, by, 600, dir + 180)
			withSpots(function()
				return {{x = GetUnitX(h), y = GetUnitY(h)}, {x = emptyX, y = emptyY}}
			end, function()
				local since, dealt = #BT_Events, #AT_Damage
				BT_DamageTo("cospar", 0.90)
				local first = BT_WaitEvent(since, "cospar", "charge", 2)
				AT_Check(first ~= nil, "no volley")
				local defused = BT_WaitEvent(since, "cospar", "charge_defused", 2.5)
				AT_Check(defused ~= nil, "charge under the hero not defused")
				AT_Check(defused.data.charge == first.data.charge, "the wrong charge was defused")
				local took = defused.t - first.t
				AT_Log("INFO cospar defuse took " .. string.format("%.2f", took) .. " s")
				AT_Check(math.abs(took - 1.5) < 0.25, "defused after " .. took .. " s, expected 1.5")
				local blast = BT_WaitEvent(since, "cospar", "charge_blast", 2)
				AT_Check(blast ~= nil and blast.data.count == 0, "the empty charge did not blow alone")
				AT_Equal(#BT_EventsSince(since, "cospar", "charge_blast"), 1, "blasts")
				AT_Equal(#BT_DealtTo(dealt, h, boss), 0, "blast hits on the hero")
			end)
		end, {chargeFirst = 0.50, chargeEvery = 30.00, chargeFuse = 3.00})
	end)

	AT_Test("cospar_charge_dazes_boss", function()
		cosparFight(function(def)
			local boss = def.unit
			withSpots(function(fight)
				local b = fight.def.unit
				local x, y = BossGeo.polar(GetUnitX(b), GetUnitY(b), 900, 0)
				return {{x = GetUnitX(b), y = GetUnitY(b)}, {x = x, y = y}}
			end, function()
				PauseUnit(boss, true)
				local since = #BT_Events
				BT_DamageTo("cospar", 0.90)
				local base = probeHit()
				AT_Check(BT_WaitEvent(since, "cospar", "charge", 2) ~= nil, "no volley")
				local lifeBefore = GetWidgetLife(boss)
				local dazed = BT_WaitEvent(since, "cospar", "cospar_dazed", 2.5)
				AT_Check(dazed ~= nil, "boss not dazed by a charge under it")
				local drop = lifeBefore - GetWidgetLife(boss)
				local expected = BossShares.of("cospar", "chargeBoss")
				AT_Log("INFO cospar charge took " .. string.format("%.0f", drop) .. " of " .. expected .. " boss life")
				AT_Check(math.abs(drop - expected) < 0.005 * BlzGetUnitMaxHP(boss), "boss lost " .. drop .. ", expected " .. expected)
				AT_Check(BossFx.paused(boss), "boss not held")
				AT_Log("INFO cospar dazed: IsUnitPaused " .. tostring(IsUnitPaused(boss)))
				AT_Check(math.abs(BossFx.taken(boss) - 1.25) < 0.001, "damage taken multiplier " .. BossFx.taken(boss))
				local exposed = probeHit()
				AT_Log("INFO cospar exposed hit " .. string.format("%.1f", exposed) .. " vs " .. string.format("%.1f", base))
				AT_Check(math.abs(exposed / base - 1.25) < 0.03, "exposed hit x" .. exposed / base .. ", expected 1.25")
				AT_Wait(1.5 + 0.3)
				AT_Check(not BossFx.paused(boss), "boss still held after the daze")
				AT_Wait(1.0)
				AT_Equal(BossFx.taken(boss), 1.00, "damage taken after Exposed")
				AT_Check(math.abs(probeHit() / base - 1) < 0.03, "hit after Exposed is not back to normal")
			end)
		end, {chargeFirst = 1.00, chargeEvery = 30.00, chargeFuse = 1.50, defuseRadius = 0.00, dazeTime = 1.50, exposeTime = 2.50})
	end)

	AT_Test("cospar_ambush_phases", function()
		cosparFight(function(def)
			local h = BT_Hero()
			local since = #BT_Events
			local before = nearShooters()
			local lines = #BT_Lines
			BT_DamageTo("cospar", 0.61)
			AT_Wait(0.5)
			AT_Equal(def.state, Boss.ACTIVE, "state after damage")
			AT_Equal(phasesSince(since), 0, "phases above 60 %")
			AT_Equal(nearShooters(), before, "shooters above 60 %")
			BT_DamageTo("cospar", 0.59)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "cospar", "phase:ambush1"), 1, "phase events at 60 %")
			AT_Equal(#BT_EventsSince(since, "cospar", "ambush"), 1, "ambush events at 60 %")
			local cry = BT_LinesSince(lines, "cospar", "phase:ambush1")[1]
			AT_Check(cry ~= nil and cry.tag ~= nil and cry.text == def.lines.phases.ambush1, "no war cry line over Cospar at 60 %")
			local list = checkShooters(def.fight, 2, "at 60 %")
			AT_Equal(BlzGetUnitMaxHP(list[1]), 600, "shooter max HP for one player")
			AT_Equal(nearShooters(), before + 2, "shooters near home at 60 %")

			local aim = BT_WaitEvent(since, "cospar", "aim", 2)
			AT_Check(aim ~= nil, "no aim")
			AT_Equal(aim.data.target, h, "aim target with one hero")
			BT_Full(h)
			local lifeBefore, dealt, hitsFrom = GetWidgetLife(h), #AT_Damage, #BT_Events
			local hit = BT_WaitEvent(since, "cospar", "aim_hit", 2, function(e) return e.data.aim == aim.data.aim end)
			AT_Check(hit ~= nil, "aim " .. aim.data.aim .. " did not shoot")
			AT_Wait(0.05)
			local shots = #BT_EventsSince(hitsFrom, "cospar", "aim_hit")
			BT_CheckShare(BT_LostShare(h, lifeBefore) / math.max(shots, 1), 0.40, "aimed bolt")
			local bolts = BT_DealtTo(dealt, h, aim.data.shooter)
			AT_Check(#bolts >= 1, "no bolt from the shooter")
			AT_Check(math.abs(bolts[1].amount * Boss.LANDED - 0.40 * BlzGetUnitMaxHP(h)) < 1, "bolt dealt " .. bolts[1].amount)

			BT_GuardAll[h] = true
			def.tuning.aimTime = 2.00
			local flinchFrom = #BT_Events
			local second = BT_WaitEvent(flinchFrom, "cospar", "aim", 2.5)
			AT_Check(second ~= nil, "no second aim")
			local shooter = second.data.shooter
			UnitDamageTarget(h, shooter, BlzGetUnitMaxHP(shooter) * 0.60, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			local broken = BT_WaitEvent(flinchFrom, "cospar", "aim_broken", 0.5, function(e) return e.data.aim == second.data.aim end)
			AT_Check(broken ~= nil, "a heavy hit did not break the aim")
			local current = def.fight.aims[shooter]
			AT_Check(current == nil or current.id ~= second.data.aim, "the broken aim is still held")
			AT_Wait(2.3)
			for _, e in ipairs(BT_EventsSince(flinchFrom, "cospar", "aim_hit")) do
				AT_Check(e.data.aim ~= second.data.aim, "the broken aim still shot")
			end
			BT_GuardAll[h] = nil

			BT_DamageTo("cospar", 0.29)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "cospar", "phase:ambush2"), 1, "phase events at 30 %")
			AT_Equal(#BT_EventsSince(since, "cospar", "ambush"), 2, "ambush events at 30 %")
			checkShooters(def.fight, 4, "at 30 %")
			AT_Check(def.fight.late == true, "late cadence not switched on at 30 %")
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("cospar", 0.20)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 2, "phases after a heal and more damage")
		end, {aimEvery = 1.00, aimTime = 1.00})
	end)

	AT_Test("cospar_reset_clears_all", function()
		cosparFight(function(def)
			local boss = def.unit
			local calls = 0
			withSpots(function(fight)
				calls = calls + 1
				local b = fight.def.unit
				local fx, fy = BossGeo.polar(def.homeX, def.homeY, 700, def.facing + 180)
				if calls == 1 then
					return {{x = GetUnitX(b), y = GetUnitY(b)}, {x = fx, y = fy}}
				end
				return {{x = fx, y = fy}}
			end, function()
				local fx = BT_LiveFx()
				local since = #BT_Events
				-- Held on the first charge's spot: walking at the hero he could leave it before the fuse.
				PauseUnit(boss, true)
				BT_DamageTo("cospar", 0.59)
				AT_Check(BT_WaitEvent(since, "cospar", "cospar_dazed", 3) ~= nil, "boss not dazed")
				PauseUnit(boss, false)
				def.tuning.chargeFuse = 30.00
				local dazedAt = #BT_Events
				AT_Check(BT_WaitEvent(dazedAt, "cospar", "charge", 2.5) ~= nil, "no charge after the daze")
				AT_Check(BT_WaitEvent(since, "cospar", "aim", 2) ~= nil, "no aim")
				AT_Check(#def.fight.charges > 0 and BossFx.paused(boss) and BossFx.taken(boss) > 1, "charge, hold and Exposed not all live before the reset")
				AT_Check(BossFx.live("lightning") > fx.lightning and BossFx.live("mark") > fx.mark, "no beam or circle before the reset")
				local gen = def.fight.gen
				BT_AwaitLeashReset("cospar")
				local resetAt = #BT_Events
				AT_Wait(0.5)
				for kind, n in pairs(fx) do
					AT_Equal(BossFx.live(kind), n, kind .. " left after reset")
				end
				AT_Check(not BossFx.paused(boss), "boss held after reset")
				AT_Equal(BossFx.taken(boss), 1.00, "damage taken after reset")
				AT_Equal(nearShooters(), 0, "shooters near home after reset")
				AT_Wait(1.0)
				for _, e in ipairs(BT_EventsSince(resetAt, "cospar")) do
					AT_Check(e.gen ~= gen, "the reset fight still emits " .. e.what)
				end
				IssuePointOrder(boss, "move", def.homeX + 300, def.homeY)
				AT_Wait(1.0)
				local moved = BT_Distance(boss, def.homeX, def.homeY)
				AT_Log("INFO cospar after reset: IsUnitPaused " .. tostring(IsUnitPaused(boss)) .. ", moved " .. string.format("%.0f", moved))
				SetUnitPosition(boss, def.homeX, def.homeY)
				IssueImmediateOrder(boss, "stop")
				AT_Check(moved > 50, "boss cannot move after reset")
			end)
		end, {chargeFirst = 0.50, chargeEvery = 1.50, chargeFuse = 1.00, defuseRadius = 0.00, dazeTime = 30.00, exposeTime = 30.00, aimEvery = 1.00, aimTime = 30.00})
	end)

	AT_Test("cospar_respawn_timer", function()
		BT_TimedRespawn("cospar")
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
			checkShooters(def.fight, 2, "timed respawn")
		end)
	end)
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local SILENCE_BUFF = FourCC("BNsi")
	local QUIET = {linkFirst = 600.00, wailFirst = 600.00, mirrorEvery = 600.00}
	local lastOnBoss = nil

	Damage.onAfter(function(event)
		if event.target == Boss.unit("askara") and event.source == BT_Hero() then
			lastOnBoss = event.amount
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

	local function askaraFight(fn, tuning)
		BT_MechanicsFight("askara", QUIET, tuning, fn)
	end

	-- Boss life goes back to 45 % after each strike, so no strike crosses a phase.
	local function strike(amount)
		local boss = Boss.unit("askara")
		lastOnBoss = nil
		UnitDamageTarget(BT_Hero(), boss, amount, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		SetWidgetLife(boss, GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.45)
		AT_Check(lastOnBoss ~= nil, "strike on Askara not seen")
		return lastOnBoss
	end

	local function reflected(index)
		local list = {}
		for _, d in ipairs(BT_DealtTo(index, BT_Hero(), Boss.unit("askara"))) do
			if d.kind == Damage.ELEMENTAL then
				list[#list + 1] = d.amount * Boss.LANDED
			end
		end
		return list
	end

	local function pairHeroes()
		local boss = askara().unit
		local x, y = GetUnitX(boss), GetUnitY(boss)
		return BT_ExtraHero("H001", x - 200, y + 150, {vulnerable = true}), BT_ExtraHero("H001", x - 200, y - 150, {vulnerable = true})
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

	AT_Test("askara_soul_link_snap", function()
		askaraFight(function(def)
			local h = BT_Hero()
			local e1, e2 = pairHeroes()
			local since = #BT_Events
			BT_DamageTo("askara", 0.90)
			AT_Check(AT_WaitUntil(function() return def.fight ~= nil and def.fight.target ~= nil end, 2.4, 0.1), "boss attacked nobody")
			local link = BT_WaitEvent(since, "askara", "link", 3)
			AT_Check(link ~= nil, "no soul link")
			local a, b, target = link.data.a, link.data.b, link.data.target
			AT_Check(a ~= nil and b ~= nil and a ~= b, "link is not a pair")
			AT_Check(a ~= target and b ~= target, "the boss's target was linked while a pair without it existed")
			for _, u in ipairs({a, b}) do
				AT_Check(u == h or u == e1 or u == e2, "linked a unit that is not a test hero")
			end
			AT_Equal(#BT_EventsSince(since, "askara", "link"), 1, "pairs for three heroes")
			BT_Full(a)
			BT_Full(b)
			local beforeA, beforeB = GetWidgetLife(a), GetWidgetLife(b)
			SetUnitPosition(a, GetUnitX(b) + 800, GetUnitY(b))
			AT_Check(BT_WaitEvent(since, "askara", "link_snap", 0.6) ~= nil, "stretched chain did not snap")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(a, beforeA), 0.10, "snap, moved hero")
			BT_CheckShare(BT_LostShare(b, beforeB), 0.10, "snap, other hero")
			AT_Wait(3.5)
			AT_Equal(#BT_EventsSince(since, "askara", "torment"), 0, "torments after a snap")
		end, {linkFirst = 2.50, linkTime = 3.00})
	end)

	AT_Test("askara_soul_link_torment", function()
		askaraFight(function(def)
			local boss = def.unit
			pairHeroes()
			local since = #BT_Events
			BT_DamageTo("askara", 0.90)
			local link = BT_WaitEvent(since, "askara", "link", 3.5)
			AT_Check(link ~= nil, "no soul link")
			local a, b = link.data.a, link.data.b
			BT_Full(a)
			BT_Full(b)
			local beforeA, beforeB, bossBefore = GetWidgetLife(a), GetWidgetLife(b), GetWidgetLife(boss)
			local torment = BT_WaitEvent(since, "askara", "torment", 2)
			AT_Check(torment ~= nil, "linked heroes that stayed together got no torment")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(a, beforeA), 0.45, "torment, first hero")
			BT_CheckShare(BT_LostShare(b, beforeB), 0.45, "torment, second hero")
			local expected = 2 * BossShares.of("askara", "tormentHeal")
			local grew = GetWidgetLife(boss) - bossBefore
			AT_Log("INFO askara torment healed " .. string.format("%.0f", grew) .. " of " .. expected)
			AT_Check(math.abs(grew - expected) < 0.005 * BlzGetUnitMaxHP(boss), "boss grew " .. grew .. ", expected " .. expected)
		end, {linkFirst = 2.50, linkTime = 1.00})
	end)

	AT_Test("askara_solo_anchor", function()
		askaraFight(function(def)
			local h = BT_Hero()
			local beams = BossFx.live("lightning")
			local since = #BT_Events
			BT_DamageTo("askara", 0.90)
			local link = BT_WaitEvent(since, "askara", "link", 2)
			AT_Check(link ~= nil, "no soul link")
			AT_Check(link.data.anchor == true and link.data.a == h, "a lone hero is not chained to an anchor")
			AT_Equal(BossFx.live("lightning"), beams + 1, "anchor chains")
			BT_Full(h)
			local before = GetWidgetLife(h)
			local away = BossGeo.angleTo(link.data.x, link.data.y, GetUnitX(h), GetUnitY(h))
			SetUnitPosition(h, BossGeo.polar(link.data.x, link.data.y, 800, away))
			AT_Check(BT_WaitEvent(since, "askara", "link_snap", 0.6) ~= nil, "moving away from the anchor did not snap the chain")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(h, before), 0.10, "anchor snap")
			AT_Equal(BossFx.live("lightning"), beams, "chains after the snap")
		end, {linkFirst = 1.00, linkTime = 5.00})
	end)

	AT_Test("askara_wail", function()
		askaraFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local dir = BossGeo.angleTo(GetUnitX(h), GetUnitY(h), GetUnitX(boss), GetUnitY(boss))
			local fx, fy = BossGeo.polar(GetUnitX(boss), GetUnitY(boss), 800, dir)
			local far = BT_ExtraHero("H001", fx, fy, {vulnerable = true})
			BT_Full(h)
			BT_Full(far)
			local before, farBefore, dealt = GetWidgetLife(h), GetWidgetLife(far), #AT_Damage
			local since = #BT_Events
			BT_DamageTo("askara", 0.90)
			AT_Check(BT_WaitEvent(since, "askara", "wail", 1.5) ~= nil, "no wail")
			local hit = BT_WaitEvent(since, "askara", "wail_hit", 1.5)
			AT_Check(hit ~= nil, "the wail hit nobody")
			AT_Equal(hit.data.count, 1, "heroes hit by the wail")
			AT_Equal(hit.data.heroes[1], h, "hero hit by the wail")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(h, before), 0.20, "wail")
			AT_Equal(#BT_DealtTo(dealt, far), 0, "hits on the hero at 800")
			AT_Check(GetWidgetLife(far) >= farBefore - 1, "the hero at 800 lost life")
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(h, SILENCE_BUFF) > 0 end, 1.0, 0.05), "silence did not land on the hero")
			local landed = AT_Now()
			AT_Wait(2.3)
			AT_Check(GetUnitAbilityLevel(h, SILENCE_BUFF) > 0, "silence gone before 3 s")
			AT_Equal(GetUnitAbilityLevel(far, SILENCE_BUFF), 0, "silence on the hero at 800")
			AT_WaitUntil(function() return GetUnitAbilityLevel(h, SILENCE_BUFF) == 0 end, 1.5, 0.05)
			local lasted = AT_Now() - landed
			AT_Log("INFO askara wail silence lasted " .. string.format("%.1f", lasted) .. " s")
			AT_Check(lasted < 3.8, "silence still on after 4 s")
		end, {wailFirst = 0.50, wailCast = 1.00})
	end)

	AT_Test("askara_mirror", function()
		askaraFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local maxHp = BlzGetUnitMaxHP(h)
			local since = #BT_Events
			BT_DamageTo("askara", 0.45)
			AT_Check(BT_WaitEvent(since, "askara", "mirror_warn", 2) ~= nil, "no mirror warning")
			AT_Check(Askara.tinted(boss), "boss not tinted during the warning")
			local index = #AT_Damage
			strike(1000)
			AT_Equal(#reflected(index), 0, "reflects during the warning")
			AT_Check(BT_WaitEvent(since, "askara", "mirror", 1) ~= nil, "no mirror")
			BT_Full(h)
			index = #AT_Damage
			local small = strike(40)
			local back = reflected(index)
			AT_Equal(#back, 1, "reflects of a small hit")
			AT_Check(math.abs(back[1] - 0.5 * small) < 0.05, "small hit " .. small .. " reflected " .. back[1])
			local total = back[1]
			for i = 1, 3 do
				index = #AT_Damage
				strike(2000)
				back = reflected(index)
				AT_Equal(#back, 1, "reflects of big hit " .. i)
				AT_Check(back[1] <= 0.12 * maxHp + 0.05, "big hit " .. i .. " reflected " .. back[1] .. ", cap " .. 0.12 * maxHp)
				total = total + back[1]
				BT_Full(h)
			end
			AT_Check(math.abs(total - 0.30 * maxHp) < 0.1, "a mirror reflected " .. total .. " in all, expected " .. 0.30 * maxHp)
			index = #AT_Damage
			strike(2000)
			AT_Equal(#reflected(index), 0, "reflects past 30 % of max HP")
			AT_Check(BT_WaitEvent(since, "askara", "mirror_end", 3.5) ~= nil, "mirror did not end")
			AT_Check(not Askara.tinted(boss), "boss tinted after the mirror")
			index = #AT_Damage
			strike(1000)
			AT_Equal(#reflected(index), 0, "reflects after the mirror")
		end, {mirrorEvery = 1.00, mirrorWarn = 0.50, mirrorTime = 3.00})
	end)

	AT_Test("askara_phases", function()
		askaraFight(function(def)
			local since = #BT_Events
			local warlocks = BT_Leftovers({"nerw"}, def.homeX, def.homeY, 1500)
			BT_DamageTo("askara", 0.70)
			AT_Wait(0.5)
			AT_Equal(def.state, Boss.ACTIVE, "state after damage")
			AT_Equal(phasesSince(since), 0, "phases above 50 %")
			BT_DamageTo("askara", 0.50)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "askara", "phase:mirror"), 1, "phase events at 50 %")
			AT_Equal(BT_Leftovers({"nerw"}, def.homeX, def.homeY, 1500), warlocks, "warlock adds")
			AT_Equal(#def.fight.units, 0, "units spawned by the fight")
			BT_DamageTo("askara", 0.19)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "askara", "phase:torment"), 1, "phase events at 20 %")
			AT_Check(def.fight.late == true, "late cadence not switched on at 20 %")
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("askara", 0.10)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 2, "phases after a heal and more damage")
		end)
	end)

	AT_Test("askara_reset_clears_all", function()
		askaraFight(function(def)
			local boss = def.unit
			local fx = BT_LiveFx()
			local since = #BT_Events
			BT_DamageTo("askara", 0.45)
			AT_Check(BT_WaitEvent(since, "askara", "link", 2) ~= nil, "no soul link")
			AT_Check(BT_WaitEvent(since, "askara", "mirror", 2) ~= nil, "no mirror")
			AT_Check(Askara.tinted(boss), "boss not tinted in the mirror")
			AT_Check(BossFx.live("lightning") > fx.lightning, "no chain before the reset")
			BT_AwaitLeashReset("askara")
			AT_Wait(0.5)
			for kind, n in pairs(fx) do
				AT_Equal(BossFx.live(kind), n, kind .. " left after reset")
			end
			AT_Check(not Askara.tinted(boss), "boss still tinted after reset")
			AT_Log("INFO askara tint fields after reset " .. BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_RED) .. "/" .. BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_GREEN) .. "/" .. BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_BLUE) .. "/" .. BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_ALPHA))
			AT_Check(def.fight == nil, "fight still set after reset")
			BT_Enter("askara")
			local index = #AT_Damage
			strike(1000)
			AT_Wait(0.2)
			AT_Equal(#reflected(index), 0, "reflects after reset")
		end, {linkFirst = 1.00, linkTime = 60.00, linkBreak = 100000.00, mirrorEvery = 1.00, mirrorWarn = 0.20, mirrorTime = 60.00})
	end)

	AT_Test("askara_respawn_timer", function()
		BT_TimedRespawn("askara")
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
			AT_Equal(#BT_EventsSince(since, "askara", "phase:mirror"), 1, "mirror phase of the timed respawn")
		end)
	end)
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local WOLF = "nwwd"
	local QUIET = {huntFirst = 600.00, breathFirst = 600.00}
	local lastOnBoss = nil

	Damage.onAfter(function(event)
		if event.target == Boss.unit("cronk") and event.source == BT_Hero() then
			lastOnBoss = event.amount
		end
	end)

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
			AT_Equal(BlzGetUnitMaxHP(u), BossShares.amount(1800 / 17600, BlzGetUnitMaxHP(cronk().unit)), label .. ": wolf max HP (1800 for one player)")
			AT_Equal(BlzGetUnitMaxHP(u), 1800, label .. ": wolf max HP for one player")
			AT_Equal(BlzGetUnitBaseDamage(u, 0), 70, label .. ": wolf base damage")
			AT_Check(not IsUnitType(u, UNIT_TYPE_SUMMONED), label .. ": wolf is summoned")
			AT_Check(BT_Distance(u, GetUnitX(cronk().unit), GetUnitY(cronk().unit)) < 600, label .. ": wolf spawned away from the boss")
		end
		return wolves
	end

	local function cronkFight(fn, tuning)
		BT_MechanicsFight("cronk", QUIET, tuning, fn)
	end

	local function probeHit()
		lastOnBoss = nil
		UnitDamageTarget(BT_Hero(), Boss.unit("cronk"), 100, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(lastOnBoss ~= nil and lastOnBoss > 0, "probe hit on Cronk not seen")
		return lastOnBoss
	end

	local function walkable(x, y)
		return not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
	end

	-- A direction from the boss, away from the test hero, open for `distance` so the leap is not cut short by terrain.
	local function openAngle(bx, by, distance)
		local h = BT_Hero()
		local away = BossGeo.angleTo(GetUnitX(h), GetUnitY(h), bx, by)
		for _, offset in ipairs({0, 40, -40, 80, -80, 120, -120}) do
			local angle = away + offset
			local ex, ey = BossGeo.polar(bx, by, distance, angle)
			local rx, ry = BossGeo.reach(bx, by, ex, ey, 25.00, function(x, y) return not walkable(x, y) end)
			if BossGeo.dist(rx, ry, ex, ey) < 1 then
				return angle
			end
		end
		AT_Log("INFO cronk: no open line of " .. distance .. " away from the hero, using straight away")
		return away
	end

	local function sidestep(lock, distance)
		local along = BossGeo.angleTo(lock.x1, lock.y1, lock.x2, lock.y2)
		for _, side in ipairs({90, -90}) do
			local x, y = BossGeo.polar(lock.x2, lock.y2, distance, along + side)
			if walkable(x, y) then
				return x, y
			end
		end
		return BossGeo.polar(lock.x2, lock.y2, distance, along + 90)
	end

	local function has(list, u)
		for _, v in ipairs(list or {}) do
			if v == u then
				return true
			end
		end
		return false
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
			local beams = BossFx.live("lightning")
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
			AT_Equal(BossFx.live("lightning"), beams + 1, "pack chains at 66 %")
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
			AT_Equal(BossFx.live("lightning"), beams + 2, "pack chains at 33 %")
			AT_Check(not def.fight.late, "frenzy before 20 %")
			BT_DamageTo("cronk", 0.10)
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "cronk", "phase:frenzy"), 1, "phase events at 20 %")
			AT_Check(def.fight.late == true, "hunt cadence not switched at 20 %")
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("cronk", 0.20)
			AT_Wait(0.5)
			AT_Equal(phasesSince(since), 3, "phases after more damage and a heal")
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
			BT_AwaitLeashReset("cronk")
			AT_Wait(0.5)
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

	AT_Test("cronk_hunt_prey_and_miss", function()
		cronkFight(function(def)
			local boss = def.unit
			PauseUnit(boss, true)
			local bx, by = GetUnitX(boss), GetUnitY(boss)
			local px, py = BossGeo.polar(bx, by, 900, openAngle(bx, by, 900))
			local prey = BT_ExtraHero("H001", px, py, {vulnerable = true})
			local since, dealt, lines, marks = #BT_Events, #AT_Damage, #BT_Lines, BossFx.live("mark")
			BT_DamageTo("cronk", 0.90)
			local base = probeHit()
			local hunt = BT_WaitEvent(since, "cronk", "hunt", 2)
			AT_Check(hunt ~= nil, "no hunt")
			AT_Equal(hunt.data.prey, prey, "prey (the hero at 900, not the one at 300)")
			AT_Equal(#BT_LinesSince(lines, "cronk", "hunt"), 1, "hunt lines")
			AT_Equal(BossFx.live("mark"), marks, "ground marks for the hunt")
			local lock = BT_WaitEvent(since, "cronk", "hunt_lock", 2.5)
			AT_Check(lock ~= nil, "no lock")
			AT_Log("INFO cronk locked line " .. string.format("%.0f", BossGeo.dist(lock.data.x1, lock.data.y1, lock.data.x2, lock.data.y2)) .. " long, prey " .. string.format("%.0f", BT_Distance(prey, lock.data.x2, lock.data.y2)) .. " from its end")
			SetUnitPosition(prey, sidestep(lock.data, 400))
			local miss = BT_WaitEvent(since, "cronk", "hunt_miss", 2.5)
			AT_Check(miss ~= nil, "a sidestepped leap was not a miss")
			AT_Equal(#BT_EventsSince(since, "cronk", "hunt_hit"), 0, "hunt hits")
			AT_Equal(#BT_DealtTo(dealt, prey, boss) + #BT_DealtTo(dealt, BT_Hero(), boss), 0, "leap damage on heroes")
			AT_Check(BT_Distance(boss, lock.data.x2, lock.data.y2) < 60, "boss did not land at the locked end: " .. string.format("%.0f", BT_Distance(boss, lock.data.x2, lock.data.y2)))
			AT_Check(not Cronk.pathingOff(boss), "pathing still off after landing")
			AT_Check(BossFx.paused(boss), "winded boss not rooted")
			AT_Check(math.abs(BossFx.taken(boss) - 1.25) < 0.001, "damage taken multiplier " .. BossFx.taken(boss))
			local winded = probeHit()
			AT_Log("INFO cronk winded hit " .. string.format("%.1f", winded) .. " vs " .. string.format("%.1f", base))
			AT_Check(math.abs(winded / base - 1.25) < 0.03, "winded hit x" .. winded / base .. ", expected 1.25")
			AT_Wait(1.5 + 0.3)
			AT_Check(not BossFx.paused(boss), "boss still rooted after windedTime")
			AT_Wait(1.5)
			AT_Equal(BossFx.taken(boss), 1.00, "damage taken after Winded")
		end, {huntFirst = 0.50, huntEvery = 60.00, huntTrack = 1.00, windedTime = 1.50, windedFor = 3.00})
	end)

	AT_Test("cronk_hunt_hit", function()
		cronkFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			local bx, by = GetUnitX(boss), GetUnitY(boss)
			local px, py = BossGeo.polar(bx, by, 700, openAngle(bx, by, 700))
			local prey = BT_ExtraHero("H001", px, py, {vulnerable = true})
			local speed = GetUnitMoveSpeed(prey)
			BT_Full(prey)
			local before, dealt = GetWidgetLife(prey), #AT_Damage
			local since = #BT_Events
			BT_DamageTo("cronk", 0.90)
			local lock = BT_WaitEvent(since, "cronk", "hunt_lock", 3)
			AT_Check(lock ~= nil and lock.data.prey == prey, "the far hero was not locked")
			local hit = BT_WaitEvent(since, "cronk", "hunt_hit", 2.5)
			AT_Check(hit ~= nil, "a prey that stayed was not hit")
			AT_Check(has(hit.data.land, prey), "prey not in the landing hits")
			AT_Check(not has(hit.data.land, h) and not has(hit.data.path, h), "the hero beside the boss was hit")
			AT_Equal(#BT_EventsSince(since, "cronk", "hunt_miss"), 0, "misses")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(prey, before), 0.50, "landing")
			AT_Equal(#BT_DealtTo(dealt, prey, boss), 1, "hits on the prey (landing only, not the path too)")
			local slowed = GetUnitMoveSpeed(prey)
			AT_Log("INFO cronk slow " .. string.format("%.0f", slowed) .. " of " .. string.format("%.0f", speed))
			AT_Check(BossFx.slowed(prey) and math.abs(slowed - speed * 0.60) < 1, "prey move speed " .. slowed .. ", expected " .. speed * 0.60)
			AT_Check(not BossFx.paused(boss), "a hit leaves him rooted")
			AT_Wait(1.5 + 0.3)
			AT_Check(not BossFx.slowed(prey), "slow still on after slowFor")
			AT_Equal(GetUnitMoveSpeed(prey), speed, "prey move speed after the slow")
		end, {huntFirst = 0.50, huntEvery = 60.00, huntTrack = 1.00, slowFor = 1.50})
	end)

	AT_Test("cronk_breath_cone", function()
		cronkFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			local since, dealt = #BT_Events, #AT_Damage
			BT_DamageTo("cronk", 0.90)
			local breath = BT_WaitEvent(since, "cronk", "breath", 2)
			AT_Check(breath ~= nil, "no breath")
			AT_Check(#BT_LinesSince(0, "cronk", "breath") > 0, "no breath line")
			local x, y, facing = breath.data.x, breath.data.y, breath.data.facing
			local fx, fy = BossGeo.polar(x, y, 250, facing)
			local bx, by = BossGeo.polar(x, y, 250, facing + 180)
			local front = BT_ExtraHero("H001", fx, fy, {vulnerable = true})
			local back = BT_ExtraHero("H001", bx, by, {vulnerable = true})
			SetUnitPosition(h, BossGeo.polar(x, y, 700, facing + 180))
			BT_Full(front)
			BT_Full(back)
			local before, backBefore = GetWidgetLife(front), GetWidgetLife(back)
			local hit = BT_WaitEvent(since, "cronk", "breath_hit", 1.5)
			AT_Check(hit ~= nil, "the breath hit nobody")
			AT_Log("INFO cronk breath after " .. string.format("%.2f", hit.t - breath.t) .. " s")
			AT_Check(math.abs(hit.t - breath.t - 1.0) < 0.2, "breath landed after " .. (hit.t - breath.t) .. " s, expected 1")
			AT_Equal(hit.data.count, 1, "heroes in the cone")
			AT_Equal(hit.data.heroes[1], front, "hero in the cone")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(front, before), 0.45, "breath, hero in front")
			AT_Equal(#BT_DealtTo(dealt, back), 0, "hits on the hero behind")
			AT_Equal(#BT_DealtTo(dealt, h), 0, "hits on the hero far behind")
			AT_Check(GetWidgetLife(back) >= backBefore - 1, "the hero behind lost life")
		end, {breathFirst = 0.50, breathEvery = 60.00, breathWarn = 1.00})
	end)

	AT_Test("cronk_pack_revive", function()
		cronkFight(function(def)
			local since = #BT_Events
			local beams = BossFx.live("lightning")
			BT_DamageTo("cronk", 0.60)
			AT_Wait(0.5)
			local wolves = checkWolves(def.fight, 2, "wave")
			AT_Equal(BossFx.live("lightning"), beams + 1, "chain between the wolves")
			local killedAt = Boss.now()
			KillUnit(wolves[1])
			AT_Wait(0.1)
			AT_Equal(BossFx.live("lightning"), beams, "chain after a wolf died")
			local revived = BT_WaitEvent(since, "cronk", "pack_revive", 1.5)
			AT_Check(revived ~= nil, "the dead wolf did not come back")
			AT_Log("INFO cronk wolf revived " .. string.format("%.2f", revived.t - killedAt) .. " s after its death")
			AT_Check(math.abs(revived.t - killedAt - 1.0) < 0.2, "revived after " .. (revived.t - killedAt) .. " s, expected 1")
			local wolf = revived.data.wolf
			AT_Check(UnitAlive(wolf) and GetUnitTypeId(wolf) == FourCC(WOLF), "revived wolf not alive")
			AT_Equal(BlzGetUnitMaxHP(wolf), BossShares.of("cronk", "wolfLife"), "revived wolf max HP")
			AT_Check(math.abs(GetWidgetLife(wolf) - 0.5 * BlzGetUnitMaxHP(wolf)) < 2, "revived wolf life " .. GetWidgetLife(wolf))
			AT_Check(BT_Distance(wolf, GetUnitX(wolves[2]), GetUnitY(wolves[2])) < 300, "revived wolf not beside its partner")
			AT_Equal(BossFx.live("lightning"), beams + 1, "chain after the revive")
			local afterFirst = #BT_Events
			KillUnit(wolf)
			local second = BT_WaitEvent(afterFirst, "cronk", "pack_revive", 1.5)
			AT_Check(second ~= nil and second.data.revives == 2, "no second revive")
			local third = #BT_Events
			KillUnit(second.data.wolf)
			AT_Wait(1.5)
			AT_Equal(#BT_EventsSince(third, "cronk", "pack_revive"), 0, "revives past 2 in a wave")
			KillUnit(wolves[2])
			AT_Wait(0.2)
			AT_Equal(#BT_EventsSince(since, "cronk", "pack_broken"), 0, "pack broken by deaths more than the window apart")
			AT_Equal(BossFx.taken(def.unit), 1.00, "damage taken without a Grieving Howl")
		end, {packRevive = 1.00})
	end)

	AT_Test("cronk_pack_broken", function()
		cronkFight(function(def)
			local since = #BT_Events
			BT_DamageTo("cronk", 0.90)
			local base = probeHit()
			BT_DamageTo("cronk", 0.60)
			AT_Wait(0.5)
			local wolves = checkWolves(def.fight, 2, "wave")
			KillUnit(wolves[1])
			AT_Wait(0.3)
			KillUnit(wolves[2])
			local broken = BT_WaitEvent(since, "cronk", "pack_broken", 0.5)
			AT_Check(broken ~= nil, "two wolves dead within the window did not break the pack")
			AT_Check(math.abs(BossFx.taken(def.unit) - 1.20) < 0.001, "damage taken multiplier " .. BossFx.taken(def.unit))
			local grief = probeHit()
			AT_Log("INFO cronk grief hit " .. string.format("%.1f", grief) .. " vs " .. string.format("%.1f", base))
			AT_Check(math.abs(grief / base - 1.20) < 0.03, "grief hit x" .. grief / base .. ", expected 1.2")
			AT_Wait(1.5)
			AT_Equal(#BT_EventsSince(since, "cronk", "pack_revive"), 0, "revives after a broken pack")
			for _, u in ipairs(trackedWolves(def.fight)) do
				AT_Check(not UnitAlive(u), "a wolf came back after a broken pack")
			end
			AT_Wait(1.0)
			AT_Equal(BossFx.taken(def.unit), 1.00, "damage taken after the Grieving Howl")
		end, {packRevive = 1.00, griefFor = 2.00})
	end)

	AT_Test("cronk_reset_clears_all", function()
		cronkFight(function(def)
			local h, boss = BT_Hero(), def.unit
			local speed = GetUnitMoveSpeed(h)
			local fx = BT_LiveFx()
			local before = nearCount()
			local since = #BT_Events
			BT_DamageTo("cronk", 0.60)
			local hit = BT_WaitEvent(since, "cronk", "hunt_hit", 3)
			AT_Check(hit ~= nil and has(hit.data.land, h), "the first leap did not land on the lone hero")
			AT_Check(BossFx.slowed(h) and GetUnitMoveSpeed(h) < speed, "hero not slowed")
			def.tuning.leapTime = 30.00
			local lock = BT_WaitEvent(#BT_Events, "cronk", "hunt_lock", 3)
			AT_Check(lock ~= nil, "no second hunt")
			AT_Wait(0.6)
			AT_Check(Cronk.pathingOff(boss), "not mid-leap before the reset")
			AT_Check(BossFx.live("lightning") > fx.lightning and #trackedWolves(def.fight) == 2, "no chained wolves before the reset")
			local gen = def.fight.gen
			BT_AwaitLeashReset("cronk")
			local resetAt = #BT_Events
			AT_Wait(0.5)
			for kind, n in pairs(fx) do
				AT_Equal(BossFx.live(kind), n, kind .. " left after reset")
			end
			AT_Check(not Cronk.pathingOff(boss), "pathing off after reset")
			AT_Check(not BossFx.paused(boss), "boss held after reset")
			AT_Equal(GetUnitMoveSpeed(h), speed, "hero move speed after reset")
			AT_Equal(nearCount(), before, "wolves near home after reset")
			AT_Check(BT_AtHome("cronk"), "boss not home after reset")
			AT_Wait(1.0)
			for _, e in ipairs(BT_EventsSince(resetAt, "cronk")) do
				AT_Check(e.gen ~= gen, "the reset fight still emits " .. e.what)
			end
			AT_Check(BT_AtHome("cronk"), "the stale leap still moves the boss")
		end, {huntFirst = 0.50, huntEvery = 2.50, huntTrack = 0.50, huntLock = 0.30, leapTime = 0.30, slowFor = 60.00})
	end)

	AT_Test("cronk_respawn_timer", function()
		BT_TimedRespawn("cronk")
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
	end)
end

do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local BASE_COOLDOWN = 1.35
	local QUIET = {novaEvery = 600.00, avalancheFirst = 600.00, shellPerHero = 0.00}
	local SHELL = {shellPerHero = 400.00}
	local shieldHero = false
	local heroHits = {}
	local lastOnBoss = nil

	-- Runs after the boss module's handlers, so a frost nova dummy hit is seen already zeroed.
	Damage.onBefore(function(event)
		if shieldHero and event.target == BT_Hero() then
			heroHits[#heroHits + 1] = {source = event.source, amount = event.amount, kind = event.kind, isAttack = event.isAttack}
			event.amount = 0
		end
	end)

	Damage.onAfter(function(event)
		if event.target == Boss.unit("balar") and event.source == BT_Hero() then
			lastOnBoss = event.amount
		end
	end)

	local function balar()
		return Boss.get("balar")
	end

	local function phaseCount(since, id)
		return #BT_EventsSince(since, "balar", "phase:" .. id)
	end

	local function cooldown()
		return BlzGetUnitAttackCooldown(balar().unit, 0)
	end

	local function checkCooldown(expected, label)
		local value = cooldown()
		AT_Check(math.abs(value - expected) < 0.01, label .. ": attack cooldown " .. value .. ", expected " .. expected)
	end

	-- The kept-behaviour tests: hero shielded (every hit recorded and zeroed), shells off, no avalanche.
	local function balarFight(fn, tuning)
		local def = balar()
		if def.state == Boss.DEAD then
			Boss.respawn("balar")
		end
		Boss.reset("balar")
		local saved = def.tuning
		def.tuning = {}
		for _, source in ipairs({saved, QUIET, tuning or {}}) do
			for k, v in pairs(source) do
				def.tuning[k] = v
			end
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

	local function mechanicsFight(fn, tuning)
		BT_MechanicsFight("balar", QUIET, tuning, fn)
	end

	local function strike(amount)
		lastOnBoss = nil
		UnitDamageTarget(BT_Hero(), Boss.unit("balar"), amount, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(lastOnBoss ~= nil, "strike on Balar not seen")
		return lastOnBoss
	end

	local function merged(...)
		local result = {}
		for _, source in ipairs({...}) do
			for k, v in pairs(source) do
				result[k] = v
			end
		end
		return result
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
		for _, code in ipairs({"A3K8", "ACce", "ACvp"}) do
			AT_Check(GetUnitAbilityLevel(u, FourCC(code)) > 0, "ability " .. code .. " missing")
		end
		AT_Equal(GetUnitAbilityLevel(u, FourCC("Acht")), 0, "shared Howl of Terror Acht")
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
			AT_Equal(phaseCount(since, "enrage"), 0, "enrage above 30 %")
			checkCooldown(BASE_COOLDOWN, "above 30 %")
			BT_DamageTo("balar", 0.25)
			AT_Wait(0.5)
			AT_Equal(phaseCount(since, "enrage"), 1, "enrage events at 30 %")
			AT_Check(def.fight.late == true, "avalanche cadence not switched at 30 %")
			checkCooldown(BASE_COOLDOWN / 1.5, "at 30 %")
			AT_Equal(#def.fight.effects, 2, "enrage effects")
			SetWidgetLife(def.unit, GetUnitState(def.unit, UNIT_STATE_MAX_LIFE))
			BT_DamageTo("balar", 0.20)
			AT_Wait(0.5)
			AT_Equal(phaseCount(since, "enrage"), 1, "enrage after a heal and more damage")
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
			BT_AwaitLeashReset("balar")
			AT_Wait(0.5)
			AT_Equal(#BT_EventsSince(since, "balar", "reset"), 1, "reset events")
			checkCooldown(BASE_COOLDOWN, "after reset")
			local boss = def.unit
			AT_Check(GetWidgetLife(boss) >= GetUnitState(boss, UNIT_STATE_MAX_LIFE) * 0.99, "boss HP not restored: " .. GetWidgetLife(boss))
			AT_Check(BT_AtHome("balar"), "boss not home")
			BT_Enter("balar")
			local again = #BT_Events
			BT_DamageTo("balar", 0.25)
			AT_Wait(0.5)
			AT_Equal(phaseCount(again, "enrage"), 1, "enrage re-armed after reset")
			checkCooldown(BASE_COOLDOWN / 1.5, "enraged again after reset")
		end)
	end)

	AT_Test("balar_shell_absorbs_and_breaks", function()
		mechanicsFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			BT_ExtraHero("H001", GetUnitX(h), GetUnitY(h) + 150)
			local tags = BossFx.live("tag")
			local since = #BT_Events
			BT_DamageTo("balar", 0.78)
			AT_Wait(0.3)
			AT_Equal(#BT_EventsSince(since, "balar", "shell"), 0, "shells above 75 %")
			local base = strike(100)
			BT_DamageTo("balar", 0.74)
			local shell = BT_WaitEvent(since, "balar", "shell", 1)
			AT_Check(shell ~= nil, "no shell at 75 %")
			AT_Equal(shell.data.heroes, 2, "heroes counted for the shell")
			AT_Equal(shell.data.amount, 800, "shell for two heroes")
			AT_Equal(BossFx.shieldLeft(boss), 800, "shield pool")
			AT_Check(BossFx.paused(boss), "boss not held while channelling")
			AT_Equal(BossFx.live("tag"), tags + 1, "shell text tags")
			local life = GetWidgetLife(boss)
			AT_Equal(strike(200), 0, "a hit on the shell reached his life")
			AT_Check(math.abs(GetWidgetLife(boss) - life) < 20, "boss life moved under the shell: " .. (GetWidgetLife(boss) - life))
			AT_Check(BossFx.shieldLeft(boss) < 800, "the shell did not drain")
			for _ = 1, 20 do
				if BossFx.shieldLeft(boss) <= 0 then
					break
				end
				strike(200)
			end
			local broken = BT_WaitEvent(since, "balar", "shell_broken", 0.5)
			AT_Check(broken ~= nil, "800 damage did not break the shell")
			AT_Log("INFO balar shell broke " .. string.format("%.2f", broken.t - shell.t) .. " s after it rose")
			AT_Check(BossFx.paused(boss), "boss not stunned after the shell broke")
			AT_Equal(BossFx.live("tag"), tags, "shell text tags after the break")
			AT_Check(math.abs(BossFx.taken(boss) - 1.30) < 0.001, "damage taken multiplier " .. BossFx.taken(boss))
			local shattered = strike(100)
			AT_Log("INFO balar shattered hit " .. string.format("%.1f", shattered) .. " vs " .. string.format("%.1f", base))
			AT_Check(math.abs(shattered / base - 1.30) < 0.03, "shattered hit x" .. shattered / base .. ", expected 1.3")
			AT_Wait(1.5 + 0.3)
			AT_Check(not BossFx.paused(boss), "boss still stunned after shatteredStun")
			AT_Wait(1.5)
			AT_Equal(#BT_EventsSince(since, "balar", "glacial_shatter"), 0, "glacial shatter after a broken shell")
			AT_Equal(BossFx.taken(boss), 1.00, "damage taken after Shattered")
		end, merged(SHELL, {shellCast = 3.00, shatteredStun = 1.50, shatteredFor = 3.00}))
	end)

	AT_Test("balar_shell_fails", function()
		mechanicsFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			local since = #BT_Events
			BT_DamageTo("balar", 0.74)
			local shell = BT_WaitEvent(since, "balar", "shell", 1)
			AT_Check(shell ~= nil, "no shell at 75 %")
			AT_Equal(shell.data.amount, 800, "shell for one hero (at least two counted)")
			BT_Full(h)
			local before = GetWidgetLife(h)
			local shatter = BT_WaitEvent(since, "balar", "glacial_shatter", 2.5)
			AT_Check(shatter ~= nil, "an unbroken shell did not shatter")
			AT_Check(math.abs(shatter.t - shell.t - 1.5) < 0.2, "shatter after " .. (shatter.t - shell.t) .. " s, expected 1.5")
			AT_Equal(shatter.data.count, 1, "heroes hit by the shatter")
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(h, before), 0.55, "glacial shatter")
			AT_Check(BossFx.paused(h), "hero not frozen")
			AT_Check(not BossFx.paused(boss), "boss still held after the shell")
			AT_Equal(BossFx.shieldLeft(boss), 0, "shell left after the shatter")
			AT_Wait(1.0 + 0.3)
			AT_Check(not BossFx.paused(h), "hero still frozen after freezeTime")
		end, merged(SHELL, {shellCast = 1.50, freezeTime = 1.00}))
	end)

	AT_Test("balar_avalanche_split", function()
		mechanicsFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			BT_GuardAll[h] = true
			local since, dealt = #BT_Events, #AT_Damage
			BT_DamageTo("balar", 0.90)
			local avalanche = BT_WaitEvent(since, "balar", "avalanche", 1.5)
			AT_Check(avalanche ~= nil, "no avalanche")
			AT_Equal(avalanche.data.count, 1, "circles for one hero")
			local hit = BT_WaitEvent(since, "balar", "avalanche_hit", 1.5)
			AT_Check(hit ~= nil, "the avalanche missed the lone hero")
			AT_Equal(hit.data.count, 1, "heroes under the avalanche")
			local hits = BT_DealtTo(dealt, h, boss)
			AT_Equal(#hits, 1, "avalanche hits on the lone hero")
			AT_Check(math.abs(hits[1].amount * Boss.LANDED - 1000) < 1, "lone hero dealt " .. hits[1].amount .. ", expected 1000")
			BT_GuardAll[h] = nil
			local e1 = BT_ExtraHero("H001", GetUnitX(h) + 60, GetUnitY(h), {vulnerable = true})
			local e2 = BT_ExtraHero("H001", GetUnitX(h), GetUnitY(h) + 60, {vulnerable = true})
			BT_Full(h)
			BT_Full(e1)
			BT_Full(e2)
			local before = GetWidgetLife(e1)
			local from, dealtFrom = #BT_Events, #AT_Damage
			local stacked = BT_WaitEvent(from, "balar", "avalanche_hit", 4.5)
			AT_Check(stacked ~= nil, "no second avalanche")
			AT_Equal(stacked.data.count, 3, "heroes under the stacked avalanche")
			for _, u in ipairs({h, e1, e2}) do
				local list = BT_DealtTo(dealtFrom, u, boss)
				AT_Equal(#list, 1, "stacked avalanche hits per hero")
				AT_Check(math.abs(list[1].amount * Boss.LANDED - 1000 / 3) < 1, "stacked hero dealt " .. list[1].amount .. ", expected 333")
			end
			AT_Wait(0.05)
			BT_CheckShare(BT_LostShare(e1, before), (1000 / 3) / BlzGetUnitMaxHP(e1), "stacked avalanche")
		end, {avalancheFirst = 0.50, avalancheEvery = 3.00, avalancheWarn = 1.00})
	end)

	AT_Test("balar_reset_clears_all", function()
		mechanicsFight(function(def)
			local h, boss = BT_Hero(), def.unit
			PauseUnit(boss, true)
			local fx = BT_LiveFx()
			local since = #BT_Events
			BT_DamageTo("balar", 0.74)
			AT_Check(BT_WaitEvent(since, "balar", "glacial_shatter", 2.5) ~= nil, "the first shell did not shatter")
			AT_Check(BossFx.paused(h), "hero not frozen")
			def.tuning.shellCast = 60.00
			local shellFrom = #BT_Events
			BT_DamageTo("balar", 0.49)
			AT_Check(BT_WaitEvent(shellFrom, "balar", "shell", 1) ~= nil, "no second shell at 50 %")
			AT_Check(BossFx.paused(boss) and BossFx.shieldLeft(boss) > 0 and BossFx.live("tag") > fx.tag, "shell not up before the reset")
			local gen = def.fight.gen
			BT_AwaitLeashReset("balar")
			local resetAt = #BT_Events
			AT_Wait(0.5)
			for kind, n in pairs(fx) do
				AT_Equal(BossFx.live(kind), n, kind .. " left after reset")
			end
			AT_Check(not BossFx.paused(boss), "boss held after reset")
			AT_Check(not BossFx.paused(h), "hero still frozen after reset")
			AT_Equal(BossFx.shieldLeft(boss), 0, "shell after reset")
			AT_Equal(BossFx.taken(boss), 1.00, "damage taken after reset")
			AT_Wait(1.0)
			for _, e in ipairs(BT_EventsSince(resetAt, "balar")) do
				AT_Check(e.gen ~= gen, "the reset fight still emits " .. e.what)
			end
			BT_Enter("balar")
			local again = #BT_Events
			BT_DamageTo("balar", 0.90)
			AT_Wait(0.3)
			AT_Equal(#BT_EventsSince(again, "balar", "start"), 1, "next fight start")
			AT_Equal(BossFx.shieldLeft(boss), 0, "shell in the next fight")
			AT_Check(strike(100) > 0, "a hit in the next fight is absorbed")
		end, merged(SHELL, {shellCast = 1.00, freezeTime = 60.00}))
	end)

	AT_Test("balar_respawn_timer", function()
		BT_TimedRespawn("balar")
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
			AT_Equal(phaseCount(since, "enrage"), 1, "enrage of the timed respawn")
			checkCooldown(BASE_COOLDOWN / 1.5, "timed respawn enraged")
		end)
	end)
end

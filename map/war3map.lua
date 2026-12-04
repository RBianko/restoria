-- WC3FORGE_PRESERVE_SCRIPT
-- Development cheats (PK test commands, -atk) for every player; must be false in public releases.
DEV_MODE = true
-- Lua globals never fire "Value of Real Variable" events; route watched globals through _G metatable so assignments fire triggers like JASS.
do
	local watchers = {}
	local values = {}
	local function passes(op, v, limit)
		if op == EQUAL then return v == limit end
		if op == NOT_EQUAL then return v ~= limit end
		if op == LESS_THAN then return v < limit end
		if op == LESS_THAN_OR_EQUAL then return v <= limit end
		if op == GREATER_THAN then return v > limit end
		if op == GREATER_THAN_OR_EQUAL then return v >= limit end
		return false
	end
	local mt = getmetatable(_G) or {}
	local prevIndex, prevNewIndex = mt.__index, mt.__newindex
	mt.__index = function(t, k)
		if watchers[k] then return values[k] end
		if type(prevIndex) == "function" then return prevIndex(t, k) end
		if prevIndex then return prevIndex[k] end
	end
	mt.__newindex = function(t, k, v)
		local list = watchers[k]
		if not list then
			if prevNewIndex then prevNewIndex(t, k, v) else rawset(t, k, v) end
			return
		end
		values[k] = v
		for i = 1, #list do
			local w = list[i]
			if passes(w.op, v, w.limit) and IsTriggerEnabled(w.trig) and TriggerEvaluate(w.trig) then
				TriggerExecute(w.trig)
			end
		end
	end
	setmetatable(_G, mt)
	function TriggerRegisterVariableEvent(trig, name, op, limit)
		if not watchers[name] then
			values[name] = rawget(_G, name)
			rawset(_G, name, nil)
			watchers[name] = {}
		end
		local list = watchers[name]
		list[#list + 1] = {trig = trig, op = op, limit = limit}
	end
end
-- A Lua error silently kills the thread it runs in; route every engine callback through pcall and print the error instead.
LuaErrorHook = nil

do
	local reportCount = {}

	local function report(err)
		local message = tostring(err)
		local count = (reportCount[message] or 0) + 1
		reportCount[message] = count
		if LuaErrorHook then
			LuaErrorHook(message)
		end
		if count <= 3 then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cffff4040Lua error:|r " .. message)
		end
	end

	function SafeCall(callback, ...)
		local ok, result = pcall(callback, ...)
		if ok then
			return result
		end
		report(result)
	end

	local function guard(callback)
		if type(callback) ~= "function" then
			return callback
		end
		return function(...)
			return SafeCall(callback, ...)
		end
	end

	-- JASS returned the same boolexpr for the same function; Lua allocates a new one per call, which leaks in hot paths.
	local cachedBoolexprs = setmetatable({}, {__mode = "k"})

	local function cachedBoolexpr(native)
		local cache = setmetatable({}, {__mode = "k"})
		return function(callback)
			if type(callback) ~= "function" then
				return native(callback)
			end
			local boolexpr = cache[callback]
			if boolexpr == nil then
				boolexpr = native(guard(callback))
				cache[callback] = boolexpr
				cachedBoolexprs[boolexpr] = true
			end
			return boolexpr
		end
	end

	Condition = cachedBoolexpr(Condition)
	Filter = cachedBoolexpr(Filter)

	-- Blizzard and YDWE "...Matching" helpers destroy the filter they were given; a shared cached one must survive that.
	local nativeDestroyBoolExpr = DestroyBoolExpr
	function DestroyBoolExpr(e)
		if not cachedBoolexprs[e] then
			nativeDestroyBoolExpr(e)
		end
	end

	local nativeTriggerAddAction = TriggerAddAction
	function TriggerAddAction(whichTrigger, actionFunc)
		return nativeTriggerAddAction(whichTrigger, guard(actionFunc))
	end

	local nativeTimerStart = TimerStart
	function TimerStart(whichTimer, timeout, periodic, handlerFunc)
		return nativeTimerStart(whichTimer, timeout, periodic, guard(handlerFunc))
	end

	local nativeForGroup = ForGroup
	function ForGroup(whichGroup, callback)
		return nativeForGroup(whichGroup, guard(callback))
	end

	local nativeForForce = ForForce
	function ForForce(whichForce, callback)
		return nativeForForce(whichForce, guard(callback))
	end

	local nativeEnumItemsInRect = EnumItemsInRect
	function EnumItemsInRect(r, filter, actionFunc)
		return nativeEnumItemsInRect(r, filter, guard(actionFunc))
	end

	local nativeEnumDestructablesInRect = EnumDestructablesInRect
	function EnumDestructablesInRect(r, filter, actionFunc)
		return nativeEnumDestructablesInRect(r, filter, guard(actionFunc))
	end
end
-- Blizzard's StartTimerBJ/CreateTimerBJ orphan the root-created bj_lastStartedTimer, which gets garbage-collected and desyncs in Lua mode.
do
	local lastStartedTimer = nil

	function StartTimerBJ(t, periodic, timeout)
		lastStartedTimer = t
		TimerStart(t, timeout, periodic, nil)
		return t
	end

	function CreateTimerBJ(periodic, timeout)
		lastStartedTimer = CreateTimer()
		TimerStart(lastStartedTimer, timeout, periodic, nil)
		return lastStartedTimer
	end

	function GetLastCreatedTimerBJ()
		return lastStartedTimer
	end
end
-- Handles created at script root can desync or be garbage-collected in Lua mode, so libraries create them here, first thing in main.
function CreateLibraryHandles()
	PK_CreateHandles()
	PlayerUtils__CreateHandles()
	Table__CreateHandles()
	UnitDex__CreateHandles()
	Inventory__CreateHandles()
	Bag__CreateHandles()
	FullInventory__CreateHandles()
end
if not UnitAlive then
	function UnitAlive(u)
		return u ~= nil and GetUnitTypeId(u) ~= 0 and not IsUnitType(u, UNIT_TYPE_DEAD)
	end
end
Events = {}

do
	local unitHandlers = {}
	local unitEvents = {}
	local chatHandlers = {}
	local chatTrigger = nil
	local started = false

	local function runAll(handlers, ...)
		for i = 1, #handlers do
			SafeCall(handlers[i], ...)
		end
	end

	local function createUnitTrigger(event, handlers)
		local t = CreateTrigger()
		for i = 0, bj_MAX_PLAYER_SLOTS - 1 do
			TriggerRegisterPlayerUnitEvent(t, Player(i), event, nil)
		end
		TriggerAddAction(t, function()
			runAll(handlers, GetTriggerUnit())
		end)
	end

	local function chatMatches(entry, message)
		if entry.exact then
			return message == entry.text
		end
		return message:sub(1, #entry.text) == entry.text
	end

	local function dispatchChat()
		local player, message = GetTriggerPlayer(), GetEventPlayerChatString()
		for i = 1, #chatHandlers do
			local entry = chatHandlers[i]
			if chatMatches(entry, message) then
				SafeCall(entry.handler, player, message)
			end
		end
	end

	local function createChatTrigger()
		chatTrigger = CreateTrigger()
		for i = 0, bj_MAX_PLAYERS - 1 do
			TriggerRegisterPlayerChatEvent(chatTrigger, Player(i), "", false)
		end
		TriggerAddAction(chatTrigger, dispatchChat)
	end

	function Events.onUnit(event, handler)
		assert(event ~= nil, "Events.onUnit: nil event")
		assert(type(handler) == "function", "Events.onUnit: handler must be a function")
		local handlers = unitHandlers[event]
		if handlers == nil then
			handlers = {}
			unitHandlers[event] = handlers
			unitEvents[#unitEvents + 1] = event
			if started then
				createUnitTrigger(event, handlers)
			end
		end
		handlers[#handlers + 1] = handler
	end

	-- exactMatch false matches messages that start with text (the engine would match any substring).
	function Events.onPlayerChat(text, exactMatch, handler)
		assert(type(text) == "string", "Events.onPlayerChat: text must be a string")
		assert(type(handler) == "function", "Events.onPlayerChat: handler must be a function")
		chatHandlers[#chatHandlers + 1] = {text = text, exact = exactMatch == true, handler = handler}
		if started and chatTrigger == nil then
			createChatTrigger()
		end
	end

	function Events.init()
		started = true
		for i = 1, #unitEvents do
			createUnitTrigger(unitEvents[i], unitHandlers[unitEvents[i]])
		end
		if #chatHandlers > 0 then
			createChatTrigger()
		end
	end
end
Spells = {}

do
	local handlers = {}
	local castListeners = {}
	local listening = false

	function Spells.cast(caster, abilityId, target, level, x, y)
		for i = 1, #castListeners do
			SafeCall(castListeners[i], caster, abilityId, target, level, x, y)
		end
	end

	local function onSpellEffect(caster)
		local abilityId = GetSpellAbilityId()
		local entry = handlers[abilityId]
		local target, level = GetSpellTargetUnit(), GetUnitAbilityLevel(caster, abilityId)
		local x, y = GetSpellTargetX(), GetSpellTargetY()
		if entry ~= nil and entry.castTime ~= nil then
			Cast.begin(caster, entry, target, level, x, y)
			return
		end
		if entry ~= nil then
			SafeCall(entry.handler, caster, target, level, x, y)
		end
		Spells.cast(caster, abilityId, target, level, x, y)
	end

	local function listen()
		if not listening then
			listening = true
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_EFFECT, onSpellEffect)
		end
	end

	function Spells.register(abilityId, handler, opts)
		if type(abilityId) == "string" then
			abilityId = FourCC(abilityId)
		end
		assert(type(handler) == "function", "Spells.register: handler must be a function")
		if handlers[abilityId] ~= nil then
			error("Spells.register: ability " .. abilityId .. " registered twice", 2)
		end
		local entry = {id = abilityId, handler = handler}
		if opts ~= nil and opts.castTime ~= nil then
			entry.castTime = opts.castTime
			entry.label = opts.label
			Cast.define(entry)
		end
		handlers[abilityId] = entry
		listen()
	end

	-- A spell went off: at the effect for instant skills, at the end of the cast for cast-time skills.
	function Spells.onCast(fn)
		assert(type(fn) == "function", "Spells.onCast: fn must be a function")
		castListeners[#castListeners + 1] = fn
		listen()
	end
end
Damage = {
	PHYSICAL = "physical",
	ELEMENTAL = "elemental",
	MAX_DEPTH = 8,
}

do
	local beforeHandlers = {}
	local afterHandlers = {}
	local finalHandlers = {}
	local pending = nil
	local depth = 0

	local function runAll(handlers, event)
		for i = 1, #handlers do
			SafeCall(handlers[i], event)
		end
	end

	local function claim(source, target)
		if pending ~= nil and not pending.used and pending.source == source and pending.target == target then
			pending.used = true
			return pending
		end
		return nil
	end

	local function onDamaged()
		if depth >= Damage.MAX_DEPTH then
			return
		end
		local source, target = GetEventDamageSource(), BlzGetEventDamageTarget()
		local isAttack = BlzGetEventIsAttack()
		local original = GetEventDamage()
		local own = claim(source, target)
		local event = {
			source = source,
			target = target,
			amount = original,
			kind = own ~= nil and own.kind or Damage.PHYSICAL,
			isAttack = isAttack,
			isSpell = not isAttack,
		}
		depth = depth + 1
		runAll(beforeHandlers, event)
		runAll(finalHandlers, event)
		if event.amount < 0 then
			event.amount = 0
		end
		if event.amount ~= original then
			BlzSetEventDamage(event.amount)
		end
		if own ~= nil then
			own.landed = event.amount
		end
		runAll(afterHandlers, event)
		depth = depth - 1
	end

	function Damage.onBefore(handler)
		assert(type(handler) == "function", "Damage.onBefore: handler must be a function")
		beforeHandlers[#beforeHandlers + 1] = handler
	end

	-- Runs after every onBefore handler, whenever it was registered: for floors and caps on the final amount.
	function Damage.onFinal(handler)
		assert(type(handler) == "function", "Damage.onFinal: handler must be a function")
		finalHandlers[#finalHandlers + 1] = handler
	end

	function Damage.onAfter(handler)
		assert(type(handler) == "function", "Damage.onAfter: handler must be a function")
		afterHandlers[#afterHandlers + 1] = handler
	end

	-- Physical uses MELEE + NORMAL (armor applies), elemental NORMAL ("Spells") + MAGIC, like the legacy spells.
	-- The second result is the amount the hit landed with after every onBefore handler (0 if no event fired).
	function Damage.deal(source, target, amount, kind)
		kind = kind or Damage.PHYSICAL
		if depth >= Damage.MAX_DEPTH then
			error("Damage.deal: damage nested deeper than " .. Damage.MAX_DEPTH, 2)
		end
		local attackType, damageType = ATTACK_TYPE_MELEE, DAMAGE_TYPE_NORMAL
		if kind == Damage.ELEMENTAL then
			attackType, damageType = ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC
		end
		local outer = pending
		local own = {source = source, target = target, kind = kind, landed = 0.00}
		pending = own
		local dealt = UnitDamageTarget(source, target, amount, false, false, attackType, damageType, WEAPON_TYPE_WHOKNOWS)
		pending = outer
		return dealt, own.landed
	end

	function Damage.init()
		Events.onUnit(EVENT_PLAYER_UNIT_DAMAGED, onDamaged)
	end
end
Heal = {}

do
	local function show(target, healed)
		local tag = CreateTextTagUnitBJ("+" .. I2S(healed), target, 0.00, 11.00, 5.00, 100.00, 10.00, 0)
		SetTextTagPos(tag, GetUnitX(target) - 32.00, GetUnitY(target), GetRandomReal(-32.00, 10.00))
		SetTextTagVelocityBJ(tag, GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.70)
		SetTextTagFadepoint(tag, 1.10)
	end

	local appliedHandlers = {}

	-- handler(source, target, healed) runs after every heal that restored life.
	function Heal.onApplied(handler)
		assert(type(handler) == "function", "Heal.onApplied: handler must be a function")
		appliedHandlers[#appliedHandlers + 1] = handler
	end

	-- Units that are not a player's hero (pets, bosses) have no heal power, so their heals stay at the base amount.
	function Heal.apply(source, target, amount)
		if target == nil or not UnitAlive(target) then
			return 0.0
		end
		local power = source ~= nil and Stats.get(source, "healPower") or 0.0
		local before = GetUnitState(target, UNIT_STATE_LIFE)
		SetUnitState(target, UNIT_STATE_LIFE, before + amount * (1.00 + power))
		local healed = GetUnitState(target, UNIT_STATE_LIFE) - before
		local shown = R2I(healed + 0.50)
		if shown > 0 then
			show(target, shown)
		end
		if healed > 0 then
			for i = 1, #appliedHandlers do
				SafeCall(appliedHandlers[i], source, target, healed)
			end
		end
		return healed
	end
end
Stats = {
	-- Mirrors StrAttackBonus in map/war3mapMisc.txt; natives cannot read gameplay constants.
	PRIMARY_ATTRIBUTE_DAMAGE = 0.5,
}

do
	local STATS = {"spellPower", "healPower"}
	local isStat = {}
	for i = 1, #STATS do
		isStat[STATS[i]] = true
	end

	local itemStats = {}
	local sources = {}
	local cache = {}

	-- ABILITY_ILF_ATTACK_BONUS reads the first data field of any ability, so only Item Damage Bonus based ones (AItg family) count.
	local attackBonusAbilities = {
		"AItg", "AIth", "AIti", "AItj", "AItk", "AItl", "AItn", "AItc", "AItf", "AIt6", "AIt9", "AItx",
		"A01V", "A02K", "A02V", "A02W", "A03J", "A03K", "A05K", "A05V", "A06C", "A06K", "A06R", "A079",
		"A5I9", "A5IA", "A5IN", "A595",
	}
	local isAttackBonus = nil

	local function attackBonusSet()
		if isAttackBonus == nil then
			isAttackBonus = {}
			for i = 1, #attackBonusAbilities do
				isAttackBonus[FourCC(attackBonusAbilities[i])] = true
			end
		end
		return isAttackBonus
	end

	local function isHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function compute(unit, leaving)
		local totals = {}
		for i = 1, #STATS do
			totals[STATS[i]] = 0.0
		end
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			local values = item ~= nil and item ~= leaving and itemStats[GetItemTypeId(item)] or nil
			if values ~= nil then
				for stat, value in pairs(values) do
					totals[stat] = totals[stat] + value
				end
			end
		end
		for i = 1, #sources do
			sources[i](unit, totals, leaving)
		end
		return totals
	end

	function Stats.define(itemCode, values)
		local id = FourCC(itemCode)
		if itemStats[id] ~= nil then
			error("Stats.define: " .. itemCode .. " defined twice", 2)
		end
		for stat in pairs(values) do
			if not isStat[stat] then
				error("Stats.define: unknown stat " .. tostring(stat) .. " for " .. itemCode, 2)
			end
		end
		itemStats[id] = values
	end

	function Stats.addSource(source)
		assert(type(source) == "function", "Stats.addSource: source must be a function")
		sources[#sources + 1] = source
	end

	-- The drop event fires while the item is still in its slot, so the dispatcher passes it as leaving.
	function Stats.refresh(unit, leaving)
		cache[unit] = compute(unit, leaving)
	end

	-- Only the player's hero has spell and heal power; pets and other units read 0.
	function Stats.get(unit, stat)
		if not isStat[stat] then
			error("Stats.get: unknown stat " .. tostring(stat), 2)
		end
		if not isHero(unit) then
			return 0.0
		end
		local totals = cache[unit]
		if totals == nil then
			totals = compute(unit, nil)
			cache[unit] = totals
		end
		return totals[stat]
	end

	function Stats.init()
		OnUnitDeindex(function()
			cache[GetIndexedUnit()] = nil
		end)
	end

	function Stats.primaryAttributeDamage(unit)
		if not IsUnitType(unit, UNIT_TYPE_HERO) then
			return 0.0
		end
		local primary = BlzGetUnitIntegerField(unit, UNIT_IF_PRIMARY_ATTRIBUTE)
		local value = 0
		if primary == 1 then
			value = GetHeroStr(unit, true)
		elseif primary == 2 then
			value = GetHeroInt(unit, true)
		elseif primary == 3 then
			value = GetHeroAgi(unit, true)
		end
		return value * Stats.PRIMARY_ATTRIBUTE_DAMAGE
	end

	function Stats.attackBonus(unit)
		local known = attackBonusSet()
		local bonus = 0
		local i = 0
		while true do
			local ability = BlzGetUnitAbilityByIndex(unit, i)
			if ability == nil then
				break
			end
			local id = BlzGetAbilityId(ability)
			if known[id] then
				local level = GetUnitAbilityLevel(unit, id)
				if level > 0 then
					bonus = bonus + BlzGetAbilityIntegerLevelField(ability, ABILITY_ILF_ATTACK_BONUS, level - 1)
				end
			end
			i = i + 1
		end
		return bonus
	end

	-- BlzGetUnitBaseDamage already includes the primary attribute bonus (verified in game).
	function Stats.attackDamage(unit)
		local dice = BlzGetUnitDiceNumber(unit, 0)
		local sides = BlzGetUnitDiceSides(unit, 0)
		return BlzGetUnitBaseDamage(unit, 0) + dice * (sides + 1) / 2.0 + Stats.attackBonus(unit)
	end
end
Clock = {}

do
	local timer = nil

	function Clock.now()
		if timer == nil then
			timer = CreateTimer()
			TimerStart(timer, 1000000.00, false, nil)
		end
		return TimerGetElapsed(timer)
	end
end
Targets = {}

do
	local scratch = nil

	function Targets.segmentDistance2(px, py, ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		local length2 = dx * dx + dy * dy
		local t = 0.00
		if length2 > 0 then
			t = ((px - ax) * dx + (py - ay) * dy) / length2
			if t < 0 then
				t = 0.00
			elseif t > 1 then
				t = 1.00
			end
		end
		local cx, cy = ax + t * dx - px, ay + t * dy - py
		return cx * cx + cy * cy, t
	end

	-- Entries {unit, d, n}: stable by d, ties keep enumeration order (the same on every client).
	function Targets.sort(list)
		table.sort(list, function(a, b)
			if a.d ~= b.d then
				return a.d < b.d
			end
			return a.n < b.n
		end)
		return list
	end

	local function enum(x, y, radius, visit)
		if scratch == nil then
			scratch = CreateGroup()
		end
		GroupEnumUnitsInRange(scratch, x, y, radius, nil)
		ForGroup(scratch, function()
			visit(GetEnumUnit())
		end)
		GroupClear(scratch)
	end

	function Targets.near(x, y, radius, keep)
		local list = {}
		enum(x, y, radius, function(u)
			if keep(u) then
				local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
				list[#list + 1] = {unit = u, d = dx * dx + dy * dy, n = #list}
			end
		end)
		return Targets.sort(list)
	end

	-- d is the distance along the line from (x1, y1).
	function Targets.line(x1, y1, x2, y2, halfWidth, keep)
		local dx, dy = x2 - x1, y2 - y1
		local length = math.sqrt(dx * dx + dy * dy)
		local list = {}
		enum((x1 + x2) / 2, (y1 + y2) / 2, length / 2 + halfWidth, function(u)
			local d2, t = Targets.segmentDistance2(GetUnitX(u), GetUnitY(u), x1, y1, x2, y2)
			if d2 <= halfWidth * halfWidth and keep(u) then
				list[#list + 1] = {unit = u, d = t * length, n = #list}
			end
		end)
		return Targets.sort(list)
	end

	function Targets.enemiesOf(caster)
		local owner = GetOwningPlayer(caster)
		return function(u)
			return UnitAlive(u) and IsUnitEnemy(u, owner) and not IsUnitHidden(u)
				and not IsUnitType(u, UNIT_TYPE_STRUCTURE) and not IsUnitType(u, UNIT_TYPE_MAGIC_IMMUNE)
		end
	end

	function Targets.alliesOf(caster)
		local owner = GetOwningPlayer(caster)
		return function(u)
			return UnitAlive(u) and not IsUnitEnemy(u, owner) and not IsUnitHidden(u)
				and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
		end
	end

	-- Entries {unit, life, max}: the lowest life share under full, ties keep list order; nil when all are full.
	function Targets.lowestShare(entries)
		local best, bestShare = nil, 1.00
		for i = 1, #entries do
			local e = entries[i]
			local share = e.max > 0 and e.life / e.max or 1.00
			if share < bestShare then
				best, bestShare = e.unit, share
			end
		end
		return best
	end

	-- The allied player hero within radius of the caster (himself included) with the lowest life share.
	function Targets.mostInjuredHero(caster, radius)
		local owner = GetOwningPlayer(caster)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		local entries = {}
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and UnitAlive(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - x, GetUnitY(hero) - y
				if dx * dx + dy * dy <= radius * radius then
					entries[#entries + 1] = {unit = hero, life = GetWidgetLife(hero), max = GetUnitState(hero, UNIT_STATE_MAX_LIFE)}
				end
			end
		end
		return Targets.lowestShare(entries)
	end

	function Targets.pointBefore(ax, ay, bx, by, gap)
		local dx, dy = bx - ax, by - ay
		local length = math.sqrt(dx * dx + dy * dy)
		if length <= gap then
			return ax, ay
		end
		local f = (length - gap) / length
		return ax + dx * f, ay + dy * f
	end
end
SkillMarks = {}

do
	local SWEEP = 0.10

	-- Expired marks read as absent at once; sweep drops them and calls onExpire.
	function SkillMarks.newStore(now)
		local store = {}
		local byTarget = {}
		local all = {}

		local function live(mark, t)
			return mark.stacks > 0 and (mark.expires == nil or mark.expires > t)
		end

		local function slot(target, name, owner)
			local names = byTarget[target]
			local list = names and names[name]
			if list == nil then
				return nil, nil
			end
			for i = 1, #list do
				if owner == nil or list[i].owner == owner then
					return list[i], list
				end
			end
			return nil, list
		end

		local function drop(mark)
			mark.stacks = 0
			local names = byTarget[mark.target]
			local list = names and names[mark.name]
			if list == nil then
				return
			end
			for i = #list, 1, -1 do
				if list[i] == mark then
					table.remove(list, i)
				end
			end
			if #list == 0 then
				names[mark.name] = nil
			end
		end

		function store.add(target, name, opts)
			opts = opts or {}
			local t = now()
			local mark, list = slot(target, name, opts.owner)
			if mark ~= nil and not live(mark, t) then
				drop(mark)
				mark = nil
				list = nil
			end
			if mark == nil then
				mark = {target = target, name = name, owner = opts.owner, stacks = 0, data = opts.data or {}}
				local names = byTarget[target]
				if names == nil then
					names = {}
					byTarget[target] = names
				end
				list = names[name]
				if list == nil then
					list = {}
					names[name] = list
				end
				list[#list + 1] = mark
			end
			mark.stacks = mark.stacks + (opts.stacks or 1)
			if opts.max ~= nil and mark.stacks > opts.max then
				mark.stacks = opts.max
			end
			if opts.duration ~= nil then
				mark.expires = t + opts.duration
				if not mark.queued then
					mark.queued = true
					all[#all + 1] = mark
				end
			end
			if opts.onExpire ~= nil then
				mark.onExpire = opts.onExpire
			end
			return mark
		end

		-- owner nil: the oldest live mark of any owner.
		function store.get(target, name, owner)
			local names = byTarget[target]
			local list = names and names[name]
			if list == nil then
				return nil
			end
			local t = now()
			for i = 1, #list do
				local mark = list[i]
				if (owner == nil or mark.owner == owner) and live(mark, t) then
					return mark
				end
			end
			return nil
		end

		function store.stacks(target, name, owner)
			local mark = store.get(target, name, owner)
			return mark ~= nil and mark.stacks or 0
		end

		-- No onExpire.
		function store.consume(target, name, owner)
			local mark = store.get(target, name, owner)
			if mark == nil then
				return 0, nil
			end
			local stacks = mark.stacks
			drop(mark)
			return stacks, mark
		end

		function store.remove(target, name, owner)
			store.consume(target, name, owner)
		end

		function store.clear(target)
			local names = byTarget[target]
			if names == nil then
				return
			end
			byTarget[target] = nil
			for i = 1, #all do
				if all[i].target == target then
					all[i].stacks = 0
				end
			end
		end

		-- Returns how many marks still wait for their expiry.
		function store.sweep()
			local t = now()
			local expired, kept = {}, {}
			for i = 1, #all do
				local mark = all[i]
				if mark.stacks > 0 then
					if mark.expires <= t then
						expired[#expired + 1] = mark
					else
						kept[#kept + 1] = mark
					end
				end
			end
			all = kept
			for i = 1, #expired do
				local mark = expired[i]
				local stacks = mark.stacks
				drop(mark)
				if mark.onExpire ~= nil then
					mark.stacks = stacks
					SafeCall(mark.onExpire, mark)
					mark.stacks = 0
				end
			end
			return #all
		end

		return store
	end

	local store = nil
	local ticking = nil

	local function game()
		if store == nil then
			store = SkillMarks.newStore(Clock.now)
			OnUnitDeindex(function()
				store.clear(GetIndexedUnit())
			end)
		end
		return store
	end

	local function startSweep()
		if ticking ~= nil then
			return
		end
		ticking = CreateTimer()
		TimerStart(ticking, SWEEP, true, function()
			if store.sweep() == 0 then
				PauseTimer(ticking)
				DestroyTimer(ticking)
				ticking = nil
			end
		end)
	end

	function SkillMarks.add(target, name, opts)
		local mark = game().add(target, name, opts)
		if mark.expires ~= nil then
			startSweep()
		end
		return mark
	end

	function SkillMarks.get(target, name, owner)
		return game().get(target, name, owner)
	end

	function SkillMarks.stacks(target, name, owner)
		return game().stacks(target, name, owner)
	end

	function SkillMarks.consume(target, name, owner)
		return game().consume(target, name, owner)
	end

	function SkillMarks.remove(target, name, owner)
		game().remove(target, name, owner)
	end

	function SkillMarks.clear(target)
		game().clear(target)
	end
end
UnitDeltas = {}

do
	-- Only what a source added is ever taken back; items and other scripts changing the same field are left alone.
	function UnitDeltas.newLedger()
		local ledger = {total = 0}
		local amounts = {}

		function ledger.set(key, amount)
			local change = amount - (amounts[key] or 0)
			if amount == 0 then
				amounts[key] = nil
			else
				amounts[key] = amount
			end
			ledger.total = ledger.total + change
			return change
		end

		function ledger.get(key)
			return amounts[key] or 0
		end

		return ledger
	end

	local FIELDS = {
		armor = {
			read = function(u) return BlzGetUnitRealField(u, UNIT_RF_DEFENSE) end,
			write = function(u, value) BlzSetUnitRealField(u, UNIT_RF_DEFENSE, value) end,
		},
		-- Max life is an integer; the current life keeps its share of the maximum.
		maxLife = {
			integer = true,
			read = function(u) return BlzGetUnitMaxHP(u) end,
			write = function(u, value)
				local before = BlzGetUnitMaxHP(u)
				local life = GetWidgetLife(u)
				BlzSetUnitMaxHP(u, value)
				if before > 0 and life > 0.405 then
					SetWidgetLife(u, math.max(life * value / before, 1.00))
				end
			end,
		},
		attackCooldown = {
			read = function(u) return BlzGetUnitAttackCooldown(u, 0) end,
			write = function(u, value) BlzSetUnitAttackCooldown(u, value, 0) end,
		},
		-- On a hero the getter and the setter both count the primary attribute bonus, so a delta still adds up.
		baseDamage = {
			integer = true,
			read = function(u) return BlzGetUnitBaseDamage(u, 0) end,
			write = function(u, value) BlzSetUnitBaseDamage(u, value, 0) end,
		},
		moveSpeed = {
			read = function(u) return GetUnitMoveSpeed(u) end,
			write = function(u, value) SetUnitMoveSpeed(u, value) end,
		},
	}

	local ledgers = {}
	local timedId = 0
	local watching = false

	local function ledgerOf(unit, field, create)
		local fields = ledgers[unit]
		if fields == nil then
			if not create then
				return nil
			end
			if not watching then
				watching = true
				OnUnitDeindex(function()
					ledgers[GetIndexedUnit()] = nil
				end)
			end
			fields = {}
			ledgers[unit] = fields
		end
		local ledger = fields[field]
		if ledger == nil and create then
			ledger = UnitDeltas.newLedger()
			fields[field] = ledger
		end
		return ledger
	end

	function UnitDeltas.set(unit, key, field, amount)
		local spec = FIELDS[field]
		assert(spec ~= nil, "UnitDeltas: unknown field " .. tostring(field))
		if spec.integer then
			amount = math.floor(amount + 0.5)
		end
		local ledger = ledgerOf(unit, field, amount ~= 0)
		if ledger == nil then
			return 0
		end
		local change = ledger.set(key, amount)
		if change ~= 0 then
			spec.write(unit, spec.read(unit) + change)
		end
		return change
	end

	function UnitDeltas.get(unit, key, field)
		local ledger = ledgerOf(unit, field, false)
		return ledger ~= nil and ledger.get(key) or 0
	end

	function UnitDeltas.total(unit, field)
		local ledger = ledgerOf(unit, field, false)
		return ledger ~= nil and ledger.total or 0
	end

	function UnitDeltas.base(unit, field)
		local spec = FIELDS[field]
		assert(spec ~= nil, "UnitDeltas: unknown field " .. tostring(field))
		return spec.read(unit) - UnitDeltas.total(unit, field)
	end

	function UnitDeltas.timed(unit, field, amount, duration)
		timedId = timedId + 1
		local key = "timed " .. timedId
		UnitDeltas.set(unit, key, field, amount)
		local timer = CreateTimer()
		local function undo()
			if timer == nil then
				return
			end
			DestroyTimer(timer)
			timer = nil
			if GetUnitTypeId(unit) ~= 0 then
				UnitDeltas.set(unit, key, field, 0)
			end
		end
		TimerStart(timer, duration, false, undo)
		return undo
	end
end
Dash = {
	STEP = 0.03,
}

do
	local CROW_FORM = FourCC("Amrf")

	function Dash.path(x0, y0, x1, y1, duration, step)
		local steps = math.max(1, math.floor(duration / step + 0.5))
		local points = {}
		for i = 1, steps do
			local f = i / steps
			points[i] = {x = x0 + (x1 - x0) * f, y = y0 + (y1 - y0) * f, f = f}
		end
		return points
	end

	function Dash.arcHeight(f, peak)
		return 4.00 * peak * f * (1.00 - f)
	end

	-- A slide stops before the first unwalkable point; an arc flies over and lands on the last walkable one.
	function Dash.stopIndex(points, walkable, arc)
		if arc then
			for i = #points, 1, -1 do
				if walkable(points[i].x, points[i].y) then
					return i
				end
			end
			return 0
		end
		for i = 1, #points do
			if not walkable(points[i].x, points[i].y) then
				return i - 1
			end
		end
		return #points
	end

	local function walkable(x, y)
		return not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
	end

	function Dash.move(unit, x, y, opts)
		opts = opts or {}
		local duration = opts.duration or 0.30
		local height = opts.height or 0.00
		local x0, y0 = GetUnitX(unit), GetUnitY(unit)
		local points = Dash.path(x0, y0, x, y, duration, Dash.STEP)
		local last = Dash.stopIndex(points, walkable, height > 0)
		local stopped = last < #points
		if height > 0 and stopped and last > 0 then
			points = Dash.path(x0, y0, points[last].x, points[last].y, duration, Dash.STEP)
			last = #points
		end
		local baseHeight = GetUnitFlyHeight(unit)
		if height > 0 and UnitAddAbility(unit, CROW_FORM) then
			UnitRemoveAbility(unit, CROW_FORM)
		end
		SetUnitFacing(unit, bj_RADTODEG * Atan2(y - y0, x - x0))
		BlzPauseUnitEx(unit, true)
		local timer = CreateTimer()
		local i = 0
		local function finish()
			PauseTimer(timer)
			DestroyTimer(timer)
			BlzPauseUnitEx(unit, false)
			if height > 0 then
				SetUnitFlyHeight(unit, baseHeight, 0.00)
			end
			local ex, ey = GetUnitX(unit), GetUnitY(unit)
			if opts.onLand ~= nil and UnitAlive(unit) then
				opts.onLand(unit, ex, ey, stopped)
			end
		end
		if last == 0 then
			finish()
			return
		end
		TimerStart(timer, Dash.STEP, true, function()
			i = i + 1
			if not UnitAlive(unit) then
				finish()
				return
			end
			local point = points[i]
			SetUnitX(unit, point.x)
			SetUnitY(unit, point.y)
			if height > 0 then
				SetUnitFlyHeight(unit, baseHeight + Dash.arcHeight(point.f, height), 0.00)
			end
			if i >= last then
				finish()
			end
		end)
	end
end
Zones = {}

do
	local TIMED_LIFE = FourCC("BTLF")
	local live = {}

	-- The first tick comes one interval after the start.
	function Zones.tickCount(duration, interval)
		return math.floor(duration / interval + 0.0001)
	end

	function Zones.contains(zone, x, y)
		local dx, dy = x - zone.x, y - zone.y
		return dx * dx + dy * dy <= zone.radius * zone.radius
	end

	local function forget(zone)
		for i = #live, 1, -1 do
			if live[i] == zone then
				table.remove(live, i)
			end
		end
	end

	function Zones.stop(zone)
		if zone.stopped then
			return
		end
		zone.stopped = true
		forget(zone)
		if zone.timer ~= nil then
			PauseTimer(zone.timer)
			DestroyTimer(zone.timer)
			zone.timer = nil
		end
		if zone.effect ~= nil then
			DestroyEffect(zone.effect)
			zone.effect = nil
		end
		if zone.ward ~= nil and UnitAlive(zone.ward) then
			KillUnit(zone.ward)
		end
		if zone.onEnd ~= nil then
			SafeCall(zone.onEnd, zone)
		end
	end

	-- A ward or a followed unit ends the zone when it dies.
	function Zones.start(opts)
		local zone = {
			owner = opts.owner, x = opts.x, y = opts.y, radius = opts.radius, tag = opts.tag, follow = opts.follow,
			onTick = opts.onTick, onEnd = opts.onEnd, ticks = 0, data = opts.data or {},
		}
		if zone.follow ~= nil then
			zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
		end
		local interval = opts.interval or opts.duration
		zone.maxTicks = Zones.tickCount(opts.duration, interval)
		if opts.ward ~= nil then
			zone.ward = CreateUnit(GetOwningPlayer(opts.owner), FourCC(opts.ward), zone.x, zone.y, bj_UNIT_FACING)
			UnitApplyTimedLife(zone.ward, TIMED_LIFE, opts.duration + 0.10)
		end
		if opts.effect ~= nil then
			zone.effect = AddSpecialEffect(opts.effect, zone.x, zone.y)
		end
		live[#live + 1] = zone
		zone.timer = CreateTimer()
		TimerStart(zone.timer, interval, true, function()
			if zone.follow ~= nil then
				if not UnitAlive(zone.follow) then
					Zones.stop(zone)
					return
				end
				zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
			end
			if zone.ward ~= nil and not UnitAlive(zone.ward) then
				Zones.stop(zone)
				return
			end
			zone.ticks = zone.ticks + 1
			if zone.onTick ~= nil then
				SafeCall(zone.onTick, zone)
			end
			if zone.ticks >= zone.maxTicks then
				Zones.stop(zone)
			end
		end)
		return zone
	end

	function Zones.units(zone, keep)
		if zone.follow ~= nil and UnitAlive(zone.follow) then
			zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
		end
		return Targets.near(zone.x, zone.y, zone.radius, keep)
	end

	function Zones.covering(unit, tag, alliedOnly)
		local x, y = GetUnitX(unit), GetUnitY(unit)
		for i = 1, #live do
			local zone = live[i]
			if zone.tag == tag then
				if zone.follow ~= nil and UnitAlive(zone.follow) then
					zone.x, zone.y = GetUnitX(zone.follow), GetUnitY(zone.follow)
				end
				if Zones.contains(zone, x, y) and (not alliedOnly or not IsUnitEnemy(unit, GetOwningPlayer(zone.owner))) then
					return zone
				end
			end
		end
		return nil
	end

	-- stats.damage is the base damage, before dice.
	function Zones.summon(player, code, x, y, duration, stats)
		local unit = CreateUnit(player, FourCC(code), x, y, bj_UNIT_FACING)
		stats = stats or {}
		if stats.life ~= nil then
			BlzSetUnitMaxHP(unit, math.floor(stats.life + 0.5))
			SetWidgetLife(unit, stats.life)
		end
		if stats.damage ~= nil then
			BlzSetUnitBaseDamage(unit, math.floor(stats.damage + 0.5), 0)
		end
		if stats.armor ~= nil then
			BlzSetUnitArmor(unit, stats.armor)
		end
		if duration ~= nil then
			UnitApplyTimedLife(unit, TIMED_LIFE, duration)
		end
		return unit
	end
end
DummyCast = {
	LIFE = 3.00,
}

do
	local DUMMY = "h01T"
	local TIMED_LIFE = FourCC("BTLF")

	-- The dummy (invulnerable, locust, no model, 999999 mana) turns slowly, so it is created facing the target.
	local function dummyFor(source, abilityCode, level, x, y, tx, ty)
		local id = FourCC(abilityCode)
		local dummy = CreateUnit(GetOwningPlayer(source), FourCC(DUMMY), x, y, bj_RADTODEG * Atan2(ty - y, tx - x))
		UnitAddAbility(dummy, id)
		if level > 1 then
			SetUnitAbilityLevel(dummy, id, level)
		end
		-- h01T spawns with 0 mana, so a stock spell with a mana cost is rejected unless the cost is zeroed.
		BlzSetUnitAbilityManaCost(dummy, id, level - 1, 0)
		BlzSetUnitAbilityCooldown(dummy, id, level - 1, 0)
		UnitApplyTimedLife(dummy, TIMED_LIFE, DummyCast.LIFE)
		return dummy
	end

	function DummyCast.target(source, abilityCode, level, order, target)
		local x, y = GetUnitX(source), GetUnitY(source)
		local dummy = dummyFor(source, abilityCode, level, x, y, GetUnitX(target), GetUnitY(target))
		return IssueTargetOrder(dummy, order, target), dummy
	end

	function DummyCast.point(source, abilityCode, level, order, x, y)
		local sx, sy = GetUnitX(source), GetUnitY(source)
		local dummy = dummyFor(source, abilityCode, level, sx, sy, x, y)
		return IssuePointOrder(dummy, order, x, y), dummy
	end

	function DummyCast.instant(source, abilityCode, level, order, x, y)
		local dummy = dummyFor(source, abilityCode, level, x, y, x + 1, y)
		return IssueImmediateOrder(dummy, order), dummy
	end
end
Channel = {}

do
	function Channel.step(state)
		if not state.casterAlive then
			return "died"
		end
		if state.order ~= state.expected then
			return "interrupted"
		end
		if state.target ~= nil then
			if not state.targetAlive then
				return "lost"
			end
			if state.breakRange ~= nil and state.distance2 > state.breakRange * state.breakRange then
				return "range"
			end
		end
		return "tick"
	end

	-- The channel holds while the caster's current order stays the one it had at this call (call it from the spell effect).
	function Channel.track(caster, opts)
		local expected = opts.order or GetUnitCurrentOrder(caster)
		local target = opts.target
		local timer = CreateTimer()
		local done = 0
		local function finish(reason)
			PauseTimer(timer)
			DestroyTimer(timer)
			if opts.onEnd ~= nil then
				SafeCall(opts.onEnd, done, reason)
			end
		end
		TimerStart(timer, opts.interval, true, function()
			local distance2 = 0.00
			if target ~= nil then
				local dx, dy = GetUnitX(target) - GetUnitX(caster), GetUnitY(target) - GetUnitY(caster)
				distance2 = dx * dx + dy * dy
			end
			local next = Channel.step({
				casterAlive = UnitAlive(caster), order = GetUnitCurrentOrder(caster), expected = expected,
				target = target, targetAlive = target ~= nil and UnitAlive(target), distance2 = distance2,
				breakRange = opts.breakRange,
			})
			if next ~= "tick" then
				finish(next)
				return
			end
			done = done + 1
			if opts.onTick ~= nil and SafeCall(opts.onTick, done) == false then
				finish("stopped")
				return
			end
			if done >= opts.ticks then
				finish("done")
			end
		end)
		return expected
	end
end
CastBar = {
	FLASH = 0.60,
	BAR = {
		path = "war3mapImported\\ProgressCastingBar.mdx",
		scale = 1.50,
		color = {255, 40, 40},
		-- Birth (1000-2000 ms) scales the fill from 0 to full; BlzSetSpecialEffectTime counts from the sequence start.
		time = function(fill)
			return fill * 1.00
		end,
	},
}

do
	local FILL = "ui\\feedback\\xpbar\\human-bigbar-fill.blp"
	local BORDER = "ui\\feedback\\xpbar\\human-xpbar-border.blp"
	local PLATE = "replaceabletextures\\teamcolor\\teamcolor00"
	local X, Y = 0.40, 0.19
	-- Border at its native 11.9:1; the fill's own black padding sits under the border bands.
	local BW, BH = 0.220, 0.0185
	local FW, FH = 0.2172, 0.0149
	local LABEL_SIZE = 0.020
	local bg, track, fg, done, failed, border, text = nil, nil, nil, nil, nil, nil, nil
	local shown = {}
	local spot = nil
	local live = 0
	local overheads = {}
	local overheadOf = {}

	function CastBar.fill(started, deadline, now)
		local total = deadline - started
		if total <= 0 then
			return 1.00
		end
		return math.max(0.00, math.min(1.00, (now - started) / total))
	end

	function CastBar.label(label, left)
		return string.format("%s  %.1f", label, math.max(0.00, left))
	end

	local function bar(parent, name, texture, color, w, h)
		local f = BlzCreateFrameByType("SIMPLESTATUSBAR", name, parent, "", 0)
		if f ~= nil then
			BlzFrameSetTexture(f, texture, 0, false)
			BlzFrameSetVertexColor(f, color)
			BlzFrameClearAllPoints(f)
			BlzFrameSetAbsPoint(f, FRAMEPOINT_CENTER, X, Y)
			BlzFrameSetSize(f, w, h)
			BlzFrameSetMinMaxValue(f, 0, 100)
			BlzFrameSetValue(f, 0)
			BlzFrameSetVisible(f, false)
		end
		return f
	end

	local function create()
		local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
		-- The border's corners outside the bevel are opaque black: a slightly larger black plate makes them its edge.
		bg = bar(BlzGetFrameByName("ConsoleUI", 0), "RestoriaCastBarBack", PLATE, BlzConvertColor(255, 0, 0, 0), BW + 0.0024, BH + 0.0024)
		if bg == nil then
			return
		end
		BlzFrameSetValue(bg, 100)
		-- Each layer is a child of the one below: later siblings drew under earlier ones on screen.
		track = bar(bg, "RestoriaCastBarTrack", FILL, BlzConvertColor(255, 50, 50, 50), FW, FH)
		BlzFrameSetValue(track, 100)
		fg = bar(track, "RestoriaCastBar", FILL, BlzConvertColor(255, 255, 210, 0), FW, FH)
		done = bar(track, "RestoriaCastBarDone", FILL, BlzConvertColor(255, 70, 230, 70), FW, FH)
		failed = bar(track, "RestoriaCastBarFailed", FILL, BlzConvertColor(255, 235, 45, 45), FW, FH)
		BlzFrameSetValue(done, 100)
		border = BlzCreateFrameByType("BACKDROP", "RestoriaCastBarBorder", ui, "", 0)
		if border ~= nil then
			BlzFrameSetTexture(border, BORDER, 0, true)
			BlzFrameClearAllPoints(border)
			BlzFrameSetAbsPoint(border, FRAMEPOINT_CENTER, X, Y)
			BlzFrameSetSize(border, BW, BH)
			BlzFrameSetEnable(border, false)
			BlzFrameSetVisible(border, false)
		end
		text = BlzCreateFrameByType("TEXT", "RestoriaCastBarText", ui, "", 0)
		if text ~= nil then
			BlzFrameSetSize(text, 0.30, 0.02)
			BlzFrameClearAllPoints(text)
			BlzFrameSetAbsPoint(text, FRAMEPOINT_CENTER, X, Y + 0.020)
			BlzFrameSetTextAlignment(text, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
			BlzFrameSetFont(text, "Fonts\\FRIZQT__.TTF", 0.011, 0)
			BlzFrameSetEnable(text, false)
			BlzFrameSetVisible(text, false)
		end
	end

	local function show(frame, visible)
		if frame ~= nil then
			BlzFrameSetVisible(frame, visible)
		end
	end

	-- Frames exist for every player; only visibility, value and text change inside local blocks.
	local function screen(owner, visible, value, mode, caption)
		if GetLocalPlayer() ~= owner or bg == nil then
			return
		end
		local active = ({casting = fg, done = done, failed = failed})[mode or "casting"]
		if value ~= nil and active ~= done then
			BlzFrameSetValue(active, value)
		end
		show(bg, visible)
		show(track, visible)
		show(fg, visible and active == fg)
		show(done, visible and active == done)
		show(failed, visible and active == failed)
		show(border, visible)
		if text ~= nil then
			if caption ~= nil then
				BlzFrameSetText(text, caption)
			end
			BlzFrameSetVisible(text, visible)
		end
	end

	function CastBar.start(state)
		state.owner = GetOwningPlayer(state.caster)
		local id = GetPlayerId(state.owner)
		shown[id] = (shown[id] or 0) + 1
		state.barToken = shown[id]
		state.fill = 0
		screen(state.owner, true, 0, "casting", CastBar.label(state.label, state.deadline - state.started))
	end

	function CastBar.update(state, now)
		local fill = CastBar.fill(state.started, state.deadline, now)
		state.fill = fill
		screen(state.owner, true, fill * 100, "casting", CastBar.label(state.label, state.deadline - now))
	end

	function CastBar.stop(state, reason)
		if state.owner == nil then
			return
		end
		local finished = reason == "done"
		screen(state.owner, true, (state.fill or 0) * 100, finished and "done" or "failed", finished and state.label or "Interrupted")
		local id = GetPlayerId(state.owner)
		local token = state.barToken
		local timer = CreateTimer()
		TimerStart(timer, CastBar.FLASH, false, function()
			DestroyTimer(timer)
			if shown[id] == token then
				screen(state.owner, false)
			end
		end)
	end

	-- Text tags keep their screen size at any camera distance; the model and the gaps under the health bar scale with it.
	function CastBar.overheadPos(x, z, labelWidth, zoom)
		zoom = zoom or 1.00
		local bx = x - 16.00
		return bx, z - 44.00 - 43.00 * zoom, bx - labelWidth * zoom / 2, z - 44.00 - 106.00 * zoom
	end

	-- Local: each player's own camera distance, used only for visual properties.
	function CastBar.zoom()
		return GetCameraField(CAMERA_FIELD_TARGET_DISTANCE) / 1650.00
	end

	function CastBar.overheadText(label, left)
		return "|cffffdc78" .. CastBar.label(label, left) .. "|r"
	end

	local function groundZ(x, y)
		if spot == nil then
			spot = Location(x, y)
		else
			MoveLocation(spot, x, y)
		end
		return GetLocationZ(spot)
	end

	function CastBar.barEffect(x, y)
		local bar = CastBar.BAR
		local e = AddSpecialEffect(bar.path, x, y)
		if e ~= nil then
			live = live + 1
			BlzSetSpecialEffectScale(e, bar.scale)
			BlzSetSpecialEffectColor(e, bar.color[1], bar.color[2], bar.color[3])
			BlzSetSpecialEffectTimeScale(e, 0.00)
			BlzSetSpecialEffectTime(e, bar.time(0.00))
		end
		return e
	end

	-- Alpha, scale and height differ per player (vision, camera distance); the effect itself exists for everyone.
	function CastBar.drawBar(e, x, y, z, fill, seen, zoom)
		BlzSetSpecialEffectScale(e, CastBar.BAR.scale * (zoom or 1.00) ^ 0.56)
		BlzSetSpecialEffectPosition(e, x, y, groundZ(x, y) + z)
		BlzSetSpecialEffectTime(e, CastBar.BAR.time(fill))
		BlzSetSpecialEffectAlpha(e, seen and 255 or 0)
	end

	-- Hidden first: the model's Death sequence would otherwise flash a full bar.
	function CastBar.removeBar(e)
		live = live - 1
		BlzSetSpecialEffectAlpha(e, 0)
		DestroyEffect(e)
	end

	function CastBar.barCount()
		return live
	end

	local function endOverhead(b)
		if b.gone then
			return
		end
		b.gone = true
		if overheadOf[b.unit] == b then
			overheadOf[b.unit] = nil
		end
		for i = #overheads, 1, -1 do
			if overheads[i] == b then
				table.remove(overheads, i)
			end
		end
		if b.effect ~= nil then
			CastBar.removeBar(b.effect)
			b.effect = nil
		end
		if b.labelTag ~= nil then
			DestroyTextTag(b.labelTag)
			b.labelTag = nil
		end
	end

	local function drawOverhead(b, now)
		local u = b.unit
		local caption = CastBar.overheadText(b.label, b.deadline - now)
		local width = Boss.lineWidth(caption) * LABEL_SIZE / Boss.LINE_SIZE
		local zoom = CastBar.zoom()
		local bx, bz, lx, lz = CastBar.overheadPos(GetUnitX(u), b.height + GetUnitFlyHeight(u), width, zoom)
		local y = GetUnitY(u)
		local seen = IsUnitVisible(u, GetLocalPlayer())
		local fill = CastBar.fill(b.started, b.deadline, now)
		if b.effect ~= nil then
			CastBar.drawBar(b.effect, bx, y, bz, fill, seen, zoom)
		end
		if b.labelTag ~= nil then
			SetTextTagText(b.labelTag, caption, LABEL_SIZE)
			SetTextTagPos(b.labelTag, lx, y, lz)
			SetTextTagVisibility(b.labelTag, seen)
		end
	end

	local function permanentTag()
		local tag = CreateTextTag()
		if tag ~= nil then
			SetTextTagPermanent(tag, true)
		end
		return tag
	end

	function CastBar.overhead(unit, label, seconds, height)
		local old = overheadOf[unit]
		if old ~= nil then
			endOverhead(old)
		end
		local now = Clock.now()
		local b = {unit = unit, label = label, started = now, deadline = now + seconds, height = height or 300.00, cancel = endOverhead}
		b.effect = CastBar.barEffect(GetUnitX(unit), GetUnitY(unit))
		b.labelTag = permanentTag()
		overheadOf[unit] = b
		overheads[#overheads + 1] = b
		drawOverhead(b, now)
		Cast.wake()
		return b
	end

	function CastBar.tickOverhead(now)
		local list = {table.unpack(overheads)}
		for i = 1, #list do
			local b = list[i]
			if GetUnitTypeId(b.unit) == 0 or not UnitAlive(b.unit) or now >= b.deadline then
				endOverhead(b)
			else
				drawOverhead(b, now)
			end
		end
		return #overheads
	end

	function CastBar.overheadCount()
		return #overheads
	end

	function CastBar.overheadOf(unit)
		local b = overheadOf[unit]
		if b == nil then
			return nil
		end
		return {label = b.label, remaining = math.max(0.00, b.deadline - Clock.now()), effect = b.effect ~= nil, labelTag = b.labelTag ~= nil, height = b.height}
	end

	function CastBar.frames()
		return bg, fg, text, done, failed, border, track
	end

	function CastBar.init()
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			create()
		end)
	end
end
Cast = {
	TIME_SCALE = 1.00,
	TICK = 0.05,
	HOLD_SLACK = 1.00,
	DISPLACE = 50.00,
	RANGE_SLACK = 300.00,
	PUSHBACK = 0.00,
	PUSHBACK_CAP = 0.80,
}

do
	local defs = {}
	local active = {}
	local byUnit = {}
	local grants = {}
	local listeners = {}
	local timer = nil
	local running = false
	local listening = false

	function Cast.timeFor(def, level, mods)
		local t = def.castTime
		if type(t) == "table" then
			t = t[level] or t[#t]
		elseif type(t) == "function" then
			t = t(level)
		end
		if mods ~= nil then
			if mods.instant then
				return 0.00
			end
			if mods.factor ~= nil then
				t = t * mods.factor
			end
		end
		return math.max(0.00, (t or 0.00) * Cast.TIME_SCALE)
	end

	function Cast.step(s)
		if not s.alive then
			return "died"
		end
		if s.ended then
			return s.now >= s.deadline - Cast.TICK and "done" or "cancel"
		end
		if (s.moved2 or 0) > Cast.DISPLACE * Cast.DISPLACE then
			return "moved"
		end
		if s.target ~= nil then
			if not s.targetAlive or not s.targetSeen then
				return "lost"
			end
			local reach = (s.range or 0) + Cast.RANGE_SLACK
			if s.range ~= nil and s.distance2 > reach * reach then
				return "range"
			end
		end
		if s.now >= s.deadline then
			return "done"
		end
		return "tick"
	end

	-- Death leaves the cooldown free but keeps the mana spent; every other interrupt gives both back.
	function Cast.refund(reason)
		if reason == "done" or reason == "removed" then
			return false, false
		end
		if reason == "died" then
			return false, true
		end
		return true, true
	end

	function Cast.takeInstant(list, id, now)
		if list == nil then
			return false
		end
		for i = #list, 1, -1 do
			local g = list[i]
			if g.charges <= 0 or (g.expires ~= nil and g.expires <= now) then
				table.remove(list, i)
			end
		end
		for i = 1, #list do
			local g = list[i]
			if g.codes == nil or g.codes[id] then
				g.charges = g.charges - 1
				if g.charges <= 0 then
					table.remove(list, i)
				end
				return true
			end
		end
		return false
	end

	function Cast.pushed(state, seconds)
		local room = state.started + state.time + Cast.PUSHBACK_CAP - state.deadline
		local add = math.max(0.00, math.min(seconds, room))
		state.deadline = state.deadline + add
		return add
	end

	function Cast.on(fn)
		assert(type(fn) == "function", "Cast.on: fn must be a function")
		listeners[#listeners + 1] = fn
	end

	local function emit(event, state, reason)
		for i = 1, #listeners do
			SafeCall(listeners[i], event, state, reason)
		end
	end

	function Cast.active(unit)
		return byUnit[unit]
	end

	function Cast.definition(abilityId)
		if type(abilityId) == "string" then
			abilityId = FourCC(abilityId)
		end
		return defs[abilityId]
	end

	local function sleep()
		if running and #active == 0 and CastBar.overheadCount() == 0 then
			running = false
			PauseTimer(timer)
		end
	end

	local function remove(state)
		if byUnit[state.caster] == state then
			byUnit[state.caster] = nil
		end
		for i = #active, 1, -1 do
			if active[i] == state then
				table.remove(active, i)
			end
		end
		sleep()
	end

	local function stopHold(caster)
		if UnitAlive(caster) then
			IssueImmediateOrder(caster, "stop")
		end
	end

	-- The state leaves the table before the stop order, so the end-cast that order fires is ignored.
	local function finish(state, holding)
		remove(state)
		state.result = "done"
		if holding then
			stopHold(state.caster)
		end
		CastBar.stop(state, "done")
		local caster, id = state.caster, state.id
		SafeCall(state.def.handler, caster, state.target, state.level, state.x, state.y)
		Spells.cast(caster, id, state.target, state.level, state.x, state.y)
		emit("finish", state)
	end

	local function interrupt(state, reason, holding)
		remove(state)
		state.result = reason
		local caster, id = state.caster, state.id
		local mana, cooldown = Cast.refund(reason)
		if mana and state.mana > 0 and UnitAlive(caster) then
			SetUnitState(caster, UNIT_STATE_MANA, GetUnitState(caster, UNIT_STATE_MANA) + state.mana)
		end
		if cooldown then
			BlzEndUnitAbilityCooldown(caster, id)
		end
		if holding then
			stopHold(caster)
		end
		CastBar.stop(state, reason)
		emit("interrupt", state, reason)
	end

	function Cast.interrupt(unit, reason)
		local state = byUnit[unit]
		if state == nil then
			return false
		end
		interrupt(state, reason or "script", true)
		return true
	end

	local function check(state, now)
		local caster, target = state.caster, state.target
		local dx, dy = GetUnitX(caster) - state.x0, GetUnitY(caster) - state.y0
		local facts = {
			alive = UnitAlive(caster), now = now, deadline = state.deadline, moved2 = dx * dx + dy * dy,
			target = target, range = state.range, distance2 = 0.00,
		}
		if target ~= nil then
			facts.targetAlive = UnitAlive(target)
			facts.targetSeen = not IsUnitHidden(target) and IsUnitVisible(target, GetOwningPlayer(caster))
			local tx, ty = GetUnitX(target) - GetUnitX(caster), GetUnitY(target) - GetUnitY(caster)
			facts.distance2 = tx * tx + ty * ty
		end
		return Cast.step(facts)
	end

	local function tick()
		local now = Clock.now()
		local list = {}
		for i = 1, #active do
			list[i] = active[i]
		end
		for i = 1, #list do
			local state = list[i]
			if byUnit[state.caster] == state then
				local next = check(state, now)
				if next == "done" then
					finish(state, true)
				elseif next == "died" then
					interrupt(state, next, false)
				elseif next ~= "tick" then
					interrupt(state, next, true)
				else
					CastBar.update(state, now)
				end
			end
		end
		CastBar.tickOverhead(now)
		sleep()
	end

	function Cast.wake()
		if timer == nil then
			timer = CreateTimer()
		end
		if not running then
			running = true
			TimerStart(timer, Cast.TICK, true, tick)
		end
	end

	local function levelOf(caster, id)
		return GetUnitAbilityLevel(caster, id)
	end

	-- The engine reads the follow-through when the channel starts, so the hold always outlasts the cast time.
	local function onChannel(caster)
		local def = defs[GetSpellAbilityId()]
		if def == nil then
			return
		end
		local level = levelOf(caster, def.id)
		local hold = Cast.timeFor(def, level) + Cast.HOLD_SLACK
		BlzSetAbilityRealLevelField(BlzGetUnitAbility(caster, def.id), ABILITY_RLF_FOLLOW_THROUGH_TIME, level - 1, hold)
	end

	local function onEndCast(caster)
		local state = byUnit[caster]
		if state == nil or GetSpellAbilityId() ~= state.id then
			return
		end
		local next = Cast.step({alive = UnitAlive(caster), ended = true, now = Clock.now(), deadline = state.deadline})
		if next == "done" then
			finish(state, false)
			return
		end
		interrupt(state, next, false)
		-- A stunned caster re-casts by itself when the stun ends (the refund paid for it); a stop during the stun drops that.
		local check = CreateTimer()
		TimerStart(check, 0.00, false, function()
			DestroyTimer(check)
			if UnitAlive(caster) and GetUnitCurrentOrder(caster) == ORDER_stunned then
				IssueImmediateOrder(caster, "stop")
			end
		end)
	end

	local function onDamage(event)
		local state = event.target ~= nil and byUnit[event.target] or nil
		if state ~= nil and Cast.PUSHBACK > 0 and event.amount > 0 and event.source ~= nil
			and IsUnitEnemy(event.source, GetOwningPlayer(event.target)) then
			Cast.pushed(state, Cast.PUSHBACK)
		end
	end

	local function listen()
		if listening then
			return
		end
		listening = true
		Events.onUnit(EVENT_PLAYER_UNIT_SPELL_CHANNEL, onChannel)
		Events.onUnit(EVENT_PLAYER_UNIT_SPELL_ENDCAST, onEndCast)
	end

	function Cast.define(def)
		assert(defs[def.id] == nil, "Cast.define: ability defined twice")
		defs[def.id] = def
		listen()
	end

	function Cast.begin(caster, def, target, level, x, y)
		local old = byUnit[caster]
		if old ~= nil then
			interrupt(old, "cancel", false)
		end
		local id = def.id
		local now = Clock.now()
		local instant = Cast.takeInstant(grants[caster], id, now)
		local time = Cast.timeFor(def, level, {instant = instant})
		local state = {
			caster = caster, def = def, id = id, level = level, target = target, x = x, y = y,
			started = now, time = time, deadline = now + time, instant = instant,
			mana = BlzGetUnitAbilityManaCost(caster, id, level - 1),
			x0 = GetUnitX(caster), y0 = GetUnitY(caster),
			label = def.label or GetObjectName(id),
		}
		if target ~= nil then
			state.range = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, id), ABILITY_RLF_CAST_RANGE, level - 1)
		end
		emit("start", state)
		if time <= 0 then
			local stop = CreateTimer()
			TimerStart(stop, 0.00, false, function()
				DestroyTimer(stop)
				if byUnit[caster] == nil then
					stopHold(caster)
				end
			end)
			finish(state, false)
			return state
		end
		byUnit[caster] = state
		active[#active + 1] = state
		CastBar.start(state)
		Cast.wake()
		return state
	end

	function Cast.grantInstant(unit, opts)
		opts = opts or {}
		local codes = nil
		if opts.codes ~= nil then
			codes = {}
			for i = 1, #opts.codes do
				local code = opts.codes[i]
				codes[type(code) == "string" and FourCC(code) or code] = true
			end
		end
		local list = grants[unit]
		if list == nil then
			list = {}
			grants[unit] = list
		end
		list[#list + 1] = {
			codes = codes, charges = opts.charges or 1,
			expires = opts.duration ~= nil and Clock.now() + opts.duration or nil,
		}
	end

	function Cast.instantCharges(unit)
		local list, now, total = grants[unit], Clock.now(), 0
		if list ~= nil then
			for i = 1, #list do
				if list[i].expires == nil or list[i].expires > now then
					total = total + list[i].charges
				end
			end
		end
		return total
	end

	Damage.onAfter(onDamage)

	function Cast.init()
		CastBar.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			local state = byUnit[unit]
			if state ~= nil then
				remove(state)
				state.result = "removed"
				CastBar.stop(state, "removed")
				emit("interrupt", state, "removed")
			end
			grants[unit] = nil
		end)
	end
end
Difficulty = {
	MAX_PLAYERS = 7,
	CHECK_EVERY = 60.00,
	TABLE = {
		hostileDamage = {0.70, 0.85, 1.00, 1.00, 1.10, 1.15, 1.20},
		bossHp = {1.00, 1.50, 2.00, 2.50, 3.00, 3.50, 4.00},
		creepHp = {1.00, 1.00, 1.10, 1.20, 1.30, 1.40, 1.50},
	},
}

do
	local current = nil
	local creeps = {}

	local function clamp(n)
		return math.max(1, math.min(Difficulty.MAX_PLAYERS, math.floor(n or 1)))
	end

	function Difficulty.factor(name, n)
		return Difficulty.TABLE[name][clamp(n)]
	end

	function Difficulty.players()
		local count = 0
		for i = 0, bj_MAX_PLAYERS - 1 do
			local p = Player(i)
			if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING and GetPlayerController(p) == MAP_CONTROL_USER then
				count = count + 1
			end
		end
		return count
	end

	function Difficulty.current()
		if current == nil then
			current = clamp(Difficulty.players())
		end
		return current
	end

	-- Hostile = owned by a non-user player that is an enemy of the user who owns the target.
	function Difficulty.hostileScale(sourceOwner, targetOwner, n)
		if GetPlayerController(targetOwner) ~= MAP_CONTROL_USER or GetPlayerController(sourceOwner) == MAP_CONTROL_USER then
			return 1.00
		end
		if not IsPlayerEnemy(sourceOwner, targetOwner) then
			return 1.00
		end
		return Difficulty.factor("hostileDamage", n)
	end

	function Difficulty.onBeforeDamage(event)
		if event.source == nil or event.target == nil then
			return
		end
		local scale = Difficulty.hostileScale(GetOwningPlayer(event.source), GetOwningPlayer(event.target), Difficulty.current())
		if scale ~= 1.00 then
			event.amount = event.amount * scale
		end
	end

	function Difficulty.creepMaxHp(base, n)
		return math.floor(base * Difficulty.factor("creepHp", n) + 0.5)
	end

	-- Keeps the life proportion; the base is the unit's max HP when it was first registered.
	local function rescale(u, creep, n)
		local hp = Difficulty.creepMaxHp(creep.base, n)
		if hp == creep.hp or not UnitAlive(u) then
			return
		end
		local ratio = GetWidgetLife(u) / BlzGetUnitMaxHP(u)
		BlzSetUnitMaxHP(u, hp)
		SetWidgetLife(u, math.max(1.00, ratio * hp))
		creep.hp = hp
	end

	function Difficulty.addCreep(u)
		local base = BlzGetUnitMaxHP(u)
		local creep = {base = base, hp = base}
		creeps[u] = creep
		rescale(u, creep, Difficulty.current())
	end

	function Difficulty.removeCreep(u)
		creeps[u] = nil
	end

	function Difficulty.creepBase(u)
		return creeps[u] and creeps[u].base
	end

	-- Sets the player count and rescales living registered creeps; tests pass n to simulate other counts.
	function Difficulty.update(n)
		current = clamp(n or Difficulty.players())
		udg_PlayersCount = current
		for u, creep in pairs(creeps) do
			rescale(u, creep, current)
		end
	end

	function Difficulty.init()
		Difficulty.update()
		Damage.onBefore(Difficulty.onBeforeDamage)
		local t = CreateTrigger()
		for i = 0, bj_MAX_PLAYERS - 1 do
			TriggerRegisterPlayerEvent(t, Player(i), EVENT_PLAYER_LEAVE)
		end
		-- The leaving slot may still read as playing during the event.
		local later = CreateTimer()
		TriggerAddAction(t, function()
			TimerStart(later, 1.00, false, function()
				Difficulty.update()
			end)
		end)
		TimerStart(CreateTimer(), Difficulty.CHECK_EVERY, true, function()
			Difficulty.update()
		end)
	end
end
Boss = {
	IDLE = "idle",
	ACTIVE = "active",
	DEAD = "dead",
	ABSENT = "absent",
	LEASH_TICK = 1.00,
	LINE_RANGE = 800.00,
	LINE_TICK = 0.50,
	LINE_TIME = 3.00,
	LINE_HEIGHT = 300.00,
	LINE_SIZE = 0.026,
	LINE_WRAP = 542.00,
	LINE_RISE = 0.008,
}

do
	local defs = {}
	local byId = {}
	local byUnit = {}
	local listeners = {}
	local lineListeners = {}
	local scratch = nil
	local clock = nil
	local started = false
	local trackedBy = {}

	local function emit(def, what, gen, data)
		local event = {id = def.id, gen = gen or def.gen, what = what, t = clock and TimerGetElapsed(clock) or 0, data = data}
		for i = 1, #listeners do
			SafeCall(listeners[i], event)
		end
	end

	local function hook(fn, ...)
		if fn then
			SafeCall(fn, ...)
		end
	end

	local function isPlayerHero(u)
		return IsUnitType(u, UNIT_TYPE_HERO)
			and UnitAlive(u)
			and GetUnitTypeId(u) ~= FourCC("U002")
			and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER
	end

	Boss.isPlayerHero = isPlayerHero

	function Boss.now()
		return clock and TimerGetElapsed(clock) or 0
	end

	local function countIn(enumerate, ignored)
		local count = 0
		enumerate(scratch)
		ForGroup(scratch, function()
			local u = GetEnumUnit()
			if u ~= ignored and isPlayerHero(u) then
				count = count + 1
			end
		end)
		GroupClear(scratch)
		return count
	end

	-- 20 creeps of the boss level (creep HP = 20 L + 60), times the Difficulty boss factor for n playing users.
	function Boss.baseHp(level)
		return 20 * (20 * level + 60)
	end

	function Boss.maxHp(level, players)
		return math.floor(Boss.baseHp(level) * Difficulty.factor("bossHp", players) + 0.5)
	end

	function Boss.playingUsers()
		return Difficulty.players()
	end

	-- Applied whenever the boss stands idle at full life (init, reset, respawn), never mid-fight.
	local function applyHp(def)
		if def.level == nil then
			return
		end
		def.hp = Boss.maxHp(def.level, Boss.playingUsers())
		BlzSetUnitMaxHP(def.unit, def.hp)
		SetUnitState(def.unit, UNIT_STATE_LIFE, def.hp)
	end

	-- Bosses have no mana; costs are zeroed on this unit only, so stock abilities shared with creeps and heroes keep theirs.
	function Boss.freeCasts(u)
		local i = 0
		while true do
			local ability = BlzGetUnitAbilityByIndex(u, i)
			if ability == nil then
				return
			end
			local id = BlzGetAbilityId(ability)
			for level = 0, math.max(1, BlzGetAbilityIntegerField(ability, ABILITY_IF_LEVELS)) - 1 do
				BlzSetUnitAbilityManaCost(u, id, level, 0)
			end
			i = i + 1
		end
	end

	function Boss.countHeroes(rect, ignored)
		return countIn(function(g) GroupEnumUnitsInRect(g, rect, nil) end, ignored)
	end

	function Boss.countHeroesInRange(x, y, radius, ignored)
		return countIn(function(g) GroupEnumUnitsInRange(g, x, y, radius, nil) end, ignored)
	end

	local function lineText(lines, key)
		if key:sub(1, 6) == "phase:" then
			return lines.phases and lines.phases[key:sub(7)]
		end
		return lines[key]
	end

	-- Glyph widths in world units at LINE_SIZE, fitted to on-screen text tags; other capitals 37, other glyphs 23.
	local GLYPH = {}
	for c in ("il.,'!:;|jI"):gmatch(".") do
		GLYPH[c] = 10
	end
	for c in ("frt "):gmatch(".") do
		GLYPH[c] = 16
	end
	for c in ("mwMW"):gmatch(".") do
		GLYPH[c] = 38
	end

	local function wordWidth(word)
		local w = 0
		for c in word:gmatch("[^\128-\191]") do
			w = w + (GLYPH[c] or (c:match("%u") and 37) or 23)
		end
		return w
	end

	-- The tag wraps its text at LINE_WRAP by itself; the widest wrapped line is what gets centred.
	function Boss.lineWidth(text)
		local plain = text:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", "")
		local widest, line = 0, 0
		for word in plain:gmatch("%S+") do
			local w = wordWidth(word)
			if line > 0 and line + GLYPH[" "] + w > Boss.LINE_WRAP then
				widest = math.max(widest, line)
				line = w
			elseif line > 0 then
				line = line + GLYPH[" "] + w
			else
				line = w
			end
		end
		return math.max(widest, line)
	end

	-- Text tags are anchored at their bottom-left; lineHeight is from the ground to just above the boss's health bar.
	function Boss.linePos(def, text)
		local u = def.unit
		return GetUnitX(u) - Boss.lineWidth(text) / 2, GetUnitY(u), (def.lineHeight or Boss.LINE_HEIGHT) + GetUnitFlyHeight(u)
	end

	-- lines = {intro, death, phases = {[phase id] = text}, [mechanic] = text}; a new line cuts the boss's previous one short.
	function Boss.say(def, key)
		if type(def) == "string" then
			def = byId[def]
		end
		local u = def and def.unit
		local text = def and def.lines and lineText(def.lines, key)
		if u == nil or type(text) ~= "string" then
			return nil
		end
		local t = Boss.now()
		local last = def.line
		-- Text tag handles are recycled once a tag expires, so only a tag still inside its lifespan is touched.
		if last and last.tag and t - last.at < Boss.LINE_TIME - 0.10 then
			SetTextTagAge(last.tag, Boss.LINE_TIME)
		end
		local tag = CreateTextTag()
		if tag ~= nil then
			SetTextTagText(tag, text, Boss.LINE_SIZE)
			local x, y, z = Boss.linePos(def, text)
			SetTextTagPos(tag, x, y, z)
			SetTextTagColor(tag, 255, 220, 120, 255)
			SetTextTagVelocity(tag, 0.00, Boss.LINE_RISE)
			SetTextTagPermanent(tag, false)
			SetTextTagLifespan(tag, Boss.LINE_TIME)
			SetTextTagFadepoint(tag, Boss.LINE_TIME - 1.00)
			SetTextTagVisibility(tag, true)
		end
		def.line = {key = key, text = text, at = t, tag = tag}
		local event = {id = def.id, key = key, text = text, t = t, tag = tag}
		for i = 1, #lineListeners do
			SafeCall(lineListeners[i], event)
		end
		return tag
	end

	function Boss.onLine(fn)
		assert(type(fn) == "function", "Boss.onLine: handler must be a function")
		lineListeners[#lineListeners + 1] = fn
	end

	local function greet(def)
		if not def.greeted then
			def.greeted = true
			Boss.say(def, "intro")
		end
	end

	-- Intro when a hero first comes within LINE_RANGE of an idle boss; it re-arms once no hero is within the leash radius.
	local function watchApproach()
		for i = 1, #defs do
			local def = defs[i]
			local u = def.unit
			if def.lines and def.lines.intro and def.state == Boss.IDLE and u ~= nil and UnitAlive(u) then
				local x, y = GetUnitX(u), GetUnitY(u)
				if not def.greeted then
					if Boss.countHeroesInRange(x, y, Boss.LINE_RANGE) > 0 then
						greet(def)
					end
				elseif Boss.countHeroesInRange(x, y, def.leash and def.leash.radius or 1500.00) == 0 then
					def.greeted = false
				end
			end
		end
	end

	local Fight = {}
	Fight.__index = Fight
	Boss.Fight = Fight

	local function newFight(def)
		return setmetatable({def = def, gen = def.gen, fired = {}, units = {}, effects = {}, timers = {}, timerSlot = {}, ending = {}}, Fight)
	end

	function Fight:alive()
		return self.def.fight == self and self.def.gen == self.gen
	end

	function Fight:say(key)
		if self:alive() then
			return Boss.say(self.def, key)
		end
		return nil
	end

	function Fight:track(u)
		self.units[#self.units + 1] = u
		if u ~= nil then
			trackedBy[u] = self
		end
		return u
	end

	function Fight:spawn(typeId, x, y, facing, owner)
		local u = CreateUnit(owner or Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC(typeId), x, y, facing or bj_UNIT_FACING)
		return self:track(u)
	end

	function Fight:dummy(typeId, x, y, seconds)
		local u = self:spawn(typeId, x, y)
		UnitApplyTimedLife(u, FourCC("BTLF"), seconds or 5.00)
		return u
	end

	function Fight:effect(e)
		self.effects[#self.effects + 1] = e
		return e
	end

	-- Tagged with this fight's generation even after it ended, so tests can spot stale code.
	function Fight:emit(what, data)
		emit(self.def, what, self.gen, data)
	end

	-- Runs once on reset or death, after the fight timers stop and before its units and effects go.
	function Fight:onEnd(fn)
		self.ending[#self.ending + 1] = fn
	end

	function Fight:destroy(e)
		for i = #self.effects, 1, -1 do
			if self.effects[i] == e then
				table.remove(self.effects, i)
				DestroyEffect(e)
				return
			end
		end
	end

	local function forget(fight, t)
		local slot = fight.timerSlot[t]
		if slot == nil then
			return
		end
		local last = fight.timers[#fight.timers]
		fight.timers[slot] = last
		fight.timerSlot[last] = slot
		fight.timers[#fight.timers] = nil
		fight.timerSlot[t] = nil
	end

	local function startTimer(fight, seconds, periodic, fn)
		local t = CreateTimer()
		fight.timers[#fight.timers + 1] = t
		fight.timerSlot[t] = #fight.timers
		TimerStart(t, seconds, periodic, function()
			if not periodic then
				forget(fight, t)
				DestroyTimer(t)
			end
			if fight:alive() then
				fn()
			end
		end)
		return t
	end

	function Fight:after(seconds, fn)
		return startTimer(self, seconds, false, fn)
	end

	function Fight:every(seconds, fn)
		return startTimer(self, seconds, true, fn)
	end

	function Fight:cancel(t)
		if t ~= nil and self.timerSlot[t] ~= nil then
			forget(self, t)
			PauseTimer(t)
			DestroyTimer(t)
		end
	end

	-- wait() of a fight that has ended never returns, so code after it cannot touch the next fight.
	function Fight:run(fn)
		local co = coroutine.create(fn)
		local function resume(...)
			local ok, err = coroutine.resume(co, ...)
			if not ok then
				SafeCall(error, err, 0)
			end
		end
		local function wait(seconds)
			self:after(seconds, function()
				resume()
			end)
			coroutine.yield()
		end
		if self:alive() then
			resume(wait)
		end
		return co
	end

	local function removeUnits(units)
		for i = 1, #units do
			local u = units[i]
			if GetUnitTypeId(u) ~= 0 then
				RemoveUnit(u)
			end
		end
	end

	local function cleanup(def, keepUnits)
		local fight = def.fight
		def.fight = nil
		if fight == nil then
			return nil
		end
		for i = #fight.timers, 1, -1 do
			PauseTimer(fight.timers[i])
			DestroyTimer(fight.timers[i])
		end
		fight.timers, fight.timerSlot = {}, {}
		local ending = fight.ending
		fight.ending = {}
		for i = 1, #ending do
			SafeCall(ending[i])
		end
		for i = 1, #fight.effects do
			DestroyEffect(fight.effects[i])
		end
		for i = 1, #fight.units do
			if trackedBy[fight.units[i]] == fight then
				trackedBy[fight.units[i]] = nil
			end
		end
		if keepUnits then
			def.leftovers = fight.units
			return fight
		end
		removeUnits(fight.units)
		if def.sweep then
			if def.arenaRect then
				GroupEnumUnitsInRect(scratch, def.arenaRect, nil)
			else
				GroupEnumUnitsInRange(scratch, def.homeX, def.homeY, def.leash and def.leash.radius or 1500.00, nil)
			end
			local doomed = {}
			ForGroup(scratch, function()
				local u = GetEnumUnit()
				local typeId = GetUnitTypeId(u)
				for i = 1, #def.sweepIds do
					if typeId == def.sweepIds[i] then
						doomed[#doomed + 1] = u
					end
				end
			end)
			GroupClear(scratch)
			for i = 1, #doomed do
				RemoveUnit(doomed[i])
			end
		end
		return fight
	end

	local function restoreAtHome(def)
		local u = def.unit
		SetUnitPosition(u, def.homeX, def.homeY)
		SetUnitFacing(u, def.facing)
		IssueImmediateOrder(u, "stop")
		SetUnitInvulnerable(u, false)
		UnitRemoveBuffs(u, true, true)
		for i = 1, #def.tempAbilityIds do
			UnitRemoveAbility(u, def.tempAbilityIds[i])
		end
		applyHp(def)
		SetUnitState(u, UNIT_STATE_LIFE, GetUnitState(u, UNIT_STATE_MAX_LIFE))
		SetUnitState(u, UNIT_STATE_MANA, GetUnitState(u, UNIT_STATE_MAX_MANA))
	end

	local function leashTick(def)
		local away = 0.00
		return function()
			local u = def.unit
			if Boss.countHeroesInRange(GetUnitX(u), GetUnitY(u), def.leash.radius) > 0 then
				away = 0.00
				return
			end
			away = away + Boss.LEASH_TICK
			if away >= def.leash.after then
				Boss.reset(def.id)
			end
		end
	end

	local function start(def)
		def.gen = def.gen + 1
		def.state = Boss.ACTIVE
		local fight = newFight(def)
		def.fight = fight
		if def.leash then
			fight:every(Boss.LEASH_TICK, leashTick(def))
		end
		emit(def, "start")
		greet(def)
		hook(def.onStart, fight)
	end

	local function threshold(phase, maxLife)
		return phase.atHP or phase.atLife * maxLife
	end

	local function checkPhases(def, life)
		local fight = def.fight
		if fight == nil or def.phases == nil or life <= 0.405 then
			return
		end
		local maxLife = GetUnitState(def.unit, UNIT_STATE_MAX_LIFE)
		local due = {}
		for i = 1, #def.phases do
			local phase = def.phases[i]
			if not fight.fired[i] and life < threshold(phase, maxLife) then
				fight.fired[i] = true
				due[#due + 1] = phase
			end
		end
		if #due == 0 then
			return
		end
		-- Phases run after the damage event, in table order, each only while its fight still lives.
		fight:after(0.00, function()
			for i = 1, #due do
				if not fight:alive() then
					return
				end
				emit(def, "phase:" .. due[i].id)
				Boss.say(def, "phase:" .. due[i].id)
				hook(due[i].run, fight)
			end
		end)
	end

	local function onDamage(event)
		local def = byUnit[event.target]
		if def == nil or def.state == Boss.DEAD then
			return
		end
		local source = event.source
		if def.state == Boss.IDLE and def.arena == nil and source ~= nil
			and GetPlayerController(GetOwningPlayer(source)) == MAP_CONTROL_USER then
			start(def)
		end
		if def.state == Boss.ACTIVE then
			checkPhases(def, GetWidgetLife(event.target) - event.amount)
		end
	end

	local function onBossDeath(def)
		local fight = cleanup(def, def.keepAddsOnDeath)
		def.state = Boss.DEAD
		emit(def, "death")
		Boss.say(def, "death")
		hook(def.onDeath, fight)
		if def.respawn then
			def.respawnTimer = def.respawnTimer or CreateTimer()
			TimerStart(def.respawnTimer, def.respawn, false, function()
				Boss.respawn(def.id)
			end)
		end
	end

	local function onArenaHeroGone(u)
		for i = 1, #defs do
			local def = defs[i]
			if def.arenaRect and def.state == Boss.ACTIVE and Boss.countHeroes(def.arenaRect, u) == 0 then
				Boss.reset(def.id)
			end
		end
	end

	local function onDeath(u)
		local def = byUnit[u]
		if def then
			onBossDeath(def)
		elseif IsUnitType(u, UNIT_TYPE_HERO) and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER then
			onArenaHeroGone(u)
		end
	end

	local function watchArena(def)
		local region = CreateRegion()
		RegionAddRect(region, def.arenaRect)
		local t = CreateTrigger()
		TriggerRegisterEnterRegion(t, region, nil)
		TriggerRegisterLeaveRegion(t, region, nil)
		TriggerAddAction(t, function()
			local u = GetTriggerUnit()
			if GetTriggerEventId() == EVENT_GAME_ENTER_REGION then
				if def.state == Boss.IDLE and isPlayerHero(u) then
					start(def)
				end
			elseif def.state == Boss.ACTIVE and Boss.countHeroes(def.arenaRect, u) == 0 then
				Boss.reset(def.id)
			end
		end)
	end

	local function resolve(def, name)
		local handle = _G[name]
		assert(handle ~= nil, "Boss " .. def.id .. ": " .. name .. " is not defined")
		return handle
	end

	local function watchPortal(def, portal)
		local from, to = resolve(def, portal.from), resolve(def, portal.to)
		local region = CreateRegion()
		RegionAddRect(region, from)
		local t = CreateTrigger()
		TriggerRegisterEnterRegion(t, region, nil)
		TriggerAddAction(t, function()
			local u = GetTriggerUnit()
			if (def.state == Boss.DEAD and not portal.always) or not IsUnitType(u, UNIT_TYPE_HERO) or GetUnitTypeId(u) == FourCC("U002") then
				return
			end
			SetUnitPosition(u, GetRectCenterX(to), GetRectCenterY(to))
			if GetLocalPlayer() == GetOwningPlayer(u) then
				PanCameraToTimed(GetUnitX(u), GetUnitY(u), portal.pan or 0)
			end
		end)
	end

	local function living(def)
		local found = {}
		GroupEnumUnitsOfPlayer(scratch, Player(PLAYER_NEUTRAL_AGGRESSIVE), nil)
		ForGroup(scratch, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == def.typeId and UnitAlive(u) then
				found[#found + 1] = u
			end
		end)
		GroupClear(scratch)
		return found
	end

	local function findUnit(def)
		local found = living(def)
		assert(#found == 1, "Boss " .. def.id .. ": expected one living " .. def.type .. ", found " .. #found)
		return found[1]
	end

	local function bind(def)
		def.homeX, def.homeY = GetRectCenterX(def.homeRect), GetRectCenterY(def.homeRect)
		def.unit = findUnit(def)
		def.preplaced = def.unit
		byUnit[def.unit] = def
		applyHp(def)
		Boss.freeCasts(def.unit)
		if def.arena then
			def.arenaRect = resolve(def, def.arena.rect)
			watchArena(def)
			for i = 1, #(def.arena.portals or {}) do
				watchPortal(def, def.arena.portals[i])
			end
		end
	end

	-- An optional boss whose rect or unit is not on the map yet stays ABSENT: never bound, never fights.
	local function arm(def)
		if def.optional and (_G[def.home] == nil or #living(def) ~= 1) then
			def.state = Boss.ABSENT
			return
		end
		def.homeRect = resolve(def, def.home)
		bind(def)
	end

	local function ids(list)
		local result = {}
		for i = 1, #(list or {}) do
			result[i] = FourCC(list[i])
		end
		return result
	end

	-- Handles do not exist at file root, so rects are given by global name and resolved in Boss.init.
	function Boss.define(def)
		assert(type(def.id) == "string" and byId[def.id] == nil, "Boss.define: missing or duplicate id " .. tostring(def.id))
		assert(type(def.type) == "string", "Boss.define " .. def.id .. ": type must be a rawcode string")
		assert(type(def.home) == "string", "Boss.define " .. def.id .. ": home must be a rect global name")
		assert(def.level == nil or (math.type(def.level) == "integer" and def.level > 0), "Boss.define " .. def.id .. ": level must be a positive integer")
		for i = 1, #(def.phases or {}) do
			local phase = def.phases[i]
			assert(phase.id and (phase.atLife or phase.atHP) and type(phase.run) == "function", "Boss.define " .. def.id .. ": bad phase " .. i)
		end
		for key in pairs(def.lines and def.lines.phases or {}) do
			local known = false
			for i = 1, #(def.phases or {}) do
				known = known or def.phases[i].id == key
			end
			assert(known, "Boss.define " .. def.id .. ": line for unknown phase " .. tostring(key))
		end
		assert(def.loot == nil,"Boss.define " .. def.id .. ": loot lives in Drops (systems/drops.lua)")
		def.carry = def.carry or {}
		def.typeId = FourCC(def.type)
		def.facing = def.facing or bj_UNIT_FACING
		def.sweepIds = ids(def.sweep)
		def.tempAbilityIds = ids(def.tempAbilities)
		def.tuning = def.tuning or {}
		def.state = Boss.IDLE
		def.gen = 0
		defs[#defs + 1] = def
		byId[def.id] = def
		if started then
			arm(def)
		end
		return def
	end

	function Boss.get(id)
		return byId[id]
	end

	function Boss.isBoss(unit)
		for i = 1, #defs do
			if defs[i].unit == unit then
				return true
			end
		end
		return false
	end

	function Boss.unit(id)
		local def = byId[id]
		return def and def.unit
	end

	-- The live fight that owns the unit: the bound boss of an active fight, or a unit that fight tracks.
	function Boss.fightOf(u)
		local def = byUnit[u]
		if def ~= nil then
			return def.fight
		end
		local fight = trackedBy[u]
		if fight ~= nil and fight:alive() then
			return fight
		end
		return nil
	end

	function Boss.reset(id)
		local def = byId[id]
		if def == nil or def.state ~= Boss.ACTIVE then
			return
		end
		local fight = cleanup(def)
		def.state = Boss.IDLE
		restoreAtHome(def)
		def.greeted = false
		emit(def, "reset")
		hook(def.onReset, fight)
	end

	function Boss.respawn(id)
		local def = byId[id]
		if def == nil or def.state ~= Boss.DEAD then
			return nil
		end
		if def.respawnTimer then
			PauseTimer(def.respawnTimer)
		end
		removeUnits(def.leftovers or {})
		def.leftovers = nil
		byUnit[def.unit] = nil
		def.unit = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), def.typeId, def.homeX, def.homeY, def.facing)
		for i = 1, #def.carry do
			UnitAddItemToSlotById(def.unit, FourCC(def.carry[i]), i - 1)
		end
		byUnit[def.unit] = def
		def.state = Boss.IDLE
		applyHp(def)
		Boss.freeCasts(def.unit)
		if def.name then
			DisplayTimedTextToForce(GetPlayersAll(), 30.00, "|cffffcc00BOSS Respawned: " .. def.name .. " |cffffcc00!|r")
		end
		def.greeted = false
		emit(def, "respawn")
		hook(def.onRespawn, def, def.unit)
		return def.unit
	end

	function Boss.check(id)
		local def = byId[id]
		if def and def.state == Boss.ACTIVE then
			checkPhases(def, GetWidgetLife(def.unit))
		end
	end

	function Boss.onEvent(fn)
		assert(type(fn) == "function", "Boss.onEvent: handler must be a function")
		listeners[#listeners + 1] = fn
	end

	function Boss.init()
		started = true
		scratch = CreateGroup()
		clock = CreateTimer()
		TimerStart(clock, 1000000.00, false, nil)
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
		Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(target)
			local def = byUnit[GetAttacker()]
			if def and def.fight then
				def.fight.target = target
			end
		end)
		Damage.onAfter(onDamage)
		TimerStart(CreateTimer(), Boss.LINE_TICK, true, watchApproach)
		for i = 1, #defs do
			arm(defs[i])
		end
	end
end
BossGeo = {}

do
	function BossGeo.dist(ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		return math.sqrt(dx * dx + dy * dy)
	end

	function BossGeo.polar(x, y, distance, degrees)
		local a = math.rad(degrees)
		return x + distance * math.cos(a), y + distance * math.sin(a)
	end

	function BossGeo.angleTo(ax, ay, bx, by)
		return math.deg(math.atan(by - ay, bx - ax))
	end

	-- Smallest difference between two angles in degrees, 0..180.
	function BossGeo.angleDiff(a, b)
		local d = (a - b) % 360
		if d > 180 then
			d = 360 - d
		end
		return d
	end

	function BossGeo.distToSegment(px, py, ax, ay, bx, by)
		local dx, dy = bx - ax, by - ay
		local len2 = dx * dx + dy * dy
		if len2 == 0 then
			return BossGeo.dist(px, py, ax, ay)
		end
		local t = ((px - ax) * dx + (py - ay) * dy) / len2
		t = math.max(0, math.min(1, t))
		return BossGeo.dist(px, py, ax + t * dx, ay + t * dy)
	end

	function BossGeo.inCone(px, py, ox, oy, facing, angle, length)
		local d = BossGeo.dist(ox, oy, px, py)
		if d > length then
			return false
		end
		if d == 0 then
			return true
		end
		return BossGeo.angleDiff(BossGeo.angleTo(ox, oy, px, py), facing) <= angle / 2
	end

	function BossGeo.split(total, count)
		if count <= 0 then
			return 0
		end
		return total / count
	end

	-- Farthest point from a towards b reached in `step` samples before the first blocked(x, y); a itself is never tested.
	function BossGeo.reach(ax, ay, bx, by, step, blocked)
		local length = BossGeo.dist(ax, ay, bx, by)
		if length == 0 then
			return ax, ay
		end
		local rx, ry = ax, ay
		local d = 0
		while d < length do
			d = math.min(d + step, length)
			local x, y = ax + (bx - ax) * d / length, ay + (by - ay) * d / length
			if blocked(x, y) then
				break
			end
			rx, ry = x, y
		end
		return rx, ry
	end

	function BossGeo.ringPoints(x, y, radius, spacing)
		local n = math.max(8, math.ceil(2 * math.pi * radius / spacing))
		local points = {}
		for i = 0, n - 1 do
			local px, py = BossGeo.polar(x, y, radius, 360 * i / n)
			points[#points + 1] = {x = px, y = py}
		end
		return points
	end

	function BossGeo.linePoints(ax, ay, bx, by, count)
		local points = {}
		for i = 0, count - 1 do
			local t = count == 1 and 0.5 or i / (count - 1)
			points[#points + 1] = {x = ax + (bx - ax) * t, y = ay + (by - ay) * t}
		end
		return points
	end

	function BossGeo.conePoints(x, y, facing, angle, length, rays, perRay)
		local points = {}
		for r = 0, rays - 1 do
			local a = rays == 1 and facing or facing - angle / 2 + angle * r / (rays - 1)
			for i = 1, perRay do
				local px, py = BossGeo.polar(x, y, length * i / perRay, a)
				points[#points + 1] = {x = px, y = py}
			end
		end
		return points
	end

	-- random(lo, hi) returns an integer in lo..hi, like GetRandomInt.
	function BossGeo.shuffle(list, random)
		for i = #list, 2, -1 do
			local j = random(1, i)
			list[i], list[j] = list[j], list[i]
		end
		return list
	end

	-- candidates: {{unit, dist}}; opts: count, avoid (a unit picked only to fill up), strict (never fill with avoid), farthest.
	function BossGeo.pick(candidates, opts, random)
		local pool, spare = {}, {}
		for i = 1, #candidates do
			local c = candidates[i]
			if opts.avoid ~= nil and c.unit == opts.avoid then
				spare[#spare + 1] = c
			else
				pool[#pool + 1] = c
			end
		end
		if opts.farthest then
			table.sort(pool, function(a, b) return a.dist > b.dist end)
		else
			BossGeo.shuffle(pool, random)
		end
		if not opts.strict then
			for i = 1, #spare do
				pool[#pool + 1] = spare[i]
			end
		end
		local picked = {}
		for i = 1, math.min(opts.count or 1, #pool) do
			picked[i] = pool[i].unit
		end
		return picked
	end

	function BossGeo.pairCount(n)
		if n >= 5 then
			return 2
		elseif n >= 2 then
			return 1
		end
		return 0
	end

	-- The avoided unit (the boss's target) is linked only when no pair can be made without it.
	function BossGeo.pickPairs(units, avoid, random)
		local others, hasAvoid = {}, false
		for i = 1, #units do
			if units[i] == avoid then
				hasAvoid = true
			else
				others[#others + 1] = units[i]
			end
		end
		BossGeo.shuffle(others, random)
		local count = math.min(BossGeo.pairCount(#units), math.floor(#others / 2))
		if count == 0 and #units >= 2 and hasAvoid then
			others[#others + 1] = avoid
			count = 1
		end
		local linked = {}
		for i = 1, count do
			linked[i] = {others[2 * i - 1], others[2 * i]}
		end
		return linked
	end

	function BossGeo.product(list, key)
		local p = 1
		for i = 1, #list do
			p = p * list[i][key]
		end
		return p
	end

	function BossGeo.absorb(amount, left)
		local taken = math.min(amount, left)
		return amount - taken, left - taken
	end

	function BossGeo.reflect(amount, ratio, perHit, left)
		return math.max(0, math.min(amount * ratio, perHit, left))
	end
end
BossFx = {
	-- Ground circles as one tinted AoE-cursor image when true; false falls back to a ring of special effects.
	USE_IMAGES = true,
	IMAGE = "ReplaceableTextures\\Selection\\SpellAreaOfEffect.blp",
	IMAGE_TYPE = 2,
	-- The texture's ring sits at about 82 % of its half width (measured on screen), so the image is drawn larger to match the hit radius.
	IMAGE_SCALE = 1.22,
	RING_SPACING = 60.00,
	MOVE_EVERY = 0.10,
	STYLES = {
		red = {model = "Abilities\\Weapons\\RedDragonBreath\\RedDragonMissile.mdl", scale = 0.60, color = {255, 50, 50}},
		flash = {model = "Abilities\\Weapons\\FireBallMissile\\FireBallMissile.mdl", scale = 0.70, color = {255, 210, 40}},
		purple = {model = "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl", scale = 0.60, color = {170, 60, 255}},
		white = {model = "Abilities\\Weapons\\FrostWyrmMissile\\FrostWyrmMissile.mdl", scale = 0.60, color = {200, 230, 255}},
	},
}

-- Elemental damage a hero really loses per point dealt; Boss.hit divides by it so a share lands as written (fact_elemental_landed_on_hero).
Boss.LANDED = 1.00
Boss.RANGE = 1400.00

do
	local Fight = Boss.Fight
	local live = {mark = 0, lightning = 0, tag = 0, hold = 0, modifier = 0, shield = 0, slow = 0, castbar = 0}
	local holds = {}
	local slows = {}
	local modifiers = {}
	local shields = {}
	local scratch = nil
	local spot = nil

	local function removeFrom(list, obj)
		for i = #list, 1, -1 do
			if list[i] == obj then
				table.remove(list, i)
				return
			end
		end
	end

	-- Everything a fight creates here is released on remove() or, at the latest, when the fight ends.
	local function own(fight, kind, obj, release)
		if fight.owned == nil then
			fight.owned = {}
			fight:onEnd(function()
				local list = {table.unpack(fight.owned)}
				for i = #list, 1, -1 do
					list[i]:remove()
				end
			end)
		end
		fight.owned[#fight.owned + 1] = obj
		live[kind] = live[kind] + 1
		function obj:remove()
			if self.gone then
				return
			end
			self.gone = true
			live[kind] = live[kind] - 1
			removeFrom(fight.owned, self)
			release(self)
		end
		return obj
	end

	local function expire(fight, obj, seconds)
		if seconds then
			fight:after(seconds, function()
				obj:remove()
			end)
		end
		return obj
	end

	function BossFx.live(kind)
		return live[kind]
	end

	function BossFx.point(x, y)
		return {x = x, y = y, isPoint = true}
	end

	local function groundZ(x, y)
		if spot == nil then
			spot = Location(x, y)
		else
			MoveLocation(spot, x, y)
		end
		return GetLocationZ(spot)
	end
	BossFx.groundZ = groundZ

	local function styleOf(style)
		return BossFx.STYLES[style] or BossFx.STYLES.red
	end

	local function effectsAt(points, style)
		local s = styleOf(style)
		local list = {}
		for i = 1, #points do
			local e = AddSpecialEffect(s.model, points[i].x, points[i].y)
			BlzSetSpecialEffectScale(e, s.scale)
			list[i] = e
		end
		return list
	end

	local function mark(fight, effects, image, seconds)
		local m = own(fight, "mark", {effects = effects, image = image}, function(o)
			for i = 1, #o.effects do
				-- Missile models play an explosion as their death animation.
				BlzSetSpecialEffectAlpha(o.effects[i], 0)
				DestroyEffect(o.effects[i])
			end
			if o.image then
				ShowImage(o.image, false)
				DestroyImage(o.image)
			end
		end)
		return expire(fight, m, seconds)
	end

	local function circleImage(x, y, radius, style)
		local c = styleOf(style).color
		local half = radius * BossFx.IMAGE_SCALE
		local img = CreateImage(BossFx.IMAGE, half * 2, half * 2, 0, x - half, y - half, 0, 0, 0, 0, BossFx.IMAGE_TYPE)
		SetImageRenderAlways(img, true)
		SetImageConstantHeight(img, false, 0)
		SetImageColor(img, c[1], c[2], c[3], 255)
		ShowImage(img, true)
		return img
	end

	function BossFx.circle(fight, x, y, radius, seconds, style)
		if BossFx.USE_IMAGES then
			return mark(fight, {}, circleImage(x, y, radius, style), seconds)
		end
		return mark(fight, effectsAt(BossGeo.ringPoints(x, y, radius, BossFx.RING_SPACING), style), nil, seconds)
	end

	function BossFx.line(fight, ax, ay, bx, by, seconds, style, count)
		count = count or math.max(2, math.ceil(BossGeo.dist(ax, ay, bx, by) / BossFx.RING_SPACING) + 1)
		return mark(fight, effectsAt(BossGeo.linePoints(ax, ay, bx, by, count), style), nil, seconds)
	end

	function BossFx.cone(fight, x, y, facing, angle, length, seconds, style, rays, perRay)
		return mark(fight, effectsAt(BossGeo.conePoints(x, y, facing, angle, length, rays or 5, perRay or 3), style), nil, seconds)
	end
	-- Spreads the effects of a BossFx.line mark evenly over a new segment.
	function BossFx.moveLine(m, ax, ay, bx, by)
		if m.gone then
			return
		end
		local points = BossGeo.linePoints(ax, ay, bx, by, #m.effects)
		for i = 1, #m.effects do
			local p = points[i]
			BlzSetSpecialEffectPosition(m.effects[i], p.x, p.y, groundZ(p.x, p.y))
		end
	end


	local function coords(p)
		if type(p) == "table" and p.isPoint then
			return p.x, p.y, groundZ(p.x, p.y) + 40.00
		end
		return GetUnitX(p), GetUnitY(p), BlzGetUnitZ(p) + 60.00
	end

	local function moveBeams(fight)
		for i = 1, #fight.beams do
			local beam = fight.beams[i]
			local ax, ay, az = coords(beam.a)
			local bx, by, bz = coords(beam.b)
			MoveLightningEx(beam.bolt, true, ax, ay, az, bx, by, bz)
		end
	end

	-- a and b are units or BossFx.point(x, y); the beam follows moving units.
	function Fight:lightning(code, a, b)
		local ax, ay, az = coords(a)
		local bx, by, bz = coords(b)
		local bolt = AddLightningEx(code, true, ax, ay, az, bx, by, bz)
		if self.beams == nil then
			self.beams = {}
			self:every(BossFx.MOVE_EVERY, function()
				moveBeams(self)
			end)
		end
		local beam = own(self, "lightning", {bolt = bolt, a = a, b = b}, function(o)
			removeFrom(self.beams, o)
			DestroyLightning(o.bolt)
		end)
		self.beams[#self.beams + 1] = beam
		return beam
	end

	-- text is a string or a function returning one, re-read every `every` seconds.
	function Fight:textTag(unit, text, every, seconds, size)
		local tag = CreateTextTag()
		local function refresh()
			SetTextTagText(tag, type(text) == "function" and text() or text, size or 0.024)
			SetTextTagPosUnit(tag, unit, 120.00)
		end
		refresh()
		SetTextTagPermanent(tag, true)
		SetTextTagVisibility(tag, true)
		local t = every and self:every(every, refresh)
		local obj = own(self, "tag", {tag = tag}, function(o)
			self:cancel(t)
			DestroyTextTag(o.tag)
		end)
		return expire(self, obj, seconds)
	end

	function Fight:castBar(label, seconds)
		local def = self.def
		local bar = CastBar.overhead(def.unit, label, seconds, def.lineHeight or Boss.LINE_HEIGHT)
		local obj = own(self, "castbar", {bar = bar}, function(o)
			o.bar:cancel()
		end)
		return expire(self, obj, seconds)
	end

	-- Pauses are counted per unit, so overlapping holds from several mechanics release in any order.
	function Fight:pause(unit, seconds)
		local n = holds[unit] or 0
		holds[unit] = n + 1
		if n == 0 then
			BlzPauseUnitEx(unit, true)
		end
		local obj = own(self, "hold", {unit = unit}, function(o)
			local left = holds[o.unit] - 1
			if left > 0 then
				holds[o.unit] = left
			else
				holds[o.unit] = nil
				BlzPauseUnitEx(o.unit, false)
			end
		end)
		return expire(self, obj, seconds)
	end

	function BossFx.paused(unit)
		return holds[unit] ~= nil
	end
	-- Slows are counted per unit: the speed read at the first one is put back when the last one ends.
	function Fight:slow(opts)
		local u = opts.unit
		local s = slows[u]
		if s == nil then
			s = {base = GetUnitMoveSpeed(u), list = {}}
			slows[u] = s
		end
		local obj = {unit = u, keep = 1.00 - opts.by}
		s.list[#s.list + 1] = obj
		SetUnitMoveSpeed(u, s.base * BossGeo.product(s.list, "keep"))
		own(self, "slow", obj, function(o)
			removeFrom(s.list, o)
			if #s.list == 0 then
				slows[u] = nil
				SetUnitMoveSpeed(u, s.base)
			else
				SetUnitMoveSpeed(u, s.base * BossGeo.product(s.list, "keep"))
			end
		end)
		return expire(self, obj, opts.seconds)
	end

	function BossFx.slowed(unit)
		return slows[unit] ~= nil
	end

	local function attach(registry, kind, fight, unit, obj, seconds)
		local list = registry[unit] or {}
		registry[unit] = list
		list[#list + 1] = obj
		own(fight, kind, obj, function(o)
			removeFrom(list, o)
			if #list == 0 and registry[unit] == list then
				registry[unit] = nil
			end
		end)
		return expire(fight, obj, seconds)
	end

	-- opts: unit, taken (damage taken multiplier), seconds.
	function Fight:modifier(opts)
		return attach(modifiers, "modifier", self, opts.unit, {unit = opts.unit, taken = opts.taken or 1.00}, opts.seconds)
	end

	-- opts: unit, amount (absorbed before life), seconds, onBreak (run on a 0 s fight timer when the pool is empty).
	function Fight:shield(opts)
		return attach(shields, "shield", self, opts.unit, {unit = opts.unit, amount = opts.amount, left = opts.amount, onBreak = opts.onBreak, fight = self}, opts.seconds)
	end

	function BossFx.taken(unit)
		local list = modifiers[unit]
		return list and BossGeo.product(list, "taken") or 1.00
	end

	function BossFx.shieldLeft(unit)
		local left = 0
		for _, s in ipairs(shields[unit] or {}) do
			left = left + s.left
		end
		return left
	end

	function BossFx.onBeforeDamage(event)
		local u = event.target
		local list = modifiers[u]
		if list then
			event.amount = event.amount * BossGeo.product(list, "taken")
		end
		local pools = shields[u]
		if pools == nil or event.amount <= 0 then
			return
		end
		local copy = {table.unpack(pools)}
		for i = 1, #copy do
			local s = copy[i]
			event.amount, s.left = BossGeo.absorb(event.amount, s.left)
			if s.left <= 0 then
				s:remove()
				if s.onBreak then
					s.fight:after(0.00, s.onBreak)
				end
			end
			if event.amount <= 0 then
				return
			end
		end
	end

	Damage.onBefore(BossFx.onBeforeDamage)

	function Boss.heroesIn(x, y, radius, ignored)
		if scratch == nil then
			scratch = CreateGroup()
		end
		local found = {}
		GroupEnumUnitsInRange(scratch, x, y, radius, nil)
		ForGroup(scratch, function()
			local u = GetEnumUnit()
			if u ~= ignored and Boss.isPlayerHero(u) then
				found[#found + 1] = u
			end
		end)
		GroupClear(scratch)
		return found
	end

	-- opts: count, avoidTarget, strict, farthest, range, x, y (default: around the boss).
	function Boss.pickHeroes(fight, opts)
		opts = opts or {}
		local boss = fight.def.unit
		local x, y = opts.x or GetUnitX(boss), opts.y or GetUnitY(boss)
		local heroes = Boss.heroesIn(x, y, opts.range or Boss.RANGE)
		local candidates = {}
		for i = 1, #heroes do
			local u = heroes[i]
			candidates[i] = {unit = u, dist = BossGeo.dist(x, y, GetUnitX(u), GetUnitY(u))}
		end
		local avoid = nil
		if opts.avoidTarget then
			avoid = fight.target
		end
		return BossGeo.pick(candidates, {count = opts.count or 1, avoid = avoid, strict = opts.strict, farthest = opts.farthest}, GetRandomInt)
	end

	local function strike(fight, heroes, amountOf, what, source)
		source = source or fight.def.unit
		local hit = {}
		for i = 1, #heroes do
			local u = heroes[i]
			if UnitAlive(u) then
				Damage.deal(source, u, amountOf(u) / Boss.LANDED, Damage.ELEMENTAL)
				hit[#hit + 1] = u
			end
		end
		if what and #hit > 0 then
			fight:emit(what .. "_hit", {count = #hit, heroes = hit, source = source})
		end
		return hit
	end

	-- share of each hero's max HP as elemental damage; what = nil emits nothing.
	function Boss.hit(fight, heroes, share, what, source)
		return strike(fight, heroes, function(u)
			return share * BlzGetUnitMaxHP(u)
		end, what, source)
	end

	function Boss.hitFlat(fight, heroes, amount, what, source)
		return strike(fight, heroes, function()
			return amount
		end, what, source)
	end
end
BossShares = {}

do
	-- Boss max HP when these mechanics were tuned in absolute HP; each share keeps old number / old max HP.
	local OLD = {noaru = 4325, amatista = 3150, cronk = 5000}
	BossShares.OLD_MAX_HP = OLD

	-- One-player boss max HP now (Boss.baseHp of the boss level): add HP keeps its old number for one player and only grows with players.
	local BASE = {noaru = 12000, amatista = 9200, cronk = 17600, cospar = 15200}
	BossShares.BASE_MAX_HP = BASE

	-- Old per-hero terms (bird 400 + 200, egg 350 + 200 per hero) are taken at one hero: the boss max HP already scales with players.
	BossShares.noaru = {birdLife = 600 / BASE.noaru, birdHeal = 500 / OLD.noaru, birdKill = 150 / OLD.noaru}
	BossShares.amatista = {eggLife = 550 / BASE.amatista, markHeal = 150 / OLD.amatista}
	BossShares.cronk = {wolfLife = 1800 / BASE.cronk}
	BossShares.cospar = {assassinLife = 600 / BASE.cospar, chargeBoss = 0.03}
	BossShares.askara = {tormentHeal = 0.02}
	BossShares.grif = {bindHeal = 0.004, failHeal = 0.03}

	function BossShares.amount(fraction, maxLife)
		return math.floor(fraction * maxLife + 0.5)
	end

	function BossShares.of(id, key)
		return BossShares.amount(BossShares[id][key], BlzGetUnitMaxHP(Boss.get(id).unit))
	end
end
udg_ReviveHeroSeconds = {}
udg_DeathTimer = {}
udg_Hash = nil
udg_UDex = 0
udg_UDexRecycle = 0
udg_UDexNext = __jarray(0)
udg_UDexGen = 0
udg_UDexUnits = {}
udg_UDexPrev = __jarray(0)
udg_UnitIndexEvent = 0
udg_UnitIndexerEnabled = false
udg_UDexWasted = 0
udg_Spell_Hash = nil
udg_Spell_Unit = nil
udg_Spell_Loop = 0
udg_Spell_LoopItem = nil
udg_Spell_Item = nil
udg_Spell_TempInt = 0
udg_Spell_Itemlvl = 0
udg_Spell_Power = __jarray(0)
udg_AbilityTempNumber = 0
udg_Exp_player_group = nil
udg_HeroLevel = __jarray(0)
udg_AzusBuff = false
udg_Number_Total_Quest = 0
udg_New_Quest_Message = ""
udg_Complete_Quest_Message = ""
udg_End_Quest_Message = ""
udg_Quest_Index = __jarray(0)
udg_Quest_Number = 0
udg_Quest_Giver = {}
udg_Quest_Name = __jarray("")
udg_Quest_Description = __jarray("")
udg_Quest_Icon = __jarray("")
udg_Creep_Name = __jarray("")
udg_Type_Creeps = __jarray(0)
udg_Kills_Total = __jarray(0)
udg_Reward_Gold = __jarray(0)
udg_Reward_Lumber = __jarray(0)
udg_Reward_Exp = __jarray(0)
udg_Item_As_a_Reward = __jarray(false)
udg_Reward_Item1 = __jarray(0)
udg_Reward_Item2 = __jarray(0)
udg_Reward_Item3 = __jarray(0)
udg_Reward_Item4 = __jarray(0)
udg_Reward_Item5 = __jarray(0)
udg_Reward_Item6 = __jarray(0)
udg_Charges_Item1 = __jarray(0)
udg_Charges_Item2 = __jarray(0)
udg_Charges_Item3 = __jarray(0)
udg_Charges_Item4 = __jarray(0)
udg_Charges_Item5 = __jarray(0)
udg_Charges_Item6 = __jarray(0)
udg_Quest_Part = __jarray(0)
udg_Quest = {}
udg_Kills_Actual = __jarray(0)
udg_Kills_Message = ""
udg_PlayerNumber = 0
udg_ExpGain = 0
udg_TempUnit1 = nil
udg_TempPoint = {}
udg_Bounty = 0
udg_BountyExpGroup = nil
udg_ExpPoint = 0
udg_ExpPointR = 0
udg_ExpGainINT1 = 0
udg_TempInt = 0
udg_ExpGainINT2 = 0
udg_Quest_Reward_Lvl = __jarray(0)
udg_Quest_DescriptionR = __jarray("")
udg_Quest_DescriptionR_End = ""
udg_Items_Integer_1 = 0
udg_Items_Integer_2 = 0
udg_Items_Integer_3 = 0
udg_Items_Variable_1 = 0
udg_Items_Variable_2 = 0
udg_Items_Variable_3 = 0
udg_Quest_Dif = __jarray("")
udg_ORPGamer = nil
udg_Quest_Req = {}
udg_Sovuh7run = __jarray(0)
udg_Sovuh7runCount = 0
udg_Respmob_time = 0
udg_Respmob_time_level = 0
udg_Respmob_dont_spell = 0
udg_Respmob_chastota = 0
udg_Respmob_pleer_resp_int = 0
udg_Respmob_pleer_resp = {}
udg_Respmob_pleer_game_int = 0
udg_Respmob_pleer_game = {}
udg_Respmob_A = 0
udg_Respmob_pleer_game_group = nil
udg_Respmob_avto_unit_int = 0
udg_Respmob_baza_angle = __jarray(0.0)
udg_Respmob_baza_location = {}
udg_Respmob_baza_pleer = {}
udg_Respmob_baza_timelife = __jarray(0.0)
udg_Respmob_baza_timer_life = __jarray(0.0)
udg_Respmob_baza_type = __jarray(0)
udg_Respmob_baza_unit = {}
udg_Respmob_trigger_boolean = false
udg_Respmob_boolen_life = false
udg_Respmob_gametime = 0
udg_Alphabet = ""
udg_UPPER_CASE_COLOR = ""
udg_LOWER_CASE_COLOR = ""
udg_OTHER_CHARS_COLOR = ""
udg_SavePlayerName = false
udg_SaveHero = __jarray(0)
udg_HeroCount = 0
udg_SaveItem = __jarray(0)
udg_ItemCount = 0
udg_LOAD_VALID = false
udg_Compress = ""
udg_Base = 0
udg_SAVE_FAIL_REASON = ""
udg_PreloadName = ""
udg_Hero = nil
udg_SaveCount = 0
udg_Save = __jarray(0)
udg_HeroSpell = __jarray(0)
udg_TempItem1 = nil
udg_Code = ""
udg_LoadCount = 0
udg_Load = __jarray(0)
udg_TempItem = nil
udg_Item_bind = {}
udg_RandomNumber = 0
udg_SovuhCount = 0
udg_RandomUnit = nil
udg_Prof1req = {}
udg_Prof1quest = {}
udg_IB_FloatingTextLifeTime = 0
udg_IB_FloatingTextLifeTimeFade = 0
udg_IB_FloatingTextSpeed = 0
udg_MessageColor = ""
udg_IB_WarningMessage = ""
udg_PlayerColor = __jarray("")
udg_IB_Item = nil
udg_IB_PlayerOwned = nil
udg_IB_Key = 0
udg_IB_Hashtable = nil
udg_TempPlayerGroup = nil
udg_TempFloatingText = nil
udg_IB_IsOwned = false
udg_Pet = {}
udg_PetHero = {}
udg_TempForce = nil
udg_TempGroup = nil
udg_VKSetup = __jarray(0)
udg_DA_Casting_Unit = nil
udg_DA_Hero_Ability_Level = 0
udg_DA_Owner_of_Caster = nil
udg_DA_Targeted_Location = nil
udg_DA_Number_of_Charges = 0
udg_DA_Radius_Level_AoE = 0
udg_DA_Radius_AoE = 0
udg_DA_Base_Damage = 0
udg_DA_Damage_Group = nil
udg_DA_Loop_Distance = 0
udg_DA_Loop_Location = nil
udg_MagSurce = __jarray(0)
udg_Rune7owner = {}
udg_Recipe_ItemAmount_1 = __jarray(0)
udg_Recipe_ItemAmount_2 = __jarray(0)
udg_Recipe_ItemAmount_3 = __jarray(0)
udg_Recipe_ItemAmount_4 = __jarray(0)
udg_Recipe_ItemAmount_5 = __jarray(0)
udg_Recipe_ItemAmount_6 = __jarray(0)
udg_SP_ItemType = 0
udg_SP_Value = 0
udg_LoopingInteger = 0
udg_SP_Key = 0
udg_SP_Hashtable = nil
udg_SP_Unit = nil
udg_SP_CurrentValue = 0
udg_SP_Player = nil
udg_UnitIndexLock = __jarray(0)
udg_TimeOfGame = 0
udg_TempUnit = nil
udg_ItemHeroClass = __jarray(0)
udg_ItemHero = __jarray(0)
udg_ItemHeroClassCount = 0
udg_str = ""
udg_DmgEvN = 0
udg_DmgEvStack = {}
udg_DmgEvLife = 0
udg_DmgTypPrev = 0
udg_UnitDamageRegistered = __jarray(false)
udg_DmgEvTimer = nil
udg_TimerGlobal = {}
udg_ID_Count = 0
udg_ID_Item1 = __jarray(0)
udg_ID_Item3 = __jarray(0)
udg_ID_Item2 = __jarray(0)
udg_ID_Item4 = __jarray(0)
udg_ID_Item5 = __jarray(0)
udg_ID_Chance1 = __jarray(0)
udg_ID_Chance3 = __jarray(0)
udg_ID_Chance5 = __jarray(0)
udg_ID_Chance4 = __jarray(0)
udg_ID_Chance2 = __jarray(0)
udg_ID_Mob = __jarray(0)
udg_ID_Place = nil
udg_ID_Random = 0
udg_IDB_Item1 = __jarray(0)
udg_IDB_Item6 = __jarray(0)
udg_IDB_Item2 = __jarray(0)
udg_IDB_Item3 = __jarray(0)
udg_IDB_Item4 = __jarray(0)
udg_IDB_Item5 = __jarray(0)
udg_IDB_Item7 = __jarray(0)
udg_IDB_Chance1 = __jarray(0)
udg_IDB_Chance7 = __jarray(0)
udg_IDB_Chance2 = __jarray(0)
udg_IDB_Chance3 = __jarray(0)
udg_IDB_Chance4 = __jarray(0)
udg_IDB_Chance5 = __jarray(0)
udg_IDB_Chance6 = __jarray(0)
udg_IDB_Place = nil
udg_IDB_Boss = __jarray(0)
udg_IDB_Count = 0
udg_IDB_Item9 = __jarray(0)
udg_IDB_Item8 = __jarray(0)
udg_IDB_Item10 = __jarray(0)
udg_IDB_Chance9 = __jarray(0)
udg_IDB_Chance8 = __jarray(0)
udg_IDB_Chance10 = __jarray(0)
udg_ItemLevel = 0
udg_VKCheck = false
udg_VKColors = __jarray("")
udg_VKAble = false
udg_VKPlayers = {}
udg_VKVotes = __jarray(0)
udg_VKVoted = __jarray(0)
udg_VKMultiboard = nil
udg_VKTime = nil
udg_VKTimeWindow = nil
udg_PetShow = __jarray(0)
udg_IDB_BossName = __jarray("")
udg_AmatistaEggTimer = nil
udg_BarHash = nil
udg_NumberofTicks = 0
udg_CastingBarSize = 0
udg_BarOffset = 0
udg_PlayerColors = __jarray("")
udg_TempAbil = 0
udg_TempInteger = 0
udg_LoadingBarText = ""
udg_BeginCastTime = __jarray(0.0)
udg_Temp_Real = 0
udg_TempReal = 0
udg_EndCastTime = __jarray(0.0)
udg_TempString = ""
udg_TempBoolean = false
udg_TempPoint2 = nil
udg_CastingBar = {}
udg_CastingGroup = nil
udg_Q_Mark = {}
udg_BossPPL = __jarray(0)
udg_DummuUnit = nil
udg_AmatistaShakle = 0
udg_AmatistaShakleGroup = nil
udg_BossPhase = __jarray(0)
udg_DummuUnit1 = nil
udg_ProfItem = {}
udg_damage = 0
udg_GDD_Event = 0
udg_GDD_Damage = 0
udg_GDD_DamagedUnit = nil
udg_GDD_DamageSource = nil
udg_GDD__TriggerArray = {}
udg_GDD__Integers = __jarray(0)
udg_GDD__UnitArray = {}
udg_GDD__LeftMapGroup = nil
udg_SkillHunger = __jarray(0)
udg_PlayersCount = 0
udg_DifficultyLife = 0
udg_TeleportDT = {}
udg_TeleportDbT1 = {}
udg_TeleportDbT2 = {}
udg_Item_Type = 0
udg_ItemHeroName = __jarray("")
udg_Channel = __jarray(false)
udg_SpellCalcSource = __jarray(0)
udg_SpellPower = 0
udg_SpellCalcResult = 0
udg_Quest_Giver_Unit = {}
udg_i = 0
udg_DPet = nil
udg_DTA_Target = nil
udg_DTA_DmgDealer = nil
udg_DTA_TotalDamageDealt = 0
udg_DTA_Time = 0
udg_DTA_Interval = 0
udg_DTA_SpecialEffect = ""
udg_DTA_EffectAttachmentPoint = ""
udg_DTA_Attacktype = nil
udg_DTA_DamageType = nil
udg_DT_Integers = __jarray(0)
udg_DT_Targets = {}
udg_DT_Dealers = {}
udg_DT_Damage = __jarray(0.0)
udg_DT_DamagePerInterval = __jarray(0.0)
udg_DT_Attacktype = {}
udg_DT_DamageTypes = {}
udg_DT_IntervalReals = __jarray(0.0)
udg_DT_Effects = {}
udg_DT_ReachedInterval = __jarray(0.0)
udg_DT_ReachedDamage = __jarray(0.0)
udg_Sample_Point = nil
udg_Sample_Group = nil
udg_MapName = ""
udg_LocalFiles_WarningMessage = ""
udg_SaveShowCode = false
udg_SaveHeroName = false
udg_HeroXPConstant = 0
udg_HeroXPLevelFactor = 0
udg_HeroXPPrevLevelFactor = 0
udg_HeroXPRequired = 0
udg_SaveUnitMaxStat = 0
udg_SaveUnitType = __jarray(0)
udg_SaveUnitTypeMax = 0
udg_SaveItemType = __jarray(0)
udg_SaveItemTypeMax = 0
udg_SaveAbilityType = __jarray(0)
udg_SaveAbilityTypeMax = 0
udg_SaveLoadEvent = 0
udg_SaveValue = __jarray(0)
udg_SaveMaxValue = __jarray(0)
udg_SaveTempInt = 0
udg_SavePlayerHero = {}
udg_SaveLoadEvent_Code = ""
udg_SaveLoadEvent_Player = nil
udg_SaveTempUnit = nil
udg_SaveLoad_Slot = 0
udg_SaveTempString = ""
udg_SaveTempReal = 0
udg_HeroPlayer = {}
udg_SaveLoad_SaveToDisk = false
udg_SaveLoad_Directory = ""
udg_SaveLoad_Alphabet = ""
udg_SaveLoad_CheckName = false
udg_SaveLoad_Security = false
udg_SaveLoad_HyphenSpace = 0
udg_SaveLoad_SeperationChar = ""
udg_SaveLoad_Lower = ""
udg_SaveLoad_Number = ""
udg_SaveLoad_Upper = ""
udg_SaveLoad_MaxValue = 0
udg_SaveLoad_Hero = __jarray(0)
udg_SaveLoad_HeroCount = 0
udg_SaveLoad_AbilityCount = 0
udg_SaveLoad_Item = __jarray(0)
udg_SaveLoad_ItemCount = 0
udg_SaveLoad_Full = ""
udg_SaveLoad_Error = ""
udg_SaveLoad_Base = 0
udg_SaveLoad_Char = __jarray("")
udg_Item = nil
udg_SaveLoad_Filename = ""
udg_SaveLoad_Valid = false
udg_AbilityLevel = 0
udg_Bag = 0
udg_TempPet = nil
udg_Slot = 0
udg_SaveLoad_SpotHero = {}
udg_SaveLoad_SpotPet = {}
udg_TeleportDbT3 = {}
udg_SkillsLevel_Index = __jarray(0)
udg_MultiboardPlayers = nil
udg_HeroItemLevel = __jarray(0)
udg_MultiboardIndex = 0
udg_RB_Resp_Timer = {}
udg_tempGroup = nil
udg_Text_Duration = 0
udg_TextSize_dmg = 0
udg_TextSize_spells = 0
udg_DeathEvent = 0
udg_DamageEvent = 0
udg_AfterDamageEvent = 0
udg_heal_indices = __jarray(0)
udg_heal_lastLife = __jarray(0.0)
udg_heal_regen = __jarray(0.0)
udg_regen_buildup = __jarray(0.0)
udg_regen_timeleft = __jarray(0.0)
udg_heal_indexRef = __jarray(0)
udg_heal_inSys = __jarray(false)
udg_DamageEventTarget = nil
udg_DamageEventAmount = 0
udg_DamageBlockingAbility = 0
udg_SpellDamageAbility = 0
udg_DamageTypeExplosive = 0
udg_DamageTypeCriticalStrike = 0
udg_DamageTypeHeal = 0
udg_DamageTypeReduced = 0
udg_DamageTypeBlocked = 0
udg_DmgEvUnit = nil
udg_DmgEvRecursionN = 0
udg_DamageEventPrevAmt = 0
udg_LastDmgPrevAmount = __jarray(0.0)
udg_LastDmgValue = __jarray(0.0)
udg_DamageEventSource = nil
udg_LastDmgSource = {}
udg_LastDmgTarget = {}
udg_IsDamageSpell = false
udg_LastDmgWasSpell = __jarray(false)
udg_DamageEventType = 0
udg_LastDmgPrevType = __jarray(0)
udg_DoNotClearNext = false
udg_NextDamageOverride = false
udg_NextDamageType = 0
udg_LastDamageHP = 0
udg_DamageEventTrigger = nil
udg_DmgEvStarted = false
udg_DmgEvRunning = false
udg_DmgEvRecursionLevel = 0
udg_DamageEventOverride = false
udg_DamageModifierEvent = 0
udg_DmgEvPrevLife = 0
udg_DmgEvTrig = nil
udg_DamageEventsWasted = 0
udg_ClearDamageEvent = nil
udg_DEvAbility = 0
udg_DEvAbilityTemp = 0
udg_IsUnitAlive = __jarray(false)
udg_IsUnitReincarnating = __jarray(false)
udg_DEvRemoved = __jarray(false)
udg_CargoTransportUnit = {}
udg_DEvBlock = __jarray(false)
udg_CargoTransportGroup = {}
udg_CEvSpecial = __jarray(false)
udg_CEvPrev = __jarray(0)
udg_CEvNext = __jarray(0)
udg_CEvUnloadTimer = nil
udg_CEvBlock = __jarray(false)
udg_CargoEvent = 0
udg_DEvList = __jarray(0)
udg_UnitTypeEvent = 0
udg_DEvTimer = nil
udg_type_elemental = ""
udg_TeleportDbT4 = {}
udg_LevelUpSkills_dialog = nil
udg_type_physical = ""
gg_rct________________029 = nil
gg_rct_HeroSpawn1stVillage = nil
gg_rct_PickElf = nil
gg_rct_PickHightElf = nil
gg_rct_PickHuman = nil
gg_rct_PickOrc = nil
gg_rct_PlayMap = nil
gg_rct_RainInForest1 = nil
gg_rct_RainInForest2 = nil
gg_rct_WispSpawn = nil
gg_rct_DruEffect = nil
gg_rct_5lvlinst_enter = nil
gg_rct_Sovuh1 = nil
gg_rct_Sovuh2 = nil
gg_rct_SovuhIn = nil
gg_rct_SovuhEnter = nil
gg_rct_SovuhLeave = nil
gg_rct________________046 = nil
gg_rct________________047 = nil
gg_rct________________048 = nil
gg_rct________________049 = nil
gg_rct________________050 = nil
gg_rct________________051 = nil
gg_rct________________052 = nil
gg_rct________________053 = nil
gg_rct________________091 = nil
gg_rct________________092 = nil
gg_rct________________093 = nil
gg_rct________________094 = nil
gg_rct________________095 = nil
gg_rct________________096 = nil
gg_rct________________097 = nil
gg_rct________________100 = nil
gg_rct________________102 = nil
gg_rct________________103 = nil
gg_rct________________104 = nil
gg_rct________________105 = nil
gg_rct________________106 = nil
gg_rct________________107 = nil
gg_rct________________108 = nil
gg_rct________________109 = nil
gg_rct________________111 = nil
gg_rct________________110 = nil
gg_rct________________113 = nil
gg_rct________________114 = nil
gg_rct_Amatista_spawnEgg2 = nil
gg_rct_Amatista_spawnEgg3 = nil
gg_rct_Amatista_spawnEgg1 = nil
gg_rct_Amatista_spawnEgg4 = nil
gg_rct_Amatista_center = nil
gg_rct_AmatistaEntrase = nil
gg_rct_AmatistaEnter = nil
gg_rct_AmatistaArea = nil
gg_rct_Eidirsgul = nil
gg_rct_SovuhResp = nil
gg_rct________________064 = nil
gg_rct_SovuhArea = nil
gg_rct_TeleportT1 = nil
gg_rct_TeleportT1t2 = nil
gg_rct_TeleportT1t1 = nil
gg_rct_TeleportT1t3 = nil
gg_rct_TeleportT1t4 = nil
gg_rct_TeleportT1T2 = nil
gg_rct_TeleportT2 = nil
gg_rct_TeleportT2T1 = nil
gg_rct_Rect_007 = nil
gg_rct_LoadingAreaRed = nil
gg_rct_LoadingAreaRedPet = nil
gg_rct_Rect_010 = nil
gg_rct_LoadingAreaRed_Copy = nil
gg_rct_LoadingAreaRedPet_Copy = nil
gg_rct_Rect_010_Copy = nil
gg_rct_LoadingAreaRed_Copy_2 = nil
gg_rct_LoadingAreaRedPet_Copy_2 = nil
gg_rct_Rect_010_Copy_2 = nil
gg_rct_LoadingAreaRed_Copy_3 = nil
gg_rct_LoadingAreaRedPet_Copy_3 = nil
gg_rct_Rect_010_Copy_3 = nil
gg_rct_LoadingAreaRed_Copy_4 = nil
gg_rct_LoadingAreaRedPet_Copy_4 = nil
gg_rct_Rect_010_Copy_4 = nil
gg_rct_LoadingAreaRed_Copy_5 = nil
gg_rct_LoadingAreaRedPet_Copy_5 = nil
gg_rct_Rect_010_Copy_5 = nil
gg_rct_LoadingAreaRed_Copy_6 = nil
gg_rct_LoadingAreaRedPet_Copy_6 = nil
gg_rct_Rect_010_Copy_6 = nil
gg_rct________________098 = nil
gg_rct_Rect_013 = nil
gg_rct_Rect_020 = nil
gg_rct_Rect_039 = nil
gg_rct_Rect_040 = nil
gg_rct_TP_bandits = nil
gg_rct_Rect_057 = nil
gg_rct_Rect_058 = nil
gg_rct_Rect_059 = nil
gg_rct_Rect_060 = nil
gg_rct_Rect_061 = nil
gg_rct_Rect_062 = nil
gg_rct_Rect_063 = nil
gg_rct_Rect_074 = nil
gg_rct_TP_iceHills = nil
gg_rct_Rect_076 = nil
gg_rct_DW_tp2_in = nil
gg_rct_DW_tp1_in = nil
gg_rct_DW_tp3_in = nil
gg_rct_DW_tp4_in = nil
gg_rct_DW_tp6_out = nil
gg_rct_DW_tp5_in = nil
gg_rct_Rect_083 = nil
gg_rct_CosparHome = nil
gg_rct_AskaraHome = nil
gg_rct_CronkHome = nil
gg_rct_BalarHome = nil
gg_rct_TP_deadlyWay = nil
gg_rct_DeadlyWayTeleport = nil
gg_rct_DeadlyWay = nil
gg_rct_GravewatchRespawn = nil
gg_rct_GrifHome = nil
gg_rct_DeadlyWaySouth = nil
gg_rct_DW_tp1_out = nil
gg_rct_DW_tp2_out = nil
gg_rct_DW_tp3out = nil
gg_rct_DW_tp4out = nil
gg_rct_TP_frozen_fields = nil
gg_unit_h01Q_0026 = nil
gg_unit_h01P_0028 = nil
gg_unit_h02A_0101 = nil
gg_unit_n00F_0106 = nil
gg_unit_h02J_0161 = nil
gg_unit_h009_0164 = nil
gg_unit_h01M_0233 = nil
gg_unit_h01M_0234 = nil
gg_unit_h01M_0235 = nil
gg_unit_h01M_0236 = nil
gg_unit_h02I_0246 = nil
gg_unit_h021_0252 = nil
gg_unit_h021_0253 = nil
gg_unit_h02J_0254 = nil
gg_unit_h02J_0272 = nil
gg_unit_h021_0324 = nil
gg_unit_ncp3_0325 = nil
gg_unit_n00I_0434 = nil
gg_unit_ncp3_0437 = nil
gg_unit_h02J_0462 = nil
gg_unit_ndog_0521 = nil
gg_unit_nrac_0522 = nil
gg_unit_nfro_0524 = nil
gg_unit_n00U_0525 = nil
gg_unit_h021_0535 = nil
gg_unit_nech_0746 = nil
gg_unit_h02J_0750 = nil
gg_unit_h02J_0753 = nil
gg_unit_h02J_0759 = nil
gg_unit_n00Q_0775 = nil
gg_unit_n00R_0776 = nil
gg_unit_n00S_0777 = nil
gg_unit_nina_0795 = nil
gg_trg_RainInForest = nil
gg_trg_PustoshWater = nil
gg_trg_NecromsSpell = nil
gg_trg_TeleporterAnimation = nil
gg_trg_PetsStayNear = nil
gg_trg_SaveLoad_Horse = nil
gg_trg_DundeonCircles = nil
gg_trg_Introduction_Info = nil
gg_trg_Info_board_content = nil
gg_trg_Hash = nil
gg_trg_Players_multiboard_init = nil
gg_trg_Players_multiboard_update = nil
gg_trg_ORPGamer = nil
gg_trg_Gold = nil
gg_trg_Heal = nil
gg_trg_ms = nil
gg_trg_fog = nil
gg_trg_foggy = nil
gg_trg_roll = nil
gg_trg_delete_item = nil
gg_trg_clear = nil
gg_trg_zoom = nil
gg_trg_time_loop = nil
gg_trg_time = nil
gg_trg_gameinfo = nil
gg_trg_siucide = nil
gg_trg_Difficulty_Init = nil
gg_trg_Difficulty_Loop = nil
gg_trg_Difficulty_Set = nil
gg_trg_Party = nil
gg_trg_Friendly_fire = nil
gg_trg_Leave = nil
gg_trg_MagTmiSkill1 = nil
gg_trg_Padshii_1_skill = nil
gg_trg_Padshii_2_skill_animation = nil
gg_trg_Padshii_2_skill_stance = nil
gg_trg_Padshii_2_skill_attack = nil
gg_trg_Padshii_3_skill_animation = nil
gg_trg_Padshii_3_skill_add = nil
gg_trg_Padshii_3_skill_add2 = nil
gg_trg_VolwebnicaSkill1 = nil
gg_trg_HElf0_Magic = nil
gg_trg_HElf0_Heal = nil
gg_trg_Shaman1_Lightning_Strike = nil
gg_trg_Instant_Target = nil
gg_trg_Point_Target = nil
gg_trg_Spawn_Souls = nil
gg_trg_Pick_Human = nil
gg_trg_Pick_Orc = nil
gg_trg_Pick_MageElf = nil
gg_trg_Pick_Elf = nil
gg_trg_Proff_1_Setup = nil
gg_trg_Proff_1_Get = nil
gg_trg_Proff1_Sham = nil
gg_trg_Proff1_DarkMag = nil
gg_trg_Proff1_Knight = nil
gg_trg_Proff1_Volshenica = nil
gg_trg_Proff1_Gonec = nil
gg_trg_Proff1_Archer = nil
gg_trg_Proff1_CURSED = nil
gg_trg_Proff1_BDruid = nil
gg_trg_Proff1_Mage = nil
gg_trg_Proff1_Druid = nil
gg_trg_Respawn = nil
gg_trg_PetToggleShow = nil
gg_trg_PetTPNear = nil
gg_trg_PetFollow = nil
gg_trg_PetAfraidAttack = nil
gg_trg_PetAfraidAttaced = nil
gg_trg_PetAfraidCast = nil
gg_trg_PetSyncHP = nil
gg_trg_PetPotions = nil
gg_trg_PetTPTown = nil
gg_trg_PetLevel = nil
gg_trg_PetHeroDead = nil
gg_trg_Setup_System = nil
gg_trg_Setup_Quests_QMarks = nil
gg_trg_Setup_Quests_1_to_10 = nil
gg_trg_Quest_1_wolf = nil
gg_trg_Quest_2_wolf = nil
gg_trg_Quest_3_wolf = nil
gg_trg_Quest_4_beorn = nil
gg_trg_Quest_4_beorn_add = nil
gg_trg_Quest_5_beorn = nil
gg_trg_Quest_5_beorn_action = nil
gg_trg_Quest_6_beorn = nil
gg_trg_Quest_7_Amatista = nil
gg_trg_Quest_9_Noaru_prt_1 = nil
gg_trg_Quest_9_Noaru_prt_2 = nil
gg_trg_Quest_9_Noaru_prt_3 = nil
gg_trg_Quest_onKill = nil
gg_trg_OpenGates = nil
gg_trg_SecretAdd = nil
gg_trg_Azus = nil
gg_trg_AzusBuff = nil
gg_trg_Vulfern = nil
gg_trg_Vulfern1 = nil
gg_trg_Bernaoz = nil
gg_trg_Bernaoz2 = nil
gg_trg_TaroZulagStart = nil
gg_trg_TaroZulagStart1 = nil
gg_trg_TaroZulagStart2 = nil
gg_trg_TaroZulagDead = nil
gg_trg_TaroAddsGo = nil
gg_trg_AmatistaInstEnter = nil
gg_trg_AmatistaInst_EVADE = nil
gg_trg_AmatistaInst_onLeave = nil
gg_trg_AmatistaInst_onDied = nil
gg_trg_AmatistaBegin = nil
gg_trg_AmatistaDead = nil
gg_trg_Amatista_LS_effect = nil
gg_trg_Amatista_LS_chance = nil
gg_trg_Amatista_LS_ended = nil
gg_trg_Amatista_egg_runTimer = nil
gg_trg_Amatista_egg_goToLoop = nil
gg_trg_Amatista_egg_cameToEggSpawn = nil
gg_trg_Amatista_egg_create = nil
gg_trg_Amatista_egg_spawnSpiders = nil
gg_trg_Amatista_egg_died = nil
gg_trg_Amatista_goToCenter = nil
gg_trg_AmatistaShakle = nil
gg_trg_AmatistaPoison = nil
gg_trg_SovuhInstEnter = nil
gg_trg_SovuhInstLeave = nil
gg_trg_SovuhEnter = nil
gg_trg_Sovuh_EVADE = nil
gg_trg_Sovuh_onLeave = nil
gg_trg_Sovuh_onDied = nil
gg_trg_SovuhBegin = nil
gg_trg_SovuhDead = nil
gg_trg_SovuhSkillsTPLoop = nil
gg_trg_SovuhSkillsTP = nil
gg_trg_SovuhSkillsSovaLoop = nil
gg_trg_SovuhSkillsSova1 = nil
gg_trg_SovuhSkillsSova2 = nil
gg_trg_SovuhSkillsSova3 = nil
gg_trg_SovuhSkillsSova4 = nil
gg_trg_SovuhSkillsSova5 = nil
gg_trg_SovuhSkillsSovaEnd = nil
gg_trg_SovuhSkillsSovaCreate = nil
gg_trg_SovuhSkillsSovaKill = nil
gg_trg_SovuhSkillsUltimate = nil
gg_trg_SovuhSkillsUltimate1 = nil
gg_trg_SovuhBomb = nil
gg_trg_EnterOvo = nil
gg_trg_ovo7run1 = nil
gg_trg_ovo7run2 = nil
gg_trg_ovo7run3 = nil
gg_trg_ovo7run4 = nil
gg_trg_ovo7run5 = nil
gg_trg_ovo7run6 = nil
gg_trg_ovo7run7 = nil
gg_trg_ovo7runSkills = nil
gg_trg_OvoSkills = nil
gg_trg_Inventory = nil
gg_trg_Inventory_Bags = nil
gg_trg_Inventory_Full_Inventory_Order = nil
gg_trg_Inventory_StackConfig = nil
gg_trg_Inventory_SplitConfig = nil
gg_trg_Trophy = nil
gg_trg_IDBSetup = nil
gg_trg_IDBInit = nil
gg_trg_IDSetup = nil
gg_trg_IDInit = nil
gg_trg_GoldCoin = nil
gg_trg_Set_Setup = nil
gg_trg_ISS_Initialization = nil
gg_trg_ISS_System = nil
gg_trg_Exp_Init = nil
gg_trg_Exp_onDie_Lisener = nil
gg_trg_Bound_Setup = nil
gg_trg_Bound_onPickup = nil
gg_trg_Bound_onShopBuy = nil
gg_trg_Item_Lvl = nil
gg_trg_Items_Classes = nil
gg_trg_Items_Hero_Classes = nil
gg_trg_Items_Hero_Classes_Get = nil
gg_trg_SP_Init = nil
gg_trg_onSpellPower = nil
gg_trg_onHealPower = nil
gg_trg_Respmob_start = nil
gg_trg_Respmob_start_resp_pleer = nil
gg_trg_Respmob_start_game_pleer = nil
gg_trg_Respmob_avtostart = nil
gg_trg_Respmob_units_life = nil
gg_trg_Respmob_dead = nil
gg_trg_Respmob_life = nil
gg_trg_Respmob_gametime = nil
gg_trg_Resb_RB_Lisener = nil
gg_trg_Resp_Wolfern = nil
gg_trg_Resp_Bernaoz = nil
gg_trg_Resp_Tarozulag = nil
gg_trg_Initialize_Recipes = nil
gg_trg_Recipe_Engine = nil
gg_trg_Teleport_Init = nil
gg_trg_Teleport_Great_Forest_dialog = nil
gg_trg_Teleport_Great_Forest_move = nil
gg_trg_Teleport_Middlestone_dialog = nil
gg_trg_Teleport_Middlestone_move = nil
gg_trg_Teleport_Loading_dialog = nil
gg_trg_Teleport_Loading_move = nil
gg_trg_Teleport_IceHills_dialog = nil
gg_trg_Teleport_IceHills_move = nil
gg_trg_Configuration = nil
gg_trg_Damage_Event = nil
gg_trg_After_Damage_Event = nil
gg_trg_Heal_Configuration = nil
gg_trg_Heal_Check_Loop = nil
gg_trg_Heal_Add_Unit = nil
gg_trg_Heal_Remove_Unit = nil
gg_trg_On_Heal = nil
gg_trg_Heal_Unit = nil
gg_trg_Heal_Adjust_On_Damage = nil
gg_trg_Heal_Adjust_After_Damage = nil
gg_trg_Update_Hero_Level_Req = nil
gg_trg_Level_up_spellbook_used = nil
gg_trg_Level_up_skill_selected = nil
gg_trg_OrderType = nil
gg_trg_OrderIds = nil
gg_trg_VectorT = nil
gg_trg_UnitDex = nil
gg_trg_Alloc = nil
gg_trg_RegisterNativeEvent = nil
gg_trg_RegisterPlayerUnitEvent = nil
gg_trg_TimerUtils = nil
gg_trg_Table = nil
gg_trg_PlayerUtils = nil
gg_trg_Unit_Indexer = nil
gg_trg_Unit_Event = nil
gg_trg_Damage_Engine = nil
gg_trg_QuickTable = nil
gg_trg_MemoryLeakHelper = nil
gg_trg_Unbezeichneter_Ausl__ser_001 = nil
gg_trg_Init_____________________u = nil
gg_trg_VKSetup = nil
gg_trg_VKRefresh = nil
gg_trg_VKCommands = nil
gg_trg_VKEndKick = nil
gg_dest_B004_12312 = nil
gg_trg_Human0_Stunning_blow = nil
gg_trg_Elf0_Mana_Strike = nil
gg_trg_Elf0_Nature_Strike = nil
si__User = 2
si__Table = 48
si__TableArray = 49
si__UnitDex = 50
si__OrderType = 51
si__IntegerVector = 53
si__ItemSplit = 54
si__ItemStack = 55
si__ItemVector = 56
si__InventoryData = 57
si__InventoryVector = 58
si__Inventory = 59
si__UnitInventory = 60
si__Bag = 61
si__FullInventory = 62
s__PK_CSS_MinMax = __jarray(0)
s__TimerUtils__data = __jarray(0)
s__TimerUtils__tT = {}
st___prototype22 = {}
f__arg_unit1 = nil
f__arg_boolean1 = false
f__arg_item1 = nil
f__arg_integer1 = 0
f__arg_this = 0
f__result_boolean = false
f__result_integer = 0

function sc___prototype22_execute(i)
	TriggerExecute(st___prototype22[i])
end

function sc___prototype22_evaluate(i)
	TriggerEvaluate(st___prototype22[i])
end
yd_NullTempForce = nil
yd_NullTempItem = nil
yd_NullTempGroup = nil
yd_NullTempRegion = nil

function YDWEGetForceOfPlayerNull(whichPlayer)
	local f = CreateForce()
	ForceAddPlayer(f, whichPlayer)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

function YDWEGetInventoryIndexOfItemTypeBJNull(whichUnit, itemId)
	local index = 0
	if itemId ~= 0 then
		while true do
			if GetItemTypeId(UnitItemInSlot(whichUnit, index)) == itemId then
				return index + 1
			end
			index = index + 1
			if index >= bj_MAX_INVENTORY then break end
		end
	end
	return 0
end

function YDWEGetItemOfTypeFromUnitBJNull(whichUnit, itemId)
	local index = 0
	while true do
		yd_NullTempItem = UnitItemInSlot(whichUnit, index)
		if GetItemTypeId(yd_NullTempItem) == itemId then
			return yd_NullTempItem
		end
		index = index + 1
		if index >= bj_MAX_INVENTORY then break end
	end
	return nil
end

function YDWEGetPlayersAlliesNull(whichPlayer)
	local f = CreateForce()
	ForceEnumAllies(f, whichPlayer, nil)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

function YDWEGetPlayersByMapControlNull(whichControl)
	local f = CreateForce()
	local playerIndex = 0
	local indexPlayer = nil
	playerIndex = 0
	while true do
		indexPlayer = Player(playerIndex)
		if GetPlayerController(indexPlayer) == whichControl then
			ForceAddPlayer(f, indexPlayer)
		end
		playerIndex = playerIndex + 1
		if playerIndex == bj_MAX_PLAYER_SLOTS then break end
	end
	indexPlayer = nil
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

function YDWEGetPlayersMatchingNull(filter)
	local f = CreateForce()
	ForceEnumPlayers(f, filter)
	DestroyBoolExpr(filter)
	yd_NullTempForce = f
	f = nil
	return yd_NullTempForce
end

function YDWEGetUnitsInRangeOfLocMatchingNull(radius, whichLocation, filter)
	local g = CreateGroup()
	GroupEnumUnitsInRangeOfLoc(g, whichLocation, radius, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

function YDWEGetUnitsInRectMatchingNull(r, filter)
	local g = CreateGroup()
	GroupEnumUnitsInRect(g, r, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

function YDWEGetUnitsOfPlayerMatchingNull(whichPlayer, filter)
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, whichPlayer, filter)
	DestroyBoolExpr(filter)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

function YDWEGetUnitsSelectedAllNull(whichPlayer)
	local g = CreateGroup()
	SyncSelections()
	GroupEnumUnitsSelected(g, whichPlayer, nil)
	yd_NullTempGroup = g
	g = nil
	return yd_NullTempGroup
end

function YDWEMultiboardSetItemStyleBJNull(mb, col, row, showValue, showIcon)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemStyle(mbitem, showValue, showIcon)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

function YDWEMultiboardSetItemValueBJNull(mb, col, row, val)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemValue(mbitem, val)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

function YDWEMultiboardSetItemWidthBJNull(mb, col, row, width)
	local curRow = 0
	local curCol = 0
	local numRows = MultiboardGetRowCount(mb)
	local numCols = MultiboardGetColumnCount(mb)
	local mbitem = nil
	-- Loop over rows, using 1-based index
	while true do
		curRow = curRow + 1
		if curRow > numRows then break end
		-- Apply setting to the requested row, or all rows (if row is 0)
		if (row == 0) or (row == curRow) then
			-- Loop over columns, using 1-based index
			curCol = 0
			while true do
				curCol = curCol + 1
				if curCol > numCols then break end
				-- Apply setting to the requested column, or all columns (if col is 0)
				if (col == 0) or (col == curCol) then
					mbitem = MultiboardGetItem(mb, curRow - 1, curCol - 1)
					MultiboardSetItemWidth(mbitem, width / 100.0)
					MultiboardReleaseItem(mbitem)
				end
			end
		end
	end
	mbitem = nil
end

function YDWETriggerRegisterEnterRectSimpleNull(trig, r)
	local rHid = GetHandleId(r)
	yd_NullTempRegion = LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == nil then
		yd_NullTempRegion = CreateRegion()
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		RegionAddRect(yd_NullTempRegion, r)
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	end
	return TriggerRegisterEnterRegion(trig, yd_NullTempRegion, nil)
end

function YDWETriggerRegisterLeaveRectSimpleNull(trig, r)
	local rHid = GetHandleId(r)
	yd_NullTempRegion = LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == nil then
		yd_NullTempRegion = CreateRegion()
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		RegionAddRect(yd_NullTempRegion, r)
		SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	end
	return TriggerRegisterLeaveRegion(trig, yd_NullTempRegion, nil)
end
function YDWEGetUnitsInRangeOfLocAllNull(radius, whichLocation)
	return YDWEGetUnitsInRangeOfLocMatchingNull(radius, whichLocation, nil)
end

function YDWEGetUnitsInRectAllNull(r)
	return YDWEGetUnitsInRectMatchingNull(r, nil)
end

function YDWEGetUnitsOfPlayerAllNull(whichPlayer)
	return YDWEGetUnitsOfPlayerMatchingNull(whichPlayer, nil)
end
YDLOC = nil

--#    define YDHashS2I(any)                                  YDTRIGGER_S2I(any)
--#    define YDHashH2I(any)                                  YDTRIGGER_H2I(any)
--#      define YDHashClear(handle, type, table, key)         YDTRIGGER_HC_##type##(CLEAR)(handle, I2S(table), #key)
--#      define YDHashHas(handle, type, table, key)           YDTRIGGER_HC_##type##(HAS)(handle, I2S(table), #key)
--#
--#      define YDTRIGGER_CLEAR(Type)                         FlushStored##Type
--#      define YDTRIGGER_HAS(Type)                           HaveStored##Type
--#
--#      define FlushStoredHandleDummy(gc, table, key)        FlushStoredInteger(gc, table, key)
--#      define HaveStoredHandleDummy(gc, table, key)         HaveStoredInteger(gc, table, key)
function YDTRIGGER_SET_timer(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTimerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_trigger(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTriggerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_unit(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveUnitHandle(ht, table, key, h)
end

function YDTRIGGER_SET_item(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_group(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveGroupHandle(ht, table, key, h)
end

function YDTRIGGER_SET_player(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SavePlayerHandle(ht, table, key, h)
end

function YDTRIGGER_SET_location(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLocationHandle(ht, table, key, h)
end

function YDTRIGGER_SET_destructable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveDestructableHandle(ht, table, key, h)
end

function YDTRIGGER_SET_force(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveForceHandle(ht, table, key, h)
end

function YDTRIGGER_SET_rect(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveRectHandle(ht, table, key, h)
end

function YDTRIGGER_SET_region(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveRegionHandle(ht, table, key, h)
end

function YDTRIGGER_SET_sound(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveSoundHandle(ht, table, key, h)
end

function YDTRIGGER_SET_effect(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveEffectHandle(ht, table, key, h)
end

function YDTRIGGER_SET_unitpool(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveUnitPoolHandle(ht, table, key, h)
end

function YDTRIGGER_SET_itempool(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveItemPoolHandle(ht, table, key, h)
end

function YDTRIGGER_SET_quest(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveQuestHandle(ht, table, key, h)
end

function YDTRIGGER_SET_questitem(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveQuestItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_timerdialog(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTimerDialogHandle(ht, table, key, h)
end

function YDTRIGGER_SET_leaderboard(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLeaderboardHandle(ht, table, key, h)
end

function YDTRIGGER_SET_multiboard(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveMultiboardHandle(ht, table, key, h)
end

function YDTRIGGER_SET_multiboarditem(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveMultiboardItemHandle(ht, table, key, h)
end

function YDTRIGGER_SET_trackable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTrackableHandle(ht, table, key, h)
end

function YDTRIGGER_SET_dialog(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveDialogHandle(ht, table, key, h)
end

function YDTRIGGER_SET_button(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveButtonHandle(ht, table, key, h)
end

function YDTRIGGER_SET_texttag(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveTextTagHandle(ht, table, key, h)
end

function YDTRIGGER_SET_lightning(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveLightningHandle(ht, table, key, h)
end

function YDTRIGGER_SET_image(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveImageHandle(ht, table, key, h)
end

function YDTRIGGER_SET_fogstate(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveFogStateHandle(ht, table, key, h)
end

function YDTRIGGER_SET_fogmodifier(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveFogModifierHandle(ht, table, key, h)
end

function YDTRIGGER_SET_hashtable(ht, table, key, h)
	if h == nil then
		RemoveSavedHandle(ht, table, key)
		return true
	end
	return SaveHashtableHandle(ht, table, key, h)
end

function YDTriggerSaveLoadSystem___Init()
	YDLOC = InitHashtable()
end
function PK_DistanceBetween(x1, y1, x2, y2)
	local x = x1 - x2
	local y = y1 - y2
	return SquareRoot((x * x) + (y * y))
end
PK_CSS_AbilitiesList = __jarray(0)
PK_CSS_Power = __jarray(0)
PK_CSS_LastSetWasSuccessful = false

function PK_CSS_SetBonus(u, mode, amount, bonusType)
	local specifyMaxBonusMult = s__PK_CSS_MinMax[(bonusType * 4) + 2]
	local difference = 30 - specifyMaxBonusMult
	local i = specifyMaxBonusMult - 1
	local max = 0
	local min = 0
	local minBase = 0
	local maxState = 0.0
	local uHid = GetHandleId(u)
	local own = LoadInteger(PK_CV, uHid, 32 + bonusType)
	local currentAbility = 0
	local lessThanZero = false
	--prints("own " + I2S(own) + " amount " + I2S(amount), 10)
	-- Если юнита не существует
	PK_CSS_LastSetWasSuccessful = false
	if u == nil then
		return
	end
	-- Если значение 0 и при этом режим не "установить" то ничего не делать
	if (amount == 0) and (mode ~= 0) then
		return
	end
	-- Не существующий вид бонуса
	if (bonusType < 0) or (bonusType > 10) then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, ("|cffff0000[CSS Error]|r Invalid bonus type (" .. I2S(bonusType)) .. ")")
		return
	end
	--
	if mode == 1 then
		amount = amount + own
	elseif mode == 2 then
		amount = -amount + own
	end
	-- Установка мин и макс значений конкретных статов
	--print("бонус тип " + I2S(bonusType))
	minBase = s__PK_CSS_MinMax[(bonusType * 4) + 0]
	min = -minBase
	max = s__PK_CSS_MinMax[(bonusType * 4) + 1] - 1
	--print("Min " + I2S(min))
	--print("Max " + I2S(max))
	-- Если значение больше или меньше чем текущий предел (множитель)
	if amount > max then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((((((("|cffff0000[CSS Error]|r [Amount + Own > Max] Unit: " .. GetUnitName(u)) .. " Amount: ") .. I2S(amount)) .. " Own: ") .. I2S(own)) .. " Max: ") .. I2S(max)) .. " BonusType: ") .. I2S(bonusType))
		return
	elseif amount < min then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((((((("|cffff0000[CSS Error]|r [Amount + Own < Min] Unit: " .. GetUnitName(u)) .. " Amount: ") .. I2S(amount)) .. " Own: ") .. I2S(own)) .. " Min: ") .. I2S(min)) .. " BonusType: ") .. I2S(bonusType))
		return
	end
	-- Проверка здоровья и маны чтобы не упали до 0 или ниже
	if bonusType == 8 then
		maxState = GetUnitState(u, UNIT_STATE_MAX_LIFE)
		if (maxState > 0) and ((amount + maxState) <= 0) then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((("|cffff0000[CSS Error]|r [Amount + Max Hp <= 0] " .. GetUnitName(u)) .. " Max Hp: ") .. R2S(maxState)) .. " Amount: ") .. R2S(amount))
			return
		end
	end
	if bonusType == 9 then
		maxState = GetUnitState(u, UNIT_STATE_MAX_MANA)
		if (maxState > 0) and ((amount + maxState) <= 0) then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((("|cffff0000[CSS Error]|r [Amount + Max Mp <= 0] " .. GetUnitName(u)) .. " Max Mp: ") .. R2S(maxState)) .. " Amount: ") .. R2S(amount))
			return
		end
	end
	-- Если итоговое значение юнита = 0 то просто удаляем запись из хеш-таблицы
	if amount == 0 then
		RemoveSavedInteger(PK_CV, uHid, 32 + bonusType)
	else
		SaveInteger(PK_CV, uHid, 32 + bonusType, amount)
	end
	lessThanZero = false
	-- Если значение меньше 0 то добавляем способность с отрицательным бонусом (последняя в списке)
	if amount < 0 then
		i = s__PK_CSS_MinMax[(bonusType * 4) + 3]
		amount = minBase + amount
		lessThanZero = true
	end
	--print("i перед циклом " + I2S(i))
	--print("amount " + I2S(amount))
	-- Добавляем и удаляем нужные для конкретного значения способности циклом
	while true do
		currentAbility = PK_CSS_AbilitiesList[(i + bonusType) + (bonusType * 30)]
		if amount >= PK_CSS_Power[i] then
			UnitAddAbility(u, currentAbility)
			UnitMakeAbilityPermanent(u, true, currentAbility)
			--print("Add: " + GetObjectName(currentAbility))
			amount = amount - PK_CSS_Power[i]
		else
			UnitRemoveAbility(u, currentAbility)
			--print("Remove: " + GetObjectName(currentAbility))
		end
		i = i - 1
		if i < 0 then break end
	end
	--
	currentAbility = PK_CSS_AbilitiesList[((30 * (bonusType + 1)) + bonusType) - difference]
	--print("ищу абилку отнятия в массиве " + I2S(((_PK_CSS_MaxBonusMult * (bonusType + 1)) + bonusType) - difference))
	--print("абилка отнятия " + GetObjectName(currentAbility))
	if lessThanZero then
		UnitAddAbility(u, currentAbility)
		UnitMakeAbilityPermanent(u, true, currentAbility)
		--print("Add: " + GetObjectName(currentAbility))
	else
		UnitRemoveAbility(u, currentAbility)
		--print("Remove: " + GetObjectName(currentAbility))
	end
	PK_CSS_LastSetWasSuccessful = true
end

function PK_CSS_ClearBonus(u, bonusType, removeAbilities)
	if u == nil then
		return
	end
	if (bonusType > 10) or (bonusType < 0) then
		return
	end
	if removeAbilities then
		PK_CSS_SetBonus(u, 0, 0, bonusType)
	else
		RemoveSavedInteger(PK_CV, GetHandleId(u), 32 + bonusType)
	end
end

function PK_CSS_ClearAll(u, removeAbilities)
	local i = 0
	while true do
		if i > 10 then break end
		PK_CSS_ClearBonus(u, i, removeAbilities)
		i = i + 1
	end
end

function PK_CSS_GetBonus(u, bonusType)
	if (bonusType > 10) or (bonusType < 0) then
		return 0
	end
	return LoadInteger(PK_CV, GetHandleId(u), 32 + bonusType)
end

function PK_CSS_GetBonusLimit(bonusType, limit)
	if (bonusType > 10) or (bonusType < 0) then
		return 0
	end
	if limit == 0 then
		return s__PK_CSS_MinMax[(bonusType * 4) + limit]
	else
		return s__PK_CSS_MinMax[(bonusType * 4) + limit] - 1
	end
end
Ascii__Ints = __jarray(0)
Ascii__Chars = __jarray("")

function AAxPKTestCommands___Char2Ascii(s)
	local i = Ascii__Ints[R2I(StringHash(s) / 0x1F0748) + 0x3EA]
	if (i == 47) and (s == "\\") then
		i = 92
	elseif ((i >= 65) and (i <= 90)) and (s ~= Ascii__Chars[i]) then
		i = i + 32
	end
	return i
end

function AAxPKTestCommands___String2Id(s)
	local result = 0
	local i = 0
	while true do
		result = (result * 256) + AAxPKTestCommands___Char2Ascii(SubString(s, i, i + 1))
		i = i + 1
		if i == 4 then break end
	end
	return result
end

function Ascii__onInit()
	Ascii__Ints[931] = 8
	Ascii__Ints[1075] = 9
	Ascii__Ints[1586] = 10
	Ascii__Ints[1340] = 12
	Ascii__Ints[412] = 13
	Ascii__Ints[198] = 32
	Ascii__Ints[1979] = 33
	Ascii__Ints[1313] = 34
	Ascii__Ints[1003] = 35
	Ascii__Ints[1264] = 36
	Ascii__Ints[983] = 37
	Ascii__Ints[1277] = 38
	Ascii__Ints[306] = 39
	Ascii__Ints[904] = 40
	Ascii__Ints[934] = 41
	Ascii__Ints[917] = 42
	Ascii__Ints[1972] = 43
	Ascii__Ints[1380] = 44
	Ascii__Ints[1985] = 45
	Ascii__Ints[869] = 46
	Ascii__Ints[1906] = 47
	Ascii__Ints[883] = 48
	Ascii__Ints[1558] = 49
	Ascii__Ints[684] = 50
	Ascii__Ints[582] = 51
	Ascii__Ints[668] = 52
	Ascii__Ints[538] = 53
	Ascii__Ints[672] = 54
	Ascii__Ints[1173] = 55
	Ascii__Ints[71] = 56
	Ascii__Ints[277] = 57
	Ascii__Ints[89] = 58
	Ascii__Ints[1141] = 59
	Ascii__Ints[39] = 60
	Ascii__Ints[1171] = 61
	Ascii__Ints[51] = 62
	Ascii__Ints[305] = 0
	Ascii__Ints[0] = 64
	Ascii__Ints[222] = 65
	Ascii__Ints[178] = 66
	Ascii__Ints[236] = 67
	Ascii__Ints[184] = 68
	Ascii__Ints[1295] = 69
	Ascii__Ints[1390] = 70
	Ascii__Ints[1276] = 71
	Ascii__Ints[203] = 72
	Ascii__Ints[1314] = 73
	Ascii__Ints[209] = 74
	Ascii__Ints[1315] = 75
	Ascii__Ints[170] = 76
	Ascii__Ints[1357] = 77
	Ascii__Ints[1343] = 78
	Ascii__Ints[1397] = 79
	Ascii__Ints[1420] = 80
	Ascii__Ints[1419] = 81
	Ascii__Ints[1396] = 82
	Ascii__Ints[1374] = 83
	Ascii__Ints[1407] = 84
	Ascii__Ints[499] = 85
	Ascii__Ints[1465] = 86
	Ascii__Ints[736] = 87
	Ascii__Ints[289] = 88
	Ascii__Ints[986] = 89
	Ascii__Ints[38] = 90
	Ascii__Ints[1230] = 91
	Ascii__Ints[1636] = 93
	Ascii__Ints[1416] = 94
	Ascii__Ints[1917] = 95
	Ascii__Ints[217] = 96
	Ascii__Ints[833] = 123
	Ascii__Ints[1219] = 124
	Ascii__Ints[553] = 125
	Ascii__Ints[58] = 126
	Ascii__Chars[0] = "?"
	Ascii__Chars[8] = "\\b"
	Ascii__Chars[9] = "\t"
	Ascii__Chars[10] = "\n"
	Ascii__Chars[12] = "\\f"
	Ascii__Chars[13] = "\r"
	Ascii__Chars[32] = " "
	Ascii__Chars[33] = "!"
	Ascii__Chars[34] = "\"//"
	Ascii__Chars[35] = "#"
	Ascii__Chars[36] = "$"
	Ascii__Chars[37] = "%"
	Ascii__Chars[38] = "&"
	Ascii__Chars[39] = "'"
	Ascii__Chars[40] = "("
	Ascii__Chars[41] = ")"
	Ascii__Chars[42] = "*"
	Ascii__Chars[43] = "+"
	Ascii__Chars[44] = ","
	Ascii__Chars[45] = "-"
	Ascii__Chars[46] = "."
	Ascii__Chars[47] = "/"
	Ascii__Chars[48] = "0"
	Ascii__Chars[49] = "1"
	Ascii__Chars[50] = "2"
	Ascii__Chars[51] = "3"
	Ascii__Chars[52] = "4"
	Ascii__Chars[53] = "5"
	Ascii__Chars[54] = "6"
	Ascii__Chars[55] = "7"
	Ascii__Chars[56] = "8"
	Ascii__Chars[57] = "9"
	Ascii__Chars[58] = ":"
	Ascii__Chars[59] = ";"
	Ascii__Chars[60] = "<"
	Ascii__Chars[61] = "="
	Ascii__Chars[62] = ">"
	Ascii__Chars[63] = "?"
	Ascii__Chars[64] = "@"
	Ascii__Chars[65] = "A"
	Ascii__Chars[66] = "B"
	Ascii__Chars[67] = "C"
	Ascii__Chars[68] = "D"
	Ascii__Chars[69] = "E"
	Ascii__Chars[70] = "F"
	Ascii__Chars[71] = "G"
	Ascii__Chars[72] = "H"
	Ascii__Chars[73] = "I"
	Ascii__Chars[74] = "J"
	Ascii__Chars[75] = "K"
	Ascii__Chars[76] = "L"
	Ascii__Chars[77] = "M"
	Ascii__Chars[78] = "N"
	Ascii__Chars[79] = "O"
	Ascii__Chars[80] = "P"
	Ascii__Chars[81] = "Q"
	Ascii__Chars[82] = "R"
	Ascii__Chars[83] = "S"
	Ascii__Chars[84] = "T"
	Ascii__Chars[85] = "U"
	Ascii__Chars[86] = "V"
	Ascii__Chars[87] = "W"
	Ascii__Chars[88] = "X"
	Ascii__Chars[89] = "Y"
	Ascii__Chars[90] = "Z"
	Ascii__Chars[91] = "["
	Ascii__Chars[92] = "\\"
	Ascii__Chars[93] = "]"
	Ascii__Chars[94] = "^"
	Ascii__Chars[95] = "_"
	Ascii__Chars[96] = "`"
	Ascii__Chars[97] = "a"
	Ascii__Chars[98] = "b"
	Ascii__Chars[99] = "c"
	Ascii__Chars[100] = "d"
	Ascii__Chars[101] = "e"
	Ascii__Chars[102] = "f"
	Ascii__Chars[103] = "g"
	Ascii__Chars[104] = "h"
	Ascii__Chars[105] = "i"
	Ascii__Chars[106] = "j"
	Ascii__Chars[107] = "k"
	Ascii__Chars[108] = "l"
	Ascii__Chars[109] = "m"
	Ascii__Chars[110] = "n"
	Ascii__Chars[111] = "o"
	Ascii__Chars[112] = "p"
	Ascii__Chars[113] = "q"
	Ascii__Chars[114] = "r"
	Ascii__Chars[115] = "s"
	Ascii__Chars[116] = "t"
	Ascii__Chars[117] = "u"
	Ascii__Chars[118] = "v"
	Ascii__Chars[119] = "w"
	Ascii__Chars[120] = "x"
	Ascii__Chars[121] = "y"
	Ascii__Chars[122] = "z"
	Ascii__Chars[123] = "{"
	Ascii__Chars[124] = "|"
	Ascii__Chars[125] = "}"
	Ascii__Chars[126] = "~"
end

function PK_TestCommandsActivate()
	local s = GetEventPlayerChatString()
	local p = GetTriggerPlayer()
	local pid = GetPlayerId(p)
	local len = StringLength(s)
	local i = 0
	local lvl = 0
	if GetTriggerEventId() == EVENT_PLAYER_UNIT_SELECTED then
		PK_TestCommandsUnit[pid] = GetTriggerUnit()
	else
		-- Control
		if s == "-c" then
			if not PK_TestCommandsControl[pid] then
				PK_TestCommandsControl[pid] = true
			else
				PK_TestCommandsControl[pid] = false
			end
			i = 0
			while true do
				if i > bj_MAX_PLAYERS then break end
				if i ~= GetPlayerId(p) then
					SetPlayerAlliance(Player(i), p, ALLIANCE_SHARED_CONTROL, PK_TestCommandsControl[pid])
				end
				i = i + 1
			end
			-- Owner
		elseif SubString(s, 0, 3) == "-ow" then
			i = IMaxBJ(S2I(SubString(s, 3, len)), 1)
			SetUnitOwner(PK_TestCommandsUnit[pid], Player(i - 1), true)
			-- Animation
		elseif SubString(s, 0, 3) == "-an" then
			SetUnitAnimationByIndex(PK_TestCommandsUnit[pid], S2I(SubString(s, 4, len)))
			-- Level
		elseif SubString(s, 0, 3) == "-ls" then
			i = S2I(SubString(s, 4, len))
			lvl = GetUnitLevel(PK_TestCommandsUnit[pid])
			if i > lvl then
				SetHeroLevel(PK_TestCommandsUnit[pid], i, true)
			elseif i < lvl then
				UnitStripHeroLevel(PK_TestCommandsUnit[pid], lvl - i)
			end
			-- Refresh Full/Only Skills
		elseif s == "-r" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_LIFE, 1000000000.00)
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_MANA, 1000000000.00)
			UnitResetCooldown(PK_TestCommandsUnit[pid])
		elseif s == "-rs" then
			UnitResetCooldown(PK_TestCommandsUnit[pid])
			-- HP/MP
		elseif SubString(s, 0, 3) == "-hp" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_LIFE, S2R(SubString(s, 4, len)))
		elseif SubString(s, 0, 3) == "-mp" then
			SetUnitState(PK_TestCommandsUnit[pid], UNIT_STATE_MANA, S2R(SubString(s, 4, len)))
			-- Invunerable/Vunerable
		elseif s == "-invul" then
			SetUnitInvulnerable(PK_TestCommandsUnit[pid], true)
		elseif s == "-vul" then
			SetUnitInvulnerable(PK_TestCommandsUnit[pid], false)
			-- Pause/Unpause
		elseif s == "-p" then
			PauseUnit(PK_TestCommandsUnit[pid], true)
		elseif s == "-up" then
			PauseUnit(PK_TestCommandsUnit[pid], false)
			-- Gold/Lumber
		elseif SubString(s, 0, 3) == "-g " then
			SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, S2I(SubString(s, 3, len)))
		elseif SubString(s, 0, 3) == "-l " then
			SetPlayerState(p, PLAYER_STATE_RESOURCE_LUMBER, S2I(SubString(s, 3, len)))
			-- Str/Agi/Int
		elseif SubString(s, 0, 4) == "-str" then
			SetHeroStr(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
		elseif SubString(s, 0, 4) == "-agi" then
			SetHeroAgi(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
		elseif SubString(s, 0, 4) == "-int" then
			SetHeroInt(PK_TestCommandsUnit[pid], S2I(SubString(s, 5, len)), true)
			-- Blink
		elseif s == "-b" then
			if GetUnitAbilityLevel(PK_TestCommandsUnit[pid], FourCC("pa00")) < 1 then
				UnitAddAbility(PK_TestCommandsUnit[pid], FourCC("pa00"))
			else
				UnitRemoveAbility(PK_TestCommandsUnit[pid], FourCC("pa00"))
			end
		elseif s == "-fog" then
			if not PK_TestCommandsFogState[pid] then
				FogModifierStart(PK_TestCommandsFog[pid])
				PK_TestCommandsFogState[pid] = true
			else
				FogModifierStop(PK_TestCommandsFog[pid])
				PK_TestCommandsFogState[pid] = false
			end
		elseif s == "-ms" then
			DisplayTimedTextToPlayer(p, 0, 0, 5.00, (("|cff00ffff" .. GetUnitName(PK_TestCommandsUnit[pid])) .. "|r |cffffcc00Move speed: |r") .. I2S(R2I(GetUnitMoveSpeed(PK_TestCommandsUnit[pid]))))
		elseif (s == "-clear") and (s ~= "-с") then
			if PK_LocalPlayer == p then
				ClearTextMessages()
			end
		elseif s == "-k" then
			KillUnit(PK_TestCommandsUnit[pid])
		elseif SubString(s, 0, 4) == "-cam" then
			if (S2I(SubString(s, 5, 10)) > 5000) or (S2I(SubString(s, 5, 10)) < 10) then
			else
				if PK_LocalPlayer == p then
					SetCameraField(CAMERA_FIELD_TARGET_DISTANCE, S2R(SubString(s, 5, 10)), 0)
				end
			end
		elseif SubString(s, 0, 8) == "-setname" then
			SetPlayerName(p, SubString(s, 9, len))
			DisplayTimedTextToPlayer(p, 0, 0, 10.00, ("|cffffcc00Your name has been changed to:|r " .. "|cff00ff00") .. GetPlayerName(p))
		elseif SubString(s, 0, 8) == "-getname" then
			DisplayTimedTextToPlayer(p, 0, 0, 10.00, ("|cffffcc00Your current name is:|r " .. "|cff00ff00") .. GetPlayerName(p))
			-- Create item
		elseif SubString(s, 0, 3) == "-ci" then
			-- The camera position is local to each player; spawning there desyncs, so spawn at the selected unit.
			if PK_TestCommandsUnit[pid] ~= nil then
				CreateItem(AAxPKTestCommands___String2Id(SubString(s, 4, len)), GetUnitX(PK_TestCommandsUnit[pid]), GetUnitY(PK_TestCommandsUnit[pid]))
			end
		elseif SubString(s, 0, 3) == "-cu" then
			if PK_TestCommandsUnit[pid] ~= nil then
				CreateUnit(Player(pid), AAxPKTestCommands___String2Id(SubString(s, 4, len)), GetUnitX(PK_TestCommandsUnit[pid]), GetUnitY(PK_TestCommandsUnit[pid]), 0.)
			end
		elseif SubString(s, 0, 3) == "-aa" then
			-- Add ability
			UnitAddAbility(PK_TestCommandsUnit[pid], AAxPKTestCommands___String2Id(SubString(s, 4, len)))
		elseif SubString(s, 0, 3) == "-ra" then
			-- Remove ability
			UnitRemoveAbility(PK_TestCommandsUnit[pid], AAxPKTestCommands___String2Id(SubString(s, 4, len)))
		elseif s == "-testlist 1" then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ffffTest commands list 1 :|r\n-c control of all units\n-ow # set unit owner\n-an # play unit animation by index\n-ls # set unit level\n-r refresh unit hp/mp/cooldowns\n-rs refresh unit cooldowns\n-hp # set unit health\n-mp # set unit mana\n-invul make unit invulnerable\n-vul make unit vulnerable\n-p pause unit\n-up unpause unit\n-g # set own gold\n-l # set own lumber")
		elseif s == "-testlist 2" then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ffffTest commands list 2 :|r\n-str # set hero str\n-agi # set hero agi\n-int # set hero int\n-b add test blink for unit\n-fog turn on/off own full vision on map\n-ms display unit move speed\n-clear clear all messages from screen\n-k kill unit\n-setname # change own name to\n-getname display own name\n-ci xxx create item by rawcode\n-aa xxx add skill by rawcode\n-ra xxx remove skill by rawcode\n-cu xxx create unit by rawcode")
		end
	end
	p = nil
end
PK_LocalPlayer = nil
PK_TestCommandsUnit = {}
PK_TestCommandsControl = __jarray(false)
PK_TestCommandsFog = {}
PK_TestCommandsFogState = __jarray(false)
Trg_PK_TestCommands = nil

function PK_AfterStart()
	local t = GetExpiredTimer()
	PK_LocalPlayer = GetLocalPlayer()
	PauseTimer(t)
	DestroyTimer(t)
	t = nil
end

function PK_MapInit()
	local t = CreateTimer()
	local i = 0
	local i2 = 0
	local u = nil
	local idx = __jarray(0) -- jass: integer array
	local trig = nil
	-- Установка мин и макс значений
	-- Первый индекс = бонусы
	-- Второй индекс 0 = мин 1 = макс 2 = Множитель. 3 = Сколько можно отнять (множитель).
	-- Armor
	s__PK_CSS_MinMax[(0 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(0 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(0 * 4) + 2] = 23
	s__PK_CSS_MinMax[(0 * 4) + 3] = 22
	-- Attack Speed
	s__PK_CSS_MinMax[(1 * 4) + 0] = 8192
	s__PK_CSS_MinMax[(1 * 4) + 1] = 8192
	s__PK_CSS_MinMax[(1 * 4) + 2] = 13
	s__PK_CSS_MinMax[(1 * 4) + 3] = 12
	-- Damage
	s__PK_CSS_MinMax[(2 * 4) + 0] = 1073741824
	s__PK_CSS_MinMax[(2 * 4) + 1] = 1073741824
	s__PK_CSS_MinMax[(2 * 4) + 2] = 30
	s__PK_CSS_MinMax[(2 * 4) + 3] = 29
	-- Agility
	s__PK_CSS_MinMax[(3 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(3 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(3 * 4) + 2] = 23
	s__PK_CSS_MinMax[(3 * 4) + 3] = 18
	-- Intelligence
	s__PK_CSS_MinMax[(4 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(4 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(4 * 4) + 2] = 23
	s__PK_CSS_MinMax[(4 * 4) + 3] = 18
	-- Strength
	s__PK_CSS_MinMax[(5 * 4) + 0] = 524288
	s__PK_CSS_MinMax[(5 * 4) + 1] = 8388608
	s__PK_CSS_MinMax[(5 * 4) + 2] = 23
	s__PK_CSS_MinMax[(5 * 4) + 3] = 18
	-- Health Regen
	s__PK_CSS_MinMax[(6 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(6 * 4) + 1] = 33554432
	s__PK_CSS_MinMax[(6 * 4) + 2] = 25
	s__PK_CSS_MinMax[(6 * 4) + 3] = 22
	-- Mana Regen
	s__PK_CSS_MinMax[(7 * 4) + 0] = 4194304
	s__PK_CSS_MinMax[(7 * 4) + 1] = 4194304
	s__PK_CSS_MinMax[(7 * 4) + 2] = 22
	s__PK_CSS_MinMax[(7 * 4) + 3] = 21
	-- Health Bonus
	s__PK_CSS_MinMax[(8 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(8 * 4) + 1] = 67108864
	s__PK_CSS_MinMax[(8 * 4) + 2] = 26
	s__PK_CSS_MinMax[(8 * 4) + 3] = 22
	-- Mana Bonus
	s__PK_CSS_MinMax[(9 * 4) + 0] = 8388608
	s__PK_CSS_MinMax[(9 * 4) + 1] = 67108864
	s__PK_CSS_MinMax[(9 * 4) + 2] = 26
	s__PK_CSS_MinMax[(9 * 4) + 3] = 22
	-- Sight Range
	s__PK_CSS_MinMax[(10 * 4) + 0] = 8192
	s__PK_CSS_MinMax[(10 * 4) + 1] = 8192
	s__PK_CSS_MinMax[(10 * 4) + 2] = 13
	s__PK_CSS_MinMax[(10 * 4) + 3] = 12
	i = 0
	while true do
		if i > 30 then break end
		if i < 10 then
			idx[i] = i
		elseif (i > 9) and (i < 35) then
			idx[i] = (97 - 48) + (i - 10)
		elseif (i > 34) and (i < 60) then
			idx[i] = (65 - 48) + (i - 35)
		end
		i = i + 1
	end
	i = 0
	while true do
		if i > 30 then break end
		if i < 27 then
			PK_CSS_AbilitiesList[(i + 8) + (30 * 8)] = FourCC("ZxE0") + idx[i]
			PK_CSS_AbilitiesList[(i + 9) + (30 * 9)] = FourCC("ZxD0") + idx[i]
		end
		if i < 26 then
			PK_CSS_AbilitiesList[(i + 6) + (30 * 6)] = FourCC("ZxJ0") + idx[i]
		end
		if i < 24 then
			PK_CSS_AbilitiesList[(i + 0) + (30 * 0)] = FourCC("ZxA0") + idx[i]
			PK_CSS_AbilitiesList[(i + 3) + (30 * 3)] = FourCC("ZxG0") + idx[i]
			PK_CSS_AbilitiesList[(i + 4) + (30 * 4)] = FourCC("ZxH0") + idx[i]
			PK_CSS_AbilitiesList[(i + 5) + (30 * 5)] = FourCC("ZxF0") + idx[i]
		end
		if i < 23 then
			PK_CSS_AbilitiesList[(i + 7) + (30 * 7)] = FourCC("ZxK0") + idx[i]
		end
		if i < 14 then
			--print("положил в массив " + I2S(i + 1 + (_PK_CSS_MaxBonusMult * 1)) + " абилку " + GetObjectName(_PK_CSS_AbilId_AttackSpeed + idx[i]))
			PK_CSS_AbilitiesList[(i + 1) + (30 * 1)] = FourCC("ZxI0") + idx[i]
			PK_CSS_AbilitiesList[(i + 10) + (30 * 10)] = FourCC("ZxC0") + idx[i]
		end
		-- (30) 1073741824 
		PK_CSS_AbilitiesList[(i + 2) + (30 * 2)] = FourCC("ZxB0") + idx[i]
		--print("В массиве под номером: " + I2S(i + (_PK_CSS_MaxBonusMult * 10) + 1) + " Абилка " + GetObjectName(PK_CSS_AbilitiesList[i + (_PK_CSS_MaxBonusMult * 10) + 1]) )
		i = i + 1
	end
	i = 0
	i2 = 1
	while true do
		if i > 30 then break end
		PK_CSS_Power[i] = i2
		i2 = i2 * 2
		i = i + 1
	end
	u = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC("hfoo"), 0, 0, 0.00)
	i = 0
	while true do
		if i > 30 then break end
		UnitAddAbility(u, FourCC("ZxE0") + idx[i])
		UnitAddAbility(u, FourCC("ZxD0") + idx[i])
		UnitAddAbility(u, FourCC("ZxJ0") + idx[i])
		UnitAddAbility(u, FourCC("ZxA0") + idx[i])
		UnitAddAbility(u, FourCC("ZxG0") + idx[i])
		UnitAddAbility(u, FourCC("ZxH0") + idx[i])
		UnitAddAbility(u, FourCC("ZxF0") + idx[i])
		UnitAddAbility(u, FourCC("ZxK0") + idx[i])
		UnitAddAbility(u, FourCC("ZxI0") + idx[i])
		UnitAddAbility(u, FourCC("ZxC0") + idx[i])
		UnitAddAbility(u, FourCC("ZxB0") + idx[i])
		i = i + 1
	end
	RemoveUnit(u)
	--print("SSSS")
	if DEV_MODE then
		Trg_PK_TestCommands = CreateTrigger()
		i = 0
		while true do
			if i > bj_MAX_PLAYERS then break end
			if (GetPlayerController(Player(i)) == MAP_CONTROL_USER) and (GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING) then
				TriggerRegisterPlayerUnitEvent(Trg_PK_TestCommands, Player(i), EVENT_PLAYER_UNIT_SELECTED, nil)
				TriggerRegisterPlayerChatEvent(Trg_PK_TestCommands, Player(i), "", false)
				PK_TestCommandsFog[i] = CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, bj_mapInitialPlayableArea, true, false)
				FogModifierStart(PK_TestCommandsFog[i])
				PK_TestCommandsFogState[i] = true
				PK_TestCommandsUnit[i] = nil
				PK_TestCommandsControl[i] = false
			end
			i = i + 1
		end
		TriggerAddAction(Trg_PK_TestCommands, PK_TestCommandsActivate)
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ff00[Test commands activated]|r |cffffcc00Dont forget turn off before map release.|r\n|cffffcc00You can see list of commands by|r|cff00ff00 -testlist |r|cff00ffff1/2/3/etc|r")
	end
	TimerStart(t, 0, false, PK_AfterStart)
	t = nil
	u = nil
end

function PK_CreateHandles()
	PK_CV = InitHashtable()
	PK_Stable = InitHashtable()
end

ORDER_wandillusion = 852274
ORDER_absorb = 852529
ORDER_acidbomb = 852662
ORDER_acolyteharvest = 852185
ORDER_AImove = 851988
ORDER_ambush = 852131
ORDER_ancestralspirit = 852490
ORDER_ancestralspirittarget = 852491
ORDER_animatedead = 852217
ORDER_antimagicshell = 852186
ORDER_attack = 851983
ORDER_attackground = 851984
ORDER_attackonce = 851985
ORDER_attributemodskill = 852576
ORDER_auraunholy = 852215
ORDER_auravampiric = 852216
ORDER_autodispel = 852132
ORDER_autodispeloff = 852134
ORDER_autodispelon = 852133
ORDER_autoentangle = 852505
ORDER_autoentangleinstant = 852506
ORDER_autoharvestgold = 852021
ORDER_autoharvestlumber = 852022
ORDER_avatar = 852086
ORDER_avengerform = 852531
ORDER_awaken = 852466
ORDER_banish = 852486
ORDER_barkskin = 852135
ORDER_barkskinoff = 852137
ORDER_barkskinon = 852136
ORDER_battleroar = 852099
ORDER_battlestations = 852099
ORDER_bearform = 852138
ORDER_berserk = 852100
ORDER_blackarrow = 852577
ORDER_blackarrowoff = 852579
ORDER_blackarrowon = 852578
ORDER_blight = 852187
ORDER_blink = 852525
ORDER_blizzard = 852089
ORDER_bloodlust = 852101
ORDER_bloodlustoff = 852103
ORDER_bloodluston = 852102
ORDER_board = 852043
ORDER_breathoffire = 852580
ORDER_breathoffrost = 852560
ORDER_build = 851994
ORDER_burrow = 852533
ORDER_cannibalize = 852188
ORDER_carrionscarabs = 852551
ORDER_carrionscarabsinstant = 852554
ORDER_carrionscarabsoff = 852553
ORDER_carrionscarabson = 852552
ORDER_carrionswarm = 852218
ORDER_chainlightning = 852119
ORDER_channel = 852600
ORDER_charm = 852581
ORDER_chemicalrage = 852663
ORDER_cloudoffog = 852473
ORDER_clusterrockets = 852652
ORDER_coldarrows = 852244
ORDER_coldarrowstarg = 852243
ORDER_controlmagic = 852474
ORDER_corporealform = 852493
ORDER_corrosivebreath = 852140
ORDER_coupleinstant = 852508
ORDER_coupletarget = 852507
ORDER_creepanimatedead = 852246
ORDER_creepdevour = 852247
ORDER_creepheal = 852248
ORDER_creephealoff = 852250
ORDER_creephealon = 852249
ORDER_creepthunderbolt = 852252
ORDER_creepthunderclap = 852253
ORDER_cripple = 852189
ORDER_curse = 852190
ORDER_curseoff = 852192
ORDER_curseon = 852191
ORDER_cyclone = 852144
ORDER_darkconversion = 852228
ORDER_darkportal = 852229
ORDER_darkritual = 852219
ORDER_darksummoning = 852220
ORDER_deathanddecay = 852221
ORDER_deathcoil = 852222
ORDER_deathpact = 852223
ORDER_decouple = 852509
ORDER_defend = 852055
ORDER_detectaoe = 852015
ORDER_detonate = 852145
ORDER_devour = 852104
ORDER_devourmagic = 852536
ORDER_disassociate = 852240
ORDER_disenchant = 852495
ORDER_dismount = 852470
ORDER_dispel = 852057
ORDER_divineshield = 852090
ORDER_doom = 852583
ORDER_drain = 852487
ORDER_dreadlordinferno = 852224
ORDER_dropitem = 852001
ORDER_drunkenhaze = 852585
ORDER_earthquake = 852121
ORDER_eattree = 852146
ORDER_elementalfury = 852586
ORDER_ensnare = 852106
ORDER_ensnareoff = 852108
ORDER_ensnareon = 852107
ORDER_entangle = 852147
ORDER_entangleinstant = 852148
ORDER_entanglingroots = 852171
ORDER_etherealform = 852496
ORDER_evileye = 852105
ORDER_faeriefire = 852149
ORDER_faeriefireoff = 852151
ORDER_faeriefireon = 852150
ORDER_fanofknives = 852526
ORDER_farsight = 852122
ORDER_fingerofdeath = 852230
ORDER_firebolt = 852231
ORDER_flamestrike = 852488
ORDER_flamingarrows = 852174
ORDER_flamingarrowstarg = 852173
ORDER_flamingattack = 852540
ORDER_flamingattacktarg = 852539
ORDER_flare = 852060
ORDER_forceboard = 852044
ORDER_forceofnature = 852176
ORDER_forkedlightning = 852586
ORDER_freezingbreath = 852195
ORDER_frenzy = 852561
ORDER_frenzyoff = 852563
ORDER_frenzyon = 852562
ORDER_frostarmor = 852225
ORDER_frostarmoroff = 852459
ORDER_frostarmoron = 852458
ORDER_frostnova = 852226
ORDER_getitem = 851981
ORDER_gold2lumber = 852233
ORDER_grabtree = 852511
ORDER_harvest = 852018
ORDER_heal = 852063
ORDER_healingspray = 852664
ORDER_healingward = 852109
ORDER_healingwave = 852501
ORDER_healoff = 852065
ORDER_healon = 852064
ORDER_hex = 852502
ORDER_holdposition = 851993
ORDER_holybolt = 852092
ORDER_howlofterror = 852588
ORDER_humanbuild = 851995
ORDER_immolation = 852177
ORDER_impale = 852555
ORDER_incineratearrow = 852670
ORDER_incineratearrowoff = 852672
ORDER_incineratearrowon = 852671
ORDER_inferno = 852232
ORDER_innerfire = 852066
ORDER_innerfireoff = 852068
ORDER_innerfireon = 852067
ORDER_instant = 852200
ORDER_invisibility = 852069
ORDER_lavamonster = 852667
ORDER_lightningshield = 852110
ORDER_load = 852046
ORDER_loadarcher = 852142
ORDER_loadcorpse = 852050
ORDER_loadcorpseinstant = 852053
ORDER_locustswarm = 852556
ORDER_lumber2gold = 852234
ORDER_magicdefense = 852478
ORDER_magicleash = 852480
ORDER_magicundefense = 852479
ORDER_manaburn = 852179
ORDER_manaflareoff = 852513
ORDER_manaflareon = 852512
ORDER_manashieldoff = 852590
ORDER_manashieldon = 852589
ORDER_massteleport = 852093
ORDER_mechanicalcritter = 852564
ORDER_metamorphosis = 852180
ORDER_militia = 852072
ORDER_militiaconvert = 852071
ORDER_militiaoff = 852073
ORDER_militiaunconvert = 852651
ORDER_mindrot = 852565
ORDER_mirrorimage = 852123
ORDER_monsoon = 852591
ORDER_mount = 852469
ORDER_mounthippogryph = 852143
ORDER_move = 851986
ORDER_nagabuild = 852467
ORDER_neutraldetectaoe = 852023
ORDER_neutralinteract = 852566
ORDER_neutralspell = 852630
ORDER_nightelfbuild = 851997
ORDER_orcbuild = 851996
ORDER_parasite = 852601
ORDER_parasiteoff = 852603
ORDER_parasiteon = 852602
ORDER_patrol = 851990
ORDER_phaseshift = 852514
ORDER_phaseshiftinstant = 852517
ORDER_phaseshiftoff = 852516
ORDER_phaseshifton = 852515
ORDER_phoenixfire = 852481
ORDER_phoenixmorph = 852482
ORDER_poisonarrows = 852255
ORDER_poisonarrowstarg = 852254
ORDER_polymorph = 852074
ORDER_possession = 852196
ORDER_preservation = 852568
ORDER_purge = 852111
ORDER_rainofchaos = 852237
ORDER_rainoffire = 852238
ORDER_raisedead = 852197
ORDER_raisedeadoff = 852199
ORDER_raisedeadon = 852198
ORDER_ravenform = 852155
ORDER_recharge = 852157
ORDER_rechargeoff = 852159
ORDER_rechargeon = 852158
ORDER_rejuvination = 852160
ORDER_renew = 852161
ORDER_renewoff = 852163
ORDER_renewon = 852162
ORDER_repair = 852024
ORDER_repairoff = 852026
ORDER_repairon = 852025
ORDER_replenish = 852542
ORDER_replenishlife = 852545
ORDER_replenishlifeoff = 852547
ORDER_replenishlifeon = 852546
ORDER_replenishmana = 852548
ORDER_replenishmanaoff = 852550
ORDER_replenishmanaon = 852549
ORDER_replenishoff = 852544
ORDER_replenishon = 852543
ORDER_request_hero = 852239
ORDER_requestsacrifice = 852201
ORDER_restoration = 852202
ORDER_restorationoff = 852204
ORDER_restorationon = 852203
ORDER_resumebuild = 851999
ORDER_resumeharvesting = 852017
ORDER_resurrection = 852094
ORDER_returnresources = 852020
ORDER_revenge = 852241
ORDER_revive = 852039
ORDER_roar = 852164
ORDER_robogoblin = 852656
ORDER_root = 852165
ORDER_sacrifice = 852205
ORDER_sanctuary = 852569
ORDER_scout = 852181
ORDER_selfdestruct = 852040
ORDER_selfdestructoff = 852042
ORDER_selfdestructon = 852041
ORDER_sentinel = 852182
ORDER_setrally = 851980
ORDER_shadowsight = 852570
ORDER_shadowstrike = 852527
ORDER_shockwave = 852125
ORDER_silence = 852592
ORDER_sleep = 852227
ORDER_slow = 852075
ORDER_slowoff = 852077
ORDER_slowon = 852076
ORDER_smart = 851971
ORDER_soulburn = 852668
ORDER_soulpreservation = 852242
ORDER_spellshield = 852571
ORDER_spellshieldaoe = 852572
ORDER_spellsteal = 852483
ORDER_spellstealoff = 852485
ORDER_spellstealon = 852484
ORDER_spies = 852235
ORDER_spiritlink = 852499
ORDER_spiritofvengeance = 852528
ORDER_spirittroll = 852573
ORDER_spiritwolf = 852126
ORDER_stampede = 852593
ORDER_standdown = 852113
ORDER_starfall = 852183
ORDER_stasistrap = 852114
ORDER_steal = 852574
ORDER_stomp = 852127
ORDER_stoneform = 852206
ORDER_stop = 851972
ORDER_submerge = 852604
ORDER_summonfactory = 852658
ORDER_summongrizzly = 852594
ORDER_summonphoenix = 852489
ORDER_summonquillbeast = 852595
ORDER_summonwareagle = 852596
ORDER_tankdroppilot = 852079
ORDER_tankloadpilot = 852080
ORDER_tankpilot = 852081
ORDER_taunt = 852520
ORDER_thunderbolt = 852095
ORDER_thunderclap = 852096
ORDER_tornado = 852597
ORDER_townbelloff = 852083
ORDER_townbellon = 852082
ORDER_tranquility = 852184
ORDER_transmute = 852665
ORDER_unavatar = 852087
ORDER_unavengerform = 852532
ORDER_unbearform = 852139
ORDER_unburrow = 852534
ORDER_uncoldarrows = 852245
ORDER_uncorporealform = 852494
ORDER_undeadbuild = 851998
ORDER_undefend = 852056
ORDER_undivineshield = 852091
ORDER_unetherealform = 852497
ORDER_unflamingarrows = 852175
ORDER_unflamingattack = 852541
ORDER_unholyfrenzy = 852209
ORDER_unimmolation = 852178
ORDER_unload = 852047
ORDER_unloadall = 852048
ORDER_unloadallcorpses = 852054
ORDER_unloadallinstant = 852049
ORDER_unpoisonarrows = 852256
ORDER_unravenform = 852156
ORDER_unrobogoblin = 852657
ORDER_unroot = 852166
ORDER_unstableconcoction = 852500
ORDER_unstoneform = 852207
ORDER_unsubmerge = 852605
ORDER_unsummon = 852210
ORDER_unwindwalk = 852130
ORDER_vengeance = 852521
ORDER_vengeanceinstant = 852524
ORDER_vengeanceoff = 852523
ORDER_vengeanceon = 852522
ORDER_volcano = 852669
ORDER_voodoo = 852503
ORDER_ward = 852504
ORDER_waterelemental = 852097
ORDER_wateryminion = 852598
ORDER_web = 852211
ORDER_weboff = 852213
ORDER_webon = 852212
ORDER_whirlwind = 852128
ORDER_windwalk = 852129
ORDER_wispharvest = 852214
ORDER_scrollofspeed = 852285
ORDER_cancel = 851976
ORDER_moveslot1 = 852002
ORDER_moveslot2 = 852003
ORDER_moveslot3 = 852004
ORDER_moveslot4 = 852005
ORDER_moveslot5 = 852006
ORDER_moveslot6 = 852007
ORDER_useslot1 = 852008
ORDER_useslot2 = 852009
ORDER_useslot3 = 852010
ORDER_useslot4 = 852011
ORDER_useslot5 = 852012
ORDER_useslot6 = 852013
ORDER_skillmenu = 852000
ORDER_stunned = 851973
ORDER_instant1 = 851991
ORDER_instant2 = 851987
ORDER_instant3 = 851975
ORDER_instant4 = 852019


OrderType__OFFSET = 851900
s__OrderType_INSTANT = 1
s__OrderType_QUEUE = 2
s__OrderType_UNIT_TARGET = 3
s__OrderType_POINT_TARGET = 4
s__OrderType_UNIT_POINT_TARGET = 5
s__OrderType_Data = __jarray(0)

-- ========== API ==========
-- ========== END API ==========
-- used
-- not used
function s__OrderType__staticgetindex(orderId)
	return s__OrderType_Data[orderId - OrderType__OFFSET]
end

function s__OrderType_GetType(orderId)
	return s__OrderType_Data[orderId - OrderType__OFFSET]
end

function s__OrderType_onInit()
	if GetExpiredTimer() == nil then
		TimerStart(CreateTimer(), 0, false, s__OrderType_onInit)
		return
	end
	s__OrderType_Data[ORDER_berserk - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_defend - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_undefend - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_divineshield - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_undivineshield - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_windwalk - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unwindwalk - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manashieldon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manashieldoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_autodispel - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_autodispeloff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_immolation - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unimmolation - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_barkskinon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_barkskinoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_blackarrowon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_blackarrowoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_bloodluston - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_bloodlustoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_carrionscarabsinstant - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_carrionscarabson - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_carrionscarabsoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_creephealon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_creephealoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_ensnareon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_ensnareoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_faeriefireon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_faeriefireoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_flamingarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unflamingarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_flamingattack - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unflamingattack - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frenzyon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frenzyoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frostarmoron - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_frostarmoroff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_healoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_healon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_incineratearrowoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_incineratearrowon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_innerfireon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_innerfireoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manaflareon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_manaflareoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_parasiteon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_parasiteoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_phaseshiftinstant - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_phaseshiftoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_phaseshifton - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_raisedeadon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_raisedeadoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_rechargeon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_rechargeoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_renewon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_renewoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_repairon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_repairoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishlifeon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishlifeoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_replenishoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_restorationon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_restorationoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_selfdestructon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_selfdestructoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_slowon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_slowoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_spellstealon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_spellstealoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_poisonarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_unpoisonarrows - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_vengeanceoff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_vengeanceon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_webon - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_weboff - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_whirlwind - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot1 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot2 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot3 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot4 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot5 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_moveslot6 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot1 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot2 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot3 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot4 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot5 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_useslot6 - OrderType__OFFSET] = s__OrderType_INSTANT
	-- ????
	s__OrderType_Data[ORDER_instant1 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant2 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant3 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_instant4 - OrderType__OFFSET] = s__OrderType_INSTANT
	s__OrderType_Data[ORDER_avatar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unavatar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_battleroar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_bearform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unbearform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_etherealform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unetherealform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_metamorphosis - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_ravenform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unravenform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_roar - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_robogoblin - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unrobogoblin - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_stoneform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_unstoneform - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_stomp - OrderType__OFFSET] = s__OrderType_QUEUE
	s__OrderType_Data[ORDER_thunderclap - OrderType__OFFSET] = s__OrderType_QUEUE
end
PlayerUtils__AUTO_COLOR_UNITS = true
PlayerUtils__ARRAY_LOOKUP = false
PlayerUtils__HOOK_SAFETY = false
PlayerUtils__Name = __jarray("")
PlayerUtils__Hex = __jarray("")
PlayerUtils__OriginalHex = __jarray("")
PlayerUtils__CurrentColor = {}
s__User_NULL = 15
s__User_handle = {}
s__User_id = __jarray(0)
s__User_next = __jarray(0)
s__User_prev = __jarray(0)
s__User_originalName = __jarray("")
s__User_isPlaying = __jarray(false)
s__User_first = 0
s__User_last = 0
s__User_Local = nil
s__User_LocalId = 0
s__User_AmountPlaying = 0
s__User_Color = {}
s__User_PlayingPlayer = __jarray(0)
s__User_PlayingPlayerIndex = __jarray(0)

-- similar to Player(#)
function s__User_fromIndex(i)
	return i
end

-- similar to GetLocalPlayer
function s__User_fromLocal()
	return s__User_LocalId
end

-- access active players array
function s__User_fromPlaying(index)
	return s__User_PlayingPlayer[index]
end

function s__User__staticgetindex(p)
	return GetPlayerId(p)
end

function s__User_toPlayer(this)
	return s__User_handle[this]
end

function s__User__get_name(this)
	return GetPlayerName(s__User_handle[this])
end

function s__User__set_name(this, newName)
	SetPlayerName(s__User_handle[this], newName)
end

function s__User__get_color(this)
	return GetPlayerColor(s__User_handle[this])
end

function s__User__get_hex(this)
	return PlayerUtils__OriginalHex[GetHandleId(GetPlayerColor(s__User_handle[this]))]
end

function s__User__set_color(this, c)
	SetPlayerColor(s__User_handle[this], c)
end

function s__User__get_defaultColor(this)
	return s__User_Color[this]
end

function s__User__get_nameColored(this)
	return (PlayerUtils__OriginalHex[GetHandleId(GetPlayerColor(s__User_handle[this]))] .. GetPlayerName(s__User_handle[this])) .. "|r"
end

function s__User_colorUnits(this, c)
	local u = nil
	GroupEnumUnitsOfPlayer(s__User_ENUM_GROUP, s__User_handle[this], nil)
	while true do
		u = FirstOfGroup(s__User_ENUM_GROUP)
		if u == nil then break end
		SetUnitColor(u, c)
		GroupRemoveUnit(s__User_ENUM_GROUP, u)
	end
end

function s__User_onLeave()
	local p = GetPlayerId(GetTriggerPlayer())
	local i = s__User_PlayingPlayerIndex[s__User_id[p]]
	-- clean up
	ForceRemovePlayer(FORCE_PLAYING, s__User_handle[p])
	-- recycle index
	s__User_AmountPlaying = s__User_AmountPlaying - 1
	s__User_PlayingPlayerIndex[i] = s__User_PlayingPlayerIndex[s__User_AmountPlaying]
	s__User_PlayingPlayer[i] = s__User_PlayingPlayer[s__User_AmountPlaying]
	if s__User_AmountPlaying == 1 then
		s__User_next[s__User_prev[p]] = s__User_NULL
		s__User_prev[s__User_next[p]] = s__User_NULL
	else
		s__User_next[s__User_prev[p]] = s__User_next[p]
		s__User_prev[s__User_next[p]] = s__User_prev[p]
	end
	s__User_last = s__User_PlayingPlayer[s__User_AmountPlaying]
	s__User_isPlaying[p] = false
	return false
end

--Implemented from module PlayerUtils__PlayerUtilsInit:
function s__User_PlayerUtils__PlayerUtilsInit___onInit()
	local t = CreateTrigger()
	local i = 0
	local p = 0
	s__User_Local = GetLocalPlayer()
	s__User_LocalId = GetPlayerId(s__User_Local)
	PlayerUtils__OriginalHex[0] = "|cffff0303"
	PlayerUtils__OriginalHex[1] = "|cff0042ff"
	PlayerUtils__OriginalHex[2] = "|cff1ce6b9"
	PlayerUtils__OriginalHex[3] = "|cff540081"
	PlayerUtils__OriginalHex[4] = "|cfffffc01"
	PlayerUtils__OriginalHex[5] = "|cfffe8a0e"
	PlayerUtils__OriginalHex[6] = "|cff20c000"
	PlayerUtils__OriginalHex[7] = "|cffe55bb0"
	PlayerUtils__OriginalHex[8] = "|cff959697"
	PlayerUtils__OriginalHex[9] = "|cff7ebff1"
	PlayerUtils__OriginalHex[10] = "|cff106246"
	PlayerUtils__OriginalHex[11] = "|cff4e2a04"
	s__User_first = s__User_NULL
	while true do
		if i == 12 then break end
		p = i
		s__User_handle[p] = Player(i)
		s__User_id[p] = i
		s__User_Color[i] = GetPlayerColor(s__User_handle[p])
		PlayerUtils__CurrentColor[i] = s__User_Color[i]
		if (GetPlayerController(s__User_handle[p]) == MAP_CONTROL_USER) and (GetPlayerSlotState(s__User_handle[p]) == PLAYER_SLOT_STATE_PLAYING) then
			s__User_PlayingPlayer[s__User_AmountPlaying] = p
			s__User_PlayingPlayerIndex[i] = s__User_AmountPlaying
			s__User_last = i
			if s__User_first == s__User_NULL then
				s__User_first = i
				s__User_next[i] = s__User_NULL
				s__User_prev[i] = s__User_NULL
			else
				s__User_prev[i] = s__User_id[s__User_PlayingPlayer[s__User_AmountPlaying - 1]]
				s__User_next[s__User_PlayingPlayer[s__User_AmountPlaying - 1]] = i
				s__User_next[i] = s__User_NULL
			end
			s__User_isPlaying[p] = true
			TriggerRegisterPlayerEvent(t, s__User_handle[p], EVENT_PLAYER_LEAVE)
			ForceAddPlayer(FORCE_PLAYING, s__User_handle[p])
			PlayerUtils__Hex[p] = PlayerUtils__OriginalHex[GetHandleId(s__User_Color[i])]
			s__User_AmountPlaying = s__User_AmountPlaying + 1
		end
		PlayerUtils__Name[p] = GetPlayerName(s__User_handle[p])
		s__User_originalName[p] = PlayerUtils__Name[p]
		i = i + 1
	end
	TriggerAddCondition(t, Filter(s__User_onLeave))
end

function PlayerUtils__CreateHandles()
	FORCE_PLAYING = CreateForce()
	s__User_ENUM_GROUP = CreateGroup()
end
Table__less = 0
Table__more = 8190
Table__sizeK = 6
Table__listK = 8
si__Table__dex = 3
si__Table__handles = 4
si__Table__agents = 5
si__Table__reals = 6
si__Table__booleans = 7
si__Table__strings = 8
si__Table__integers = 9
si__Table__players = 10
si__Table__widgets = 11
si__Table__destructables = 12
si__Table__items = 13
si__Table__units = 14
si__Table__abilitys = 15
si__Table__timers = 16
si__Table__triggers = 17
si__Table__triggerconditions = 18
si__Table__triggeractions = 19
si__Table__events = 20
si__Table__forces = 21
si__Table__groups = 22
si__Table__locations = 23
si__Table__rects = 24
si__Table__boolexprs = 25
si__Table__sounds = 26
si__Table__effects = 27
si__Table__unitpools = 28
si__Table__itempools = 29
si__Table__quests = 30
si__Table__questitems = 31
si__Table__defeatconditions = 32
si__Table__timerdialogs = 33
si__Table__leaderboards = 34
si__Table__multiboards = 35
si__Table__multiboarditems = 36
si__Table__trackables = 37
si__Table__dialogs = 38
si__Table__buttons = 39
si__Table__texttags = 40
si__Table__lightnings = 41
si__Table__images = 42
si__Table__ubersplats = 43
si__Table__regions = 44
si__Table__fogstates = 45
si__Table__fogmodifiers = 46
si__Table__hashtables = 47
s__TableArray_tempTable = 0
s__TableArray_tempEnd = 0

function s__Table__dex__get_size()
	return Table__sizeK
end

function s__Table__dex__get_list()
	return Table__listK
end

function s__Table__handles_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__handles_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

function s__Table__agents__setindex(this, key, value)
	SaveAgentHandle(Table__ht, this, key, value)
end

--Run these textmacros to include the entire hashtable API as wrappers.
--Don't be intimidated by the number of macros - Vexorian's map optimizer is
--supposed to kill functions which inline (all of these functions inline).
--textmacro instance: NEW_ARRAY_BASIC("Real", "Real", "real")
function s__Table__reals__getindex(this, key)
	return LoadReal(Table__ht, this, key)
end

function s__Table__reals__setindex(this, key, value)
	SaveReal(Table__ht, this, key, value)
end

function s__Table__reals_has(this, key)
	return HaveSavedReal(Table__ht, this, key)
end

function s__Table__reals_remove(this, key)
	RemoveSavedReal(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Real", "Real", "real")
--textmacro instance: NEW_ARRAY_BASIC("Boolean", "Boolean", "boolean")
function s__Table__booleans__getindex(this, key)
	return LoadBoolean(Table__ht, this, key)
end

function s__Table__booleans__setindex(this, key, value)
	SaveBoolean(Table__ht, this, key, value)
end

function s__Table__booleans_has(this, key)
	return HaveSavedBoolean(Table__ht, this, key)
end

function s__Table__booleans_remove(this, key)
	RemoveSavedBoolean(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Boolean", "Boolean", "boolean")
--textmacro instance: NEW_ARRAY_BASIC("String", "Str", "string")
function s__Table__strings__getindex(this, key)
	return LoadStr(Table__ht, this, key)
end

function s__Table__strings__setindex(this, key, value)
	SaveStr(Table__ht, this, key, value)
end

function s__Table__strings_has(this, key)
	return HaveSavedString(Table__ht, this, key)
end

function s__Table__strings_remove(this, key)
	RemoveSavedString(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("String", "Str", "string")
--New textmacro to allow table.integer[] syntax for compatibility with textmacros that might desire it.
--textmacro instance: NEW_ARRAY_BASIC("Integer", "Integer", "integer")
function s__Table__integers__getindex(this, key)
	return LoadInteger(Table__ht, this, key)
end

function s__Table__integers__setindex(this, key, value)
	SaveInteger(Table__ht, this, key, value)
end

function s__Table__integers_has(this, key)
	return HaveSavedInteger(Table__ht, this, key)
end

function s__Table__integers_remove(this, key)
	RemoveSavedInteger(Table__ht, this, key)
end

--end of: NEW_ARRAY_BASIC("Integer", "Integer", "integer")
--textmacro instance: NEW_ARRAY("Player", "player")
function s__Table__players__getindex(this, key)
	return LoadPlayerHandle(Table__ht, this, key)
end

function s__Table__players__setindex(this, key, value)
	SavePlayerHandle(Table__ht, this, key, value)
end

function s__Table__players_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__players_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Player", "player")
--textmacro instance: NEW_ARRAY("Widget", "widget")
function s__Table__widgets__getindex(this, key)
	return LoadWidgetHandle(Table__ht, this, key)
end

function s__Table__widgets__setindex(this, key, value)
	SaveWidgetHandle(Table__ht, this, key, value)
end

function s__Table__widgets_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__widgets_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Widget", "widget")
--textmacro instance: NEW_ARRAY("Destructable", "destructable")
function s__Table__destructables__getindex(this, key)
	return LoadDestructableHandle(Table__ht, this, key)
end

function s__Table__destructables__setindex(this, key, value)
	SaveDestructableHandle(Table__ht, this, key, value)
end

function s__Table__destructables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__destructables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Destructable", "destructable")
--textmacro instance: NEW_ARRAY("Item", "item")
function s__Table__items__getindex(this, key)
	return LoadItemHandle(Table__ht, this, key)
end

function s__Table__items__setindex(this, key, value)
	SaveItemHandle(Table__ht, this, key, value)
end

function s__Table__items_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__items_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Item", "item")
--textmacro instance: NEW_ARRAY("Unit", "unit")
function s__Table__units__getindex(this, key)
	return LoadUnitHandle(Table__ht, this, key)
end

function s__Table__units__setindex(this, key, value)
	SaveUnitHandle(Table__ht, this, key, value)
end

function s__Table__units_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__units_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Unit", "unit")
--textmacro instance: NEW_ARRAY("Ability", "ability")
function s__Table__abilitys__getindex(this, key)
	return LoadAbilityHandle(Table__ht, this, key)
end

function s__Table__abilitys__setindex(this, key, value)
	SaveAbilityHandle(Table__ht, this, key, value)
end

function s__Table__abilitys_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__abilitys_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Ability", "ability")
--textmacro instance: NEW_ARRAY("Timer", "timer")
function s__Table__timers__getindex(this, key)
	return LoadTimerHandle(Table__ht, this, key)
end

function s__Table__timers__setindex(this, key, value)
	SaveTimerHandle(Table__ht, this, key, value)
end

function s__Table__timers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__timers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Timer", "timer")
--textmacro instance: NEW_ARRAY("Trigger", "trigger")
function s__Table__triggers__getindex(this, key)
	return LoadTriggerHandle(Table__ht, this, key)
end

function s__Table__triggers__setindex(this, key, value)
	SaveTriggerHandle(Table__ht, this, key, value)
end

function s__Table__triggers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Trigger", "trigger")
--textmacro instance: NEW_ARRAY("TriggerCondition", "triggercondition")
function s__Table__triggerconditions__getindex(this, key)
	return LoadTriggerConditionHandle(Table__ht, this, key)
end

function s__Table__triggerconditions__setindex(this, key, value)
	SaveTriggerConditionHandle(Table__ht, this, key, value)
end

function s__Table__triggerconditions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggerconditions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerCondition", "triggercondition")
--textmacro instance: NEW_ARRAY("TriggerAction", "triggeraction")
function s__Table__triggeractions__getindex(this, key)
	return LoadTriggerActionHandle(Table__ht, this, key)
end

function s__Table__triggeractions__setindex(this, key, value)
	SaveTriggerActionHandle(Table__ht, this, key, value)
end

function s__Table__triggeractions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__triggeractions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerAction", "triggeraction")
--textmacro instance: NEW_ARRAY("TriggerEvent", "event")
function s__Table__events__getindex(this, key)
	return LoadTriggerEventHandle(Table__ht, this, key)
end

function s__Table__events__setindex(this, key, value)
	SaveTriggerEventHandle(Table__ht, this, key, value)
end

function s__Table__events_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__events_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TriggerEvent", "event")
--textmacro instance: NEW_ARRAY("Force", "force")
function s__Table__forces__getindex(this, key)
	return LoadForceHandle(Table__ht, this, key)
end

function s__Table__forces__setindex(this, key, value)
	SaveForceHandle(Table__ht, this, key, value)
end

function s__Table__forces_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__forces_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Force", "force")
--textmacro instance: NEW_ARRAY("Group", "group")
function s__Table__groups__getindex(this, key)
	return LoadGroupHandle(Table__ht, this, key)
end

function s__Table__groups__setindex(this, key, value)
	SaveGroupHandle(Table__ht, this, key, value)
end

function s__Table__groups_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__groups_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Group", "group")
--textmacro instance: NEW_ARRAY("Location", "location")
function s__Table__locations__getindex(this, key)
	return LoadLocationHandle(Table__ht, this, key)
end

function s__Table__locations__setindex(this, key, value)
	SaveLocationHandle(Table__ht, this, key, value)
end

function s__Table__locations_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__locations_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Location", "location")
--textmacro instance: NEW_ARRAY("Rect", "rect")
function s__Table__rects__getindex(this, key)
	return LoadRectHandle(Table__ht, this, key)
end

function s__Table__rects__setindex(this, key, value)
	SaveRectHandle(Table__ht, this, key, value)
end

function s__Table__rects_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__rects_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Rect", "rect")
--textmacro instance: NEW_ARRAY("BooleanExpr", "boolexpr")
function s__Table__boolexprs__getindex(this, key)
	return LoadBooleanExprHandle(Table__ht, this, key)
end

function s__Table__boolexprs__setindex(this, key, value)
	SaveBooleanExprHandle(Table__ht, this, key, value)
end

function s__Table__boolexprs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__boolexprs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("BooleanExpr", "boolexpr")
--textmacro instance: NEW_ARRAY("Sound", "sound")
function s__Table__sounds__getindex(this, key)
	return LoadSoundHandle(Table__ht, this, key)
end

function s__Table__sounds__setindex(this, key, value)
	SaveSoundHandle(Table__ht, this, key, value)
end

function s__Table__sounds_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__sounds_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Sound", "sound")
--textmacro instance: NEW_ARRAY("Effect", "effect")
function s__Table__effects__getindex(this, key)
	return LoadEffectHandle(Table__ht, this, key)
end

function s__Table__effects__setindex(this, key, value)
	SaveEffectHandle(Table__ht, this, key, value)
end

function s__Table__effects_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__effects_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Effect", "effect")
--textmacro instance: NEW_ARRAY("UnitPool", "unitpool")
function s__Table__unitpools__getindex(this, key)
	return LoadUnitPoolHandle(Table__ht, this, key)
end

function s__Table__unitpools__setindex(this, key, value)
	SaveUnitPoolHandle(Table__ht, this, key, value)
end

function s__Table__unitpools_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__unitpools_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("UnitPool", "unitpool")
--textmacro instance: NEW_ARRAY("ItemPool", "itempool")
function s__Table__itempools__getindex(this, key)
	return LoadItemPoolHandle(Table__ht, this, key)
end

function s__Table__itempools__setindex(this, key, value)
	SaveItemPoolHandle(Table__ht, this, key, value)
end

function s__Table__itempools_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__itempools_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("ItemPool", "itempool")
--textmacro instance: NEW_ARRAY("Quest", "quest")
function s__Table__quests__getindex(this, key)
	return LoadQuestHandle(Table__ht, this, key)
end

function s__Table__quests__setindex(this, key, value)
	SaveQuestHandle(Table__ht, this, key, value)
end

function s__Table__quests_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__quests_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Quest", "quest")
--textmacro instance: NEW_ARRAY("QuestItem", "questitem")
function s__Table__questitems__getindex(this, key)
	return LoadQuestItemHandle(Table__ht, this, key)
end

function s__Table__questitems__setindex(this, key, value)
	SaveQuestItemHandle(Table__ht, this, key, value)
end

function s__Table__questitems_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__questitems_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("QuestItem", "questitem")
--textmacro instance: NEW_ARRAY("DefeatCondition", "defeatcondition")
function s__Table__defeatconditions__getindex(this, key)
	return LoadDefeatConditionHandle(Table__ht, this, key)
end

function s__Table__defeatconditions__setindex(this, key, value)
	SaveDefeatConditionHandle(Table__ht, this, key, value)
end

function s__Table__defeatconditions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__defeatconditions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("DefeatCondition", "defeatcondition")
--textmacro instance: NEW_ARRAY("TimerDialog", "timerdialog")
function s__Table__timerdialogs__getindex(this, key)
	return LoadTimerDialogHandle(Table__ht, this, key)
end

function s__Table__timerdialogs__setindex(this, key, value)
	SaveTimerDialogHandle(Table__ht, this, key, value)
end

function s__Table__timerdialogs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__timerdialogs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TimerDialog", "timerdialog")
--textmacro instance: NEW_ARRAY("Leaderboard", "leaderboard")
function s__Table__leaderboards__getindex(this, key)
	return LoadLeaderboardHandle(Table__ht, this, key)
end

function s__Table__leaderboards__setindex(this, key, value)
	SaveLeaderboardHandle(Table__ht, this, key, value)
end

function s__Table__leaderboards_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__leaderboards_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Leaderboard", "leaderboard")
--textmacro instance: NEW_ARRAY("Multiboard", "multiboard")
function s__Table__multiboards__getindex(this, key)
	return LoadMultiboardHandle(Table__ht, this, key)
end

function s__Table__multiboards__setindex(this, key, value)
	SaveMultiboardHandle(Table__ht, this, key, value)
end

function s__Table__multiboards_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__multiboards_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Multiboard", "multiboard")
--textmacro instance: NEW_ARRAY("MultiboardItem", "multiboarditem")
function s__Table__multiboarditems__getindex(this, key)
	return LoadMultiboardItemHandle(Table__ht, this, key)
end

function s__Table__multiboarditems__setindex(this, key, value)
	SaveMultiboardItemHandle(Table__ht, this, key, value)
end

function s__Table__multiboarditems_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__multiboarditems_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("MultiboardItem", "multiboarditem")
--textmacro instance: NEW_ARRAY("Trackable", "trackable")
function s__Table__trackables__getindex(this, key)
	return LoadTrackableHandle(Table__ht, this, key)
end

function s__Table__trackables__setindex(this, key, value)
	SaveTrackableHandle(Table__ht, this, key, value)
end

function s__Table__trackables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__trackables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Trackable", "trackable")
--textmacro instance: NEW_ARRAY("Dialog", "dialog")
function s__Table__dialogs__getindex(this, key)
	return LoadDialogHandle(Table__ht, this, key)
end

function s__Table__dialogs__setindex(this, key, value)
	SaveDialogHandle(Table__ht, this, key, value)
end

function s__Table__dialogs_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__dialogs_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Dialog", "dialog")
--textmacro instance: NEW_ARRAY("Button", "button")
function s__Table__buttons__getindex(this, key)
	return LoadButtonHandle(Table__ht, this, key)
end

function s__Table__buttons__setindex(this, key, value)
	SaveButtonHandle(Table__ht, this, key, value)
end

function s__Table__buttons_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__buttons_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Button", "button")
--textmacro instance: NEW_ARRAY("TextTag", "texttag")
function s__Table__texttags__getindex(this, key)
	return LoadTextTagHandle(Table__ht, this, key)
end

function s__Table__texttags__setindex(this, key, value)
	SaveTextTagHandle(Table__ht, this, key, value)
end

function s__Table__texttags_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__texttags_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("TextTag", "texttag")
--textmacro instance: NEW_ARRAY("Lightning", "lightning")
function s__Table__lightnings__getindex(this, key)
	return LoadLightningHandle(Table__ht, this, key)
end

function s__Table__lightnings__setindex(this, key, value)
	SaveLightningHandle(Table__ht, this, key, value)
end

function s__Table__lightnings_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__lightnings_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Lightning", "lightning")
--textmacro instance: NEW_ARRAY("Image", "image")
function s__Table__images__getindex(this, key)
	return LoadImageHandle(Table__ht, this, key)
end

function s__Table__images__setindex(this, key, value)
	SaveImageHandle(Table__ht, this, key, value)
end

function s__Table__images_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__images_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Image", "image")
--textmacro instance: NEW_ARRAY("Ubersplat", "ubersplat")
function s__Table__ubersplats__getindex(this, key)
	return LoadUbersplatHandle(Table__ht, this, key)
end

function s__Table__ubersplats__setindex(this, key, value)
	SaveUbersplatHandle(Table__ht, this, key, value)
end

function s__Table__ubersplats_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__ubersplats_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Ubersplat", "ubersplat")
--textmacro instance: NEW_ARRAY("Region", "region")
function s__Table__regions__getindex(this, key)
	return LoadRegionHandle(Table__ht, this, key)
end

function s__Table__regions__setindex(this, key, value)
	SaveRegionHandle(Table__ht, this, key, value)
end

function s__Table__regions_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__regions_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Region", "region")
--textmacro instance: NEW_ARRAY("FogState", "fogstate")
function s__Table__fogstates__getindex(this, key)
	return LoadFogStateHandle(Table__ht, this, key)
end

function s__Table__fogstates__setindex(this, key, value)
	SaveFogStateHandle(Table__ht, this, key, value)
end

function s__Table__fogstates_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__fogstates_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("FogState", "fogstate")
--textmacro instance: NEW_ARRAY("FogModifier", "fogmodifier")
function s__Table__fogmodifiers__getindex(this, key)
	return LoadFogModifierHandle(Table__ht, this, key)
end

function s__Table__fogmodifiers__setindex(this, key, value)
	SaveFogModifierHandle(Table__ht, this, key, value)
end

function s__Table__fogmodifiers_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__fogmodifiers_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("FogModifier", "fogmodifier")
--textmacro instance: NEW_ARRAY("Hashtable", "hashtable")
function s__Table__hashtables__getindex(this, key)
	return LoadHashtableHandle(Table__ht, this, key)
end

function s__Table__hashtables__setindex(this, key, value)
	SaveHashtableHandle(Table__ht, this, key, value)
end

function s__Table__hashtables_has(this, key)
	return HaveSavedHandle(Table__ht, this, key)
end

function s__Table__hashtables_remove(this, key)
	RemoveSavedHandle(Table__ht, this, key)
end

--end of: NEW_ARRAY("Hashtable", "hashtable")
-- Implement modules for intuitive syntax (tb.handle; tb.unit; etc.)
--Implemented from module Table__realm:
function s__Table__get_real(this)
	return this
end

--Implemented from module Table__integerm:
function s__Table__get_integer(this)
	return this
end

--Implemented from module Table__booleanm:
function s__Table__get_boolean(this)
	return this
end

--Implemented from module Table__stringm:
function s__Table__get_string(this)
	return this
end

--Implemented from module Table__playerm:
function s__Table__get_player(this)
	return this
end

--Implemented from module Table__widgetm:
function s__Table__get_widget(this)
	return this
end

--Implemented from module Table__destructablem:
function s__Table__get_destructable(this)
	return this
end

--Implemented from module Table__itemm:
function s__Table__get_item(this)
	return this
end

--Implemented from module Table__unitm:
function s__Table__get_unit(this)
	return this
end

--Implemented from module Table__abilitym:
function s__Table__get_ability(this)
	return this
end

--Implemented from module Table__timerm:
function s__Table__get_timer(this)
	return this
end

--Implemented from module Table__triggerm:
function s__Table__get_trigger(this)
	return this
end

--Implemented from module Table__triggerconditionm:
function s__Table__get_triggercondition(this)
	return this
end

--Implemented from module Table__triggeractionm:
function s__Table__get_triggeraction(this)
	return this
end

--Implemented from module Table__eventm:
function s__Table__get_event(this)
	return this
end

--Implemented from module Table__forcem:
function s__Table__get_force(this)
	return this
end

--Implemented from module Table__groupm:
function s__Table__get_group(this)
	return this
end

--Implemented from module Table__locationm:
function s__Table__get_location(this)
	return this
end

--Implemented from module Table__rectm:
function s__Table__get_rect(this)
	return this
end

--Implemented from module Table__boolexprm:
function s__Table__get_boolexpr(this)
	return this
end

--Implemented from module Table__soundm:
function s__Table__get_sound(this)
	return this
end

--Implemented from module Table__effectm:
function s__Table__get_effect(this)
	return this
end

--Implemented from module Table__unitpoolm:
function s__Table__get_unitpool(this)
	return this
end

--Implemented from module Table__itempoolm:
function s__Table__get_itempool(this)
	return this
end

--Implemented from module Table__questm:
function s__Table__get_quest(this)
	return this
end

--Implemented from module Table__questitemm:
function s__Table__get_questitem(this)
	return this
end

--Implemented from module Table__defeatconditionm:
function s__Table__get_defeatcondition(this)
	return this
end

--Implemented from module Table__timerdialogm:
function s__Table__get_timerdialog(this)
	return this
end

--Implemented from module Table__leaderboardm:
function s__Table__get_leaderboard(this)
	return this
end

--Implemented from module Table__multiboardm:
function s__Table__get_multiboard(this)
	return this
end

--Implemented from module Table__multiboarditemm:
function s__Table__get_multiboarditem(this)
	return this
end

--Implemented from module Table__trackablem:
function s__Table__get_trackable(this)
	return this
end

--Implemented from module Table__dialogm:
function s__Table__get_dialog(this)
	return this
end

--Implemented from module Table__buttonm:
function s__Table__get_button(this)
	return this
end

--Implemented from module Table__texttagm:
function s__Table__get_texttag(this)
	return this
end

--Implemented from module Table__lightningm:
function s__Table__get_lightning(this)
	return this
end

--Implemented from module Table__imagem:
function s__Table__get_image(this)
	return this
end

--Implemented from module Table__ubersplatm:
function s__Table__get_ubersplat(this)
	return this
end

--Implemented from module Table__regionm:
function s__Table__get_region(this)
	return this
end

--Implemented from module Table__fogstatem:
function s__Table__get_fogstate(this)
	return this
end

--Implemented from module Table__fogmodifierm:
function s__Table__get_fogmodifier(this)
	return this
end

--Implemented from module Table__hashtablem:
function s__Table__get_hashtable(this)
	return this
end

function s__Table__get_handle(this)
	return this
end

function s__Table__get_agent(this)
	return this
end

--set this = tb[GetSpellAbilityId()]
function s__Table__getindex(this, key)
	return LoadInteger(Table__ht, this, key)
end

--set tb[389034] = 8192
function s__Table__setindex(this, key, tb)
	SaveInteger(Table__ht, this, key, tb)
end

--set b = tb.has(2493223)
function s__Table_has(this, key)
	return HaveSavedInteger(Table__ht, this, key)
end

--call tb.remove(294080)
function s__Table_remove(this, key)
	RemoveSavedInteger(Table__ht, this, key)
end

--Remove all data from a Table instance
function s__Table_flush(this)
	FlushChildHashtable(Table__ht, this)
end

--local Table tb = Table.create()
function s__Table_create()
	local this = LoadInteger(Table__ht, Table__listK, 0)
	if this == 0 then
		this = Table__more + 1
		Table__more = this
	else
		SaveInteger(Table__ht, Table__listK, 0, LoadInteger(Table__ht, Table__listK, this))
		RemoveSavedInteger(Table__ht, Table__listK, this)
	end
	return this
end

-- Removes all data from a Table instance and recycles its index.
--
--     call tb.destroy()
--
function s__Table_destroy(this)
	FlushChildHashtable(Table__ht, this)
	SaveInteger(Table__ht, Table__listK, this, LoadInteger(Table__ht, Table__listK, 0))
	SaveInteger(Table__ht, Table__listK, 0, this)
end

--ignored textmacro command: TABLE_BC_METHODS()
--ignored textmacro command: TABLE_BC_STRUCTS()
--Returns a new TableArray to do your bidding. Simply use:
--
--    local TableArray ta = TableArray[array_size]
--
function s__TableArray__staticgetindex(array_size)
	local tb = LoadInteger(Table__ht, Table__sizeK, array_size)
	local this = LoadInteger(Table__ht, tb, 0)
	if this == 0 then
		this = Table__less - array_size
		Table__less = this
	else
		SaveInteger(Table__ht, tb, 0, LoadInteger(Table__ht, tb, this))
		RemoveSavedInteger(Table__ht, tb, this)
	end
	SaveInteger(Table__ht, Table__sizeK, this, array_size)
	return this
end

--Returns the size of the TableArray
function s__TableArray__get_size(this)
	return LoadInteger(Table__ht, Table__sizeK, this)
end

--This magic method enables two-dimensional[array][syntax] for Tables,
--similar to the two-dimensional utility provided by hashtables them-
--selves.
--
--ta[integer a].unit[integer b] = unit u
--ta[integer a][integer c] = integer d
--
--Inline-friendly when not running in debug mode
--
function s__TableArray__getindex(this, key)
	return this + key
end

--Destroys a TableArray without flushing it; I assume you call .flush()
--if you want it flushed too. This is a public method so that you don't
--have to loop through all TableArray indices to flush them if you don't
--need to (ie. if you were flushing all child-keys as you used them).
--
function s__TableArray_destroy(this)
	local tb = LoadInteger(Table__ht, Table__sizeK, LoadInteger(Table__ht, Table__sizeK, this))
	if tb == 0 then
		--Create a Table to index recycled instances with their array size
		tb = s__Table_create()
		SaveInteger(Table__ht, Table__sizeK, LoadInteger(Table__ht, Table__sizeK, this), tb)
	end
	RemoveSavedInteger(Table__ht, Table__sizeK, this)
	SaveInteger(Table__ht, tb, this, LoadInteger(Table__ht, tb, 0))
	SaveInteger(Table__ht, tb, 0, this)
end

--Avoids hitting the op limit
function s__TableArray_clean()
	local tb = s__TableArray_tempTable
	local end_ = tb + 0x1000
	if end_ < s__TableArray_tempEnd then
		s__TableArray_tempTable = end_
		ForForce(bj_FORCE_PLAYER[0], s__TableArray_clean)
	else
		end_ = s__TableArray_tempEnd
	end
	while true do
		FlushChildHashtable(Table__ht, tb)
		tb = tb + 1
		if tb == end_ then break end
	end
end

--Flushes the TableArray and also destroys it. Doesn't get any more
--similar to the FlushParentHashtable native than this.
--
function s__TableArray_flush(this)
	s__TableArray_tempTable = this
	s__TableArray_tempEnd = this + LoadInteger(Table__ht, Table__sizeK, this)
	ForForce(bj_FORCE_PLAYER[0], s__TableArray_clean)
	s__TableArray_destroy(this)
end

function Table__CreateHandles()
	Table__ht = InitHashtable()
end
TimerUtils__USE_HASH_TABLE = true
TimerUtils__USE_FLEXIBLE_OFFSET = false
TimerUtils__OFFSET = 0x100000
TimerUtils__VOFFSET = TimerUtils__OFFSET
TimerUtils__QUANTITY = 256
TimerUtils__ARRAY_SIZE = 8190
TimerUtils__ht = nil
TimerUtils__tN = 0
TimerUtils__HELD = 0x28829022
TimerUtils__didinit = false

--*********************************************************************
--* TimerUtils (red+blue+orange flavors for 1.24b+) 2.0
--* ----------
--*
--*  To implement it , create a custom text trigger called TimerUtils
--* and paste the contents of this script there.
--*
--*  To copy from a map to another, copy the trigger holding this
--* library to your map.
--*
--* (requires vJass)   More scripts: htt://www.wc3c.net
--*
--* For your timer needs:
--*  * Attaching
--*  * Recycling (with double-free protection)
--*
--* set t=NewTimer()      : Get a timer (alternative to CreateTimer)
--* set t=NewTimerEx(x)   : Get a timer (alternative to CreateTimer), call
--*                            Initialize timer data as x, instead of 0.
--*
--* ReleaseTimer(t)       : Relese a timer (alt to DestroyTimer)
--* SetTimerData(t,2)     : Attach value 2 to timer
--* GetTimerData(t)       : Get the timer's value.
--*                         You can assume a timer's value is 0
--*                         after NewTimer.
--*
--* Multi-flavor:
--*    Set USE_HASH_TABLE to true if you don't want to complicate your life.
--*
--* If you like speed and giberish try learning about the other flavors.
--*
--********************************************************************
--It is dependent on jasshelper's recent inlining optimization in order to perform correctly.
function SetTimerData(t, value)
	-- new blue
	SaveInteger(TimerUtils__ht, 0, GetHandleId(t), value)
end

function GetTimerData(t)
	-- new blue
	return LoadInteger(TimerUtils__ht, 0, GetHandleId(t))
end

-- I needed to decide between duplicating code ignoring the "Once and only once" rule
-- and using the ugly textmacros. I guess textmacros won.
--
function NewTimerEx(value)
	if TimerUtils__tN == 0 then
		if not TimerUtils__didinit then
			--This extra if shouldn't represent a major performance drawback
			--because QUANTITY rule is not supposed to be broken every day. 
			TriggerEvaluate(st___prototype22[1])
			TimerUtils__tN = TimerUtils__tN - 1
		else
			--If this happens then the QUANTITY rule has already been broken, try to fix the
			-- issue, else fail.
			s__TimerUtils__tT[0] = CreateTimer()
		end
	else
		TimerUtils__tN = TimerUtils__tN - 1
	end
	SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[TimerUtils__tN]), value)
	return s__TimerUtils__tT[TimerUtils__tN]
end

function NewTimer()
	return NewTimerEx(0)
end

function ReleaseTimer(t)
	if t == nil then
		return
	end
	if TimerUtils__tN == TimerUtils__ARRAY_SIZE then
		--stack is full, the map already has much more troubles than the chance of bug
		DestroyTimer(t)
	else
		PauseTimer(t)
		if LoadInteger(TimerUtils__ht, 0, GetHandleId(t)) == TimerUtils__HELD then
			return
		end
		SaveInteger(TimerUtils__ht, 0, GetHandleId(t), TimerUtils__HELD)
		s__TimerUtils__tT[TimerUtils__tN] = t
		TimerUtils__tN = TimerUtils__tN + 1
	end
end

function TimerUtils__init()
	local i = 0
	local o = -1
	local oops = false
	if TimerUtils__didinit then
		return
	else
		TimerUtils__didinit = true
	end
	TimerUtils__ht = InitHashtable()
	while true do
		if i == TimerUtils__QUANTITY then break end
		s__TimerUtils__tT[i] = CreateTimer()
		SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[i]), TimerUtils__HELD)
		i = i + 1
	end
	TimerUtils__tN = TimerUtils__QUANTITY
end
EVENT_UNIT_INDEX = 0
EVENT_UNIT_DEINDEX = 1
UnitDex__IndexTrig = {}
UnitDex__Index = 0
UnitDex__E = -1
UnitDex__FilterEnter = nil
s__UnitDex_Enabled = true
s__UnitDex_LastIndex = 0
s__UnitDex_Initialized = false
s__UnitDex_Unit = {}
s__UnitDex_Count = 0
s__UnitDex_List = __jarray(0)
s__UnitDex_DETECT_LEAVE_ABILITY = FourCC("A04T")
s__UnitDex_ALLOW_DEBUGGING = true
s__UnitDex_Counter = 0
st__UnitDex_Remove = nil
--Generated method caller for UnitDex.Remove
function sc__UnitDex_Remove(u, runEvents)
	f__arg_unit1 = u
	f__arg_boolean1 = runEvents
	TriggerEvaluate(st__UnitDex_Remove)
	return f__result_boolean
end

function GetUnitId(whichUnit)
	return GetUnitUserData(whichUnit)
end

function GetUnitById(index)
	return s__UnitDex_Unit[index]
end

function GetIndexedUnit()
	return s__UnitDex_Unit[s__UnitDex_LastIndex]
end

function GetIndexedUnitId()
	return s__UnitDex_LastIndex
end

function IsUnitIndexed(u)
	return s__UnitDex_Unit[GetUnitUserData(u)] ~= nil
end

function UnitDexEnable(flag)
	s__UnitDex_Enabled = flag
end

function IsIndexingEnabled()
	return s__UnitDex_Enabled
end

function RegisterUnitIndexEvent(func, eventtype)
	return TriggerAddCondition(UnitDex__IndexTrig[eventtype], func)
end

function RemoveUnitIndexEvent(c, eventtype)
	TriggerRemoveCondition(UnitDex__IndexTrig[eventtype], c)
end

function TriggerRegisterUnitIndexEvent(t, eventtype)
	TriggerRegisterVariableEvent(t, "UnitDex__E", EQUAL, eventtype)
end

function OnUnitIndex(func)
	return TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_INDEX], Filter(func))
end

function OnUnitDeindex(func)
	return TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(func))
end

function UnitDexRemove(u, runEvents)
	return sc__UnitDex_Remove(u, runEvents)
end

--Implemented from module UnitDex__UnitDexConfig:
-- The raw code of the leave detection ability.
-- Allow debug messages (debug mode must also be on)
-- Uncomment the lines below to define a filter for units being indexed
--Implemented from module UnitDex__UnitDexCore:
function s__UnitDex_Remove(u, runEvents)
	local i = 0
	if s__UnitDex_Unit[GetUnitUserData(u)] ~= nil then
		i = GetUnitUserData(u)
		s__UnitDex_List[i] = UnitDex__Index
		UnitDex__Index = i
		GroupRemoveUnit(s__UnitDex_Group, u)
		SetUnitUserData(u, 0)
		if runEvents then
			s__UnitDex_LastIndex = i
			UnitDex__E = EVENT_UNIT_DEINDEX
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX])
			UnitDex__E = -1
		end
		s__UnitDex_Unit[i] = nil
		s__UnitDex_Count = s__UnitDex_Count - 1
		return true
	end
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onGameStart()
	local i = 0
	local ENUM_GROUP = CreateGroup()
	-- Index preplaced units
	while true do
		GroupEnumUnitsOfPlayer(ENUM_GROUP, Player(i), UnitDex__FilterEnter)
		i = i + 1
		if i == bj_MAX_PLAYER_SLOTS then break end
	end
	DestroyGroup(ENUM_GROUP)
	ENUM_GROUP = nil
	-- run init triggers
	i = 1
	while true do
		if i > s__UnitDex_Counter then break end
		s__UnitDex_LastIndex = i
		TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_INDEX])
		UnitDex__E = EVENT_UNIT_INDEX
		UnitDex__E = -1
		i = i + 1
	end
	s__UnitDex_LastIndex = s__UnitDex_Counter
	s__UnitDex_Initialized = true
	UnitDex__FilterEnter = nil
	DestroyTimer(GetExpiredTimer())
end

function s__UnitDex_UnitDex__UnitDexCore___onEnter()
	local u = GetFilterUnit()
	local i = GetUnitUserData(u)
	local t = UnitDex__Index
	if (i == 0) and s__UnitDex_Enabled then
		-- If a filter was defined pass the unit through it.
		-- Handle debugging
		-- Add to group of indexed units
		GroupAddUnit(s__UnitDex_Group, u)
		-- Give unit the leave detection ability
		UnitAddAbility(u, s__UnitDex_DETECT_LEAVE_ABILITY)
		UnitMakeAbilityPermanent(u, true, s__UnitDex_DETECT_LEAVE_ABILITY)
		-- Allocate index
		if UnitDex__Index ~= 0 then
			UnitDex__Index = s__UnitDex_List[t]
		else
			s__UnitDex_Counter = s__UnitDex_Counter + 1
			t = s__UnitDex_Counter
		end
		s__UnitDex_List[t] = -1
		s__UnitDex_LastIndex = t
		s__UnitDex_Unit[t] = u
		s__UnitDex_Count = s__UnitDex_Count + 1
		-- Store the index
		SetUnitUserData(u, t)
		if s__UnitDex_Initialized then
			-- Execute custom events registered with RegisterUnitIndexEvent
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_INDEX])
			-- Handle TriggerRegisterUnitIndexEvent
			UnitDex__E = EVENT_UNIT_INDEX
			-- Reset so the event can occur again
			UnitDex__E = -1
		end
	end
	u = nil
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onLeave()
	local u = nil
	local i = 0
	-- Check if order is undefend.
	if s__UnitDex_Enabled and (GetIssuedOrderId() == 852056) then
		u = GetTriggerUnit()
		-- If unit was killed (not removed) then don't continue
		if GetUnitAbilityLevel(u, s__UnitDex_DETECT_LEAVE_ABILITY) ~= 0 then
			u = nil
			return false
		end
		i = GetUnitUserData(u)
		-- If unit has been indexed then deindex it
		if ((i > 0) and (i <= s__UnitDex_Counter)) and (u == s__UnitDex_Unit[i]) then
			-- Recycle the index
			s__UnitDex_List[i] = UnitDex__Index
			UnitDex__Index = i
			s__UnitDex_LastIndex = i
			-- Remove to group of indexed units
			GroupRemoveUnit(s__UnitDex_Group, u)
			-- Execute custom events without any associated triggers
			TriggerEvaluate(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX])
			-- Handle TriggerRegisterUnitIndexEvent
			UnitDex__E = EVENT_UNIT_DEINDEX
			-- Remove entry
			SetUnitUserData(u, 0)
			s__UnitDex_Unit[i] = nil
			-- Decrement unit count
			s__UnitDex_Count = s__UnitDex_Count - 1
			-- Reset so the event can occur again
			UnitDex__E = -1
		end
		u = nil
	end
	return false
end

function s__UnitDex_UnitDex__UnitDexCore___onInit()
	local t = CreateTrigger()
	local i = 0
	local p = nil
	local u = nil
	local reg = CreateRegion()
	local world = GetWorldBounds()
	UnitDex__FilterEnter = Filter(s__UnitDex_UnitDex__UnitDexCore___onEnter)
	-- Begin to index units when they enter the map
	RegionAddRect(reg, world)
	TriggerRegisterEnterRegion(CreateTrigger(), reg, UnitDex__FilterEnter)
	RemoveRect(world)
	world = nil
	TriggerAddCondition(t, Filter(s__UnitDex_UnitDex__UnitDexCore___onLeave))
	UnitDex__IndexTrig[EVENT_UNIT_INDEX] = CreateTrigger()
	UnitDex__IndexTrig[EVENT_UNIT_DEINDEX] = CreateTrigger()
	while true do
		p = Player(i)
		-- Detect "undefend"
		TriggerRegisterPlayerUnitEvent(t, p, EVENT_PLAYER_UNIT_ISSUED_ORDER, nil)
		-- Hide the detect ability from players
		SetPlayerAbilityAvailable(p, s__UnitDex_DETECT_LEAVE_ABILITY, false)
		i = i + 1
		if i == bj_MAX_PLAYER_SLOTS then break end
	end
	TimerStart(CreateTimer(), 0, false, s__UnitDex_UnitDex__UnitDexCore___onGameStart)
end

function UnitDex__CreateHandles()
	s__UnitDex_Group = CreateGroup()
end
RegisterNativeEvent__triggers = {}
si__RegisterNativeEvent__NativeEvent = 52
s__RegisterNativeEvent__NativeEvent_table = 0

-- 122 native events, unfortunatelly ids are not continuous
function s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId)
	if eventId > 286 then
		return eventId - 174
	elseif eventId > 259 then
		return eventId - 165
	elseif eventId > 91 then
		return eventId - 164
	end
	return eventId
end

--Implemented from module RegisterNativeEvent__NativeEventInit:
function s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit()
	s__RegisterNativeEvent__NativeEvent_table = s__TableArray__staticgetindex(122)
end

function RegisterNativeEvent__RegisterEvent(whichIndex, eventId)
	SaveInteger(Table__ht, s__RegisterNativeEvent__NativeEvent_table + s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId), whichIndex, eventId)
end

function IsNativeEventRegistered(whichIndex, eventId)
	return HaveSavedInteger(Table__ht, s__RegisterNativeEvent__NativeEvent_table + s__RegisterNativeEvent__NativeEvent__staticgetindex(eventId), whichIndex)
end

function RegisterNativeEvent(whichIndex, eventId)
	if not IsNativeEventRegistered(whichIndex, eventId) then
		RegisterNativeEvent__RegisterEvent(whichIndex, eventId)
		if RegisterNativeEvent__triggers[eventId] == nil then
			RegisterNativeEvent__triggers[eventId] = CreateTrigger()
		end
		return true
	end
	return false
end

function GetNativeEventTrigger(eventId)
	return RegisterNativeEvent__triggers[eventId]
end
RPUE_VERSION_NEW = false

--textmacro instance: DEFINE_REGISTER_PLAYER_UNIT_EVENT("", "ForPlayer")
function RegisterPlayerUnitEvent(whichEvent, cb)
	local eventId = GetHandleId(whichEvent)
	local index = 0
	while true do
		if RegisterNativeEvent(index, eventId) then
			TriggerRegisterPlayerUnitEvent(RegisterNativeEvent__triggers[eventId], Player(index), whichEvent, nil)
		end
		index = index + 1
		if index == 16 then break end
	end
	TriggerAddCondition(RegisterNativeEvent__triggers[eventId], Condition(cb))
end

function RegisterPlayerUnitEventForPlayer(whichPlayer, whichEvent, cb)
	local eventId = GetHandleId(whichEvent)
	if RegisterNativeEvent(GetPlayerId(whichPlayer), eventId) then
		TriggerRegisterPlayerUnitEvent(RegisterNativeEvent__triggers[eventId], whichPlayer, whichEvent, nil)
	end
	TriggerAddCondition(RegisterNativeEvent__triggers[eventId], Condition(cb))
end

function GetPlayerUnitEventTrigger(whichEvent)
	return RegisterNativeEvent__triggers[GetHandleId(whichEvent)]
end

--end of: DEFINE_REGISTER_PLAYER_UNIT_EVENT("", "ForPlayer")
s__IntegerVector_table = __jarray(0)
s__IntegerVector_length = __jarray(0)
s__IntegerVector_Alloc___recycler = __jarray(0)

-- Run here any global vector types you want to be defined.
--textmacro instance: DEFINE_VECTOR("", "IntegerVector", "integer")
--Implemented from module Alloc:
function s__IntegerVector_allocate()
	local this = s__IntegerVector_Alloc___recycler[0]
	if s__IntegerVector_Alloc___recycler[this] == 0 then
		s__IntegerVector_Alloc___recycler[0] = this + 1
	else
		s__IntegerVector_Alloc___recycler[0] = s__IntegerVector_Alloc___recycler[this]
	end
	return this
end

function s__IntegerVector_deallocate(this)
	s__IntegerVector_Alloc___recycler[this] = s__IntegerVector_Alloc___recycler[0]
	s__IntegerVector_Alloc___recycler[0] = this
end

function s__IntegerVector_Alloc___onInit()
	s__IntegerVector_Alloc___recycler[0] = 1
end

function s__IntegerVector_seT(this, index, value)
	RemoveSavedInteger(Table__ht, s__IntegerVector_table[this], index)
	SaveInteger(Table__ht, s__IntegerVector_table[this], index, value)
end

function s__IntegerVector_get(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], index)
end

function s__IntegerVector_assert_pos(this, pos, f)
	return (pos >= 0) and (pos < s__IntegerVector_length[this])
end

function s__IntegerVector_assert_range(this, pos, f)
	return (pos >= 0) and (pos <= s__IntegerVector_length[this])
end

function s__IntegerVector__getindex(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], index)
end

function s__IntegerVector__setindex(this, index, value)
	s__IntegerVector_seT(this, index, value)
end

function s__IntegerVector_create()
	local this = s__IntegerVector_allocate()
	s__IntegerVector_table[this] = s__Table_create()
	s__IntegerVector_length[this] = 0
	return this
end

function s__IntegerVector_empty(this)
	return s__IntegerVector_length[this] == 0
end

function s__IntegerVector_size(this)
	return s__IntegerVector_length[this]
end

function s__IntegerVector__staticgetindex(vec)
	local this = s__IntegerVector_create()
	while true do
		if s__IntegerVector_length[this] >= s__IntegerVector_length[vec] then break end
		s__IntegerVector_seT(this, s__IntegerVector_length[this], LoadInteger(Table__ht, s__IntegerVector_table[vec], s__IntegerVector_length[this]))
		s__IntegerVector_length[this] = s__IntegerVector_length[this] + 1
	end
	return this
end

function s__IntegerVector_clear(this)
	s__IntegerVector_length[this] = 0
	FlushChildHashtable(Table__ht, s__IntegerVector_table[this])
end

function s__IntegerVector_destroy(this)
	s__IntegerVector_clear(this)
	s__Table_destroy(s__IntegerVector_table[this])
	s__IntegerVector_table[this] = 0
	s__IntegerVector_deallocate(this)
end

function s__IntegerVector_front(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], 0)
end

function s__IntegerVector_back(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[this], s__IntegerVector_length[this] - 1)
end

function s__IntegerVector_data(this)
	return s__IntegerVector_table[this]
end

function s__IntegerVector_push(this, value)
	s__IntegerVector_seT(this, s__IntegerVector_length[this], value)
	s__IntegerVector_length[this] = s__IntegerVector_length[this] + 1
	return this
end

function s__IntegerVector_pop(this)
	if s__IntegerVector_length[this] > 0 then
		s__IntegerVector_length[this] = s__IntegerVector_length[this] - 1
		RemoveSavedInteger(Table__ht, s__IntegerVector_table[this], s__IntegerVector_length[this])
		RemoveSavedReal(Table__ht, s__IntegerVector_table[this], 0)
	end
	return this
end

function s__IntegerVector_assign(this, count, value)
	if count > 0 then
		s__IntegerVector_clear(this)
		while true do
			if s__IntegerVector_length[this] >= count then break end
			s__IntegerVector_push(this, value)
		end
	end
	return this
end

function s__IntegerVector_insert(this, pos, count, value)
	local i = 0
	if s__IntegerVector_assert_range(this, pos, "insert") then
		if count > 0 then
			s__IntegerVector_length[this] = s__IntegerVector_length[this] + count
			i = s__IntegerVector_length[this] - 1
			while true do
				if i < (pos + count) then break end
				s__IntegerVector_seT(this, i, LoadInteger(Table__ht, s__IntegerVector_table[this], i - count))
				i = i - 1
			end
			i = 0
			while true do
				if i >= count then break end
				s__IntegerVector_seT(this, pos + i, value)
				i = i + 1
			end
		end
	end
	return this
end

function s__IntegerVector_erase(this, pos, count)
	if s__IntegerVector_assert_pos(this, pos, "erase") then
		if count > 0 then
			if (pos + count) > s__IntegerVector_length[this] then
				count = s__IntegerVector_length[this] - pos
			end
			pos = pos + count
			while true do
				if pos >= s__IntegerVector_length[this] then break end
				s__IntegerVector_seT(this, pos - count, LoadInteger(Table__ht, s__IntegerVector_table[this], pos))
				pos = pos + 1
			end
			while true do
				if count <= 0 then break end
				s__IntegerVector_pop(this)
				count = count - 1
			end
		end
	end
	return this
end

--end of: DEFINE_VECTOR("", "IntegerVector", "integer")
Inventory__pickup_enabled_p = true
Inventory__drop_enabled_p = true
Inventory__order_enabled_p = true
s__ItemSplit_table = 0
s__ItemStack_table = 0
s__ItemStack_DEFAULT_STACK_LIMIT = 25
s__ItemVector_table = __jarray(0)
s__ItemVector_length = __jarray(0)
s__ItemVector_Alloc___recycler = __jarray(0)
si__InventoryData_F = 0
si__InventoryData_I = 0
si__InventoryData_V = __jarray(0)
s__InventoryData_item = __jarray(0)
s__InventoryData_inventory = __jarray(0)
s__InventoryData_table = 0
s__InventoryVector_parent = __jarray(0)
s__Inventory_inventory = __jarray(0)
s__Inventory_vectorPos = __jarray(0)
s__Inventory_Unit = nil
s__Inventory_InitialCharges = 0
s__Inventory_InitialItem = nil
s__Inventory_InitialItemId = 0
st__InventoryData_isItemOwned = nil
st__InventoryData_getItemVector = nil
st__InventoryData_removeItem = nil
st__UnitInventory_getFreeSlot = nil
st__UnitInventory_getItemSlot = nil
st__UnitInventory_stackItem = nil
st__UnitInventory__set_drop_enabled = nil
--Generated method caller for UnitInventory.getFreeSlot
function sc__UnitInventory_getFreeSlot(u)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end
--Generated method caller for UnitInventory.getItemSlot
function sc__UnitInventory_getItemSlot(u, it)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == it then
			return i
		end
		i = i + 1
	end
	return -1
end
--Generated method caller for UnitInventory.stackItem
function sc__UnitInventory_stackItem(u, it)
	f__arg_unit1 = u
	f__arg_item1 = it
	TriggerEvaluate(st__UnitInventory_stackItem)
	return f__result_boolean
end
--Generated method caller for UnitInventory._set_drop_enabled
function sc__UnitInventory__set_drop_enabled(flag)
	Inventory__drop_enabled_p = flag
end
--Generated method caller for InventoryData.isItemOwned
function sc__InventoryData_isItemOwned(it)
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_isItemOwned)
	return f__result_boolean
end
--Generated method caller for InventoryData.getItemVector
function sc__InventoryData_getItemVector(it)
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_getItemVector)
	return f__result_integer
end
--Generated method caller for InventoryData.removeItem
function sc__InventoryData_removeItem(this, it)
	f__arg_this = this
	f__arg_item1 = it
	TriggerEvaluate(st__InventoryData_removeItem)
	return f__result_boolean
end
--Generated allocator of InventoryData
function s__InventoryData__allocate()
	local this = si__InventoryData_F
	if this ~= 0 then
		si__InventoryData_F = si__InventoryData_V[this]
	else
		si__InventoryData_I = si__InventoryData_I + 1
		this = si__InventoryData_I
	end
	if this > 8190 then
		return 0
	end
	si__InventoryData_V[this] = -1
	return this
end
--Generated destructor of InventoryData
function s__InventoryData_deallocate(this)
	if this == nil then
		return
	elseif si__InventoryData_V[this] ~= -1 then
		return
	end
	si__InventoryData_V[this] = si__InventoryData_F
	si__InventoryData_F = this
end

--  --- API --- 
-- ==== End API ====      
-- _g suffix means global, not struct specific
-- _p suffix means private, to avoid name collision in case there is something (same) public
-- fast init, so stack/split modules work
function s__ItemSplit_SetSplitAmount(itemType, amount)
	SaveInteger(Table__ht, s__ItemSplit_table, itemType, amount)
end

function s__ItemSplit__staticgetindex(itemType)
	if HaveSavedInteger(Table__ht, s__ItemSplit_table, itemType) then
		return LoadInteger(Table__ht, s__ItemSplit_table, itemType)
	else
		return 1
	end
end

function s__ItemSplit_exists(itemType)
	return HaveSavedInteger(Table__ht, s__ItemSplit_table, itemType)
end

--Implemented from module Inventory__Init_T:
function s__ItemSplit_Inventory__Init_T___onInit()
	s__ItemSplit_table = s__Table_create()
end

--Implemented from module ItemSplitConfig:
function s__ItemSplit_ItemSplitConfig___onInit()
	-- Example for big healing potion:
	--call SetSplitAmount('pghe', 2)
end

function s__ItemStack_SetStackLimit(itemType, limit)
	SaveInteger(Table__ht, s__ItemStack_table, itemType, limit)
end

function s__ItemStack__staticgetindex(itemType)
	if HaveSavedInteger(Table__ht, s__ItemStack_table, itemType) then
		return LoadInteger(Table__ht, s__ItemStack_table, itemType)
	else
		return s__ItemStack_DEFAULT_STACK_LIMIT
	end
end

function s__ItemStack_exists(itemType)
	return HaveSavedInteger(Table__ht, s__ItemStack_table, itemType)
end

--Implemented from module Inventory__Init_T:
function s__ItemStack_Inventory__Init_T___onInit()
	s__ItemStack_table = s__Table_create()
end

--Implemented from module ItemStackConfig:
function s__ItemStack_ItemStackConfig___onInit()
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I018"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I017"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I566"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I567"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I568"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I569"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I56A"), 3)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I56B"), 5)
	SaveInteger(Table__ht, s__ItemStack_table, FourCC("I020"), 5)
end

function s__ItemStack_isStackable(it)
	return (GetItemCharges(it) > 0) and (GetItemCharges(it) < s__ItemStack__staticgetindex(GetItemTypeId(it)))
end

function s__ItemStack_mayStack(holder, held, incoming)
	return Items.mayStack(GetOwningPlayer(holder), held, incoming)
end

-- return if item was fully stacked.
function s__ItemStack_stackItems(oldItem, newItem, holder)
	local max = 0
	local charges_old = 0
	local charges_new = GetItemCharges(newItem)
	if ((not s__ItemStack_isStackable(oldItem) or (charges_new < 1)) or (GetItemTypeId(oldItem) ~= GetItemTypeId(newItem))) or (oldItem == nil) or not s__ItemStack_mayStack(holder, oldItem, newItem) then
		return false
	end
	max = s__ItemStack__staticgetindex(GetItemTypeId(oldItem))
	charges_old = GetItemCharges(oldItem)
	Items.stacked(oldItem, newItem)
	if (charges_old + charges_new) > max then
		-- charges is too big, stack only partialy
		SetItemCharges(newItem, charges_new - (max - charges_old))
		SetItemCharges(oldItem, max)
		return false
	else
		-- items can completly stack, we can remove one
		SetItemCharges(oldItem, charges_old + charges_new)
		-- clean from inventory
		if sc__InventoryData_isItemOwned(newItem) then
			sc__InventoryData_removeItem(sc__InventoryData_getItemVector(newItem), newItem)
		end
		Inventory__drop_enabled_p = false
		RemoveItem(newItem)
		Inventory__drop_enabled_p = true
		return true
	end
end

--textmacro instance: DEFINE_VECTOR("", "ItemVector", "item")
--Implemented from module Alloc:
function s__ItemVector_allocate()
	local this = s__ItemVector_Alloc___recycler[0]
	if s__ItemVector_Alloc___recycler[this] == 0 then
		s__ItemVector_Alloc___recycler[0] = this + 1
	else
		s__ItemVector_Alloc___recycler[0] = s__ItemVector_Alloc___recycler[this]
	end
	return this
end

function s__ItemVector_deallocate(this)
	s__ItemVector_Alloc___recycler[this] = s__ItemVector_Alloc___recycler[0]
	s__ItemVector_Alloc___recycler[0] = this
end

function s__ItemVector_Alloc___onInit()
	s__ItemVector_Alloc___recycler[0] = 1
end

function s__ItemVector_seT(this, index, value)
	RemoveSavedHandle(Table__ht, s__ItemVector_table[this], index)
	SaveItemHandle(Table__ht, s__ItemVector_table[this], index, value)
end

function s__ItemVector_get(this, index)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], index)
end

function s__ItemVector_assert_pos(this, pos, f)
	return (pos >= 0) and (pos < s__ItemVector_length[this])
end

function s__ItemVector_assert_range(this, pos, f)
	return (pos >= 0) and (pos <= s__ItemVector_length[this])
end

function s__ItemVector__getindex(this, index)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], index)
end

function s__ItemVector__setindex(this, index, value)
	s__ItemVector_seT(this, index, value)
end

function s__ItemVector_create()
	local this = s__ItemVector_allocate()
	s__ItemVector_table[this] = s__Table_create()
	s__ItemVector_length[this] = 0
	return this
end

function s__ItemVector_empty(this)
	return s__ItemVector_length[this] == 0
end

function s__ItemVector_size(this)
	return s__ItemVector_length[this]
end

function s__ItemVector__staticgetindex(vec)
	local this = s__ItemVector_create()
	while true do
		if s__ItemVector_length[this] >= s__ItemVector_length[vec] then break end
		s__ItemVector_seT(this, s__ItemVector_length[this], LoadItemHandle(Table__ht, s__ItemVector_table[vec], s__ItemVector_length[this]))
		s__ItemVector_length[this] = s__ItemVector_length[this] + 1
	end
	return this
end

function s__ItemVector_clear(this)
	s__ItemVector_length[this] = 0
	FlushChildHashtable(Table__ht, s__ItemVector_table[this])
end

function s__ItemVector_destroy(this)
	s__ItemVector_clear(this)
	s__Table_destroy(s__ItemVector_table[this])
	s__ItemVector_table[this] = 0
	s__ItemVector_deallocate(this)
end

function s__ItemVector_front(this)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], 0)
end

function s__ItemVector_back(this)
	return LoadItemHandle(Table__ht, s__ItemVector_table[this], s__ItemVector_length[this] - 1)
end

function s__ItemVector_data(this)
	return s__ItemVector_table[this]
end

function s__ItemVector_push(this, value)
	s__ItemVector_seT(this, s__ItemVector_length[this], value)
	s__ItemVector_length[this] = s__ItemVector_length[this] + 1
	return this
end

function s__ItemVector_pop(this)
	if s__ItemVector_length[this] > 0 then
		s__ItemVector_length[this] = s__ItemVector_length[this] - 1
		RemoveSavedHandle(Table__ht, s__ItemVector_table[this], s__ItemVector_length[this])
		RemoveSavedReal(Table__ht, s__ItemVector_table[this], 0)
	end
	return this
end

function s__ItemVector_assign(this, count, value)
	if count > 0 then
		s__ItemVector_clear(this)
		while true do
			if s__ItemVector_length[this] >= count then break end
			s__ItemVector_push(this, value)
		end
	end
	return this
end

function s__ItemVector_insert(this, pos, count, value)
	local i = 0
	if s__ItemVector_assert_range(this, pos, "insert") then
		if count > 0 then
			s__ItemVector_length[this] = s__ItemVector_length[this] + count
			i = s__ItemVector_length[this] - 1
			while true do
				if i < (pos + count) then break end
				s__ItemVector_seT(this, i, LoadItemHandle(Table__ht, s__ItemVector_table[this], i - count))
				i = i - 1
			end
			i = 0
			while true do
				if i >= count then break end
				s__ItemVector_seT(this, pos + i, value)
				i = i + 1
			end
		end
	end
	return this
end

function s__ItemVector_erase(this, pos, count)
	if s__ItemVector_assert_pos(this, pos, "erase") then
		if count > 0 then
			if (pos + count) > s__ItemVector_length[this] then
				count = s__ItemVector_length[this] - pos
			end
			pos = pos + count
			while true do
				if pos >= s__ItemVector_length[this] then break end
				s__ItemVector_seT(this, pos - count, LoadItemHandle(Table__ht, s__ItemVector_table[this], pos))
				pos = pos + 1
			end
			while true do
				if count <= 0 then break end
				s__ItemVector_pop(this)
				count = count - 1
			end
		end
	end
	return this
end

--end of: DEFINE_VECTOR("", "ItemVector", "item")
--Implemented from module Inventory__Init_T:
function s__InventoryData_Inventory__Init_T___onInit()
	s__InventoryData_table = s__Table_create()
end

-- just the read the unit later, by it's id
function s__InventoryData__set_Inventory(this, i)
	s__InventoryData_inventory[this] = i
	if s__InventoryData_item[this] == 0 then
		s__InventoryData_item[this] = s__ItemVector_create()
	end
end

-- we create empty slots
function s__InventoryData_init(this, size)
	local max = s__ItemVector_length[s__InventoryData_item[this]]
	while true do
		if max > size then break end
		s__ItemVector_push(s__InventoryData_item[this], nil)
		max = max + 1
	end
end

function s__InventoryData_isItemOwned(it)
	return HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it))
end

function s__InventoryData_hasItem(this, it)
	return LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it)) == this
end

function s__InventoryData_getItemVector(it)
	return LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it))
end

-- find item slot
function s__InventoryData_getItemSlot(this, it)
	if s__InventoryData_hasItem(this, it) then
		return LoadInteger(Table__ht, s__InventoryData_table, -GetHandleId(it))
	end
	return -1
end

-- find any free slot
function s__InventoryData_getFreeSlot(this)
	local max = s__ItemVector_length[s__InventoryData_item[this]] - 1
	local i = 0
	while true do
		if i > max then break end
		if LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

-- find slot with same item type that is stackable
function s__InventoryData_getItemStackableSlot(this, it)
	local max = 0
	local i = 0
	local iType = 0
	if ((it == nil) or (GetItemTypeId(it) == 0)) or (GetItemCharges(it) < 1) then
		return -1
	end
	max = s__ItemVector_length[s__InventoryData_item[this]] - 1
	i = 0
	iType = GetItemTypeId(it)
	while true do
		if i > max then break end
		if ((iType == GetItemTypeId(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))) and s__ItemStack_isStackable(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))) and (it ~= LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i)) and s__ItemStack_mayStack(s__UnitDex_Unit[s__InventoryData_inventory[this]], LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i), it) then
			return i
		end
		i = i + 1
	end
	return -1
end

-- stack item until it's used up
function s__InventoryData_stackItem(this, it)
	local slot = 0
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return false
	end
	while true do
		slot = s__InventoryData_getItemStackableSlot(this, it)
		if slot == -1 then break end
		s__ItemStack_stackItems(LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot), it, s__UnitDex_Unit[s__InventoryData_inventory[this]])
		if GetItemTypeId(it) == 0 then
			return true
		end
	end
	return false
end

-- adds item at specific slot
function s__InventoryData_addItemAtSlot(this, it, slot)
	if (slot >= s__ItemVector_length[s__InventoryData_item[this]]) or (slot < 0) then
		return false
	end
	if LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot) ~= nil then
		sc__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot))
	end
	s__ItemVector_seT(s__InventoryData_item[this], slot, it)
	-- link data to item
	if it ~= nil then
		SaveInteger(Table__ht, s__InventoryData_table, GetHandleId(it), this)
		SaveInteger(Table__ht, s__InventoryData_table, -GetHandleId(it), slot)
		-- always hide added items
		SetItemVisible(it, false)
	end
	return true
end

-- adds item at empty slot
function s__InventoryData_addItem(this, it)
	local slot = s__InventoryData_getFreeSlot(this)
	if slot ~= -1 then
		return s__InventoryData_addItemAtSlot(this, it, slot)
	end
	return false
end

function s__InventoryData_removeItem(this, it)
	local handleId = 0
	local u = nil
	if (GetItemTypeId(it) == 0) or (it == nil) then
		return false
	end
	if s__InventoryData_hasItem(this, it) then
		handleId = GetHandleId(it)
		if not IsItemOwned(it) then
			-- only move items that are somewhere on map,
			-- else they will be dropped
			u = s__UnitDex_Unit[s__InventoryData_inventory[this]]
			SetItemVisible(it, true)
			SetItemPosition(it, GetUnitX(u), GetUnitY(u))
			u = nil
		end
		s__ItemVector_seT(s__InventoryData_item[this], LoadInteger(Table__ht, s__InventoryData_table, -handleId), nil)
		-- unlink data from item
		RemoveSavedInteger(Table__ht, s__InventoryData_table, handleId)
		RemoveSavedInteger(Table__ht, s__InventoryData_table, -handleId)
		return true
	end
	return false
end

function s__InventoryData_switchItems(this, slot1, slot2)
	local it1 = nil
	local it2 = nil
	if (((slot1 >= s__ItemVector_length[s__InventoryData_item[this]]) or (slot1 < 0)) or (slot2 >= s__ItemVector_length[s__InventoryData_item[this]])) or (slot2 < 0) then
		return false
	end
	it1 = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot1)
	it2 = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot2)
	s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot1))
	s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], slot2))
	s__InventoryData_addItemAtSlot(this, it2, slot1)
	s__InventoryData_addItemAtSlot(this, it1, slot2)
	it1 = nil
	it2 = nil
	return true
end

-- removes all items from an inventory
function s__InventoryData_flush(this)
	local i = s__ItemVector_length[s__InventoryData_item[this]] - 1
	while true do
		if i < 0 then break end
		s__InventoryData_removeItem(this, LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[this]], i))
		i = i - 1
	end
end

--textmacro instance: DEFINE_STRUCT_VECTOR("", "InventoryVector", "InventoryData")
function s__InventoryVector__getindex(this, index)
	return LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[this]], index)
end

function s__InventoryVector_front(this)
	return LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[this]], 0)
end

function s__InventoryVector_back(this)
	return s__IntegerVector_back(s__InventoryVector_parent[this])
end

function s__InventoryVector_create()
	local this = s__IntegerVector_create()
	s__InventoryVector_parent[this] = this
	return this
end

--end of: DEFINE_STRUCT_VECTOR("", "InventoryVector", "InventoryData")
function s__Inventory_register(bx)
	return TriggerAddCondition(s__Inventory_Handler, bx)
end

function s__Inventory_unregister(tc)
	TriggerRemoveCondition(s__Inventory_Handler, tc)
end

function s__Inventory_getInventoryAmount(this)
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		return s__IntegerVector_length[s__InventoryVector_parent[s__Inventory_inventory[this]]] - 1
	else
		return 0
	end
end

function s__Inventory_hasFreeSlot(this)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			if s__InventoryData_getFreeSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)) ~= -1 then
				return true
			end
			i = i - 1
		end
	end
	return false
end

-- if item is in any inventory
function s__Inventory_hasItem(this, it)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			if s__InventoryData_hasItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
				return true
			end
			i = i - 1
		end
	end
	return false
end

-- has any inventory a stackable item
function s__Inventory_hasStackableItem(this, it)
	local i = 0
	if not IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) or (GetItemCharges(it) < 1) then
		return false
	end
	i = s__Inventory_getInventoryAmount(this)
	while true do
		if i < 0 then break end
		if s__InventoryData_getItemStackableSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) ~= -1 then
			return true
		end
		i = i - 1
	end
	return false
end

-- stack item with any other items in any inventory
function s__Inventory_stackItem(this, it)
	local i = 0
	local max = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = 0
		max = s__Inventory_getInventoryAmount(this)
		while true do
			if i > max then break end
			if s__InventoryData_stackItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
				return true
			else
				i = i + 1
			end
		end
	end
	return false
end

function s__Inventory_addItem(this, it)
	local max = 0
	local i = 0
	local slot = 0
	local u = s__UnitDex_Unit[this]
	s__Inventory_Unit = u
	s__Inventory_InitialItem = it
	s__Inventory_InitialItemId = GetItemTypeId(it)
	s__Inventory_InitialCharges = GetItemCharges(it)
	if s__Inventory_InitialCharges > 0 then
		-- try to stack with items in current inventory
		if sc__UnitInventory_stackItem(u, it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
		-- try to stack with items in any inventory
		if s__Inventory_stackItem(this, it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
	end
	-- item didn't stack -- try to find a free slot
	if UnitHasItem(u, it) then
		slot = sc__UnitInventory_getItemSlot(u, it)
		s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), it, slot)
		TriggerEvaluate(s__Inventory_Handler)
		u = nil
		return true
	else
		slot = sc__UnitInventory_getFreeSlot(u)
		if slot ~= -1 then
			if IsUnitInGroup(u, s__Inventory_GROUP) then
				s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), it, slot)
			end
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
	end
	-- find free slot in any inventory
	i = 0
	max = s__Inventory_getInventoryAmount(this)
	while true do
		if i > max then break end
		if s__InventoryData_addItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), it) then
			TriggerEvaluate(s__Inventory_Handler)
			u = nil
			return true
		end
		i = i + 1
	end
	if (GetItemTypeId(it) ~= 0) and (s__Inventory_InitialCharges ~= GetItemCharges(it)) then
		-- if this runs item was partialy added
		TriggerEvaluate(s__Inventory_Handler)
	else
		-- item was not added at all
	end
	u = nil
	return false
end

-- just adds a new inventory to the vector
-- "_p" because there is also such a public method to add x inventories
function s__Inventory_addInventory_p(this)
	local ID = s__InventoryData__allocate()
	s__InventoryData__set_Inventory(ID, this)
	s__IntegerVector_push(s__InventoryVector_parent[s__Inventory_inventory[this]], ID)
end

function s__Inventory_removeInventory(this, whichInventory)
	if (whichInventory < 1) or (whichInventory > s__Inventory_getInventoryAmount(this)) then
		return false
	end
	s__InventoryData_flush(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], whichInventory))
	s__ItemVector_destroy(s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], whichInventory)])
	s__IntegerVector_erase(s__InventoryVector_parent[s__Inventory_inventory[this]], whichInventory, 1)
	-- fix current inventory position
	if whichInventory == s__Inventory_vectorPos[this] then
		s__Inventory_vectorPos[this] = s__Inventory_vectorPos[this] - 1
	end
	return true
end

-- clears unit from all inventories
function s__Inventory_flush(this)
	local i = 0
	if IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		i = s__Inventory_getInventoryAmount(this)
		while true do
			if i < 0 then break end
			s__InventoryData_flush(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i))
			s__ItemVector_destroy(s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)])
			i = i - 1
		end
		s__IntegerVector_destroy(s__InventoryVector_parent[s__Inventory_inventory[this]])
		GroupRemoveUnit(s__Inventory_GROUP, s__UnitDex_Unit[this])
		s__Inventory_vectorPos[this] = 0
		return true
	else
		return false
	end
end

function s__Inventory_apply(this)
	s__Inventory_inventory[this] = s__InventoryVector_create()
	-- immediatly create an inventory, so the
	-- current inventory can be applied
	s__Inventory_addInventory_p(this)
	s__Inventory_vectorPos[this] = 0
	GroupAddUnit(s__Inventory_GROUP, s__UnitDex_Unit[this])
end

function s__Inventory_setInventoryAmount(this, amount)
	local size = 0
	if GetUnitTypeId(s__UnitDex_Unit[this]) == 0 then
		return false
	end
	if amount < 1 then
		return s__Inventory_flush(this)
	end
	if not IsUnitInGroup(s__UnitDex_Unit[this], s__Inventory_GROUP) then
		s__Inventory_apply(this)
	end
	size = s__Inventory_getInventoryAmount(this)
	if size == amount then
		return true
	end
	if amount > size then
		-- add inventories
		while true do
			if size >= amount then break end
			s__Inventory_addInventory_p(this)
			size = size + 1
		end
	else
		-- amount < size
		-- remove inventories
		while true do
			if size <= amount then break end
			s__Inventory_removeInventory(this, size)
			size = size - 1
		end
	end
	return true
end

function s__Inventory_addInventory(this, amount)
	return s__Inventory_setInventoryAmount(this, s__Inventory_getInventoryAmount(this) + amount)
end

function s__Inventory__staticgetindex(u)
	return GetUnitUserData(u)
end

function s__Inventory_onDeindex()
	return s__Inventory_flush(s__UnitDex_LastIndex)
end

function s__Inventory_onInit()
	TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(s__Inventory_onDeindex))
end

-- finds an other item than "it" in current inventory to stack with
function s__UnitInventory_getItemStackableSlot(u, it)
	local i = 0
	local max = 0
	local iType = 0
	local temp = nil
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return -1
	end
	max = UnitInventorySize(u)
	i = 0
	iType = GetItemTypeId(it)
	while true do
		if i >= max then break end
		temp = UnitItemInSlot(u, i)
		if ((GetItemTypeId(temp) == iType) and (it ~= temp)) and s__ItemStack_isStackable(temp) and s__ItemStack_mayStack(u, temp, it) then
			temp = nil
			return i
		end
		i = i + 1
	end
	temp = nil
	return -1
end

function s__UnitInventory_getFreeSlot(u)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == nil then
			return i
		end
		i = i + 1
	end
	return -1
end

function s__UnitInventory_getItemSlot(u, it)
	local i = 0
	local max = UnitInventorySize(u)
	while true do
		if i >= max then break end
		if UnitItemInSlot(u, i) == it then
			return i
		end
		i = i + 1
	end
	return -1
end

-- tries to stack the item with current inventory until it's used up
function s__UnitInventory_stackItem(u, it)
	local slot = 0
	if (GetItemTypeId(it) == 0) or (GetItemCharges(it) < 1) then
		return false
	end
	while true do
		slot = s__UnitInventory_getItemStackableSlot(u, it)
		if slot == -1 then break end
		s__ItemStack_stackItems(UnitItemInSlot(u, slot), it, u)
		if GetItemTypeId(it) == 0 then
			return true
		end
	end
	return false
end

function s__UnitInventory_convertoToInventoryOrderId(orderId)
	return orderId - 852002
end

function s__UnitInventory__set_order_enabled(flag)
	Inventory__order_enabled_p = flag
end

-- just to save some redundancy -- used to clean next function
function s__UnitInventory_onOrder()
	local itemOrigin = nil
	local itemTarget = nil
	local slot = 0
	local charges = 0
	local stackCharges = 0
	local itemType = 0
	local slotTarget = 0
	local slotOrigin = 0
	local u = nil
	local this = 0
	local max = 0
	local i = 0
	if Inventory__order_enabled_p then
		itemOrigin = GetOrderTargetItem()
		itemType = GetItemTypeId(itemOrigin)
		slotTarget = GetIssuedOrderId() - 852002
		u = GetTriggerUnit()
		this = GetUnitUserData(u)
		if (slotTarget > -1) and (slotTarget < 6) then
			--  get slot of item that is moved.
			slotOrigin = 0
			while true do
				if UnitItemInSlot(u, slotOrigin) == itemOrigin then break end
				slotOrigin = slotOrigin + 1
				-- JASS relied on the op limit to kill this loop when the item is not carried; Lua would hang.
				if slotOrigin >= bj_MAX_INVENTORY then return end
			end
			charges = GetItemCharges(itemOrigin)
			-- potential split
			if slotOrigin == slotTarget then
				if charges > 1 then
					-- split
					-- we first abstractly try to split the item,
					-- so we can stack the split amount with other items
					-- without even creating a new item
					stackCharges = s__ItemSplit__staticgetindex(itemType)
					if GetItemCharges(itemOrigin) <= stackCharges then
						stackCharges = 1
					end
					SetItemCharges(itemOrigin, charges - stackCharges)
					-- try stack with current inventory
					while true do
						slot = s__UnitInventory_getItemStackableSlot(u, itemOrigin)
						if slot == -1 then break end
						itemTarget = UnitItemInSlot(u, slot)
						Items.stacked(itemTarget, itemOrigin)
						max = s__ItemStack__staticgetindex(GetItemTypeId(itemTarget))
						if max >= (GetItemCharges(itemTarget) + stackCharges) then
							SetItemCharges(itemTarget, GetItemCharges(itemTarget) + stackCharges)
							--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
							u = nil
							itemTarget = nil
							itemOrigin = nil
							return
							--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
						else
							stackCharges = stackCharges - (max - GetItemCharges(itemTarget))
							SetItemCharges(itemTarget, max)
						end
					end
					-- try stack with any inventory
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						i = 0
						while true do
							if i > s__Inventory_getInventoryAmount(this) then break end
							while true do
								slot = s__InventoryData_getItemStackableSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), itemOrigin)
								if slot == -1 then break end
								itemTarget = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i)]], slot)
								Items.stacked(itemTarget, itemOrigin)
								max = s__ItemStack__staticgetindex(GetItemTypeId(itemTarget))
								if max >= (GetItemCharges(itemTarget) + stackCharges) then
									SetItemCharges(itemTarget, GetItemCharges(itemTarget) + stackCharges)
									--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
									u = nil
									itemTarget = nil
									itemOrigin = nil
									return
									--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
								else
									stackCharges = stackCharges - (max - GetItemCharges(itemTarget))
									SetItemCharges(itemTarget, max)
								end
							end
							i = i + 1
						end
					end
					-- Item didn't stack, or did stack only partialy.
					-- We create the rest of the split and try to find a free slot
					itemTarget = CreateItem(itemType, GetUnitX(u), GetUnitY(u))
					SetItemCharges(itemTarget, stackCharges)
					Items.bind(itemTarget, Items.ownerOf(itemOrigin))
					-- in current incentory
					slot = s__UnitInventory_getFreeSlot(u)
					if slot ~= -1 then
						Inventory__pickup_enabled_p = false
						UnitAddItem(u, itemTarget)
						Inventory__pickup_enabled_p = true
						if IsUnitInGroup(u, s__Inventory_GROUP) then
							s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), itemTarget, slot)
						end
						--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
						u = nil
						itemTarget = nil
						itemOrigin = nil
						return
						--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
					end
					-- find free slot in any inventory
					if IsUnitInGroup(u, s__Inventory_GROUP) then
						i = 0
						max = s__Inventory_getInventoryAmount(this)
						while true do
							if i > max then break end
							if s__InventoryData_addItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], i), itemTarget) then
								--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
								u = nil
								itemTarget = nil
								itemOrigin = nil
								return
								--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
							end
							i = i + 1
						end
					end
					-- if this runs, the split was dropped at unit's position
				else
					-- not splitable, do nothing
				end
			else
				-- order was on other slot, try to strack
				-- The engine still moves the dragged item after a full merge, so the bag mirror follows it either way.
				s__ItemStack_stackItems(itemOrigin, UnitItemInSlot(u, slotTarget), u)
				if IsUnitInGroup(u, s__Inventory_GROUP) then
					Inventory__drop_enabled_p = false
					s__InventoryData_switchItems(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], s__Inventory_vectorPos[this]), slotOrigin, slotTarget)
					Inventory__drop_enabled_p = true
				end
			end
		end
		--textmacro instance: UNIT_INTERFACE_ON_ORDER_CLEAN()
		u = nil
		itemTarget = nil
		itemOrigin = nil
		return
		--end of: UNIT_INTERFACE_ON_ORDER_CLEAN()
	end
end

function s__UnitInventory__set_pickUp_enabled(flag)
	Inventory__pickup_enabled_p = flag
end

function s__UnitInventory_onPickup()
	if Inventory__pickup_enabled_p then
		s__Inventory_addItem(GetUnitUserData(GetTriggerUnit()), GetManipulatedItem())
	end
end

function s__UnitInventory__set_drop_enabled(flag)
	Inventory__drop_enabled_p = flag
end

-- clean from inventory
function s__UnitInventory_onDrop()
	local it = nil
	if Inventory__drop_enabled_p then
		if IsUnitInGroup(GetTriggerUnit(), s__Inventory_GROUP) then
			it = GetManipulatedItem()
			if HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(it)) then
				s__InventoryData_removeItem(LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(it)), it)
			end
			it = nil
		end
	end
end

function s__UnitInventory_onInit()
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, s__UnitInventory_onOrder)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_PICKUP_ITEM, s__UnitInventory_onPickup)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DROP_ITEM, s__UnitInventory_onDrop)
end

function Inventory__CreateHandles()
	s__Inventory_GROUP = CreateGroup()
	s__Inventory_Handler = CreateTrigger()
end
s__Bag_ABILITY_ID = FourCC("A04Y")
s__Bag_Unit = nil
s__Bag_SLOT_OFFSET = 852002
st__Bag_getCurrentBag = nil
st__Bag_setCurrentBag = nil
-- native UnitAlive(id) returns boolean
-- native GetUnitGoldCost(unitid) returns integer
-- native GetUnitWoodCost(unitid) returns integer
-- native GetUnitBuildTime(unitid) returns integer
-- native GetUnitCountDone(unitid) returns integer
--Generated method caller for Bag.getCurrentBag
function sc__Bag_getCurrentBag(u)
	f__arg_unit1 = u
	TriggerEvaluate(st__Bag_getCurrentBag)
	return f__result_integer
end
--Generated method caller for Bag.setCurrentBag
function sc__Bag_setCurrentBag(u, whichBag)
	f__arg_unit1 = u
	f__arg_integer1 = whichBag
	TriggerEvaluate(st__Bag_setCurrentBag)
	return f__result_boolean
end

--  --- API --- 
-- ==== End API ====
function s__Bag_register(bx)
	return TriggerAddCondition(s__Bag_Handler, bx)
end

function s__Bag_unregister(tc)
	TriggerRemoveCondition(s__Bag_Handler, tc)
end

function s__Bag_getBagAmount(u)
	return s__Inventory_getInventoryAmount(GetUnitUserData(u))
end

function s__Bag_setBagAmount(u, amount)
	local this = 0
	local size = s__Inventory_getInventoryAmount(GetUnitUserData(u))
	local i = 0
	local initCurrentBag = false
	if amount == size then
		return true
	end
	this = GetUnitUserData(u)
	initCurrentBag = false
	if amount < 1 then
		if size < 1 then
			return true
		end
		-- Remove all bags from unit
		if sc__Bag_getCurrentBag(u) ~= 0 then
			sc__Bag_setCurrentBag(u, 0)
			s__Bag_Unit = u
			TriggerEvaluate(s__Bag_Handler)
		end
		UnitRemoveAbility(u, s__Bag_ABILITY_ID)
		return s__Inventory_flush(GetUnitUserData(u))
	end
	if size > 0 then
		-- Remove some bags from unit
		if amount < size then
			if amount < sc__Bag_getCurrentBag(u) then
				sc__Bag_setCurrentBag(u, amount)
				s__Bag_Unit = u
				TriggerEvaluate(s__Bag_Handler)
			end
			while true do
				if amount >= size then break end
				s__Inventory_removeInventory(GetUnitUserData(u), size)
				size = size - 1
			end
		end
	else
		initCurrentBag = UnitAddAbility(u, s__Bag_ABILITY_ID)
	end
	s__Inventory_setInventoryAmount(GetUnitUserData(u), amount)
	while true do
		if size > amount then break end
		s__InventoryData_init(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], size), 5)
		size = size + 1
	end
	if initCurrentBag then
		-- apply current inventory to first bag
		size = UnitInventorySize(u)
		while true do
			if size < 0 then break end
			s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], 0), UnitItemInSlot(u, size), size)
			size = size - 1
		end
	end
	return true
end

function s__Bag_addBag(u, amount)
	s__Bag_setBagAmount(u, s__Inventory_getInventoryAmount(GetUnitUserData(u)) + amount)
end

function s__Bag_openInventory(u, vectorPos)
	local this = GetUnitUserData(u)
	local i = s__ItemVector_length[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], vectorPos)]] - 1
	local it = nil
	Inventory__pickup_enabled_p = false
	Inventory__order_enabled_p = false
	while true do
		if i < 0 then break end
		it = LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[this]]], vectorPos)]], i)
		if it ~= nil then
			SetItemVisible(it, true)
			UnitAddItem(u, it)
			-- For safety, move item to wanted slot
			IssueTargetOrderById(u, s__Bag_SLOT_OFFSET + i, it)
		end
		it = nil
		i = i - 1
	end
	Inventory__pickup_enabled_p = true
	Inventory__order_enabled_p = true
	it = nil
end

function s__Bag_dropCurrentInventory(u)
	local i = UnitInventorySize(u)
	local it = nil
	Inventory__drop_enabled_p = false
	while true do
		if i < 0 then break end
		it = UnitItemInSlot(u, i)
		if it ~= nil then
			UnitRemoveItem(u, it)
			SetItemVisible(it, false)
		end
		i = i - 1
	end
	Inventory__drop_enabled_p = true
end

function s__Bag_getCurrentBag(u)
	if s__Inventory_getInventoryAmount(GetUnitUserData(u)) == 0 then
		return -1
	else
		return s__Inventory_vectorPos[GetUnitUserData(u)]
	end
end

function s__Bag_setCurrentBag(u, whichBag)
	if ((s__Inventory_getInventoryAmount(GetUnitUserData(u)) == 0) or not UnitAlive(u)) or (whichBag > s__Inventory_getInventoryAmount(GetUnitUserData(u))) then
		return false
	end
	if whichBag == s__Bag_getCurrentBag(u) then
		return true
	end
	Items.whileSwitchingBags(u, function()
		s__Bag_dropCurrentInventory(u)
		s__Inventory_vectorPos[GetUnitUserData(u)] = whichBag
		s__Bag_openInventory(u, whichBag)
	end)
	return true
end

function s__Bag_onCast()
	local u = nil
	if GetSpellAbilityId() == s__Bag_ABILITY_ID then
		u = GetTriggerUnit()
		if s__Bag_getCurrentBag(u) == s__Inventory_getInventoryAmount(GetUnitUserData(u)) then
			-- open 1st bag
			s__Bag_setCurrentBag(u, 0)
		else
			-- open next bag
			s__Bag_setCurrentBag(u, s__Bag_getCurrentBag(u) + 1)
		end
		s__Bag_Unit = u
		TriggerEvaluate(s__Bag_Handler)
	end
	u = nil
end

function s__Bag_removeBag(u, whichBag)
	return s__Inventory_removeInventory(GetUnitUserData(u), whichBag)
end

function s__Bag_getItem(u, whichBag, whichSlot)
	return LoadItemHandle(Table__ht, s__ItemVector_table[s__InventoryData_item[LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag)]], whichSlot)
end

function s__Bag_removeItem(u, whichBag, it)
	return s__InventoryData_removeItem(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag), it)
end

function s__Bag_setItem(u, it, whichBag, whichSlot)
	return s__InventoryData_addItemAtSlot(LoadInteger(Table__ht, s__IntegerVector_table[s__InventoryVector_parent[s__Inventory_inventory[GetUnitUserData(u)]]], whichBag), it, whichSlot)
end

function s__Bag_onInit()
	--call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, function thistype.onCast)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_SPELL_CAST, s__Bag_onCast)
end

function Bag__CreateHandles()
	s__Bag_Handler = CreateTrigger()
end
s__FullInventory_PICKUP_RANGE = 120.
s__FullInventory_whichUnit = {}
s__FullInventory_whichItem = {}
s__FullInventory_x = __jarray(0.0)
s__FullInventory_y = __jarray(0.0)
s__FullInventory_clock = {}
s__FullInventory_Unit = nil
s__FullInventory_INTERVAL = 0.1
s__FullInventory_cancel_enabled_p = true
s__FullInventory_dirtyTrick = __jarray(false)

--  API -- You can registder code that runs when a unit tries to add an item to a full inventory.
-- ==== End API ====      
-- set this to something close to the value inside your gameplay constants
-- ============================================================== //
function s__FullInventory_register(bx)
	return TriggerAddCondition(s__FullInventory_Handler, bx)
end

function s__FullInventory_unregister(tc)
	TriggerRemoveCondition(s__FullInventory_Handler, tc)
end

function s__FullInventory_destroy(this)
	if IsUnitInGroup(s__FullInventory_whichUnit[this], s__FullInventory_GROUP) then
		GroupRemoveUnit(s__FullInventory_GROUP, s__FullInventory_whichUnit[this])
		ReleaseTimer(s__FullInventory_clock[this])
		s__FullInventory_whichItem[this] = nil
		s__FullInventory_whichUnit[this] = nil
	end
end

-- check if item is still available to be picked up
function s__FullInventory_itemValidate(it)
	return ((GetItemTypeId(it) ~= 0) and IsItemVisible(it)) and not IsItemOwned(it)
end

-- callback perodicly checks distance from unit and item, and then adds to inventory
function s__FullInventory_callback()
	local this = LoadInteger(TimerUtils__ht, 0, GetHandleId(GetExpiredTimer()))
	if s__FullInventory_itemValidate(s__FullInventory_whichItem[this]) then
		if IsUnitInRangeXY(s__FullInventory_whichUnit[this], s__FullInventory_x[this], s__FullInventory_y[this], s__FullInventory_PICKUP_RANGE) then
			-- double check with the current x/y of the item, to ensure the item wasn't moved somewhere else, however
			if IsUnitInRangeXY(s__FullInventory_whichUnit[this], GetItemX(s__FullInventory_whichItem[this]), GetItemY(s__FullInventory_whichItem[this]), s__FullInventory_PICKUP_RANGE + 1) and Items.admitsToBag(s__FullInventory_whichUnit[this], s__FullInventory_whichItem[this]) then
				s__Inventory_addItem(GetUnitUserData(s__FullInventory_whichUnit[this]), s__FullInventory_whichItem[this])
			end
			s__FullInventory_cancel_enabled_p = false
			IssueImmediateOrderById(s__FullInventory_whichUnit[this], ORDER_stop)
			s__FullInventory_cancel_enabled_p = true
			s__FullInventory_destroy(this)
		end
	else
		s__FullInventory_cancel_enabled_p = false
		IssueImmediateOrderById(s__FullInventory_whichUnit[this], ORDER_stop)
		s__FullInventory_cancel_enabled_p = true
		s__FullInventory_destroy(this)
	end
end

-- start periodic callback
function s__FullInventory_create(u, it)
	local this = GetUnitUserData(u)
	s__FullInventory_whichUnit[this] = u
	s__FullInventory_whichItem[this] = it
	s__FullInventory_x[this] = GetItemX(it)
	s__FullInventory_y[this] = GetItemY(it)
	s__FullInventory_cancel_enabled_p = false
	IssuePointOrderById(u, ORDER_move, s__FullInventory_x[this], s__FullInventory_y[this])
	s__FullInventory_cancel_enabled_p = true
	if not IsUnitInGroup(u, s__FullInventory_GROUP) then
		s__FullInventory_clock[this] = NewTimerEx(this)
		TimerStart(s__FullInventory_clock[this], s__FullInventory_INTERVAL, true, s__FullInventory_callback)
		GroupAddUnit(s__FullInventory_GROUP, u)
	end
	return this
end

-- kein patrol, no
function s__FullInventory_isMoveOrder(orderId)
	return (orderId == ORDER_smart) or (orderId == ORDER_move) or (orderId == ORDER_getitem)
end

-- onTargetOrder actually
function s__FullInventory_onOrder()
	local u = GetTriggerUnit()
	local it = GetOrderTargetItem()
	if ((it ~= nil) and s__FullInventory_isMoveOrder(GetIssuedOrderId())) and (s__UnitInventory_getFreeSlot(u) == -1) then
		-- order was on item, and inventory is full
		if it ~= s__FullInventory_whichItem[GetUnitUserData(u)] then
			if IsUnitInGroup(u, s__Inventory_GROUP) then
				if s__Inventory_hasFreeSlot(GetUnitUserData(u)) or s__Inventory_hasStackableItem(GetUnitUserData(u), it) then
					-- start callback
					s__FullInventory_create(u, it)
				else
					s__FullInventory_Unit = u
					TriggerEvaluate(s__FullInventory_Handler)
				end
			elseif s__UnitInventory_getItemStackableSlot(u, it) ~= -1 then
				-- start callback
				s__FullInventory_create(u, it)
			else
				s__FullInventory_Unit = u
				TriggerEvaluate(s__FullInventory_Handler)
			end
		else
			-- targeted same item, do nothing
			-- actually we must order unit to move again,
			-- because by default it would stop, as it received a move order on an item with having ful inventory
			s__FullInventory_cancel_enabled_p = false
			IssuePointOrderById(u, ORDER_move, GetItemX(it), GetItemY(it))
			s__FullInventory_cancel_enabled_p = true
		end
	elseif IsUnitInGroup(u, s__FullInventory_GROUP) then
		-- targeted something different, stop callback
		s__FullInventory_destroy(GetUnitUserData(u))
	end
	u = nil
	it = nil
end

function s__FullInventory_onCancel()
	local u = GetTriggerUnit()
	local orderId = GetIssuedOrderId()
	local this = 0
	if (IsUnitInGroup(u, s__FullInventory_GROUP) and s__FullInventory_cancel_enabled_p) and (s__OrderType_Data[orderId - OrderType__OFFSET] ~= s__OrderType_INSTANT) then
		this = GetUnitUserData(u)
		if s__OrderType_Data[orderId - OrderType__OFFSET] == s__OrderType_QUEUE then
			s__FullInventory_dirtyTrick[this] = true
		elseif ((not s__FullInventory_dirtyTrick[this] or not (orderId == ORDER_move)) or not (GetOrderPointX() == s__FullInventory_x[this])) or (not (GetOrderPointY() == s__FullInventory_y[this]) and s__FullInventory_itemValidate(s__FullInventory_whichItem[this])) then
			s__FullInventory_dirtyTrick[this] = false
			s__FullInventory_destroy(this)
		end
	end
	u = nil
end

function s__FullInventory_onDeindex()
	if IsUnitInGroup(s__UnitDex_Unit[s__UnitDex_LastIndex], s__FullInventory_GROUP) then
		s__FullInventory_destroy(GetUnitUserData(s__UnitDex_Unit[s__UnitDex_LastIndex]))
	end
	return false
end

function s__FullInventory_onInit()
	--call RegisterAnyPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, function thistype.onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, s__FullInventory_onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_ORDER, s__FullInventory_onCancel)
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_DEATH, s__FullInventory_onCancel)
	TriggerAddCondition(UnitDex__IndexTrig[EVENT_UNIT_DEINDEX], Filter(s__FullInventory_onDeindex))
	RegisterPlayerUnitEvent(EVENT_PLAYER_UNIT_ISSUED_TARGET_ORDER, s__FullInventory_onOrder)
end

function FullInventory__CreateHandles()
	s__FullInventory_Handler = CreateTrigger()
	s__FullInventory_GROUP = CreateGroup()
end
-- Trigger: OrderType
--TESH.scrollpos=25
--TESH.alwaysfold=0
-- Trigger: OrderIds
--TESH.scrollpos=160
--TESH.alwaysfold=0
-- Trigger: VectorT
--TESH.scrollpos=206
--TESH.alwaysfold=0
-- Trigger: UnitDex
--TESH.scrollpos=149
--TESH.alwaysfold=0
-- Trigger: Alloc
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: RegisterNativeEvent
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: RegisterPlayerUnitEvent
--TESH.scrollpos=8
--TESH.alwaysfold=0
-- Trigger: TimerUtils
--TESH.scrollpos=15
--TESH.alwaysfold=0
-- Trigger: Table
--TESH.scrollpos=9
--TESH.alwaysfold=0
-- Trigger: PlayerUtils
function InitGlobals()
	local i = 0
	i = 0
	while true do
		if i > 7 then break end
		udg_ReviveHeroSeconds[i] = CreateTimer()
		i = i + 1
	end
	udg_UDex = 0
	udg_UDexRecycle = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UDexNext[i] = 0
		i = i + 1
	end
	udg_UDexGen = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UDexPrev[i] = 0
		i = i + 1
	end
	udg_UnitIndexEvent = 0
	udg_UnitIndexerEnabled = false
	udg_UDexWasted = 0
	udg_Spell_TempInt = 0
	udg_Spell_Itemlvl = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Spell_Power[i] = 0
		i = i + 1
	end
	udg_AbilityTempNumber = 0
	udg_Exp_player_group = CreateForce()
	i = 0
	while true do
		if i > 7 then break end
		udg_HeroLevel[i] = 0
		i = i + 1
	end
	udg_AzusBuff = false
	udg_Number_Total_Quest = 0
	udg_New_Quest_Message = ""
	udg_Complete_Quest_Message = ""
	udg_End_Quest_Message = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Index[i] = 0
		i = i + 1
	end
	udg_Quest_Number = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Name[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Description[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Icon[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Creep_Name[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Kills_Total[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Reward_Gold[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Reward_Lumber[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Reward_Exp[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Item_As_a_Reward[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item2[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Charges_Item6[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Part[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Kills_Actual[i] = 0
		i = i + 1
	end
	udg_Kills_Message = ""
	udg_PlayerNumber = 0
	udg_ExpGain = 0
	udg_Bounty = 0
	udg_BountyExpGroup = CreateGroup()
	udg_ExpPoint = 0
	udg_ExpPointR = 0
	udg_ExpGainINT1 = 0
	udg_TempInt = 0
	udg_ExpGainINT2 = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Reward_Lvl[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_DescriptionR[i] = ""
		i = i + 1
	end
	udg_Quest_DescriptionR_End = ""
	udg_Items_Integer_1 = 0
	udg_Items_Integer_2 = 0
	udg_Items_Integer_3 = 0
	udg_Items_Variable_1 = 0
	udg_Items_Variable_2 = 0
	udg_Items_Variable_3 = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Quest_Dif[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 7 then break end
		udg_Sovuh7run[i] = 0
		i = i + 1
	end
	udg_Sovuh7runCount = 0
	udg_Respmob_time = 0
	udg_Respmob_time_level = 0
	udg_Respmob_chastota = 0
	udg_Respmob_pleer_resp_int = 0
	udg_Respmob_pleer_game_int = 0
	udg_Respmob_A = 0
	udg_Respmob_pleer_game_group = CreateForce()
	udg_Respmob_avto_unit_int = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Respmob_baza_angle[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Respmob_baza_timelife[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Respmob_baza_timer_life[i] = 0
		i = i + 1
	end
	udg_Respmob_trigger_boolean = false
	udg_Respmob_boolen_life = false
	udg_Respmob_gametime = 0
	udg_Alphabet = ""
	udg_UPPER_CASE_COLOR = ""
	udg_LOWER_CASE_COLOR = ""
	udg_OTHER_CHARS_COLOR = ""
	udg_SavePlayerName = false
	udg_HeroCount = 0
	udg_ItemCount = 0
	udg_LOAD_VALID = false
	udg_Compress = ""
	udg_Base = 0
	udg_SAVE_FAIL_REASON = ""
	udg_PreloadName = ""
	udg_SaveCount = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Save[i] = 0
		i = i + 1
	end
	udg_Code = ""
	udg_LoadCount = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_Load[i] = 0
		i = i + 1
	end
	udg_RandomNumber = 0
	udg_SovuhCount = 0
	udg_IB_FloatingTextLifeTime = 0
	udg_IB_FloatingTextLifeTimeFade = 0
	udg_IB_FloatingTextSpeed = 0
	udg_MessageColor = ""
	udg_IB_WarningMessage = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_PlayerColor[i] = ""
		i = i + 1
	end
	udg_IB_Key = 0
	udg_TempPlayerGroup = CreateForce()
	udg_IB_IsOwned = false
	udg_TempForce = CreateForce()
	udg_TempGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_VKSetup[i] = 0
		i = i + 1
	end
	udg_DA_Hero_Ability_Level = 0
	udg_DA_Number_of_Charges = 0
	udg_DA_Radius_Level_AoE = 0
	udg_DA_Radius_AoE = 0
	udg_DA_Base_Damage = 0
	udg_DA_Damage_Group = CreateGroup()
	udg_DA_Loop_Distance = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_MagSurce[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Rune7owner[i] = nil
		i = i + 1
	end
	udg_Recipe_Effect = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_2[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_Recipe_ItemAmount_6[i] = 0
		i = i + 1
	end
	udg_SP_Value = 0
	udg_SP_Key = 0
	udg_SP_CurrentValue = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UnitIndexLock[i] = 0
		i = i + 1
	end
	udg_TimeOfGame = 0
	udg_ItemHeroClassCount = 0
	udg_str = ""
	udg_DmgEvN = 0
	udg_DmgEvLife = 0
	udg_DmgTypPrev = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_UnitDamageRegistered[i] = false
		i = i + 1
	end
	udg_DmgEvTimer = CreateTimer()
	i = 0
	while true do
		if i > 1 then break end
		udg_TimerGlobal[i] = CreateTimer()
		i = i + 1
	end
	udg_ID_Count = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_ID_Chance2[i] = 0
		i = i + 1
	end
	udg_ID_Random = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance1[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance7[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance2[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance3[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance4[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance5[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance6[i] = 0
		i = i + 1
	end
	udg_IDB_Count = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance9[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance8[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_Chance10[i] = 0
		i = i + 1
	end
	udg_ItemLevel = 0
	udg_VKCheck = false
	i = 0
	while true do
		if i > 1 then break end
		udg_VKColors[i] = ""
		i = i + 1
	end
	udg_VKAble = false
	i = 0
	while true do
		if i > 1 then break end
		udg_VKVotes[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_VKVoted[i] = 0
		i = i + 1
	end
	udg_VKTime = CreateTimer()
	i = 0
	while true do
		if i > 1 then break end
		udg_PetShow[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IDB_BossName[i] = ""
		i = i + 1
	end
	udg_AmatistaEggTimer = CreateTimer()
	udg_NumberofTicks = 0
	udg_CastingBarSize = 0
	udg_BarOffset = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_PlayerColors[i] = ""
		i = i + 1
	end
	udg_LoadingBarText = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_BeginCastTime[i] = 0
		i = i + 1
	end
	udg_Temp_Real = 0
	udg_TempReal = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_EndCastTime[i] = 0
		i = i + 1
	end
	udg_TempString = ""
	udg_TempBoolean = false
	udg_CastingGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_BossPPL[i] = 0
		i = i + 1
	end
	udg_AmatistaShakle = 0
	udg_AmatistaShakleGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_BossPhase[i] = 0
		i = i + 1
	end
	udg_damage = 0
	udg_GDD_Event = 0
	udg_GDD_Damage = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_GDD__Integers[i] = 0
		i = i + 1
	end
	udg_GDD__LeftMapGroup = CreateGroup()
	i = 0
	while true do
		if i > 1 then break end
		udg_SkillHunger[i] = 0
		i = i + 1
	end
	udg_Skill_padshii3temp = 0
	udg_PlayersCount = 0
	udg_DifficultyLife = 0
	i = 0
	while true do
		if i > 10 then break end
		udg_TeleportDT[i] = DialogCreate()
		i = i + 1
	end
	udg_HeroExp = 0
	i = 0
	while true do
		if i > 10 then break end
		udg_ItemHeroName[i] = ""
		i = i + 1
	end
	i = 0
	while true do
		if i > 99 then break end
		udg_Channel[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 9 then break end
		udg_SpellCalcSource[i] = 0
		i = i + 1
	end
	udg_SpellPower = 0
	udg_SpellCalcResult = 0
	udg_i = 0
	udg_ISS_Param_Ability_Number = 0
	udg_ISS_Param_Item_Type_Number = 0
	udg_ISS_Param_Index = 0
	udg_DTA_TotalDamageDealt = 0
	udg_DTA_Time = 0
	udg_DTA_Interval = 0
	udg_DTA_SpecialEffect = ""
	udg_DTA_EffectAttachmentPoint = ""
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_Integers[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_Damage[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_DamagePerInterval[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_IntervalReals[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_ReachedInterval[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DT_ReachedDamage[i] = 0
		i = i + 1
	end
	udg_Sample_Group = CreateGroup()
	udg_MapName = ""
	udg_LocalFiles_WarningMessage = ""
	udg_SaveShowCode = false
	udg_SaveHeroName = false
	udg_HeroXPConstant = 0
	udg_HeroXPLevelFactor = 0
	udg_HeroXPPrevLevelFactor = 0
	udg_HeroXPRequired = 0
	udg_SaveUnitMaxStat = 0
	udg_SaveUnitTypeMax = 0
	udg_SaveItemTypeMax = 0
	udg_SaveAbilityTypeMax = 0
	udg_SaveLoadEvent = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_SaveValue[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_SaveMaxValue[i] = 0
		i = i + 1
	end
	udg_SaveTempInt = 0
	udg_SaveLoadEvent_Code = ""
	udg_SaveLoad_Slot = 0
	udg_SaveTempString = ""
	udg_SaveTempReal = 0
	udg_SaveLoad_SaveToDisk = false
	udg_SaveLoad_Directory = ""
	udg_SaveLoad_Alphabet = ""
	udg_SaveLoad_CheckName = false
	udg_SaveLoad_Security = false
	udg_SaveLoad_HyphenSpace = 0
	udg_SaveLoad_SeperationChar = ""
	udg_SaveLoad_Lower = ""
	udg_SaveLoad_Number = ""
	udg_SaveLoad_Upper = ""
	udg_SaveLoad_MaxValue = 0
	udg_SaveLoad_HeroCount = 0
	udg_SaveLoad_AbilityCount = 0
	udg_SaveLoad_ItemCount = 0
	udg_SaveLoad_Full = ""
	udg_SaveLoad_Error = ""
	udg_SaveLoad_Base = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_SaveLoad_Char[i] = ""
		i = i + 1
	end
	udg_SaveLoad_Filename = ""
	udg_SaveLoad_Valid = false
	udg_AbilityLevel = 0
	udg_Bag = 0
	udg_Slot = 0
	i = 0
	while true do
		if i > 7 then break end
		udg_SaveLoad_SpotHero[i] = nil
		i = i + 1
	end
	i = 0
	while true do
		if i > 7 then break end
		udg_SaveLoad_SpotPet[i] = nil
		i = i + 1
	end
	i = 0
	while true do
		if i > 6 then break end
		udg_SkillsLevel_Index[i] = 0
		i = i + 1
	end
	udg_MultiboardPlayers = nil
	i = 0
	while true do
		if i > 7 then break end
		udg_HeroItemLevel[i] = 0
		i = i + 1
	end
	udg_MultiboardIndex = 0
	i = 0
	while true do
		if i > 5 then break end
		udg_RB_Resp_Timer[i] = CreateTimer()
		i = i + 1
	end
	udg_tempGroup = CreateGroup()
	udg_Text_Duration = 0
	udg_TextSize_dmg = 0
	udg_TextSize_spells = 0
	udg_DeathEvent = 0
	udg_DamageEvent = 0
	udg_AfterDamageEvent = 0
	udg_HEAL_THRESHOLD = 0
	udg_HEAL_CHECK_INTERVAL = 0
	udg_heal_timer = CreateTimer()
	udg_REGEN_STRENGTH_VALUE = 0
	udg_REGEN_THRESHOLD = 0
	udg_REGEN_EVENT_INTERVAL = 0
	udg_heal_exitwhen = 0
	udg_heal_count = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_indices[i] = 0
		i = i + 1
	end
	udg_heal_life = 0
	udg_heal_diff = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_lastLife[i] = 0
		i = i + 1
	end
	udg_heal_amount = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_regen[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_regen_buildup[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_regen_timeleft[i] = 0
		i = i + 1
	end
	udg_HealEvent = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_indexRef[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_heal_inSys[i] = false
		i = i + 1
	end
	udg_heal_check = false
	udg_NextHealAmount = 0
	udg_DamageEventAmount = 0
	udg_DamageTypeExplosive = 0
	udg_DamageTypeCriticalStrike = 0
	udg_DamageTypeHeal = 0
	udg_DamageTypeReduced = 0
	udg_DamageTypeBlocked = 0
	udg_DmgEvRecursionN = 0
	udg_DamageEventPrevAmt = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgPrevAmount[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgValue[i] = 0
		i = i + 1
	end
	udg_IsDamageSpell = false
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgWasSpell[i] = false
		i = i + 1
	end
	udg_DamageEventType = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_LastDmgPrevType[i] = 0
		i = i + 1
	end
	udg_DoNotClearNext = false
	udg_NextDamageOverride = false
	udg_NextDamageType = 0
	udg_LastDamageHP = 0
	udg_DmgEvStarted = false
	udg_DmgEvRunning = false
	udg_DmgEvRecursionLevel = 0
	udg_DamageEventOverride = false
	udg_DamageModifierEvent = 0
	udg_DmgEvPrevLife = 0
	udg_DamageEventsWasted = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_IsUnitAlive[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_IsUnitReincarnating[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DEvRemoved[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_DEvBlock[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CargoTransportGroup[i] = CreateGroup()
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvSpecial[i] = false
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvPrev[i] = 0
		i = i + 1
	end
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvNext[i] = 0
		i = i + 1
	end
	udg_CEvUnloadTimer = CreateTimer()
	i = 0
	while true do
		if i > 1 then break end
		udg_CEvBlock[i] = false
		i = i + 1
	end
	udg_CargoEvent = 0
	i = 0
	while true do
		if i > 1 then break end
		udg_DEvList[i] = 0
		i = i + 1
	end
	udg_UnitTypeEvent = 0
	udg_DEvTimer = CreateTimer()
	udg_type_elemental = "elemental"
	udg_LevelUpSkills_dialog = DialogCreate()
	udg_Proff_count = 0
	udg_type_physical = "physical"
end
-- Generated by tools/gen_placed.py from map/war3mapUnits.doo: edit the map in World Editor, not this file.
function Unit000443_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I002"), 50)
		RandomDistAddItem(-1, 50)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000509_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("I00S"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000554_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("modt"), 1)
		RandomDistAddItem(-1, 99)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end

function Unit000499_DropItems()
	local trigWidget = nil
	local trigUnit = nil
	local itemID = 0
	local canDrop = true
	trigWidget = bj_lastDyingWidget
	if trigWidget == nil then
		trigUnit = GetTriggerUnit()
	end
	if trigUnit ~= nil then
		canDrop = not IsUnitHidden(trigUnit)
		if canDrop and (GetChangingUnit() ~= nil) then
			canDrop = GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE)
		end
	end
	if canDrop then
		-- Item set 0
		RandomDistReset()
		RandomDistAddItem(FourCC("kymn"), 100)
		itemID = RandomDistChoose()
		if trigUnit ~= nil then
			UnitDropItem(trigUnit, itemID)
		else
			WidgetDropItem(trigWidget, itemID)
		end
	end
	bj_lastDyingWidget = nil
	DestroyTrigger(GetTriggeringTrigger())
end
function CreateAllDestructables()
	local r = Rect(2624.0, -6080.0, 2752.0, -5952.0)
	EnumDestructablesInRect(r, nil, function()
		if GetDestructableTypeId(GetEnumDestructable()) == FourCC("B004") then
			gg_dest_B004_12312 = GetEnumDestructable()
		end
	end)
	RemoveRect(r)
	if gg_dest_B004_12312 == nil then
		print("|cffff0000Lua error: the Great Eastern Gate B004 is not placed at (2688, -6016)|r")
	end
end
-- Generated by tools/gen_placed.py from map/war3mapUnits.doo: edit the map in World Editor, not this file.
function CreateAllItems()
	local itemID = 0
	CreateItem(FourCC("gold"), -757.1, 1684.5)
	CreateItem(FourCC("I00U"), -3992.7, -4151.1)
	CreateItem(FourCC("I00Z"), -1839.2, 2351.5)
	CreateItem(FourCC("I020"), -4744.1, -5658.0)
	CreateItem(FourCC("I020"), 2454.3, 5126.8)
	CreateItem(FourCC("gold"), -3756.5, -12889.9)
	CreateItem(FourCC("gold"), 1048.2, 5074.1)
	CreateItem(FourCC("I00V"), -2090.0, 1106.7)
	CreateItem(FourCC("I003"), 889.7, 5076.1)
	CreateItem(FourCC("I00E"), -10086.7, -7225.6)
	CreateItem(FourCC("I020"), -1312.4, -1565.2)
	CreateItem(FourCC("I00L"), -10037.3, -7211.3)
	CreateItem(FourCC("I02D"), -9330.1, -7605.4)
	CreateItem(FourCC("I020"), -5639.9, -13564.6)
	CreateItem(FourCC("I020"), 2809.8, -7802.0)
	CreateItem(FourCC("I020"), 943.0, -10598.3)
	CreateItem(FourCC("I00X"), -8644.0, -10546.1)
	CreateItem(FourCC("I00W"), 1833.0, 641.8)
	CreateItem(FourCC("oflg"), 21046.7, -9355.3)
	CreateItem(FourCC("I004"), -786.8, 1316.6)
	CreateItem(FourCC("I00Y"), 3172.5, -15191.6)
	CreateItem(FourCC("I00H"), -1901.8, -6402.1)
end
-- Generated by tools/gen_placed.py from map/war3mapUnits.doo: edit the map in World Editor, not this file.
function CreateBuildingsForPlayer0()
	local p = Player(0)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 480.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer1()
	local p = Player(1)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 800.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer2()
	local p = Player(2)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 1120.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer3()
	local p = Player(3)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 1440.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer4()
	local p = Player(4)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 1760.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer5()
	local p = Player(5)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 2080.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer6()
	local p = Player(6)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("halt"), 2400.0, 18400.0, 270.000)
end

function CreateBuildingsForPlayer8()
	local p = Player(8)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("n5Q0"), -8512.0, 960.0, 310.817)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("n00B"), -64.0, -8064.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("n5B0"), -9216.0, 1216.0, 241.051)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("edob"), 1856.0, 384.0, 270.000)
	gg_unit_ncp3_0325 = CreateUnit(p, FourCC("ncp3"), -6592.0, -13504.0, 270.000)
	gg_unit_n00U_0525 = CreateUnit(p, FourCC("n00U"), 1792.0, 2944.0, 190.143)
	SetUnitColor(gg_unit_n00U_0525, ConvertPlayerColor(11))
	u = CreateUnit(p, FourCC("owtw"), 21376.0, 13056.0, 270.000)
	u = CreateUnit(p, FourCC("hgtw"), 20160.0, 13632.0, 270.000)
	u = CreateUnit(p, FourCC("hctw"), 19712.0, 12096.0, 270.000)
	u = CreateUnit(p, FourCC("hgtw"), 20608.0, 13056.0, 270.000)
	u = CreateUnit(p, FourCC("obea"), 21952.0, 13568.0, 270.000)
	u = CreateUnit(p, FourCC("owtw"), 22592.0, 12992.0, 270.000)
	u = CreateUnit(p, FourCC("hctw"), 19648.0, 12608.0, 270.000)
	u = CreateUnit(p, FourCC("owtw"), 22016.0, 12864.0, 270.000)
	u = CreateUnit(p, FourCC("n00M"), -1728.0, 3008.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	gg_unit_n00S_0777 = CreateUnit(p, FourCC("n00S"), -1408.0, 4352.0, 295.944)
	SetUnitColor(gg_unit_n00S_0777, ConvertPlayerColor(11))
	gg_unit_n00Q_0775 = CreateUnit(p, FourCC("n00Q"), -1152.0, 192.0, 225.983)
	SetUnitColor(gg_unit_n00Q_0775, ConvertPlayerColor(8))
	gg_unit_n00R_0776 = CreateUnit(p, FourCC("n00R"), -2240.0, 192.0, 304.068)
	SetUnitColor(gg_unit_n00R_0776, ConvertPlayerColor(8))
	gg_unit_ncp3_0437 = CreateUnit(p, FourCC("ncp3"), -640.0, -15168.0, 270.000)
	u = CreateUnit(p, FourCC("oalt"), 96.0, -1888.0, 270.000)
	u = CreateUnit(p, FourCC("ndfl"), 18496.0, 13760.0, 270.000)
	u = CreateUnit(p, FourCC("nwc1"), 19008.0, 14272.0, 270.000)
	u = CreateUnit(p, FourCC("nbfl"), 22464.0, 13376.0, 270.000)
	u = CreateUnit(p, FourCC("nwc2"), 22784.0, 14144.0, 270.000)
	u = CreateUnit(p, FourCC("ncaw"), 23824.2, 17530.2, 215.784)
	IssueImmediateOrder(u, "unroot")
	IssueImmediateOrder(u, "root")
	u = CreateUnit(p, FourCC("emow"), -1760.0, -6496.0, 270.000)
	SetUnitState(u, UNIT_STATE_MANA, 10)
	u = CreateUnit(p, FourCC("n018"), -2048.0, 2688.0, 311.279)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("n01B"), -20096.0, -8960.0, 248.626)
	SetUnitColor(u, ConvertPlayerColor(9))
end

function CreateUnitsForPlayer8()
	local p = Player(8)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("H00K"), 28728.2, 28508.0, 202.760)
	SetUnitState(u, UNIT_STATE_MANA, 75)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("n00V"), 576.0, -9536.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H002"), 28540.3, 28636.5, 239.150)
	SetUnitState(u, UNIT_STATE_MANA, 60)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H001"), 28053.0, 28496.6, 342.640)
	SetUnitState(u, UNIT_STATE_MANA, 60)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("h01J"), -1683.4, 1593.5, 15.090)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("h01O"), -8856.7, -10327.2, 325.120)
	u = CreateUnit(p, FourCC("H004"), 28253.9, 28646.8, 290.960)
	SetUnitState(u, UNIT_STATE_MANA, 35)
	SetUnitColor(u, ConvertPlayerColor(8))
	gg_unit_nech_0746 = CreateUnit(p, FourCC("nech"), 1603.9, 3015.0, 258.280)
	u = CreateUnit(p, FourCC("h01I"), -1430.1, 1746.9, 220.762)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("uktg"), 2065.5, 5009.2, 307.720)
	gg_unit_h02I_0246 = CreateUnit(p, FourCC("h02I"), 799.1, -6707.3, 206.433)
	u = CreateUnit(p, FourCC("hrdh"), 1067.5, -6820.0, 182.852)
	u = CreateUnit(p, FourCC("ogru"), 21509.0, 13243.5, 255.415)
	gg_unit_h01P_0028 = CreateUnit(p, FourCC("h01P"), -991.5, -9448.5, 77.650)
	u = CreateUnit(p, FourCC("h006"), -1071.2, 5014.9, 358.550)
	u = CreateUnit(p, FourCC("H011"), 25353.6, -27111.1, 272.867)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H015"), 24962.2, -27105.5, 264.701)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00S"), 24961.6, -26897.8, 269.551)
	SetHeroLevel(u, 40, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00N"), 25349.3, -26871.3, 265.330)
	SetHeroLevel(u, 40, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00B"), 25331.8, -26660.6, 278.596)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("opeo"), 25088.3, -26377.0, 273.241)
	u = CreateUnit(p, FourCC("H00U"), 26883.4, -26849.6, 268.080)
	SetHeroLevel(u, 40, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00T"), 26372.1, -26828.3, 279.940)
	SetHeroLevel(u, 40, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00D"), 25997.6, -26624.6, 268.680)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00W"), 28801.1, -26863.9, 274.949)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00J"), 23910.9, -26668.9, 270.760)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H017"), 26742.1, -27105.1, 266.865)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H018"), 26495.8, -27086.7, 276.818)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00F"), 24857.7, -26647.1, 265.726)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 55)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H003"), 23939.8, -26894.3, 271.080)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00A"), 23439.7, -26671.6, 281.460)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00M"), 23161.7, -26888.9, 267.853)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00O"), 23175.5, -27122.6, 266.518)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H014"), 23945.0, -27097.6, 270.190)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H010"), 23681.0, -27096.6, 271.692)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00G"), 26365.9, -26643.0, 272.575)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00H"), 26852.6, -26620.9, 268.269)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H016"), 27009.4, -27096.9, 259.510)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 675)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00X"), 25977.1, -26847.0, 288.970)
	SetHeroLevel(u, 40, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00P"), 23552.5, -26900.0, 272.450)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00Y"), 25975.7, -27089.4, 283.730)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("nbee"), 26484.8, -26361.7, 268.076)
	u = CreateUnit(p, FourCC("nhef"), 28424.8, -26390.5, 265.007)
	u = CreateUnit(p, FourCC("H00I"), 28794.2, -26648.0, 275.153)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H019"), 28669.3, -27096.7, 277.541)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00V"), 28418.6, -26860.4, 273.943)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00E"), 28412.3, -26627.6, 272.722)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00C"), 28014.5, -26666.6, 272.521)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H012"), 28418.3, -27104.6, 276.188)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00Q"), 28024.5, -26869.5, 265.024)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00L"), 29154.0, -26651.6, 270.386)
	SetHeroLevel(u, 10, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H01A"), 26247.2, -27073.9, 273.898)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H00Z"), 28167.2, -27097.5, 273.380)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H001"), 23686.7, -26381.4, 266.875)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("h01I"), -1359.4, 1656.9, 210.885)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("Ekee"), 1859.7, -31.4, 165.240)
	u = CreateUnit(p, FourCC("h01L"), -1288.6, 1427.2, 151.760)
	u = CreateUnit(p, FourCC("h01K"), -1753.9, 1409.5, 58.455)
	gg_unit_nfro_0524 = CreateUnit(p, FourCC("nfro"), -1434.7, 4377.4, 290.240)
	u = CreateUnit(p, FourCC("h02B"), -439.3, 4709.6, 312.720)
	u = CreateUnit(p, FourCC("h5M0"), -10186.9, 1014.3, 322.054)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("h5H0"), -10274.8, 739.1, 21.124)
	u = CreateUnit(p, FourCC("h01N"), -1983.5, 4618.1, 72.594)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01N"), -1741.5, 4597.2, 94.406)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01N"), -1884.5, 4640.6, 79.852)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("U004"), 28939.2, -27098.4, 270.490)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 75)
	SetUnitColor(u, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("hrif"), -1.7, 3919.8, 238.462)
	u = CreateUnit(p, FourCC("h02H"), -2076.3, 4438.3, 315.180)
	u = CreateUnit(p, FourCC("h005"), 14.5, 5204.3, 251.870)
	u = CreateUnit(p, FourCC("h02C"), -447.8, 5212.1, 299.570)
	gg_unit_h01M_0235 = CreateUnit(p, FourCC("h01M"), 2522.8, 4615.3, 163.048)
	SetUnitColor(gg_unit_h01M_0235, ConvertPlayerColor(0))
	gg_unit_h01M_0234 = CreateUnit(p, FourCC("h01M"), 2455.5, 4865.6, 234.814)
	SetUnitColor(gg_unit_h01M_0234, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h029"), 86.3, 4601.3, 205.450)
	gg_unit_h01M_0236 = CreateUnit(p, FourCC("h01M"), 2173.0, 4833.9, 316.862)
	SetUnitColor(gg_unit_h01M_0236, ConvertPlayerColor(0))
	gg_unit_h01M_0233 = CreateUnit(p, FourCC("h01M"), 2219.5, 4479.9, 69.137)
	SetUnitColor(gg_unit_h01M_0233, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("Edem"), 1223.1, -303.9, 76.880)
	u = CreateUnit(p, FourCC("osp1"), 22303.1, 12938.0, 248.334)
	u = CreateUnit(p, FourCC("hrif"), -448.8, 3926.0, 238.462)
	u = CreateUnit(p, FourCC("hmpr"), 18556.3, 18477.1, 230.740)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("h02E"), 809.4, 489.3, 248.970)
	u = CreateUnit(p, FourCC("Ewar"), 1639.1, 601.6, 223.348)
	u = CreateUnit(p, FourCC("H02L"), 29187.9, -26864.1, 269.213)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H01G"), 1309.8, 760.4, 140.990)
	SetUnitState(u, UNIT_STATE_MANA, 100095)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("H01G"), 1008.5, 754.2, 45.244)
	SetUnitState(u, UNIT_STATE_MANA, 100095)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("H01G"), 1165.2, 1029.3, 267.364)
	SetUnitState(u, UNIT_STATE_MANA, 100095)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("h01H"), -1497.4, 1708.4, 171.410)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01H"), -1458.6, 1605.4, 182.615)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01H"), -1605.5, 1680.4, 359.265)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01H"), -1559.4, 1575.6, 0.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h01J"), -1688.2, 1704.2, 5.385)
	SetUnitColor(u, ConvertPlayerColor(10))
	gg_unit_h021_0253 = CreateUnit(p, FourCC("h021"), -1070.9, -7324.0, 177.460)
	SetUnitState(gg_unit_h021_0253, UNIT_STATE_MANA, 0)
	SetUnitColor(gg_unit_h021_0253, ConvertPlayerColor(2))
	UnitAddItemToSlotById(gg_unit_h021_0253, FourCC("bzbe"), 0)
	UnitAddItemToSlotById(gg_unit_h021_0253, FourCC("sclp"), 1)
	gg_unit_h021_0252 = CreateUnit(p, FourCC("h021"), -861.6, 4387.3, 20.108)
	SetUnitColor(gg_unit_h021_0252, ConvertPlayerColor(2))
	u = CreateUnit(p, FourCC("ewsp"), -1458.0, -6738.2, 114.404)
	u = CreateUnit(p, FourCC("ewsp"), -1878.1, -6605.5, 177.248)
	u = CreateUnit(p, FourCC("ewsp"), -1808.5, -6371.6, 228.578)
	u = CreateUnit(p, FourCC("Oshd"), 22456.9, 12943.9, 182.186)
	u = CreateUnit(p, FourCC("Hblm"), 18240.8, 18147.4, 81.535)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("eshd"), 17757.8, 18530.6, 353.740)
	u = CreateUnit(p, FourCC("hsor"), 18414.9, 18091.1, 93.019)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("Hmkg"), 19189.4, 13814.8, 221.626)
	u = CreateUnit(p, FourCC("Hpal"), 18091.2, 13691.8, 346.460)
	SelectHeroSkill(u, FourCC("AHad"))
	u = CreateUnit(p, FourCC("hfoo"), 19195.3, 13545.5, 114.877)
	u = CreateUnit(p, FourCC("hfoo"), 19006.1, 13377.1, 50.616)
	u = CreateUnit(p, FourCC("hmtm"), 18206.8, 14031.3, 349.595)
	u = CreateUnit(p, FourCC("hfoo"), 19445.4, 12693.6, 43.156)
	u = CreateUnit(p, FourCC("hmil"), 18205.1, 13282.0, 356.007)
	u = CreateUnit(p, FourCC("hrtt"), 18344.7, 13228.5, 96.108)
	u = CreateUnit(p, FourCC("hrtt"), 18516.2, 13151.0, 91.234)
	u = CreateUnit(p, FourCC("hpea"), 18622.5, 13183.2, 185.858)
	u = CreateUnit(p, FourCC("hpea"), 18440.8, 13276.6, 314.392)
	u = CreateUnit(p, FourCC("hmpr"), 18113.6, 13541.4, 57.290)
	SetUnitState(u, UNIT_STATE_MANA, 200)
	u = CreateUnit(p, FourCC("hrif"), 19824.2, 12234.7, 20.776)
	u = CreateUnit(p, FourCC("hrif"), 19949.2, 12122.6, 45.141)
	u = CreateUnit(p, FourCC("hrif"), 19853.9, 12440.5, 350.016)
	u = CreateUnit(p, FourCC("Hamg"), 20086.5, 13153.7, 303.410)
	SelectHeroSkill(u, FourCC("AHab"))
	u = CreateUnit(p, FourCC("hmpr"), 20276.3, 13123.2, 191.201)
	u = CreateUnit(p, FourCC("hmpr"), 20020.4, 13057.6, 28.774)
	u = CreateUnit(p, FourCC("ohwd"), 22163.7, 13252.3, 314.372)
	u = CreateUnit(p, FourCC("Obla"), 22458.4, 14003.6, 303.562)
	u = CreateUnit(p, FourCC("otbk"), 23110.8, 13287.9, 164.952)
	u = CreateUnit(p, FourCC("opeo"), 21797.5, 13513.3, 24.085)
	u = CreateUnit(p, FourCC("opeo"), 22171.0, 13594.2, 169.667)
	u = CreateUnit(p, FourCC("oshm"), 23170.3, 13610.4, 188.223)
	u = CreateUnit(p, FourCC("ogru"), 22198.1, 12790.3, 175.832)
	u = CreateUnit(p, FourCC("ogru"), 21866.6, 13091.4, 234.446)
	gg_unit_h01Q_0026 = CreateUnit(p, FourCC("h01Q"), -1499.3, -8976.2, 11.770)
	u = CreateUnit(p, FourCC("h2M6"), -267.7, 2470.6, 107.800)
	u = CreateUnit(p, FourCC("H023"), 29198.6, -27098.2, 265.840)
	SetHeroLevel(u, 70, false)
	SetUnitState(u, UNIT_STATE_MANA, 12312)
	SetUnitColor(u, ConvertPlayerColor(8))
	gg_unit_h021_0535 = CreateUnit(p, FourCC("h021"), -7516.4, 342.2, 91.201)
	SetUnitState(gg_unit_h021_0535, UNIT_STATE_MANA, 0)
	SetUnitColor(gg_unit_h021_0535, ConvertPlayerColor(2))
	gg_unit_h021_0324 = CreateUnit(p, FourCC("h021"), -18782.9, -9301.5, 221.753)
	SetUnitColor(gg_unit_h021_0324, ConvertPlayerColor(2))
	UnitAddItemToSlotById(gg_unit_h021_0324, FourCC("bzbe"), 0)
	UnitAddItemToSlotById(gg_unit_h021_0324, FourCC("sclp"), 1)
	u = CreateUnit(p, FourCC("h2MD"), -20637.4, -8507.8, 326.958)
	u = CreateUnit(p, FourCC("Efur"), -18009.2, -8544.3, 279.760)
	SetUnitState(u, UNIT_STATE_MANA, 90)
	u = CreateUnit(p, FourCC("nvil"), -1418.6, -1424.4, 62.198)
	u = CreateUnit(p, FourCC("nvlk"), -2026.3, 661.8, 132.154)
	u = CreateUnit(p, FourCC("nvlw"), -2399.6, -465.4, 323.380)
	u = CreateUnit(p, FourCC("h02D"), 149.8, 4957.4, 213.650)
	u = CreateUnit(p, FourCC("nech"), 1264.4, -6712.0, 9.569)
	u = CreateUnit(p, FourCC("nech"), 1197.7, -6664.9, 348.640)
	u = CreateUnit(p, FourCC("h022"), 1401.8, -8938.5, 207.250)
	u = CreateUnit(p, FourCC("ndog"), 710.7, -6619.8, 258.395)
	u = CreateUnit(p, FourCC("n00V"), -256.0, 3200.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("nvlw"), -557.9, 2583.3, 342.640)
	u = CreateUnit(p, FourCC("nvl2"), -792.6, 1562.3, 229.750)
	u = CreateUnit(p, FourCC("nvk2"), -1941.7, 766.2, 319.931)
	u = CreateUnit(p, FourCC("necr"), -102.5, -6870.3, 60.734)
	u = CreateUnit(p, FourCC("h008"), -7945.3, 1316.2, 266.310)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_DW_tp1_out), GetRectCenterY(gg_rct_DW_tp1_out))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h02G"), 626.2, 4797.6, 262.830)
	u = CreateUnit(p, FourCC("efon"), 1151.9, 867.3, 264.350)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("h007"), -67.9, -1819.1, 156.406)
	u = CreateUnit(p, FourCC("osw1"), -180.3, -1990.0, 132.690)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000443_DropItems)
	u = CreateUnit(p, FourCC("h02F"), -1635.9, -6658.7, 34.560)
	u = CreateUnit(p, FourCC("efon"), -1529.5, -7480.9, 231.434)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("nvl2"), -1250.1, -599.7, 186.817)
	u = CreateUnit(p, FourCC("efon"), -1804.2, -7940.0, 23.827)
	SetUnitColor(u, ConvertPlayerColor(10))
	gg_unit_nrac_0522 = CreateUnit(p, FourCC("nrac"), -2149.9, 124.5, 266.360)
	gg_unit_ndog_0521 = CreateUnit(p, FourCC("ndog"), -1385.3, 227.0, 224.120)
	u = CreateUnit(p, FourCC("H02K"), 24705.4, -27094.6, 277.185)
	SetHeroLevel(u, 70, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("H2W0"), 24700.3, -26899.3, 278.070)
	SetHeroLevel(u, 40, false)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("U005"), 23045.5, -26486.2, 273.233)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("E001"), 27913.9, -27082.6, 277.759)
	SetHeroLevel(u, 70, false)
	u = CreateUnit(p, FourCC("H01D"), 23436.0, -27102.4, 271.549)
	SetHeroLevel(u, 70, false)
	gg_unit_h02A_0101 = CreateUnit(p, FourCC("h02A"), -205.3, 5087.4, 266.790)
	u = CreateUnit(p, FourCC("n00V"), -18272.0, -8832.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("h2MC"), -20644.8, -8798.8, 2.638)
	u = CreateUnit(p, FourCC("nwzd"), -18466.5, -8899.8, 315.260)
	u = CreateUnit(p, FourCC("Hpb1"), 23873.7, 17149.8, 150.107)
	SetUnitState(u, UNIT_STATE_MANA, 85)
	u = CreateUnit(p, FourCC("nmed"), 23377.8, 17509.3, 332.067)
	SetUnitState(u, UNIT_STATE_MANA, 35)
	u = CreateUnit(p, FourCC("npn5"), -17597.1, -8841.0, 226.170)
	u = CreateUnit(p, FourCC("emtg"), -20350.9, -10034.3, 17.909)
	u = CreateUnit(p, FourCC("H000"), 23271.2, -26557.8, 270.000)
	SetHeroLevel(u, 40, false)
	SetUnitState(u, UNIT_STATE_MANA, 40)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("h2M3"), 18356.1, 18661.5, 278.233)
	u = CreateUnit(p, FourCC("h2M4"), 177.3, 4134.7, 270.000)
end

function CreateNeutralHostileBuildings()
	local p = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("o001"), -16832.0, -4352.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -17792.0, -2944.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16128.0, -2048.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16832.0, -2688.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13504.0, -3968.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -12480.0, -3264.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14656.0, -3520.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -15680.0, -4480.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14912.0, -4480.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14016.0, -4864.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -18176.0, -3712.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13696.0, -7872.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13312.0, -6848.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -12864.0, -5760.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13312.0, -8384.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16000.0, -5184.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -18944.0, -3712.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14784.0, -6016.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13760.0, -8000.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -15104.0, -2048.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("uzg1"), 23392.0, 8032.0, 270.000)
	u = CreateUnit(p, FourCC("uzg1"), 23840.0, 6816.0, 270.000)
	u = CreateUnit(p, FourCC("usap"), 24256.0, 7872.0, 270.000)
	u = CreateUnit(p, FourCC("o001"), -17664.0, -6272.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -16256.0, -6144.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14656.0, -7680.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -14208.0, -6912.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -11200.0, -6016.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -18240.0, -5568.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -13952.0, -1536.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -19200.0, -4992.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -11328.0, -4096.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -12288.0, -1984.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -11200.0, -2752.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("o001"), -10432.0, -4864.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(12))
end

function CreateNeutralHostile()
	local p = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("n001"), -3311.5, -7397.9, 351.890)
	u = CreateUnit(p, FourCC("n001"), -1530.6, -12390.2, 102.528)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -3035.2, -8250.1, 132.104)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -3191.5, -8252.9, 2.050)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4669.1, -6792.6, 328.985)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n002"), -4506.4, -6712.8, 291.810)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n002"), -3958.1, -6200.1, 278.380)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -2843.0, -9601.2, 214.822)
	u = CreateUnit(p, FourCC("n001"), -2726.0, -9674.6, 159.658)
	u = CreateUnit(p, FourCC("n002"), -2813.4, -9845.7, 34.311)
	u = CreateUnit(p, FourCC("n002"), -3987.5, -9534.5, 199.628)
	u = CreateUnit(p, FourCC("n002"), -3962.6, -9813.5, 324.810)
	u = CreateUnit(p, FourCC("n002"), -4694.8, -8457.6, 26.346)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4832.3, -8260.9, 317.416)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4883.1, -8561.9, 237.477)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4832.6, -7646.7, 14.060)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4079.0, -6079.5, 221.433)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -5084.8, -6193.6, 7.280)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4898.1, -6022.6, 307.682)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n005"), -5025.0, -6076.4, 288.026)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n004"), -2112.8, -13780.8, 76.950)
	IssueImmediateOrder(u, "")
	IssueImmediateOrder(u, "")
	IssueImmediateOrder(u, "")
	u = CreateUnit(p, FourCC("n001"), -3055.3, -11100.9, 58.328)
	u = CreateUnit(p, FourCC("n002"), -2850.4, -6159.0, 329.910)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -4777.2, -12054.2, 170.315)
	u = CreateUnit(p, FourCC("n002"), -2710.9, -5983.3, 303.592)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n006"), -9368.3, -12716.6, 146.947)
	u = CreateUnit(p, FourCC("n001"), -2957.5, -8969.4, 45.030)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n001"), -2705.1, -6942.5, 276.830)
	u = CreateUnit(p, FourCC("n001"), -3349.0, -7274.7, 337.372)
	u = CreateUnit(p, FourCC("n009"), -5189.5, -14546.3, 39.047)
	gg_unit_n00F_0106 = CreateUnit(p, FourCC("n00F"), -4996.1, -11117.3, 82.288)
	u = CreateUnit(p, FourCC("n00H"), -440.0, -6092.2, 160.680)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000509_DropItems)
	u = CreateUnit(p, FourCC("nane"), 1704.8, -20203.6, 305.697)
	u = CreateUnit(p, FourCC("n00C"), -536.2, -15532.9, 235.543)
	u = CreateUnit(p, FourCC("ngst"), 2363.1, -19921.2, 244.587)
	u = CreateUnit(p, FourCC("n008"), 20205.8, 638.6, 293.320)
	UnitAddItemToSlotById(u, FourCC("I013"), 0)
	UnitAddItemToSlotById(u, FourCC("I007"), 1)
	u = CreateUnit(p, FourCC("n00H"), -8941.4, -8466.8, 70.545)
	u = CreateUnit(p, FourCC("n009"), -6428.3, -10169.3, 141.585)
	u = CreateUnit(p, FourCC("ndrd"), -5362.7, -4387.7, 39.640)
	u = CreateUnit(p, FourCC("n007"), -7019.2, -8763.6, 14.425)
	u = CreateUnit(p, FourCC("n009"), -7943.6, -7505.1, 264.440)
	u = CreateUnit(p, FourCC("n007"), -9101.2, -8405.3, 326.701)
	u = CreateUnit(p, FourCC("n001"), -5173.3, -9708.1, 109.702)
	u = CreateUnit(p, FourCC("n001"), -4220.4, -9680.2, 348.772)
	u = CreateUnit(p, FourCC("n001"), -1718.3, -12239.8, 75.566)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n00C"), -1438.1, -15999.0, 303.089)
	u = CreateUnit(p, FourCC("n007"), -2785.2, -16408.7, 80.595)
	u = CreateUnit(p, FourCC("n007"), -3892.9, -15695.3, 105.890)
	u = CreateUnit(p, FourCC("n005"), -2050.4, -12430.2, 57.977)
	SetUnitAcquireRange(u, 200.0)
	u = CreateUnit(p, FourCC("n005"), -3452.5, -11045.8, 128.302)
	u = CreateUnit(p, FourCC("n005"), -5097.6, -9474.3, 288.026)
	u = CreateUnit(p, FourCC("n001"), -3212.1, -11108.5, 352.496)
	u = CreateUnit(p, FourCC("ndrf"), -7927.6, -4911.6, 126.643)
	u = CreateUnit(p, FourCC("n00N"), 2755.7, -6603.3, 323.500)
	IssueImmediateOrder(u, "bloodluston")
	u = CreateUnit(p, FourCC("n005"), -4405.7, -12006.1, 48.100)
	u = CreateUnit(p, FourCC("ndmu"), -10896.9, -11733.5, 303.001)
	u = CreateUnit(p, FourCC("n007"), -6735.8, -8828.2, 219.118)
	u = CreateUnit(p, FourCC("n009"), -4093.9, -15834.2, 96.243)
	u = CreateUnit(p, FourCC("n00C"), -767.2, -15352.3, 139.102)
	u = CreateUnit(p, FourCC("n00G"), -9802.6, -9048.0, 47.660)
	u = CreateUnit(p, FourCC("n5C4"), -7614.9, -1686.6, 319.533)
	u = CreateUnit(p, FourCC("n007"), -8068.5, -9935.5, 142.233)
	u = CreateUnit(p, FourCC("n007"), -6325.8, -9905.7, 275.755)
	u = CreateUnit(p, FourCC("n007"), -6571.8, -11508.4, 294.900)
	u = CreateUnit(p, FourCC("n009"), -6378.6, -11611.0, 200.012)
	u = CreateUnit(p, FourCC("n003"), -6673.9, -15455.0, 275.703)
	u = CreateUnit(p, FourCC("n003"), -6481.2, -15403.3, 246.396)
	u = CreateUnit(p, FourCC("n007"), -7774.8, -7662.1, 193.066)
	u = CreateUnit(p, FourCC("njg1"), 643.5, -3333.3, 328.870)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000554_DropItems)
	u = CreateUnit(p, FourCC("n00C"), -1681.9, -16400.2, 303.089)
	u = CreateUnit(p, FourCC("n00C"), 981.2, -15510.3, 60.482)
	u = CreateUnit(p, FourCC("n00D"), 364.7, -15333.8, 33.893)
	u = CreateUnit(p, FourCC("n001"), -1484.9, -10754.2, 352.496)
	u = CreateUnit(p, FourCC("n00C"), 769.1, -14050.8, 209.867)
	u = CreateUnit(p, FourCC("n00C"), 1554.6, -14805.8, 159.548)
	u = CreateUnit(p, FourCC("n00D"), 597.1, -14144.6, 312.025)
	u = CreateUnit(p, FourCC("n00C"), 359.4, -15163.3, 188.465)
	u = CreateUnit(p, FourCC("n00C"), 869.0, -15728.8, 110.801)
	u = CreateUnit(p, FourCC("n00D"), 1400.4, -16109.9, 122.148)
	u = CreateUnit(p, FourCC("n006"), -6659.5, -15268.4, 139.959)
	u = CreateUnit(p, FourCC("n006"), -9012.4, -12668.6, 146.947)
	u = CreateUnit(p, FourCC("n003"), -9209.1, -12780.9, 10.855)
	u = CreateUnit(p, FourCC("n005"), -1241.9, -10665.4, 128.302)
	u = CreateUnit(p, FourCC("n00D"), 2388.7, -15305.9, 55.782)
	u = CreateUnit(p, FourCC("n00C"), 2301.6, -15036.5, 111.965)
	u = CreateUnit(p, FourCC("n00C"), 2615.4, -15176.7, 325.491)
	u = CreateUnit(p, FourCC("n00C"), 3070.6, -13076.1, 189.355)
	u = CreateUnit(p, FourCC("n00C"), 1751.7, -13396.6, 172.194)
	u = CreateUnit(p, FourCC("n00C"), 1439.8, -14672.9, 218.261)
	u = CreateUnit(p, FourCC("n00C"), 1622.3, -13340.0, 174.205)
	u = CreateUnit(p, FourCC("n00C"), 1425.1, -13454.0, 331.413)
	u = CreateUnit(p, FourCC("n00C"), 2445.0, -13393.0, 338.763)
	u = CreateUnit(p, FourCC("n00D"), 3568.7, -13626.0, 172.275)
	u = CreateUnit(p, FourCC("n00C"), 3427.7, -13467.3, 352.364)
	u = CreateUnit(p, FourCC("n003"), -7740.1, -13137.8, 10.855)
	u = CreateUnit(p, FourCC("n003"), -7822.2, -13347.9, 218.338)
	u = CreateUnit(p, FourCC("n003"), -8914.5, -13894.5, 100.759)
	u = CreateUnit(p, FourCC("n003"), -8686.4, -13984.3, 77.599)
	u = CreateUnit(p, FourCC("n006"), -7613.5, -13325.3, 146.947)
	u = CreateUnit(p, FourCC("n006"), -8909.8, -14087.8, 253.232)
	u = CreateUnit(p, FourCC("n006"), -9875.7, -15229.4, 143.475)
	u = CreateUnit(p, FourCC("n003"), -9629.9, -15122.2, 205.484)
	u = CreateUnit(p, FourCC("n003"), -9747.6, -15439.2, 243.366)
	u = CreateUnit(p, FourCC("n003"), -9119.8, -15652.6, 297.398)
	u = CreateUnit(p, FourCC("n5C5"), -15327.9, 5609.6, 333.292)
	u = CreateUnit(p, FourCC("n006"), -5498.5, -16940.4, 131.547)
	u = CreateUnit(p, FourCC("n003"), -5702.8, -16975.6, 107.616)
	u = CreateUnit(p, FourCC("n003"), -5125.7, -15660.6, 269.129)
	u = CreateUnit(p, FourCC("n003"), -6216.9, -16306.9, 333.885)
	u = CreateUnit(p, FourCC("n00C"), -936.9, -15311.9, 235.543)
	u = CreateUnit(p, FourCC("n00C"), -545.2, -15341.8, 235.543)
	u = CreateUnit(p, FourCC("n009"), -2664.6, -16180.0, 174.073)
	u = CreateUnit(p, FourCC("n009"), -2675.6, -16331.8, 175.424)
	u = CreateUnit(p, FourCC("n009"), -3954.7, -15927.9, 248.595)
	u = CreateUnit(p, FourCC("n009"), -3109.6, -14720.5, 334.181)
	u = CreateUnit(p, FourCC("n009"), -3177.5, -14855.5, 184.158)
	u = CreateUnit(p, FourCC("n009"), -5042.1, -14583.0, 35.547)
	u = CreateUnit(p, FourCC("n009"), -4811.6, -14391.1, 93.980)
	u = CreateUnit(p, FourCC("n00H"), -8074.6, -7626.6, 308.483)
	u = CreateUnit(p, FourCC("n009"), -6621.9, -11778.1, 147.606)
	u = CreateUnit(p, FourCC("n00C"), -64.1, -16381.6, 301.057)
	u = CreateUnit(p, FourCC("n007"), -8945.6, -8248.0, 85.772)
	u = CreateUnit(p, FourCC("n00H"), -6816.2, -8640.9, 202.495)
	u = CreateUnit(p, FourCC("n00H"), -6112.5, -10149.7, 252.491)
	u = CreateUnit(p, FourCC("n00H"), -8015.7, -10091.9, 251.397)
	u = CreateUnit(p, FourCC("n00J"), -18180.2, -2503.9, 244.959)
	u = CreateUnit(p, FourCC("n00J"), -18009.1, -2499.7, 164.141)
	u = CreateUnit(p, FourCC("n00J"), -17666.8, -3061.2, 276.732)
	u = CreateUnit(p, FourCC("n00J"), -17771.2, -3261.8, 147.408)
	u = CreateUnit(p, FourCC("n00J"), -17811.4, -3141.3, 50.176)
	u = CreateUnit(p, FourCC("n00J"), -18659.1, -3356.4, 157.900)
	u = CreateUnit(p, FourCC("n00J"), -18496.7, -3187.5, 11.151)
	u = CreateUnit(p, FourCC("n00J"), -18599.0, -3919.4, 249.408)
	u = CreateUnit(p, FourCC("n00J"), -18856.6, -3927.8, 356.594)
	u = CreateUnit(p, FourCC("n00J"), -18427.6, -4768.9, 94.430)
	u = CreateUnit(p, FourCC("n00J"), -19129.2, -4816.4, 92.090)
	u = CreateUnit(p, FourCC("n00J"), -19291.3, -4265.0, 45.320)
	u = CreateUnit(p, FourCC("n00J"), -19282.6, -4116.0, 92.442)
	u = CreateUnit(p, FourCC("n00J"), -18635.6, -4957.4, 175.765)
	u = CreateUnit(p, FourCC("n00J"), -18909.9, -5473.6, 34.927)
	u = CreateUnit(p, FourCC("n00J"), -14668.1, -1459.0, 194.958)
	u = CreateUnit(p, FourCC("n00J"), -14800.4, -1343.0, 277.380)
	u = CreateUnit(p, FourCC("n00K"), -15255.6, -1950.7, 167.569)
	u = CreateUnit(p, FourCC("n00J"), -16980.2, -2718.0, 177.918)
	u = CreateUnit(p, FourCC("n00J"), -17074.8, -2482.6, 225.358)
	u = CreateUnit(p, FourCC("n00J"), -16227.4, -2508.4, 88.190)
	u = CreateUnit(p, FourCC("n00J"), -16020.6, -2522.5, 356.045)
	u = CreateUnit(p, FourCC("n5C6"), -17504.4, 5583.8, 259.934)
	u = CreateUnit(p, FourCC("n5C1"), -12050.7, 3745.9, 317.545)
	u = CreateUnit(p, FourCC("n5C6"), -13940.7, 4163.1, 118.488)
	u = CreateUnit(p, FourCC("n5C6"), -13812.9, 4361.5, 118.488)
	u = CreateUnit(p, FourCC("n00J"), -13776.8, -1423.8, 54.637)
	u = CreateUnit(p, FourCC("n00J"), -13004.9, -2013.5, 198.210)
	u = CreateUnit(p, FourCC("n00J"), -12783.7, -2005.5, 69.447)
	u = CreateUnit(p, FourCC("n00J"), -12277.9, -2746.1, 298.782)
	u = CreateUnit(p, FourCC("n00J"), -12400.0, -2588.0, 177.204)
	u = CreateUnit(p, FourCC("n00J"), -11316.8, -3425.2, 56.449)
	u = CreateUnit(p, FourCC("n00J"), -11111.9, -3284.8, 256.703)
	u = CreateUnit(p, FourCC("n00J"), -11021.3, -4001.0, 46.177)
	u = CreateUnit(p, FourCC("n00J"), -10833.6, -3919.6, 276.435)
	u = CreateUnit(p, FourCC("n00J"), -10980.8, -3835.6, 313.186)
	u = CreateUnit(p, FourCC("n00J"), -13008.9, -3443.9, 130.379)
	u = CreateUnit(p, FourCC("n00J"), -13131.8, -3298.9, 4.043)
	u = CreateUnit(p, FourCC("n00J"), -13831.8, -3714.7, 100.638)
	u = CreateUnit(p, FourCC("n00J"), -14008.9, -3684.5, 207.516)
	u = CreateUnit(p, FourCC("n00J"), -14042.6, -3480.6, 222.623)
	u = CreateUnit(p, FourCC("n00J"), -14767.0, -3792.3, 352.595)
	u = CreateUnit(p, FourCC("n00J"), -14840.9, -4097.5, 193.728)
	u = CreateUnit(p, FourCC("n00J"), -14953.6, -3910.8, 81.301)
	u = CreateUnit(p, FourCC("n00J"), -14147.7, -4683.6, 121.853)
	u = CreateUnit(p, FourCC("n00J"), -14191.4, -4849.5, 179.083)
	u = CreateUnit(p, FourCC("n00J"), -14493.8, -4724.9, 28.917)
	u = CreateUnit(p, FourCC("n00J"), -15878.5, -4208.3, 96.924)
	u = CreateUnit(p, FourCC("n00J"), -16121.0, -4089.7, 53.582)
	u = CreateUnit(p, FourCC("n00J"), -15749.9, -5742.3, 214.954)
	u = CreateUnit(p, FourCC("n00J"), -16797.2, -6407.4, 76.621)
	u = CreateUnit(p, FourCC("n00J"), -18828.5, -5832.8, 192.267)
	u = CreateUnit(p, FourCC("n00J"), -14986.3, -1926.5, 355.792)
	u = CreateUnit(p, FourCC("n00J"), -15393.5, -1878.8, 145.046)
	u = CreateUnit(p, FourCC("n00K"), -18550.6, -4854.7, 224.776)
	u = CreateUnit(p, FourCC("n00K"), -19026.5, -5355.5, 120.414)
	u = CreateUnit(p, FourCC("n00K"), -19157.8, -4223.2, 150.221)
	u = CreateUnit(p, FourCC("n00K"), -18735.7, -4021.2, 330.226)
	u = CreateUnit(p, FourCC("n00K"), -18704.7, -3131.4, 106.175)
	u = CreateUnit(p, FourCC("n00K"), -18101.7, -2691.0, 3.505)
	u = CreateUnit(p, FourCC("n00K"), -17201.2, -3196.0, 187.487)
	u = CreateUnit(p, FourCC("n00K"), -17178.2, -2602.2, 307.275)
	u = CreateUnit(p, FourCC("n00K"), -16201.4, -2263.9, 5.999)
	u = CreateUnit(p, FourCC("n5C5"), -15245.1, 5875.1, 333.292)
	u = CreateUnit(p, FourCC("n5C1"), -12217.5, 3499.0, 317.545)
	u = CreateUnit(p, FourCC("n00K"), -12718.5, -2163.6, 327.776)
	u = CreateUnit(p, FourCC("n00K"), -12515.4, -2844.8, 226.809)
	u = CreateUnit(p, FourCC("n00K"), -11315.9, -3228.8, 346.475)
	u = CreateUnit(p, FourCC("n00K"), -13864.0, -3529.3, 74.676)
	u = CreateUnit(p, FourCC("n00K"), -14404.8, -4866.6, 185.763)
	u = CreateUnit(p, FourCC("n00K"), -16000.4, -4288.1, 280.457)
	u = CreateUnit(p, FourCC("n00K"), -16565.4, -6303.9, 176.973)
	u = CreateUnit(p, FourCC("n00K"), -16660.4, -6525.4, 165.580)
	u = CreateUnit(p, FourCC("n00K"), -18702.4, -5602.8, 19.666)
	u = CreateUnit(p, FourCC("n00J"), -14852.3, -1540.3, 149.441)
	u = CreateUnit(p, FourCC("n00K"), -14691.8, -1640.4, 278.512)
	u = CreateUnit(p, FourCC("n00K"), -17003.6, -6740.2, 255.550)
	u = CreateUnit(p, FourCC("n00K"), -15675.3, -5875.4, 91.310)
	u = CreateUnit(p, FourCC("n00K"), -15479.2, -5766.8, 130.302)
	u = CreateUnit(p, FourCC("n00J"), -14633.2, -6251.0, 236.894)
	u = CreateUnit(p, FourCC("n00J"), -14493.0, -6499.0, 357.198)
	u = CreateUnit(p, FourCC("n00K"), -14723.3, -6472.8, 68.161)
	u = CreateUnit(p, FourCC("n00K"), -14896.3, -7612.7, 223.754)
	u = CreateUnit(p, FourCC("n00K"), -15004.2, -7475.2, 276.348)
	u = CreateUnit(p, FourCC("n00J"), -14640.7, -7394.1, 161.295)
	u = CreateUnit(p, FourCC("n00J"), -14781.4, -7203.4, 314.471)
	u = CreateUnit(p, FourCC("n00J"), -12810.0, -6324.3, 251.166)
	u = CreateUnit(p, FourCC("n00J"), -12597.1, -6306.5, 317.592)
	u = CreateUnit(p, FourCC("n00K"), -12592.1, -6092.5, 44.232)
	u = CreateUnit(p, FourCC("n00K"), -12777.4, -6155.7, 189.190)
	u = CreateUnit(p, FourCC("n001"), -1189.9, -10886.4, 58.328)
	u = CreateUnit(p, FourCC("n007"), -2914.1, -14588.3, 197.840)
	u = CreateUnit(p, FourCC("ndrf"), -7632.2, -4692.5, 281.204)
	u = CreateUnit(p, FourCC("ndmu"), -12194.4, -9658.9, 61.987)
	u = CreateUnit(p, FourCC("ndrs"), -6213.8, -5836.9, 48.308)
	u = CreateUnit(p, FourCC("ndrf"), -6164.7, -4677.7, 124.578)
	u = CreateUnit(p, FourCC("n00C"), 1537.9, -15933.7, 139.102)
	u = CreateUnit(p, FourCC("n00C"), -929.5, -15413.4, 106.790)
	u = CreateUnit(p, FourCC("n00C"), 487.8, -16714.3, 81.455)
	u = CreateUnit(p, FourCC("njgb"), 4708.7, 88.7, 237.593)
	t = CreateTrigger()
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
	TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
	TriggerAddAction(t, Unit000499_DropItems)
	u = CreateUnit(p, FourCC("n00C"), -128.8, -16850.4, 303.089)
	u = CreateUnit(p, FourCC("n00C"), -425.4, -16749.7, 152.297)
	u = CreateUnit(p, FourCC("ndmu"), -11889.9, -10771.4, 309.538)
	u = CreateUnit(p, FourCC("ndmu"), -11995.2, -8793.2, 118.601)
	u = CreateUnit(p, FourCC("n00J"), -13369.6, -1717.0, 145.090)
	u = CreateUnit(p, FourCC("ndrs"), -9154.3, -5423.7, 48.308)
	u = CreateUnit(p, FourCC("ndrf"), -6357.7, -5691.5, 324.162)
	u = CreateUnit(p, FourCC("ndrf"), -6037.4, -5663.3, 206.681)
	u = CreateUnit(p, FourCC("njg1"), 954.7, -3679.1, 283.588)
	u = CreateUnit(p, FourCC("njg1"), 2515.3, -3437.3, 139.706)
	u = CreateUnit(p, FourCC("njg1"), 3095.7, -3685.2, 27.038)
	u = CreateUnit(p, FourCC("njg1"), 2933.1, -3294.7, 51.187)
	u = CreateUnit(p, FourCC("njg1"), 3746.3, -2134.6, 104.417)
	u = CreateUnit(p, FourCC("njg1"), 3966.3, -2290.9, 341.817)
	u = CreateUnit(p, FourCC("njg1"), 3631.2, -2447.7, 337.741)
	u = CreateUnit(p, FourCC("ndrw"), -9026.0, -5304.1, 291.641)
	u = CreateUnit(p, FourCC("ndrw"), -8847.2, -5401.1, 240.839)
	u = CreateUnit(p, FourCC("ndrw"), -7938.3, -4703.0, 36.289)
	u = CreateUnit(p, FourCC("ndqp"), -13374.8, -10997.4, 1.090)
	u = CreateUnit(p, FourCC("nfov"), -18042.2, -15799.0, 15.730)
	u = CreateUnit(p, FourCC("nsw3"), -17870.8, -12911.3, 23.250)
	u = CreateUnit(p, FourCC("n00J"), -10907.2, -5021.9, 192.673)
	u = CreateUnit(p, FourCC("ndrw"), -6326.6, -4616.7, 292.696)
	u = CreateUnit(p, FourCC("ndrw"), -6082.2, -4968.7, 224.809)
	u = CreateUnit(p, FourCC("n006"), -7664.6, -15666.6, 139.959)
	u = CreateUnit(p, FourCC("n000"), -14333.7, -3970.0, 205.705)
	u = CreateUnit(p, FourCC("n00C"), -189.9, -16706.5, 49.594)
	u = CreateUnit(p, FourCC("n003"), -7414.9, -15648.6, 261.285)
	u = CreateUnit(p, FourCC("n003"), -7422.1, -15804.8, 313.054)
	u = CreateUnit(p, FourCC("n00E"), 22610.6, 2090.6, 332.632)
	u = CreateUnit(p, FourCC("n00C"), -1087.6, -15487.8, 235.543)
	u = CreateUnit(p, FourCC("n00D"), -502.2, -17049.6, 64.536)
	u = CreateUnit(p, FourCC("n00D"), -1615.3, -16158.4, 42.736)
	u = CreateUnit(p, FourCC("n5C4"), -7701.9, -1836.6, 344.412)
	u = CreateUnit(p, FourCC("ndmu"), -10874.2, -11882.4, 357.319)
	u = CreateUnit(p, FourCC("n00K"), -10940.0, -6360.7, 69.842)
	u = CreateUnit(p, FourCC("ndmu"), -16574.1, -13885.2, 24.951)
	u = CreateUnit(p, FourCC("ndmu"), -16699.9, -13772.9, 334.104)
	u = CreateUnit(p, FourCC("ngh2"), -11900.0, -8566.9, 184.213)
	SetUnitState(u, UNIT_STATE_MANA, 400)
	u = CreateUnit(p, FourCC("ngh2"), -12183.4, -8659.5, 57.658)
	SetUnitState(u, UNIT_STATE_MANA, 400)
	u = CreateUnit(p, FourCC("ndmu"), -11604.5, -10893.4, 129.950)
	u = CreateUnit(p, FourCC("ndmu"), -12096.8, -9973.8, 345.805)
	u = CreateUnit(p, FourCC("ngh2"), -11970.5, -10913.0, 132.785)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -11756.1, -10875.5, 169.510)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -11914.8, -9841.2, 241.553)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -10768.2, -11835.4, 207.560)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -11863.0, -13447.9, 278.874)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -12026.0, -13324.3, 276.589)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -13713.6, -13054.9, 290.751)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -13669.5, -13308.7, 300.057)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -14022.4, -13091.6, 348.530)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -15191.9, -12640.6, 285.203)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -15160.5, -12371.7, 116.063)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16975.8, -12179.1, 351.474)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -17072.0, -12009.8, 104.055)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16708.5, -13594.5, 92.244)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("ngh2"), -16539.5, -13676.4, 28.291)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n00J"), -10658.9, -6231.1, 289.971)
	u = CreateUnit(p, FourCC("n00J"), -10840.8, -6195.9, 192.673)
	u = CreateUnit(p, FourCC("n00K"), -10754.3, -5128.6, 69.842)
	u = CreateUnit(p, FourCC("n00J"), -10679.7, -4997.2, 289.971)
	u = CreateUnit(p, FourCC("ndmu"), -12075.3, -13448.3, 61.602)
	u = CreateUnit(p, FourCC("ndmu"), -11738.8, -13264.7, 131.444)
	u = CreateUnit(p, FourCC("ndmu"), -13863.8, -13326.4, 34.872)
	u = CreateUnit(p, FourCC("ndmu"), -13645.5, -13155.7, 300.134)
	u = CreateUnit(p, FourCC("ndmu"), -14943.6, -12576.8, 176.863)
	u = CreateUnit(p, FourCC("ndmu"), -17224.8, -12176.2, 338.005)
	u = CreateUnit(p, FourCC("ndmu"), -16896.6, -11977.2, 283.961)
	u = CreateUnit(p, FourCC("n019"), -12191.0, -14695.3, 327.117)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -12396.6, -14774.9, 347.464)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -16729.1, -14899.9, 143.453)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -16374.5, -14990.5, 130.522)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -13974.9, -15665.1, 151.352)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -14406.7, -15465.5, 339.840)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n5C1"), -13715.8, 4112.2, 317.545)
	u = CreateUnit(p, FourCC("n5C1"), -13561.7, 4259.2, 317.545)
	u = CreateUnit(p, FourCC("n019"), -15557.0, -15917.9, 113.283)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -15706.5, -15747.1, 143.815)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n019"), -16012.0, -15930.8, 207.329)
	SetUnitState(u, UNIT_STATE_MANA, 0)
	u = CreateUnit(p, FourCC("n01A"), -12260.5, -14863.9, 21.633)
	u = CreateUnit(p, FourCC("ndrd"), -8997.4, -5153.4, 328.941)
	u = CreateUnit(p, FourCC("n00K"), -13668.7, -1606.0, 51.242)
	u = CreateUnit(p, FourCC("n01A"), -14155.4, -15485.2, 148.342)
	u = CreateUnit(p, FourCC("n01A"), -14209.5, -15682.3, 45.232)
	u = CreateUnit(p, FourCC("n01A"), -15736.1, -16016.0, 67.063)
	u = CreateUnit(p, FourCC("n01A"), -16627.4, -15108.4, 103.626)
	u = CreateUnit(p, FourCC("n01A"), -16515.6, -14904.6, 99.506)
	u = CreateUnit(p, FourCC("n5C4"), -9477.5, -1834.6, 59.485)
	u = CreateUnit(p, FourCC("n5C4"), -9556.9, -378.9, 344.412)
	u = CreateUnit(p, FourCC("n5C4"), -9563.6, -566.3, 344.412)
	u = CreateUnit(p, FourCC("n5C4"), -9371.6, -588.6, 344.412)
	u = CreateUnit(p, FourCC("n5C7"), -12160.1, 1655.0, 327.444)
	u = CreateUnit(p, FourCC("n5C7"), -12281.0, 1342.9, 342.298)
	u = CreateUnit(p, FourCC("n5C6"), -8362.1, -3109.3, 118.488)
	u = CreateUnit(p, FourCC("n5C6"), -8475.1, -3253.3, 118.488)
	u = CreateUnit(p, FourCC("n5C5"), -9269.4, -2167.8, 90.210)
	u = CreateUnit(p, FourCC("n5C7"), -15085.6, 5598.0, 327.444)
	u = CreateUnit(p, FourCC("n5C7"), -17381.7, 5342.8, 327.444)
	u = CreateUnit(p, FourCC("n5C5"), -9397.1, -2216.1, 80.269)
	u = CreateUnit(p, FourCC("n5C4"), -9442.1, -2087.3, 74.194)
	u = CreateUnit(p, FourCC("n5C4"), -8588.9, -3130.3, 136.550)
	u = CreateUnit(p, FourCC("n5C4"), -8750.3, -3194.3, 122.848)
	u = CreateUnit(p, FourCC("n5C4"), -9263.9, -1925.1, 91.042)
	u = CreateUnit(p, FourCC("n5C5"), -9713.9, -455.5, 333.292)
	u = CreateUnit(p, FourCC("n5G0"), -15108.7, 2383.4, 341.174)
	u = CreateUnit(p, FourCC("n5C5"), -12345.7, 3489.9, 333.292)
	u = CreateUnit(p, FourCC("n5C5"), -12252.0, 3774.4, 333.292)
	u = CreateUnit(p, FourCC("n5C6"), -17597.3, 5430.2, 259.934)
	u = CreateUnit(p, FourCC("n5C5"), -7784.9, -1673.0, 333.292)
end

function CreateNeutralPassiveBuildings()
	local p = Player(PLAYER_NEUTRAL_PASSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("n00T"), -3904.0, -4096.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(11))
	u = CreateUnit(p, FourCC("n016"), -9408.0, -3968.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(11))
	u = CreateUnit(p, FourCC("nbsm"), 23552.0, -11840.0, 270.000)
	u = CreateUnit(p, FourCC("ngob"), 19648.0, -5888.0, 270.000)
	u = CreateUnit(p, FourCC("nfgo"), 19840.0, -11200.0, 270.000)
	u = CreateUnit(p, FourCC("nshr"), 22272.0, -5504.0, 270.000)
end

function CreateNeutralPassive()
	local p = Player(PLAYER_NEUTRAL_PASSIVE)
	local u = nil
	local unitID = 0
	local t = nil
	local life = 0.0
	u = CreateUnit(p, FourCC("U000"), 12602.0, 21680.5, 273.210)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 12312)
	SetUnitColor(u, ConvertPlayerColor(12))
	u = CreateUnit(p, FourCC("h2M8"), -6636.9, -1860.1, 308.331)
	u = CreateUnit(p, FourCC("h2M5"), -638.7, -13881.5, 29.135)
	gg_unit_h02J_0759 = CreateUnit(p, FourCC("h02J"), 10685.0, 28402.2, 261.197)
	SetUnitColor(gg_unit_h02J_0759, ConvertPlayerColor(0))
	gg_unit_h02J_0753 = CreateUnit(p, FourCC("h02J"), 13149.1, 28186.9, 183.475)
	SetUnitColor(gg_unit_h02J_0753, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h2MB"), -4018.3, -63.6, 270.000)
	gg_unit_h009_0164 = CreateUnit(p, FourCC("h009"), 21441.7, -365.4, 258.397)
	u = CreateUnit(p, FourCC("nvdl"), 11936.6, 21533.4, 254.842)
	u = CreateUnit(p, FourCC("nvdg"), 11923.9, 21339.5, 247.838)
	u = CreateUnit(p, FourCC("nvde"), 17662.1, -1086.3, 29.060)
	gg_unit_h02J_0272 = CreateUnit(p, FourCC("h02J"), 19386.9, 28208.3, 224.864)
	SetUnitColor(gg_unit_h02J_0272, ConvertPlayerColor(0))
	gg_unit_h02J_0254 = CreateUnit(p, FourCC("h02J"), 21522.5, 28178.0, 191.909)
	SetUnitColor(gg_unit_h02J_0254, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h008"), -11160.3, 752.3, 167.610)
	WaygateActivate(u, false)
	u = CreateUnit(p, FourCC("h008"), -16868.4, 3812.8, 116.910)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_DW_tp6_out), GetRectCenterY(gg_rct_DW_tp6_out))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -10690.5, 3365.4, 195.080)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_DW_tp3out), GetRectCenterY(gg_rct_DW_tp3out))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h01R"), 3922.7, -12433.2, 239.290)
	gg_unit_h02J_0161 = CreateUnit(p, FourCC("h02J"), 23680.3, 28378.5, 221.529)
	SetUnitColor(gg_unit_h02J_0161, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("nmed"), -3600.7, -13085.0, 285.260)
	SetUnitState(u, UNIT_STATE_MANA, 35)
	gg_unit_h02J_0462 = CreateUnit(p, FourCC("h02J"), 17304.3, 28387.9, 181.236)
	SetUnitColor(gg_unit_h02J_0462, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("h2MA"), -9893.4, -7108.1, 338.599)
	u = CreateUnit(p, FourCC("nrac"), 1232.3, -5979.6, 62.657)
	u = CreateUnit(p, FourCC("H023"), 11845.7, 21606.3, 265.845)
	SetHeroLevel(u, 10, false)
	SetUnitState(u, UNIT_STATE_MANA, 12312)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("Efur"), 19483.5, -8105.2, 88.406)
	u = CreateUnit(p, FourCC("nbdw"), 19661.1, -6326.2, 94.379)
	u = CreateUnit(p, FourCC("nbds"), 19365.2, -5603.2, 314.566)
	u = CreateUnit(p, FourCC("nbdo"), 20054.6, -5676.2, 206.976)
	u = CreateUnit(p, FourCC("ushd"), 11733.6, 21414.7, 281.025)
	u = CreateUnit(p, FourCC("ushd"), 11732.5, 21491.9, 279.287)
	u = CreateUnit(p, FourCC("ucs3"), 11041.9, 21284.3, 269.335)
	u = CreateUnit(p, FourCC("uloc"), 10997.9, 21303.6, 276.931)
	u = CreateUnit(p, FourCC("uloc"), 10842.4, 21288.8, 301.664)
	u = CreateUnit(p, FourCC("uloc"), 10935.9, 21254.8, 289.843)
	u = CreateUnit(p, FourCC("uske"), 12705.1, 21388.4, 274.771)
	u = CreateUnit(p, FourCC("ucs1"), 11139.7, 21378.1, 255.997)
	u = CreateUnit(p, FourCC("ucs1"), 11078.0, 21352.8, 264.050)
	u = CreateUnit(p, FourCC("ugar"), 10923.8, 21274.0, 290.702)
	u = CreateUnit(p, FourCC("uswb"), 12529.0, 21512.1, 270.331)
	u = CreateUnit(p, FourCC("n00V"), -7808.0, 0.0, 270.000)
	SetUnitColor(u, ConvertPlayerColor(8))
	u = CreateUnit(p, FourCC("uabc"), 11059.2, 21518.7, 267.816)
	gg_unit_h02J_0750 = CreateUnit(p, FourCC("h02J"), 14561.4, 28333.6, 304.542)
	SetUnitColor(gg_unit_h02J_0750, ConvertPlayerColor(0))
	u = CreateUnit(p, FourCC("uban"), 12517.0, 21373.7, 273.354)
	u = CreateUnit(p, FourCC("h008"), -9754.3, 2184.1, 294.520)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_DW_tp4out), GetRectCenterY(gg_rct_DW_tp4out))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("h008"), -6602.8, -3393.3, 217.110)
	WaygateSetDestination(u, GetRectCenterX(gg_rct_DW_tp2_out), GetRectCenterY(gg_rct_DW_tp2_out))
	WaygateActivate(u, true)
	u = CreateUnit(p, FourCC("uskm"), 12705.9, 21527.9, 249.000)
	u = CreateUnit(p, FourCC("h2M2"), -6457.8, -18037.3, 31.302)
	u = CreateUnit(p, FourCC("npn4"), 20972.1, -6125.5, 19.655)
	u = CreateUnit(p, FourCC("npn6"), 21377.0, -6207.5, 140.717)
	u = CreateUnit(p, FourCC("npn5"), 21180.8, -5798.8, 270.770)
	u = CreateUnit(p, FourCC("nlur"), 21178.9, -6056.5, 51.864)
	u = CreateUnit(p, FourCC("nfgt"), 19571.9, -11087.0, 336.182)
	u = CreateUnit(p, FourCC("nfgt"), 20072.8, -11152.3, 191.467)
	u = CreateUnit(p, FourCC("nfgt"), 20061.9, -11383.7, 141.707)
	u = CreateUnit(p, FourCC("nfgt"), 19615.1, -11351.0, 34.747)
	u = CreateUnit(p, FourCC("nfgt"), 19840.2, -11475.2, 91.940)
	u = CreateUnit(p, FourCC("nfgt"), 19839.2, -10988.3, 267.774)
	u = CreateUnit(p, FourCC("nlv2"), 20872.5, -6253.5, 33.167)
	u = CreateUnit(p, FourCC("nlv1"), 20994.1, -5987.8, 341.935)
	u = CreateUnit(p, FourCC("nlv3"), 20833.8, -6042.9, 358.879)
	u = CreateUnit(p, FourCC("ntor"), 21135.9, -5592.1, 89.596)
	u = CreateUnit(p, FourCC("ngst"), 21508.0, -6099.1, 171.334)
	u = CreateUnit(p, FourCC("ngrk"), 21274.6, -6309.9, 109.161)
	u = CreateUnit(p, FourCC("nfa2"), 22529.9, -10296.0, 183.312)
	u = CreateUnit(p, FourCC("nfa1"), 22817.6, -10581.0, 86.905)
	u = CreateUnit(p, FourCC("nfac"), 22468.9, -10631.4, 145.628)
	u = CreateUnit(p, FourCC("ncg3"), 22812.8, -10320.1, 69.590)
	u = CreateUnit(p, FourCC("ncg3"), 22968.9, -10390.5, 227.567)
	u = CreateUnit(p, FourCC("ncg3"), 22988.8, -10723.1, 129.159)
	u = CreateUnit(p, FourCC("ncg3"), 22654.4, -10690.7, 237.927)
	u = CreateUnit(p, FourCC("ncg3"), 22533.1, -10933.4, 274.568)
	u = CreateUnit(p, FourCC("ncg3"), 22278.8, -10591.9, 348.728)
	u = CreateUnit(p, FourCC("ncg3"), 22319.9, -10409.7, 279.402)
	u = CreateUnit(p, FourCC("ncg3"), 22147.8, -10416.1, 276.370)
	u = CreateUnit(p, FourCC("ncg3"), 22382.0, -10796.0, 189.223)
	u = CreateUnit(p, FourCC("ncg3"), 22480.6, -10057.0, 273.293)
	u = CreateUnit(p, FourCC("ngir"), 22626.5, -10483.2, 281.765)
	u = CreateUnit(p, FourCC("Nngs"), 23169.5, -7561.0, 270.022)
	u = CreateUnit(p, FourCC("nmmu"), 23366.0, -7351.5, 218.530)
	u = CreateUnit(p, FourCC("nmfs"), 22960.8, -7369.2, 313.636)
	u = CreateUnit(p, FourCC("nmrm"), 23366.9, -7752.5, 134.559)
	u = CreateUnit(p, FourCC("nmrr"), 22983.3, -7761.4, 53.846)
	u = CreateUnit(p, FourCC("nhdc"), 23676.9, -11722.2, 229.870)
	u = CreateUnit(p, FourCC("nhdc"), 23433.5, -11739.8, 322.103)
	u = CreateUnit(p, FourCC("nhdc"), 23479.0, -11982.4, 55.600)
	u = CreateUnit(p, FourCC("nhdc"), 23704.4, -11969.0, 137.511)
	u = CreateUnit(p, FourCC("nhhr"), 23830.3, -11839.4, 181.728)
	u = CreateUnit(p, FourCC("nhhr"), 23308.5, -11863.3, 3.485)
	u = CreateUnit(p, FourCC("nhhr"), 23556.0, -11584.5, 273.390)
	u = CreateUnit(p, FourCC("nhhr"), 23584.4, -12137.2, 92.547)
	u = CreateUnit(p, FourCC("ndtw"), 21238.0, -9230.7, 41.591)
	u = CreateUnit(p, FourCC("ndth"), 21239.6, -9548.4, 313.724)
	u = CreateUnit(p, FourCC("nfsh"), 20853.0, -9571.7, 235.345)
	u = CreateUnit(p, FourCC("nftk"), 20837.6, -9247.2, 134.515)
	u = CreateUnit(p, FourCC("ners"), 23503.8, -6259.7, 279.115)
	u = CreateUnit(p, FourCC("nfgb"), 23777.1, -9125.0, 237.152)
	u = CreateUnit(p, FourCC("nfel"), 22653.8, -9030.4, 288.675)
	u = CreateUnit(p, FourCC("ndqt"), 23509.7, -8949.7, 262.716)
	u = CreateUnit(p, FourCC("nbal"), 23216.6, -8935.8, 264.443)
	u = CreateUnit(p, FourCC("nitw"), 21031.8, -9112.3, 87.080)
	u = CreateUnit(p, FourCC("nitp"), 21055.1, -9671.4, 286.879)
	u = CreateUnit(p, FourCC("ninf"), 19867.6, -7794.9, 93.376)
	u = CreateUnit(p, FourCC("Oshd"), 20220.2, -8102.6, 92.440)
	u = CreateUnit(p, FourCC("osp2"), 20263.3, -7761.6, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20213.9, -7755.6, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20165.6, -7748.0, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20258.6, -7816.5, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20207.7, -7812.2, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20154.7, -7804.8, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20256.9, -7865.3, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20206.0, -7858.2, 90.000)
	u = CreateUnit(p, FourCC("osp2"), 20147.5, -7859.6, 90.000)
	u = CreateUnit(p, FourCC("Ogld"), 19853.6, -8085.4, 85.582)
	u = CreateUnit(p, FourCC("Naka"), 18914.3, -6904.9, 296.780)
	SetUnitState(u, UNIT_STATE_MANA, 95)
	u = CreateUnit(p, FourCC("efon"), 19577.2, -7693.1, 77.329)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19512.2, -7652.9, 52.229)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19332.2, -7723.9, 38.397)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19527.4, -7813.6, 73.856)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19419.3, -7666.1, 40.021)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("efon"), 19442.0, -7839.3, 60.086)
	SetUnitColor(u, ConvertPlayerColor(10))
	u = CreateUnit(p, FourCC("nbal"), 22543.7, -6267.6, 268.963)
	u = CreateUnit(p, FourCC("nsts"), 23329.7, -6268.2, 265.432)
	u = CreateUnit(p, FourCC("nerw"), 22916.4, -8937.4, 293.963)
	u = CreateUnit(p, FourCC("Nbbc"), 23131.1, -6267.7, 266.657)
	u = CreateUnit(p, FourCC("ndrs"), 22954.6, -6283.6, 278.439)
	u = CreateUnit(p, FourCC("Eevi"), 22788.2, -6278.6, 260.637)
	u = CreateUnit(p, FourCC("h2M9"), -20020.1, -5834.9, 292.434)
	u = CreateUnit(p, FourCC("h2M1"), -20208.1, -6135.4, 353.680)
	u = CreateUnit(p, FourCC("h2M7"), -13616.6, -18795.0, 162.664)
	u = CreateUnit(p, FourCC("h2ME"), -571.0, -14270.3, 67.936)
end

function CreatePlayerBuildings()
	CreateBuildingsForPlayer0()
	CreateBuildingsForPlayer1()
	CreateBuildingsForPlayer2()
	CreateBuildingsForPlayer3()
	CreateBuildingsForPlayer4()
	CreateBuildingsForPlayer5()
	CreateBuildingsForPlayer6()
	CreateBuildingsForPlayer8()
end

function CreatePlayerUnits()
	CreateUnitsForPlayer8()
end

function CreateAllUnits()
	CreateNeutralHostileBuildings()
	CreateNeutralPassiveBuildings()
	CreatePlayerBuildings()
	CreateNeutralHostile()
	CreateNeutralPassive()
	CreatePlayerUnits()
end
-- Generated by tools/gen_placed.py from map/war3map.w3r: edit the map in World Editor, not this file.
function CreateRegions()
	local we = nil
	gg_rct________________029 = Rect(2272.0, 4640.0, 2368.0, 4736.0)
	gg_rct_HeroSpawn1stVillage = Rect(160.0, -9664.0, 352.0, -9504.0)
	gg_rct_PickElf = Rect(28416.0, 28480.0, 28512.0, 28576.0)
	gg_rct_PickHightElf = Rect(28576.0, 28384.0, 28672.0, 28480.0)
	gg_rct_PickHuman = Rect(28096.0, 28384.0, 28192.0, 28480.0)
	gg_rct_PickOrc = Rect(28256.0, 28480.0, 28352.0, 28576.0)
	gg_rct_PlayMap = Rect(-30368.0, -30112.0, 16832.0, 20160.0)
	gg_rct_RainInForest1 = Rect(-10240.0, -16352.0, 4320.0, -4544.0)
	gg_rct_RainInForest2 = Rect(-10016.0, -18368.0, 832.0, -16320.0)
	gg_rct_WispSpawn = Rect(28288.0, 28128.0, 28480.0, 28256.0)
	gg_rct_DruEffect = Rect(1088.0, -64.0, 1568.0, 480.0)
	gg_rct_5lvlinst_enter = Rect(2400.0, -6368.0, 2944.0, -6048.0)
	gg_rct_Sovuh1 = Rect(20992.0, -448.0, 21120.0, -320.0)
	gg_rct_Sovuh2 = Rect(19712.0, 160.0, 19840.0, 288.0)
	gg_rct_SovuhIn = Rect(21472.0, -1056.0, 21696.0, -896.0)
	gg_rct_SovuhEnter = Rect(-6720.0, -13632.0, -6464.0, -13344.0)
	gg_rct_SovuhLeave = Rect(19488.0, 192.0, 19584.0, 288.0)
	gg_rct________________046 = Rect(18912.0, -256.0, 19008.0, -160.0)
	gg_rct________________047 = Rect(18880.0, -448.0, 18944.0, -384.0)
	gg_rct________________048 = Rect(18688.0, -544.0, 18784.0, -448.0)
	gg_rct________________049 = Rect(18528.0, -448.0, 18624.0, -352.0)
	gg_rct________________050 = Rect(18496.0, -224.0, 18592.0, -160.0)
	gg_rct________________051 = Rect(18624.0, -96.0, 18720.0, 0.0)
	gg_rct________________052 = Rect(18816.0, -96.0, 18912.0, 0.0)
	gg_rct________________053 = Rect(18720.0, -288.0, 18784.0, -224.0)
	gg_rct________________091 = Rect(20480.0, 320.0, 20576.0, 416.0)
	gg_rct________________092 = Rect(20640.0, -32.0, 20736.0, 32.0)
	gg_rct________________093 = Rect(20416.0, -224.0, 20480.0, -192.0)
	gg_rct________________094 = Rect(20096.0, -96.0, 20160.0, -32.0)
	gg_rct________________095 = Rect(20096.0, 320.0, 20160.0, 352.0)
	gg_rct________________096 = Rect(20352.0, 64.0, 20416.0, 128.0)
	gg_rct________________097 = Rect(20800.0, -224.0, 20928.0, -96.0)
	gg_rct________________100 = Rect(-1408.0, 1376.0, -1216.0, 1568.0)
	gg_rct________________102 = Rect(-192.0, -1856.0, -32.0, -1696.0)
	gg_rct________________103 = Rect(544.0, 4576.0, 704.0, 4736.0)
	gg_rct________________104 = Rect(-1856.0, 1312.0, -1664.0, 1504.0)
	gg_rct________________105 = Rect(672.0, 352.0, 896.0, 544.0)
	gg_rct________________106 = Rect(-2080.0, 4288.0, -1920.0, 4448.0)
	gg_rct________________107 = Rect(3776.0, -12576.0, 3904.0, -12416.0)
	gg_rct________________108 = Rect(-8832.0, -10464.0, -8608.0, -10272.0)
	gg_rct________________109 = Rect(-1024.0, 4928.0, -864.0, 5088.0)
	gg_rct________________111 = Rect(-1696.0, -6720.0, -1504.0, -6528.0)
	gg_rct________________110 = Rect(-29056.0, 27840.0, -28800.0, 28096.0)
	gg_rct________________113 = Rect(3648.0, -6752.0, 3808.0, -6592.0)
	gg_rct________________114 = Rect(19488.0, 192.0, 19584.0, 288.0)
	gg_rct_Amatista_spawnEgg2 = Rect(23296.0, 1664.0, 23392.0, 1760.0)
	gg_rct_Amatista_spawnEgg3 = Rect(22432.0, 1824.0, 22528.0, 1920.0)
	gg_rct_Amatista_spawnEgg1 = Rect(23296.0, 2112.0, 23392.0, 2208.0)
	gg_rct_Amatista_spawnEgg4 = Rect(22464.0, 2304.0, 22560.0, 2400.0)
	gg_rct_Amatista_center = Rect(22880.0, 1952.0, 23008.0, 2080.0)
	gg_rct_AmatistaEntrase = Rect(23680.0, 1696.0, 23808.0, 1824.0)
	gg_rct_AmatistaEnter = Rect(-768.0, -15296.0, -480.0, -15104.0)
	gg_rct_AmatistaArea = Rect(21568.0, 992.0, 24384.0, 3136.0)
	gg_rct_Eidirsgul = Rect(-1472.0, -9024.0, -1344.0, -8896.0)
	gg_rct_SovuhResp = Rect(20192.0, 608.0, 20224.0, 640.0)
	gg_rct________________064 = Rect(22560.0, 2048.0, 22624.0, 2112.0)
	gg_rct_SovuhArea = Rect(19616.0, -448.0, 21120.0, 1216.0)
	gg_rct_TeleportT1 = Rect(-1280.0, -7392.0, -1088.0, -7296.0)
	gg_rct_TeleportT1t2 = Rect(-5152.0, -13376.0, -4928.0, -13184.0)
	gg_rct_TeleportT1t1 = Rect(-2144.0, -11456.0, -1888.0, -11232.0)
	gg_rct_TeleportT1t3 = Rect(2240.0, -14144.0, 2464.0, -13888.0)
	gg_rct_TeleportT1t4 = Rect(-8576.0, -16608.0, -8384.0, -16288.0)
	gg_rct_TeleportT1T2 = Rect(-352.0, 2880.0, -128.0, 3008.0)
	gg_rct_TeleportT2 = Rect(-832.0, 4352.0, -608.0, 4448.0)
	gg_rct_TeleportT2T1 = Rect(-992.0, -8448.0, -800.0, -8256.0)
	gg_rct_Rect_007 = Rect(-448.0, -640.0, -32.0, -288.0)
	gg_rct_LoadingAreaRed = Rect(23168.0, 28160.0, 23360.0, 28352.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet = Rect(23424.0, 28160.0, 23616.0, 28352.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010 = Rect(23264.0, 28608.0, 23584.0, 28704.0)
	we = AddWeatherEffect(gg_rct_Rect_010, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy = Rect(20992.0, 28192.0, 21184.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy = Rect(21248.0, 28192.0, 21440.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy = Rect(21088.0, 28640.0, 21408.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_2 = Rect(18816.0, 28192.0, 19008.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_2, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_2 = Rect(19072.0, 28192.0, 19264.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_2, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_2 = Rect(18912.0, 28640.0, 19232.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_2, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_3 = Rect(16768.0, 28192.0, 16960.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_3, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_3 = Rect(17024.0, 28192.0, 17216.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_3, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_3 = Rect(16864.0, 28640.0, 17184.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_3, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_4 = Rect(14592.0, 28192.0, 14784.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_4, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_4 = Rect(14848.0, 28192.0, 15040.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_4, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_4 = Rect(14688.0, 28640.0, 15008.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_4, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_5 = Rect(12544.0, 28192.0, 12736.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_5, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_5 = Rect(12800.0, 28192.0, 12992.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_5, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_5 = Rect(12640.0, 28640.0, 12960.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_5, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRed_Copy_6 = Rect(10240.0, 28192.0, 10432.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_6, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_LoadingAreaRedPet_Copy_6 = Rect(10496.0, 28192.0, 10688.0, 28384.0)
	we = AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_6, FourCC("RAhr"))
	EnableWeatherEffect(we, true)
	gg_rct_Rect_010_Copy_6 = Rect(10336.0, 28640.0, 10656.0, 28736.0)
	we = AddWeatherEffect(gg_rct_Rect_010_Copy_6, FourCC("LRma"))
	EnableWeatherEffect(we, true)
	gg_rct________________098 = Rect(27360.0, -20800.0, 27968.0, -20256.0)
	gg_rct_Rect_013 = Rect(28704.0, -20512.0, 28896.0, -20320.0)
	gg_rct_Rect_020 = Rect(-2176.0, -13824.0, -2048.0, -13696.0)
	gg_rct_Rect_039 = Rect(-9856.0, -9152.0, -9728.0, -9024.0)
	gg_rct_Rect_040 = Rect(2624.0, -6592.0, 2816.0, -6464.0)
	gg_rct_TP_bandits = Rect(-17312.0, -5248.0, -17088.0, -5024.0)
	gg_rct_Rect_057 = Rect(2336.0, -9920.0, 2464.0, -9792.0)
	gg_rct_Rect_058 = Rect(-2496.0, -16320.0, -2368.0, -16192.0)
	gg_rct_Rect_059 = Rect(22144.0, 16576.0, 22304.0, 16704.0)
	gg_rct_Rect_060 = Rect(22208.0, 18976.0, 22368.0, 19136.0)
	gg_rct_Rect_061 = Rect(22016.0, 18752.0, 22176.0, 18912.0)
	gg_rct_Rect_062 = Rect(22176.0, 16384.0, 22336.0, 16544.0)
	gg_rct_Rect_063 = Rect(2496.0, -9952.0, 2688.0, -9760.0)
	gg_rct_Rect_074 = Rect(-2688.0, -16352.0, -2528.0, -16160.0)
	gg_rct_TP_iceHills = Rect(-19552.0, -10176.0, -19360.0, -10016.0)
	gg_rct_Rect_076 = Rect(-21792.0, -20320.0, -10336.0, -7520.0)
	we = AddWeatherEffect(gg_rct_Rect_076, FourCC("SNls"))
	EnableWeatherEffect(we, true)
	gg_rct_DW_tp2_in = Rect(-8192.0, 1184.0, -7776.0, 1344.0)
	gg_rct_DW_tp1_in = Rect(-6784.0, -3488.0, -6400.0, -3232.0)
	gg_rct_DW_tp3_in = Rect(-9920.0, 2080.0, -9568.0, 2304.0)
	gg_rct_DW_tp4_in = Rect(-10848.0, 3200.0, -10464.0, 3520.0)
	gg_rct_DW_tp6_out = Rect(-11456.0, 768.0, -11200.0, 1056.0)
	gg_rct_DW_tp5_in = Rect(-17024.0, 3744.0, -16704.0, 3968.0)
	gg_rct_Rect_083 = Rect(-18944.0, -9472.0, -18816.0, -9344.0)
	gg_rct_CosparHome = Rect(-14400.0, -4032.0, -14272.0, -3904.0)
	gg_rct_AskaraHome = Rect(-13440.0, -11072.0, -13312.0, -10944.0)
	gg_rct_CronkHome = Rect(-17920.0, -12960.0, -17792.0, -12832.0)
	gg_rct_BalarHome = Rect(-18112.0, -15840.0, -17984.0, -15712.0)
	gg_rct_TP_deadlyWay = Rect(-9120.0, 288.0, -8544.0, 576.0)
	gg_rct_DeadlyWayTeleport = Rect(-7584.0, 192.0, -7488.0, 384.0)
	gg_rct_DeadlyWay = Rect(-17920.0, -1024.0, -7168.0, 6272.0)
	gg_rct_GravewatchRespawn = Rect(-8928.0, 352.0, -8736.0, 544.0)
	gg_rct_GrifHome = Rect(-15200.0, 2336.0, -15072.0, 2464.0)
	gg_rct_DeadlyWaySouth = Rect(-10496.0, -3712.0, -6336.0, -992.0)
	gg_rct_DW_tp1_out = Rect(-7040.0, -3488.0, -6816.0, -3232.0)
	gg_rct_DW_tp2_out = Rect(-8192.0, 896.0, -7776.0, 1120.0)
	gg_rct_DW_tp3out = Rect(-9888.0, 1792.0, -9536.0, 2016.0)
	gg_rct_DW_tp4out = Rect(-11136.0, 3040.0, -10912.0, 3296.0)
	gg_rct_TP_frozen_fields = Rect(-14176.0, -17408.0, -13760.0, -17088.0)
end
-- Trigger: RainInForest
function Trig_RainInForestActions()
	AddWeatherEffectSaveLast(gg_rct_RainInForest2, FourCC("RLlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	AddWeatherEffectSaveLast(gg_rct_RainInForest1, FourCC("RLlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	AddWeatherEffectSaveLast(gg_rct_DruEffect, FourCC("RAlr"))
	EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
	SetMapMusicRandomBJ("music")
end

function InitTrig_RainInForest()
	gg_trg_RainInForest = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_RainInForest, 1.00)
	TriggerAddAction(gg_trg_RainInForest, Trig_RainInForestActions)
end

-- Trigger: PustoshWater
function Trig_PustoshWaterActions()
	SetWaterBaseColorBJ(55.00, 85.00, 65.00, 0)
end

function InitTrig_PustoshWater()
	gg_trg_PustoshWater = CreateTrigger()
	TriggerAddAction(gg_trg_PustoshWater, Trig_PustoshWaterActions)
end

-- Trigger: NecromsSpell
function Trig_NecromsSpellFunc006001001002()
	return GetUnitTypeId(GetFilterUnit()) == FourCC("h01M")
end

function Trig_NecromsSpellActions()
	SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
	TriggerSleepAction(GetRandomReal(0.10, 1))
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, Player(PLAYER_NEUTRAL_PASSIVE), Condition(Trig_NecromsSpellFunc006001001002))
	SetUnitAnimation(GroupPickRandomUnit(g), "spell attack")
	DestroyGroup(g)
	DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl", GetRectCenterX(gg_rct________________029), GetRectCenterY(gg_rct________________029)))
	TriggerSleepAction(0.80)
	SetUnitAnimation(gg_unit_h01M_0235, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0234, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0236, "stand channel")
	SetUnitAnimation(gg_unit_h01M_0233, "stand channel")
end

function InitTrig_NecromsSpell()
	gg_trg_NecromsSpell = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_NecromsSpell, 2.10)
	TriggerAddAction(gg_trg_NecromsSpell, Trig_NecromsSpellActions)
end

-- Trigger: TeleporterAnimation
function Trig_TeleporterAnimationActions()
	SetUnitAnimation(gg_unit_h021_0252, "spell attack")
	SetUnitAnimation(gg_unit_h021_0253, "spell attack")
	SetUnitAnimation(gg_unit_h021_0324, "spell attack")
	if gg_unit_h021_0535 ~= nil then
		SetUnitAnimation(gg_unit_h021_0535, "spell attack")
	end
end

function InitTrig_TeleporterAnimation()
	gg_trg_TeleporterAnimation = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_TeleporterAnimation, 1.17)
	TriggerAddAction(gg_trg_TeleporterAnimation, Trig_TeleporterAnimationActions)
end

-- Trigger: PetsStayNear
local function petStayNear(pet, owner, width, height)
	local x = GetRandomReal(GetUnitX(owner) - width * 0.5, GetUnitX(owner) + width * 0.5)
	local y = GetRandomReal(GetUnitY(owner) - height * 0.5, GetUnitY(owner) + height * 0.5)
	IssuePointOrder(pet, "move", x, y)
end

function Trig_PetsStayNearActions()
	petStayNear(gg_unit_nech_0746, gg_unit_n00U_0525, 150.00, 100.00)
	petStayNear(gg_unit_nfro_0524, gg_unit_n00S_0777, 150.00, 150.00)
	petStayNear(gg_unit_ndog_0521, gg_unit_n00Q_0775, 150.00, 150.00)
	petStayNear(gg_unit_nrac_0522, gg_unit_n00R_0776, 100.00, 150.00)
	petStayNear(gg_unit_nrac_0522, gg_unit_h02I_0246, 100.00, 150.00)
end

function InitTrig_PetsStayNear()
	gg_trg_PetsStayNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetsStayNear, 15.00)
	TriggerAddAction(gg_trg_PetsStayNear, Trig_PetsStayNearActions)
end

-- Trigger: SaveLoad Horse
function Trig_SaveLoad_HorseActions()
	SetUnitColor(gg_unit_h02J_0161, PLAYER_COLOR_RED)
	SetUnitColor(gg_unit_h02J_0254, PLAYER_COLOR_BLUE)
	SetUnitColor(gg_unit_h02J_0272, PLAYER_COLOR_CYAN)
	SetUnitColor(gg_unit_h02J_0462, PLAYER_COLOR_PURPLE)
	SetUnitColor(gg_unit_h02J_0750, PLAYER_COLOR_YELLOW)
	SetUnitColor(gg_unit_h02J_0753, PLAYER_COLOR_ORANGE)
	SetUnitColor(gg_unit_h02J_0759, PLAYER_COLOR_GREEN)
end

function InitTrig_SaveLoad_Horse()
	gg_trg_SaveLoad_Horse = CreateTrigger()
	TriggerAddAction(gg_trg_SaveLoad_Horse, Trig_SaveLoad_HorseActions)
end

-- Trigger: DundeonCircles
function Trig_DundeonCirclesActions()
	SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_GREEN)
	SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_GREEN)
end

function InitTrig_DundeonCircles()
	gg_trg_DundeonCircles = CreateTrigger()
	TriggerAddAction(gg_trg_DundeonCircles, Trig_DundeonCirclesActions)
end
WorldZones = {}

do
	WorldZones.TOWN_COLOR = "|cff66ccff"
	WorldZones.SETTLE = 1.0
	WorldZones.REENTRY = 20.0

	function WorldZones.townText(text)
		return WorldZones.TOWN_COLOR .. text .. "|r"
	end

	function WorldZones.townButton(name)
		return WorldZones.townText("Town: " .. name)
	end

	-- First match wins, so towns come before the zones around them.
	-- An area is a map rect by global name or {minX, minY, maxX, maxY}.
	WorldZones.LIST = {
		{id = "great_forest_town", name = "The Great Forest", town = true, areas = {{-2304, -9984, 1792, -6144}}},
		{id = "middlestone", name = "Middlestone", town = true, areas = {{-2560, -768, 2816, 5632}}},
		{id = "icy_hills", name = "Icy Hills", town = true, areas = {{-20608, -10496, -17664, -8448}}},
		{id = "deadway_camp", name = "Deadway Camp", town = true, areas = {{-9472, -128, -7168, 1664}}},
		{id = "wolf_forest", name = "Wolf Forest", areas = {{-5376, -12800, -1024, -5888}}},
		{id = "deep_forest", name = "Deep Forest", areas = {{-9728, -12544, -5376, -6400}, {-5632, -17152, -3072, -12800}}},
		{id = "magic_grove", name = "Magic Grove", areas = {{-10240, -17920, -5632, -12544}, "gg_rct_SovuhArea"}},
		{id = "poisonous_lands", name = "Poisonous Lands", areas = {{-3072, -17920, 4096, -12800}, "gg_rct_AmatistaArea"}},
		{id = "the_deadly_way", name = "The Deadly Way", areas = {"gg_rct_DeadlyWay", "gg_rct_DeadlyWaySouth"}},
		{id = "bandit_camps", name = "Bandit Camps", areas = {{-19968, -7680, -10240, -1024}, {-9472, -6144, -5120, -3840}}},
		{id = "frozen_fields", name = "Frozen Fields", areas = {{-17664, -20320, -10336, -14500}}},
		{id = "frozen_valley", name = "Frozen Valley", areas = {"gg_rct_Rect_076"}},
	}

	local byId = {}
	for i = 1, #WorldZones.LIST do
		byId[WorldZones.LIST[i].id] = WorldZones.LIST[i]
	end

	function WorldZones.get(id)
		return byId[id]
	end

	local function box(area)
		if type(area) == "table" then
			return area
		end
		local r = _G[area]
		if r == nil then
			return nil
		end
		return {GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r), GetRectMaxY(r)}
	end

	function WorldZones.boxes(zone)
		if zone.boxes == nil then
			local list = {}
			for i = 1, #zone.areas do
				list[#list + 1] = box(zone.areas[i])
			end
			zone.boxes = list
		end
		return zone.boxes
	end

	function WorldZones.contains(zone, x, y)
		local list = WorldZones.boxes(zone)
		for i = 1, #list do
			local b = list[i]
			if x >= b[1] and y >= b[2] and x <= b[3] and y <= b[4] then
				return true
			end
		end
		return false
	end

	function WorldZones.at(x, y)
		for i = 1, #WorldZones.LIST do
			local zone = WorldZones.LIST[i]
			if WorldZones.contains(zone, x, y) then
				return zone
			end
		end
		return nil
	end

	function WorldZones.label(zone)
		if zone.town then
			return WorldZones.townText(zone.name)
		end
		return zone.name
	end

	function WorldZones.tracker()
		return {current = nil, pending = nil, since = 0, left = {}}
	end

	-- Returns the zone id to announce, or nil. Outside every zone the hero keeps its last zone;
	-- a zone counts after SETTLE seconds and is not announced again within REENTRY seconds of leaving it.
	function WorldZones.step(t, id, now)
		if id == nil or id == t.current then
			t.pending = nil
			return nil
		end
		if id ~= t.pending then
			t.pending = id
			t.since = now
			return nil
		end
		if now - t.since < WorldZones.SETTLE then
			return nil
		end
		if t.current ~= nil then
			t.left[t.current] = now
		end
		t.current = id
		t.pending = nil
		local left = t.left[id]
		if left ~= nil and now - left < WorldZones.REENTRY then
			return nil
		end
		return id
	end
end
ZoneTitles = {
	SCALE = 1.7,
	SHADOW = 0.0012,
	FADE_IN = 0.4,
	HOLD = 5.0,
	FADE_OUT = 1.5,
}

do
	local POLL = 0.5
	local TICK = 0.05
	local trackers = {}
	local shows = {}
	local frames = nil
	local now = 0

	ZoneTitles.last = {}

	local function textFrame(name, ui, anchor, offset)
		local f = BlzCreateFrameByType("TEXT", name, ui, "", 0)
		if f ~= nil then
			-- BlzFrameSetFont does not change the size of a TEXT frame; scale does, and an anchor keeps the scaled frame in place.
			BlzFrameSetScale(f, ZoneTitles.SCALE)
			BlzFrameClearAllPoints(f)
			BlzFrameSetPoint(f, FRAMEPOINT_CENTER, anchor, FRAMEPOINT_CENTER, offset, -offset)
			BlzFrameSetSize(f, 0.8 / ZoneTitles.SCALE, 0.08 / ZoneTitles.SCALE)
			BlzFrameSetTextAlignment(f, TEXT_JUSTIFY_MIDDLE, TEXT_JUSTIFY_CENTER)
			BlzFrameSetEnable(f, false)
			BlzFrameSetVisible(f, false)
		end
		return f
	end

	local function titleFrames()
		if frames == nil then
			frames = {}
			local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
			local anchor = BlzCreateFrameByType("FRAME", "RestoriaZoneTitleAnchor", ui, "", 0)
			if anchor ~= nil then
				BlzFrameSetSize(anchor, 0.001, 0.001)
				BlzFrameSetAbsPoint(anchor, FRAMEPOINT_CENTER, 0.4, 0.45)
				frames.shadow = textFrame("RestoriaZoneTitleShadow", ui, anchor, ZoneTitles.SHADOW)
				frames.text = textFrame("RestoriaZoneTitle", ui, anchor, 0)
			end
		end
		return frames.text and frames.shadow and frames
	end

	local function setAlpha(fs, alpha)
		BlzFrameSetAlpha(fs.text, alpha)
		BlzFrameSetAlpha(fs.shadow, alpha)
	end

	function ZoneTitles.show(p, zone)
		local id = GetPlayerId(p)
		local text = WorldZones.label(zone)
		ZoneTitles.last[id] = {id = zone.id, text = text, time = now}
		local fs = titleFrames()
		if fs == nil then
			DisplayTimedTextToPlayer(p, 0, 0, ZoneTitles.HOLD, text)
			return
		end
		local token = (shows[id] or 0) + 1
		shows[id] = token
		if GetLocalPlayer() == p then
			BlzFrameSetText(fs.text, text)
			BlzFrameSetText(fs.shadow, "|cff000000" .. zone.name .. "|r")
			setAlpha(fs, 0)
			BlzFrameSetVisible(fs.shadow, true)
			BlzFrameSetVisible(fs.text, true)
		end
		local fadeIn, fadeOut = ZoneTitles.FADE_IN, ZoneTitles.FADE_OUT
		local total = ZoneTitles.HOLD + fadeOut
		local elapsed = 0
		local t = CreateTimer()
		TimerStart(t, TICK, true, function()
			elapsed = elapsed + TICK
			if shows[id] ~= token then
				DestroyTimer(t)
				return
			end
			local done = elapsed >= total
			if GetLocalPlayer() == p then
				if done then
					BlzFrameSetVisible(fs.text, false)
					BlzFrameSetVisible(fs.shadow, false)
				elseif elapsed < fadeIn then
					setAlpha(fs, math.floor(255 * elapsed / fadeIn))
				elseif elapsed > ZoneTitles.HOLD then
					setAlpha(fs, math.floor(255 * (total - elapsed) / fadeOut))
				else
					setAlpha(fs, 255)
				end
			end
			if done then
				DestroyTimer(t)
			end
		end)
	end

	function ZoneTitles.poll()
		now = now + POLL
		for i = 1, 7 do
			local h = udg_HeroPlayer[i]
			if h ~= nil and UnitAlive(h) then
				local p = GetOwningPlayer(h)
				local zone = WorldZones.at(GetUnitX(h), GetUnitY(h))
				local tracker = trackers[i]
				if tracker == nil then
					tracker = WorldZones.tracker()
					trackers[i] = tracker
				end
				local id = WorldZones.step(tracker, zone and zone.id, now)
				if id ~= nil then
					ZoneTitles.show(p, WorldZones.get(id))
				end
			end
		end
	end

	function ZoneTitles.forget(index)
		trackers[index] = nil
	end

	function ZoneTitles.init()
		TimerStart(CreateTimer(), POLL, true, ZoneTitles.poll)
	end
end
DeadlyWayCreeps = {
	TYPES = {
		bonewalker = "n5C1",
		bonePile = "n5C2",
		risen = "n5C3",
		ghoul = "n5C4",
		acolyte = "n5C5",
		mendSpell = "A5C1",
		mendOrder = "unholyfrenzy",
		banshee = "n5C6",
		abomination = "n5C7",
	},
	TUNING = {
		riseDelay = 6.00,
		riseLife = 0.50,
		frenzyRadius = 600.00,
		frenzyMax = 3,
		frenzyDuration = 12.00,
		frenzyAttackSpeed = 0.20,
		frenzyDamage = 0.15,
		mendFirst = 3.00,
		mendEvery = 10.00,
		mendRadius = 600.00,
		mendBelow = 0.60,
		mendChannel = 2.50,
		mendHeal = 0.35,
		mendBreak = 0.12,
		wailFirst = 4.00,
		wailEvery = 12.00,
		wailPick = 700.00,
		wailRadius = 300.00,
		wailCast = 1.50,
		wailShare = 0.08,
		burstDelay = 2.00,
		burstRadius = 300.00,
		burstShare = 0.30,
		burstSlow = 0.30,
		burstSlowTime = 3.00,
		leash = 1200.00,
	},
}

do
	local T = DeadlyWayCreeps.TUNING
	local UNIT_ROLES = {"bonewalker", "bonePile", "risen", "ghoul", "acolyte", "banshee", "abomination"}
	local CHAIN = {"bonewalker", "bonePile", "risen"}
	local FRENZY = "dw_frenzy"
	local BILE = "dw_bile"
	local PET = "U002"
	local DUMMY = "h01T"

	local function isCode(v)
		return type(v) == "string" and #v == 4
	end

	function DeadlyWayCreeps.compile(types)
		assert(type(types) == "table", "DeadlyWayCreeps: types must be a table")
		local known = {mendSpell = true, mendOrder = true}
		for i = 1, #UNIT_ROLES do
			known[UNIT_ROLES[i]] = true
		end
		local keys = {}
		for key in pairs(types) do
			keys[#keys + 1] = tostring(key)
		end
		table.sort(keys)
		for i = 1, #keys do
			assert(known[keys[i]], "DeadlyWayCreeps: unknown key " .. keys[i])
		end
		local roles, seen = {}, {}
		for i = 1, #UNIT_ROLES do
			local role = UNIT_ROLES[i]
			local code = types[role]
			if code ~= nil then
				assert(isCode(code), "DeadlyWayCreeps: " .. role .. " must be a 4-character unit code")
				assert(seen[code] == nil, "DeadlyWayCreeps: " .. code .. " is both " .. tostring(seen[code]) .. " and " .. role)
				seen[code] = role
				roles[FourCC(code)] = role
			end
		end
		local chain = 0
		for i = 1, #CHAIN do
			if types[CHAIN[i]] ~= nil then
				chain = chain + 1
			end
		end
		assert(chain == 0 or chain == #CHAIN, "DeadlyWayCreeps: bonewalker, bonePile and risen go together")
		assert(types.mendSpell == nil or isCode(types.mendSpell), "DeadlyWayCreeps: mendSpell must be a 4-character ability code")
		assert(types.mendOrder == nil or (type(types.mendOrder) == "string" and types.mendOrder ~= ""), "DeadlyWayCreeps: mendOrder must be an order string")
		assert(types.acolyte ~= nil or (types.mendSpell == nil and types.mendOrder == nil), "DeadlyWayCreeps: mendSpell and mendOrder need an acolyte")
		return {
			types = types,
			roles = roles,
			mendSpell = FourCC(types.mendSpell or "ANcl"),
			mendOrder = types.mendOrder or "channel",
		}
	end

	-- What a chain link does on an event: "pile" (spawn a bone pile), "rise" (pile becomes the risen unit) or "end".
	function DeadlyWayCreeps.chainStep(link, event)
		if link == "bonewalker" and event == "died" then
			return "pile"
		elseif link == "bonePile" and (event == "timer" or event == "mended") then
			return "rise"
		elseif link == "bonePile" or link == "risen" then
			return event == "died" and "end" or nil
		end
		return nil
	end

	function DeadlyWayCreeps.frenzyDeltas(baseCooldown, baseDamage, stacks)
		if stacks <= 0 then
			return 0.00, 0
		end
		local cooldown = baseCooldown / (1.00 + T.frenzyAttackSpeed * stacks) - baseCooldown
		return cooldown, math.floor(baseDamage * T.frenzyDamage * stacks + 0.5)
	end

	function DeadlyWayCreeps.mendBroken(taken, maxLife)
		return taken >= T.mendBreak * maxLife
	end

	-- Candidates {unit, kind = "ally" or "pile", share, d, n}: the most wounded ally, else the nearest pile.
	function DeadlyWayCreeps.pickMend(candidates)
		local best, pile = nil, nil
		for i = 1, #candidates do
			local c = candidates[i]
			if c.kind == "ally" and c.share < T.mendBelow then
				if best == nil or c.share < best.share or (c.share == best.share and (c.d < best.d or (c.d == best.d and c.n < best.n))) then
					best = c
				end
			elseif c.kind == "pile" then
				if pile == nil or c.d < pile.d or (c.d == pile.d and c.n < pile.n) then
					pile = c
				end
			end
		end
		return best or pile
	end

	function DeadlyWayCreeps.wailDamage(maxLife, heroesHit)
		return maxLife * T.wailShare * heroesHit
	end

	-- candidates: heroes in pick range, sorted; random(lo, hi) like GetRandomInt.
	function DeadlyWayCreeps.pickWailTarget(attacked, candidates, random)
		if #candidates == 0 then
			return nil
		end
		for i = 1, #candidates do
			if candidates[i].unit == attacked then
				return attacked
			end
		end
		return candidates[random(1, #candidates)].unit
	end

	function DeadlyWayCreeps.burstDamage(maxLife)
		return maxLife * T.burstShare
	end

	local active = DeadlyWayCreeps.compile({})
	local registered = false
	local loops = {}
	local piles = {}
	local frenzyFx = {}
	local channels = {}
	local attacking = {}
	local slows = {}

	local function roleOf(u)
		return u ~= nil and active.roles[GetUnitTypeId(u)] or nil
	end

	local function isPlayerHero(u)
		return UnitAlive(u) and IsUnitType(u, UNIT_TYPE_HERO) and GetUnitTypeId(u) ~= FourCC(PET)
			and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER
	end

	local function heroesNear(x, y, radius, enemyOf)
		local owner = GetOwningPlayer(enemyOf)
		return Targets.near(x, y, radius, function(u)
			return isPlayerHero(u) and IsUnitEnemy(u, owner)
		end)
	end

	local function ring(x, y, radius, model)
		local points = BossGeo.ringPoints(x, y, radius, 60.00)
		local list = {}
		for i = 1, #points do
			local e = AddSpecialEffect(model, points[i].x, points[i].y)
			BlzSetSpecialEffectScale(e, 0.60)
			list[i] = e
		end
		return list
	end

	local function clearRing(list)
		for i = 1, #list do
			-- Missile models play an explosion as their death animation.
			BlzSetSpecialEffectAlpha(list[i], 0)
			DestroyEffect(list[i])
		end
	end

	local function after(seconds, fn)
		local t = CreateTimer()
		TimerStart(t, seconds, false, function()
			DestroyTimer(t)
			SafeCall(fn)
		end)
	end

	local function disarm(u)
		local t = loops[u]
		if t ~= nil then
			loops[u] = nil
			PauseTimer(t)
			DestroyTimer(t)
		end
	end

	-- A creep's ability loop runs while it lives, keeps its role and a hero is within leash range.
	local function arm(u, role, first, every, tick)
		if loops[u] ~= nil then
			return
		end
		local t = CreateTimer()
		loops[u] = t
		local function fire()
			if loops[u] ~= t then
				return
			end
			if not UnitAlive(u) or roleOf(u) ~= role or #heroesNear(GetUnitX(u), GetUnitY(u), T.leash, u) == 0 then
				disarm(u)
				return
			end
			SafeCall(tick, u)
			TimerStart(t, every, false, fire)
		end
		TimerStart(t, first, false, fire)
	end

	local function endPile(pile)
		local state = piles[pile]
		if state == nil then
			return nil
		end
		piles[pile] = nil
		PauseTimer(state.timer)
		DestroyTimer(state.timer)
		DestroyTextTag(state.tag)
		return state
	end

	local function rise(pile)
		local state = endPile(pile)
		if state == nil or not UnitAlive(pile) or active.types.risen == nil then
			return nil
		end
		local x, y = GetUnitX(pile), GetUnitY(pile)
		local risen = CreateUnit(GetOwningPlayer(pile), FourCC(active.types.risen), x, y, GetUnitFacing(pile))
		CreepRespawn.handOff(pile, risen)
		RemoveUnit(pile)
		SetWidgetLife(risen, math.max(1.00, BlzGetUnitMaxHP(risen) * T.riseLife))
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\RaiseSkeletonWarrior\\RaiseSkeleton.mdl", x, y))
		return risen
	end

	local function spawnPile(walker)
		local x, y = GetUnitX(walker), GetUnitY(walker)
		local pile = CreateUnit(GetOwningPlayer(walker), FourCC(active.types.bonePile), x, y, GetUnitFacing(walker))
		CreepRespawn.handOff(walker, pile)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\RaiseSkeletonWarrior\\RaiseSkeleton.mdl", x, y))
		local tag = CreateTextTag()
		SetTextTagText(tag, "Reassembling...", 0.022)
		SetTextTagPosUnit(tag, pile, 80.00)
		SetTextTagColor(tag, 200, 220, 170, 255)
		SetTextTagPermanent(tag, true)
		SetTextTagVisibility(tag, true)
		local t = CreateTimer()
		piles[pile] = {timer = t, tag = tag}
		TimerStart(t, T.riseDelay, false, function()
			if DeadlyWayCreeps.chainStep("bonePile", "timer") == "rise" then
				rise(pile)
			end
		end)
		return pile
	end

	local function applyFrenzy(u, stacks)
		local cooldown, damage = DeadlyWayCreeps.frenzyDeltas(UnitDeltas.base(u, "attackCooldown"), UnitDeltas.base(u, "baseDamage"), stacks)
		UnitDeltas.set(u, FRENZY, "attackCooldown", cooldown)
		UnitDeltas.set(u, FRENZY, "baseDamage", damage)
		local fx = frenzyFx[u]
		if stacks > 0 and fx == nil then
			local model = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
			frenzyFx[u] = {AddSpecialEffectTarget(model, u, "hand,left"), AddSpecialEffectTarget(model, u, "hand,right")}
		elseif stacks == 0 and fx ~= nil then
			frenzyFx[u] = nil
			DestroyEffect(fx[1])
			DestroyEffect(fx[2])
		end
	end

	local function ghoulDied(dead)
		local list = Targets.near(GetUnitX(dead), GetUnitY(dead), T.frenzyRadius, function(u)
			return u ~= dead and UnitAlive(u) and roleOf(u) == "ghoul"
		end)
		for i = 1, #list do
			local mark = SkillMarks.add(list[i].unit, FRENZY, {max = T.frenzyMax, duration = T.frenzyDuration, onExpire = function(m)
				applyFrenzy(m.target, 0)
			end})
			applyFrenzy(list[i].unit, mark.stacks)
		end
	end

	local function endChannel(u)
		local c = channels[u]
		if c == nil then
			return nil
		end
		channels[u] = nil
		PauseTimer(c.timer)
		DestroyTimer(c.timer)
		DestroyLightning(c.beam)
		return c
	end

	local function beamEnds(a, b)
		return GetUnitX(a), GetUnitY(a), BlzGetUnitZ(a) + 60.00, GetUnitX(b), GetUnitY(b), BlzGetUnitZ(b) + 60.00
	end

	-- Added at runtime when the unit lacks it (stock Channel for tests); an object-data copy is used as it is.
	local function prepareMend(u)
		local id = active.mendSpell
		if GetUnitAbilityLevel(u, id) > 0 then
			return
		end
		UnitAddAbility(u, id)
		local ability = BlzGetUnitAbility(u, id)
		BlzSetAbilityRealLevelField(ability, ABILITY_RLF_FOLLOW_THROUGH_TIME, 0, T.mendChannel)
		BlzSetAbilityIntegerLevelField(ability, ABILITY_ILF_TARGET_TYPE, 0, 0)
		BlzSetAbilityIntegerLevelField(ability, ABILITY_ILF_OPTIONS, 0, 1)
		BlzSetAbilityRealLevelField(ability, ABILITY_RLF_COOLDOWN, 0, 0.00)
		BlzSetUnitAbilityManaCost(u, id, 0, 0)
		-- Channel reads its fields when the level changes.
		IncUnitAbilityLevel(u, id)
		DecUnitAbilityLevel(u, id)
	end

	local function mendTick(acolyte)
		if channels[acolyte] ~= nil then
			return
		end
		local owner = GetOwningPlayer(acolyte)
		local pileType = active.types.bonePile and FourCC(active.types.bonePile)
		local candidates = {}
		local near = Targets.near(GetUnitX(acolyte), GetUnitY(acolyte), T.mendRadius, function(u)
			return UnitAlive(u) and GetOwningPlayer(u) == owner and not IsUnitHidden(u) and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
		end)
		for i = 1, #near do
			local e = near[i]
			local kind = GetUnitTypeId(e.unit) == pileType and "pile" or "ally"
			candidates[i] = {unit = e.unit, kind = kind, share = GetWidgetLife(e.unit) / BlzGetUnitMaxHP(e.unit), d = e.d, n = e.n}
		end
		local pick = DeadlyWayCreeps.pickMend(candidates)
		if pick == nil then
			return
		end
		prepareMend(acolyte)
		if not IssueImmediateOrder(acolyte, active.mendOrder) then
			return
		end
		local target = pick.unit
		local beam = AddLightningEx("HWPB", true, beamEnds(acolyte, target))
		SetLightningColor(beam, 0.30, 1.00, 0.30, 1.00)
		local c = {target = target, kind = pick.kind, taken = 0.00, started = Clock.now(), beam = beam, timer = CreateTimer()}
		channels[acolyte] = c
		TimerStart(c.timer, 0.10, true, function()
			if not UnitAlive(acolyte) or Clock.now() - c.started > T.mendChannel + 2.00 then
				endChannel(acolyte)
				return
			end
			MoveLightningEx(c.beam, true, beamEnds(acolyte, target))
		end)
	end

	local function mendFinished(acolyte)
		local c = channels[acolyte]
		if c == nil or GetSpellAbilityId() ~= active.mendSpell then
			return
		end
		endChannel(acolyte)
		if c.broken or not UnitAlive(c.target) then
			return
		end
		if c.kind == "pile" then
			if DeadlyWayCreeps.chainStep("bonePile", "mended") == "rise" then
				rise(c.target)
			end
		else
			Heal.apply(acolyte, c.target, T.mendHeal * BlzGetUnitMaxHP(c.target))
		end
	end

	-- The finish event may come after the end-cast event, so the channel is dropped a moment later.
	local function mendEnded(acolyte)
		local c = channels[acolyte]
		if c == nil or GetSpellAbilityId() ~= active.mendSpell then
			return
		end
		after(0.00, function()
			if channels[acolyte] == c then
				endChannel(acolyte)
			end
		end)
	end

	local function wailTick(banshee)
		local x, y = GetUnitX(banshee), GetUnitY(banshee)
		local target = DeadlyWayCreeps.pickWailTarget(attacking[banshee], heroesNear(x, y, T.wailPick, banshee), GetRandomInt)
		if target == nil then
			return
		end
		local tx, ty = GetUnitX(target), GetUnitY(target)
		local marks = ring(tx, ty, T.wailRadius, "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl")
		BlzPauseUnitEx(banshee, true)
		SetUnitAnimation(banshee, "spell")
		after(T.wailCast, function()
			clearRing(marks)
			BlzPauseUnitEx(banshee, false)
			if not UnitAlive(banshee) then
				return
			end
			ResetUnitAnimation(banshee)
			DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Undead\\Possession\\PossessionMissile.mdl", tx, ty))
			local hit = heroesNear(tx, ty, T.wailRadius, banshee)
			for i = 1, #hit do
				local h = hit[i].unit
				Damage.deal(banshee, h, DeadlyWayCreeps.wailDamage(BlzGetUnitMaxHP(h), #hit), Damage.ELEMENTAL)
			end
		end)
	end

	local function slow(hero)
		local state = slows[hero]
		if state == nil then
			state = {timer = CreateTimer(), fx = AddSpecialEffectTarget("Abilities\\Spells\\Undead\\Cripple\\CrippleTarget.mdl", hero, "chest")}
			slows[hero] = state
		end
		UnitDeltas.set(hero, BILE, "moveSpeed", -T.burstSlow * UnitDeltas.base(hero, "moveSpeed"))
		TimerStart(state.timer, T.burstSlowTime, false, function()
			slows[hero] = nil
			DestroyTimer(state.timer)
			DestroyEffect(state.fx)
			if GetUnitTypeId(hero) ~= 0 then
				UnitDeltas.set(hero, BILE, "moveSpeed", 0)
			end
		end)
	end

	local function abominationDied(corpse)
		local x, y = GetUnitX(corpse), GetUnitY(corpse)
		local owner = GetOwningPlayer(corpse)
		local marks = ring(x, y, T.burstRadius, "Abilities\\Weapons\\ChimaeraAcidMissile\\ChimaeraAcidMissile.mdl")
		after(T.burstDelay, function()
			clearRing(marks)
			DestroyEffect(AddSpecialEffect("Objects\\Spawnmodels\\Undead\\UndeadLargeDeathExplode\\UndeadLargeDeathExplode.mdl", x, y))
			local source = corpse
			if GetUnitTypeId(source) == 0 then
				source = CreateUnit(owner, FourCC(DUMMY), x, y, 0.00)
				UnitApplyTimedLife(source, FourCC("BTLF"), 1.00)
			end
			local hit = heroesNear(x, y, T.burstRadius, source)
			for i = 1, #hit do
				local h = hit[i].unit
				Damage.deal(source, h, DeadlyWayCreeps.burstDamage(BlzGetUnitMaxHP(h)), Damage.ELEMENTAL)
				if UnitAlive(h) then
					slow(h)
				end
			end
		end)
	end

	local function onDeath(dead)
		disarm(dead)
		attacking[dead] = nil
		endChannel(dead)
		if frenzyFx[dead] ~= nil or SkillMarks.stacks(dead, FRENZY) > 0 then
			SkillMarks.remove(dead, FRENZY)
			applyFrenzy(dead, 0)
		end
		local role = roleOf(dead)
		if role == nil then
			return
		end
		local step = DeadlyWayCreeps.chainStep(role, "died")
		if step == "pile" then
			spawnPile(dead)
		elseif step == "end" then
			endPile(dead)
		end
		if role == "ghoul" then
			ghoulDied(dead)
		elseif role == "abomination" then
			abominationDied(dead)
		end
	end

	local function aggro(u, other)
		local role = roleOf(u)
		if role == "acolyte" then
			arm(u, role, T.mendFirst, T.mendEvery, mendTick)
		elseif role == "banshee" then
			if other ~= nil and isPlayerHero(other) and IsUnitEnemy(other, GetOwningPlayer(u)) then
				attacking[u] = other
			end
			arm(u, role, T.wailFirst, T.wailEvery, wailTick)
		end
	end

	local function onAttacked(target)
		local attacker = GetAttacker()
		aggro(target, nil)
		aggro(attacker, target)
	end

	local function onDamaged(event)
		local u = event.target
		if event.source == nil or u == nil or not IsUnitEnemy(event.source, GetOwningPlayer(u)) then
			return
		end
		local c = channels[u]
		if c ~= nil and not c.broken and event.amount > 0 then
			c.taken = c.taken + event.amount
			if DeadlyWayCreeps.mendBroken(c.taken, BlzGetUnitMaxHP(u)) then
				c.broken = true
				endChannel(u)
				-- "stop" does not end a Channel cast; removing the ability does (it is re-added on the next try).
				after(0.00, function()
					if UnitAlive(u) and GetUnitCurrentOrder(u) == OrderId(active.mendOrder) then
						UnitRemoveAbility(u, active.mendSpell)
					end
				end)
			end
		end
		aggro(u, nil)
	end

	function DeadlyWayCreeps.install(types)
		local compiled = DeadlyWayCreeps.compile(types)
		if types.bonePile ~= nil then
			CreepRespawn.helper(types.bonePile)
			CreepRespawn.helper(types.risen)
		end
		active = compiled
	end

	function DeadlyWayCreeps.active()
		return active.types
	end

	function DeadlyWayCreeps.channeling(u)
		local c = channels[u]
		return c ~= nil and c.target or nil
	end

	function DeadlyWayCreeps.init()
		if not registered then
			registered = true
			Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
			Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_FINISH, mendFinished)
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_ENDCAST, mendEnded)
			Damage.onAfter(onDamaged)
			OnUnitDeindex(function()
				local u = GetIndexedUnit()
				local fx = frenzyFx[u]
				if fx ~= nil then
					frenzyFx[u] = nil
					DestroyEffect(fx[1])
					DestroyEffect(fx[2])
				end
				attacking[u] = nil
			end)
		end
		DeadlyWayCreeps.install(DeadlyWayCreeps.TYPES)
	end
end
-- Trigger: Introduction Info
function Trig_Introduction_InfoActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "Welcome to the |cFF63A98DRestoria ORPG|r Alfa\nCreated by |cffffcc00ORPGamer|r\n\nJoin Discord Community channel - |cffffcc00discord.gg/EEheePmYSa|r, thank you for playing!\nGood luck and Have fun")
	Difficulty.update()
end

function InitTrig_Introduction_Info()
	gg_trg_Introduction_Info = CreateTrigger()
	TriggerAddAction(gg_trg_Introduction_Info, Trig_Introduction_InfoActions)
end

-- Trigger: Info board content
function Trig_Info_board_contentActions()
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "Commands\n", "|cffffcc00-zoom 1000-2500|r - camera distance (-zm - for 2200 distance)\n|cffffcc00-roll|r - random 1-100 number\n|cffffcc00-clear|r - clear messages from the screen\n|cffffcc00-time|r - game time\n|cffffcc00-gameinfo|r - exp and gold gain information\n|cffffcc00-kick name/1-7/red-yellow|r - kick poll, you must all vote ''yes'' for kick", "ReplaceableTextures\\CommandButtons\\BTNSelectHeroOff.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "|cFF999999Feel free yo use this commands:|r")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "Save/Load", "|cffffcc00-savel|r - to save your progress |cFF999999(bound all items to hero)|r\n|cffffcc00-load <code>|r - load hero\n\n|cFF999999Save or Load as many time as you want|r", "ReplaceableTextures\\CommandButtons\\BTNSpellBookBLS.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "|cFF999999Very basic save/load system that we used to have at Warcraft 3.|r\nYou can find your saved codes at |cffffcc00Warcraft 3/RestoriaORPG/|r folder")
	CreateQuestBJ(bj_QUESTTYPE_REQ_DISCOVERED, "|cFF63A98DRestoria ORPG", "Leave your feedback!\n\n|cFF63A98DRestoria ORPG|r - Good luck, have fun\n\nCredits: cast bar model ProgressCastingBar by |cffffcc00raivor|r and |cffffcc00dhguardianes|r (Hive Workshop)","ReplaceableTextures\\CommandButtons\\BTNTreeOfLife.blp")
	CreateQuestItemBJ(GetLastCreatedQuestBJ(), "Created by |cffffcc00ORPGamer|r\nJoin Discord Community channel - |cffffcc00discord.gg/EEheePmYSa|r")
	SetTimeOfDay(12.00)
	udg_VKSetup[1] = 3
	udg_VKSetup[4] = 1
end

function InitTrig_Info_board_content()
	gg_trg_Info_board_content = CreateTrigger()
	TriggerAddAction(gg_trg_Info_board_content, Trig_Info_board_contentActions)
end

-- Trigger: Hash
--TESH.scrollpos=0
--TESH.alwaysfold=0
function InitTrig_Hash()
	udg_Hash = InitHashtableBJ()
end
-- Trigger: Players multiboard init
function Trig_Players_multiboard_initActions()
	CreateMultiboardBJ(4, udg_PlayersCount, "|cFF63A98DRestoria|r Beginners")
	udg_MultiboardPlayers = GetLastCreatedMultiboard()
	udg_MultiboardIndex = 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard(), 1, udg_MultiboardIndex, 9.00)
			YDWEMultiboardSetItemWidthBJNull(GetLastCreatedMultiboard(), 2, udg_MultiboardIndex, 7.00)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 1, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 2, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 3, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemStyleBJNull(GetLastCreatedMultiboard(), 4, udg_MultiboardIndex, true, false)
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, udg_PlayerColor[GetForLoopIndexA()] .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
			udg_MultiboardIndex = udg_MultiboardIndex + 1
		else
			if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT then
				YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, "|cff999999" .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
				udg_MultiboardIndex = udg_MultiboardIndex + 1
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	MultiboardDisplayBJ(true, GetLastCreatedMultiboard())
end

function InitTrig_Players_multiboard_init()
	gg_trg_Players_multiboard_init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Players_multiboard_init, 1.00)
	TriggerAddAction(gg_trg_Players_multiboard_init, Trig_Players_multiboard_initActions)
end

-- Trigger: Players multiboard update
function Trig_Players_multiboard_updateActions()
	udg_MultiboardIndex = 1
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 2, udg_MultiboardIndex, GetHeroProperName(udg_HeroPlayer[GetForLoopIndexA()]))
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 3, udg_MultiboardIndex, "Lvl: |cffffcc00" .. I2S(GetUnitLevel(udg_HeroPlayer[GetForLoopIndexA()])))
			udg_HeroItemLevel[GetForLoopIndexA()] = 0
			bj_forLoopBIndex = 1
			bj_forLoopBIndexEnd = 6
			while true do
				if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
				udg_HeroItemLevel[GetForLoopIndexA()] = udg_HeroItemLevel[GetForLoopIndexA()] + R2I(GetItemLifeBJ(UnitItemInSlotBJ(udg_HeroPlayer[GetForLoopIndexA()], GetForLoopIndexB())))
				bj_forLoopBIndex = bj_forLoopBIndex + 1
			end
			YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 4, udg_MultiboardIndex, "GS: |cffffcc00" .. I2S(udg_HeroItemLevel[GetForLoopIndexA()]))
			udg_MultiboardIndex = udg_MultiboardIndex + 1
		else
			if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_LEFT then
				YDWEMultiboardSetItemValueBJNull(udg_MultiboardPlayers, 1, udg_MultiboardIndex, "|cff999999" .. GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))
				udg_MultiboardIndex = udg_MultiboardIndex + 1
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

function InitTrig_Players_multiboard_update()
	gg_trg_Players_multiboard_update = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Players_multiboard_update, 3.00)
	TriggerAddAction(gg_trg_Players_multiboard_update, Trig_Players_multiboard_updateActions)
end
-- Trigger: Party
function Trig_PartyFunc001Func001A()
	local owner = ConvertedPlayer(GetForLoopIndexA())
	local other = GetEnumPlayer()
	local ownerHero = udg_HeroPlayer[GetForLoopIndexA()]
	local otherHero = udg_HeroPlayer[GetConvertedPlayerId(other)]
	local near = false
	if ownerHero ~= nil and otherHero ~= nil then
		local dx = GetUnitX(ownerHero) - GetUnitX(otherHero)
		local dy = GetUnitY(ownerHero) - GetUnitY(otherHero)
		near = dx * dx + dy * dy <= 2000.00 * 2000.00
	end
	local shared = GetConvertedPlayerId(other) ~= GetForLoopIndexA() and IsPlayerAlly(owner, other) and near
	SetPlayerAllianceBJ(owner, ALLIANCE_SHARED_ADVANCED_CONTROL, shared, other)
	SetPlayerAllianceBJ(owner, ALLIANCE_SHARED_CONTROL, false, other)
end

function Trig_PartyActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		ForForce(GetPlayersAll(), Trig_PartyFunc001Func001A)
		MultiboardDisplayBJ(true, udg_MultiboardPlayers)
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

function InitTrig_Party()
	gg_trg_Party = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_Party, 3.00)
	TriggerAddAction(gg_trg_Party, Trig_PartyActions)
end

-- Trigger: Friendly fire
function Trig_Friendly_fireConditions()
	return IsPlayerAlly(GetOwningPlayer(GetAttacker()), GetOwningPlayer(GetAttackedUnitBJ())) == true
end

function Trig_Friendly_fireActions()
	IssueImmediateOrder(GetAttacker(), "stop")
end

function InitTrig_Friendly_fire()
	gg_trg_Friendly_fire = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Friendly_fire, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_Friendly_fire, Condition(Trig_Friendly_fireConditions))
	TriggerAddAction(gg_trg_Friendly_fire, Trig_Friendly_fireActions)
end

-- Trigger: Leave
function Trig_LeaveFunc003A()
	RemoveUnit(GetEnumUnit())
end

function Trig_LeaveActions()
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, (udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. (GetPlayerName(GetTriggerPlayer()) .. "|r")) .. " left the game. |cff999999(game complexity will be adjusted)|r")
	udg_VKSetup[5] = udg_VKSetup[5] - 1
	local enumGroup = YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil)
	ForGroupBJ(enumGroup, Trig_LeaveFunc003A)
	DestroyGroup(enumGroup)
end

function InitTrig_Leave()
	gg_trg_Leave = CreateTrigger()
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(0))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(1))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(2))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(3))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(4))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(5))
	TriggerRegisterPlayerEventLeave(gg_trg_Leave, Player(6))
	TriggerAddAction(gg_trg_Leave, Trig_LeaveActions)
end
-- Trigger: ORPGamer
function Trig_ORPGamerConditions()
	return GetPlayerName(GetTriggerPlayer()) == "ORPGamer"
end

function Trig_ORPGamerActions()
	udg_ORPGamer = GetTriggerPlayer()
	DisplayTextToForce(GetPlayersAll(), "Owner")
	PK_TestCommandsActivate()
end

function InitTrig_ORPGamer()
	gg_trg_ORPGamer = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_ORPGamer, Player(0), "-aloha", true)
	TriggerAddCondition(gg_trg_ORPGamer, Condition(Trig_ORPGamerConditions))
	TriggerAddAction(gg_trg_ORPGamer, Trig_ORPGamerActions)
end

-- Trigger: Gold
function Trig_GoldConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_GoldActions()
	SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, 123123)
end

function InitTrig_Gold()
	gg_trg_Gold = CreateTrigger()
	DisableTrigger(gg_trg_Gold)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(0), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(1), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(2), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(3), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(4), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(5), "-gold", true)
	TriggerRegisterPlayerChatEvent(gg_trg_Gold, Player(6), "-gold", true)
	TriggerAddCondition(gg_trg_Gold, Condition(Trig_GoldConditions))
	TriggerAddAction(gg_trg_Gold, Trig_GoldActions)
end

-- Trigger: Heal
function Trig_HealConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_HealFunc002A()
	SetUnitLifeBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_LIFE, GetEnumUnit()))
	SetUnitManaBJ(GetEnumUnit(), GetUnitStateSwap(UNIT_STATE_MAX_MANA, GetEnumUnit()))
end

function Trig_HealActions()
	local enumGroup = YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil)
	ForGroupBJ(enumGroup, Trig_HealFunc002A)
	DestroyGroup(enumGroup)
end

function InitTrig_Heal()
	gg_trg_Heal = CreateTrigger()
	DisableTrigger(gg_trg_Heal)
	TriggerRegisterPlayerEventEndCinematic(gg_trg_Heal, Player(0))
	TriggerAddCondition(gg_trg_Heal, Condition(Trig_HealConditions))
	TriggerAddAction(gg_trg_Heal, Trig_HealActions)
end

-- Trigger: ms
function Trig_msConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_msFunc001A()
	SetUnitMoveSpeed(GetEnumUnit(), 522.00)
end

function Trig_msActions()
	local enumGroup = YDWEGetUnitsOfPlayerMatchingNull(GetTriggerPlayer(), nil)
	ForGroupBJ(enumGroup, Trig_msFunc001A)
	DestroyGroup(enumGroup)
end

function InitTrig_ms()
	gg_trg_ms = CreateTrigger()
	DisableTrigger(gg_trg_ms)
	TriggerRegisterPlayerChatEvent(gg_trg_ms, Player(0), "-ms", true)
	TriggerAddCondition(gg_trg_ms, Condition(Trig_msConditions))
	TriggerAddAction(gg_trg_ms, Trig_msActions)
end

-- Trigger: fog
function Trig_fogConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_fogActions()
	FogMaskEnableOff()
	FogEnableOff()
end

function InitTrig_fog()
	gg_trg_fog = CreateTrigger()
	DisableTrigger(gg_trg_fog)
	TriggerRegisterPlayerChatEvent(gg_trg_fog, Player(0), "-fog", true)
	TriggerAddCondition(gg_trg_fog, Condition(Trig_fogConditions))
	TriggerAddAction(gg_trg_fog, Trig_fogActions)
end

-- Trigger: foggy
function Trig_foggyConditions()
	return GetTriggerPlayer() == udg_ORPGamer
end

function Trig_foggyActions()
	FogEnableOn()
	FogMaskEnableOn()
end

function InitTrig_foggy()
	gg_trg_foggy = CreateTrigger()
	DisableTrigger(gg_trg_foggy)
	TriggerRegisterPlayerChatEvent(gg_trg_foggy, Player(0), "-foggy", true)
	TriggerAddCondition(gg_trg_foggy, Condition(Trig_foggyConditions))
	TriggerAddAction(gg_trg_foggy, Trig_foggyActions)
end
-- Trigger: roll
function Trig_rollActions()
	DisplayTextToForce(GetPlayersAll(), ((udg_PlayerColor[GetConvertedPlayerId(GetTriggerPlayer())] .. GetPlayerName(GetTriggerPlayer())) .. "|r rolled |cffffcc00") .. (I2S(GetRandomInt(1, 100)) .. " / 100.|r"))
end

function InitTrig_roll()
	gg_trg_roll = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(0), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(1), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(2), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(3), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(4), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(5), "-roll", true)
	TriggerRegisterPlayerChatEvent(gg_trg_roll, Player(6), "-roll", true)
	TriggerAddAction(gg_trg_roll, Trig_rollActions)
end

-- Trigger: delete item
function Trig_delete_itemActions()
	local command = GetEventPlayerChatString()
	local slot = S2I(SubString(command, 2, 3))
	if StringLength(command) ~= 3 or SubString(command, 1, 2) ~= "d" or slot < 1 or slot > bj_MAX_INVENTORY then
		return
	end
	local p = GetTriggerPlayer()
	local selected = CreateGroup()
	GroupEnumUnitsSelected(selected, p, nil)
	ForGroup(selected, function()
		local u = GetEnumUnit()
		local it = UnitItemInSlot(u, slot - 1)
		if GetOwningPlayer(u) == p and it ~= nil then
			RemoveItem(it)
		end
	end)
	DestroyGroup(selected)
end

function InitTrig_delete_item()
	gg_trg_delete_item = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_delete_item, Player(6), "-", false)
	TriggerAddAction(gg_trg_delete_item, Trig_delete_itemActions)
end

-- Trigger: clear
function Trig_clearActions()
	if GetLocalPlayer() == GetTriggerPlayer() then
		ClearTextMessages()
	end
end

function InitTrig_clear()
	gg_trg_clear = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(0), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(1), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(2), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(3), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(4), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(5), "-clear", true)
	TriggerRegisterPlayerChatEvent(gg_trg_clear, Player(6), "-clear", true)
	TriggerAddAction(gg_trg_clear, Trig_clearActions)
end

-- Trigger: zoom
function Trig_zoomActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5, 1000)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B, 2500)
	if SubStringBJ(GetEventPlayerChatString(), 2, 4) == "zm" then
		SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, 2200.00, 1.00)
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  2200")
			DestroyForce(udg_TempForce)
		end
	end
	if SubStringBJ(GetEventPlayerChatString(), 2, 6) == "zoom " then
		if (S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) >= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x13B436D5)) and (S2I(SubStringBJ(GetEventPlayerChatString(), 7, 11)) <= LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xA8E3A26B)) then
			SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, S2R(SubStringBJ(GetEventPlayerChatString(), 7, 11)), 1.00)
			if udg_VKSetup[4] >= 1 then
				udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
				DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  " .. SubStringBJ(GetEventPlayerChatString(), 7, 11))
				DestroyForce(udg_TempForce)
			end
		else
			if S2I(SubStringBJ(GetEventPlayerChatString(), 7, 8)) == 1 then
				ResetToGameCameraForPlayer(GetTriggerPlayer(), 1.00)
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  default")
					DestroyForce(udg_TempForce)
				end
			else
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Camera distance:|r  not valid distance")
					DestroyForce(udg_TempForce)
				end
			end
		end
		FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
		return
	end
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

function InitTrig_zoom()
	gg_trg_zoom = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_zoom, Player(6), "-", false)
	TriggerAddAction(gg_trg_zoom, Trig_zoomActions)
end

-- Trigger: time loop
function Trig_time_loopActions()
	udg_TimeOfGame = udg_TimeOfGame + 1
end

function InitTrig_time_loop()
	gg_trg_time_loop = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_time_loop, 60.00)
	TriggerAddAction(gg_trg_time_loop, Trig_time_loopActions)
end

-- Trigger: time
function Trig_timeConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 5) == "time"
end

function Trig_timeActions()
	DisplayTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), "You played: " .. ("|cffffcc00" .. (I2S(udg_TimeOfGame) .. "|r minutes.")))
end

function InitTrig_time()
	gg_trg_time = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_time, Player(6), "-", false)
	TriggerAddCondition(gg_trg_time, Condition(Trig_timeConditions))
	TriggerAddAction(gg_trg_time, Trig_timeActions)
end

-- Trigger: gameinfo
function Trig_gameinfoConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 9) == "gameinfo"
end

function Trig_gameinfoActions()
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Gold and Experience are distributed to all heroes in the area of 900 from a killed enemy.")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Experience gained = ((Random number between 2 and 5) + ((Enemy Max HP + Enemy Max Mp) / 15) + (Enemy Level)) x Experience Rating) x Experience Rating")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Experience rating = 0.93 + 0.07 for each player.")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Experience is only given for enemies with a difference of 5 levels.\nFor each Level difference between hero and enemy, experience is reduced by 10%.")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Gold is given for each enemy killed according to the following fomula:")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "For enemies from 1 to 10 Level - (Random number from 1 to 2) + (Enemy Level / 2)\nFor enemies from 11 to 20 Level - (Random number from 2 to 3) + (Enemy Level / 2)\nFor enemies between 21 and 30 Level - (Random number between 3 and 5) + (Enemy Level / 2)\nFor enemies between 31 and 40 Level - (Random number between 5 and 7) + (Enemy Level / 2)")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "Gold for Gold Coins - (Random number between 10 and 15) + (Hero Level x 2)")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cff999999Enemy statistics is also based on Players count: damage and attack speed is adjusted.|r")
	DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 120.00, "|cffffcc00--------------------------------------------------------------------------------|r")
end

function InitTrig_gameinfo()
	gg_trg_gameinfo = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_gameinfo, Player(6), "-", false)
	TriggerAddCondition(gg_trg_gameinfo, Condition(Trig_gameinfoConditions))
	TriggerAddAction(gg_trg_gameinfo, Trig_gameinfoActions)
end

-- Trigger: siucide
function Trig_siucideConditions()
	return SubStringBJ(GetEventPlayerChatString(), 2, 8) == "suicide"
end

function Trig_siucideActions()
	KillUnit(udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())])
end

function InitTrig_siucide()
	gg_trg_siucide = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_siucide, Player(6), "-", false)
	TriggerAddCondition(gg_trg_siucide, Condition(Trig_siucideConditions))
	TriggerAddAction(gg_trg_siucide, Trig_siucideActions)
end
function InitAtkDebugCommand()
	if not DEV_MODE then return end
	local trig = CreateTrigger()
	for i = 0, bj_MAX_PLAYERS - 1 do
		TriggerRegisterPlayerChatEvent(trig, Player(i), "-atk", true)
	end
	TriggerAddAction(trig, function()
		local p = GetTriggerPlayer()
		local g = CreateGroup()
		GroupEnumUnitsSelected(g, p, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			DisplayTimedTextToPlayer(p, 0, 0, 30, GetUnitName(u)
				.. ": base " .. BlzGetUnitBaseDamage(u, 0)
				.. " (incl. primary " .. R2S(Stats.primaryAttributeDamage(u)) .. ")"
				.. " dice " .. BlzGetUnitDiceNumber(u, 0) .. "d" .. BlzGetUnitDiceSides(u, 0)
				.. " bonus " .. Stats.attackBonus(u)
				.. " = ATK " .. R2S(Stats.attackDamage(u))
				.. " | ARM " .. R2S(BlzGetUnitArmor(u)))
		end)
		DestroyGroup(g)
	end)
end
-- Trigger: Spawn Souls
function Trig_Spawn_SoulsActions()
	local x, y = GetRectCenterX(gg_rct_WispSpawn), GetRectCenterY(gg_rct_WispSpawn)
	for i = 0, 6 do
		local p = Player(i)
		if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
			SelectUnitForPlayerSingle(CreateUnit(p, FourCC("e000"), x, y, bj_UNIT_FACING), p)
		end
	end
end

function InitTrig_Spawn_Souls()
	gg_trg_Spawn_Souls = CreateTrigger()
	TriggerAddAction(gg_trg_Spawn_Souls, Trig_Spawn_SoulsActions)
end

local function pickHero(heroType)
	local soul = GetTriggerUnit()
	local owner = GetOwningPlayer(soul)
	local i = GetConvertedPlayerId(owner)
	local r = gg_rct_HeroSpawn1stVillage
	RemoveUnit(soul)
	local hx = GetRandomReal(GetRectMinX(r), GetRectMaxX(r))
	local hy = GetRandomReal(GetRectMinY(r), GetRectMaxY(r))
	local hero = CreateUnit(owner, FourCC(heroType), hx, hy, bj_UNIT_FACING)
	SelectUnitForPlayerSingle(hero, owner)
	udg_HeroPlayer[i] = hero
	udg_PetHero[i] = hero
	SetCameraFieldForPlayer(owner, CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	if GetLocalPlayer() == owner then
		PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 0)
	end
	local pet = CreateUnit(owner, FourCC("U002"), GetRectCenterX(r), GetRectCenterY(r), bj_UNIT_FACING)
	udg_Pet[i] = pet
	PetSyncLevel(pet, hero)
	s__Bag_setBagAmount(pet, 2)
	udg_PetShow[i] = 1
end

-- Trigger: Pick Human
function Trig_Pick_HumanConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_HumanActions()
	pickHero("H001")
end

function InitTrig_Pick_Human()
	gg_trg_Pick_Human = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Human, gg_rct_PickHuman)
	TriggerAddCondition(gg_trg_Pick_Human, Condition(Trig_Pick_HumanConditions))
	TriggerAddAction(gg_trg_Pick_Human, Trig_Pick_HumanActions)
end

-- Trigger: Pick Orc
function Trig_Pick_OrcConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_OrcActions()
	pickHero("H004")
end

function InitTrig_Pick_Orc()
	gg_trg_Pick_Orc = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Orc, gg_rct_PickOrc)
	TriggerAddCondition(gg_trg_Pick_Orc, Condition(Trig_Pick_OrcConditions))
	TriggerAddAction(gg_trg_Pick_Orc, Trig_Pick_OrcActions)
end

-- Trigger: Pick MageElf
function Trig_Pick_MageElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_MageElfActions()
	pickHero("H00K")
end

function InitTrig_Pick_MageElf()
	gg_trg_Pick_MageElf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_MageElf, gg_rct_PickHightElf)
	TriggerAddCondition(gg_trg_Pick_MageElf, Condition(Trig_Pick_MageElfConditions))
	TriggerAddAction(gg_trg_Pick_MageElf, Trig_Pick_MageElfActions)
end

-- Trigger: Pick Elf
function Trig_Pick_ElfConditions()
	return GetUnitTypeId(GetTriggerUnit()) == FourCC("e000")
end

function Trig_Pick_ElfActions()
	pickHero("H002")
end

function InitTrig_Pick_Elf()
	gg_trg_Pick_Elf = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Pick_Elf, gg_rct_PickElf)
	TriggerAddCondition(gg_trg_Pick_Elf, Condition(Trig_Pick_ElfConditions))
	TriggerAddAction(gg_trg_Pick_Elf, Trig_Pick_ElfActions)
end
Professions = {}

do
	local SWAP_PUFF = "Abilities\\Spells\\Orc\\FeralSpirit\\feralspirittarget.mdl"
	local SWAP_LIGHT = "Abilities\\Spells\\Human\\Resurrect\\ResurrectTarget.mdl"
	local ORDER_PATROL = 851990
	local MENTOR_RANGE = 200
	local PROBE = "h01T"

	-- Append only, and append only inside each skills list: save v2 stores skill levels in this order.
	-- mentor is the unit type of the one preplaced unit that teaches the profession.
	local PROFESSIONS = {
		{id = "berserk", tier = 1, from = {"H004"}, to = "H00B", book = "I001", mentor = "h01L", minLevel = 10, skills = {"A012", "A00V", "A013"}},
		{id = "shaman", tier = 1, from = {"H004"}, to = "H00F", book = "I002", mentor = "h007", minLevel = 10, skills = {"A00T", "A01R", "A017"}},
		{id = "warlock", tier = 1, from = {"H001"}, to = "H00J", book = "I003", mentor = "h02G", minLevel = 10, skills = {"A01I", "A01J", "A01K"}},
		{id = "enchantress", tier = 1, from = {"H00K"}, to = "H00E", book = "I00Z", mentor = "h01K", minLevel = 10, skills = {"A016", "A01O", "A01P"}},
		{id = "knight", tier = 1, from = {"H001"}, to = "H00A", book = "I004", mentor = "h01L", minLevel = 10, skills = {"A009", "A008", "A00Q"}},
		{id = "battle_druid", tier = 1, from = {"H002"}, to = "H00D", book = "I00X", mentor = "h01O", minLevel = 10, skills = {"A01B", "A01D", "A01E"}},
		{id = "druid", tier = 1, from = {"H002"}, to = "H00G", book = "I00S", mentor = "h02F", minLevel = 10, skills = {"A00R", "A01H", "A00W"}},
		{id = "mage", tier = 1, from = {"H002"}, to = "H00H", book = "I00V", mentor = "h006", minLevel = 10, skills = {"A01M", "A01G", "A018"}},
		{id = "archer", tier = 1, from = {"H00K"}, to = "H00I", book = "I00U", mentor = "h02H", minLevel = 10, skills = {"A01N", "A01L", "A01F"}},
		{id = "cursed", tier = 1, from = {"H00K"}, to = "H00L", book = "I00Y", mentor = "h01R", minLevel = 10, skills = {"A01C", "A019", "A01A"}},
		{id = "bard", tier = 1, from = {"H00K"}, to = "H00C", book = "I00W", mentor = "h02E", minLevel = 10, skills = {"A015", "A00S", "A05T"}},
	}

	-- Same append-only rules; a skill also in the parent row is kept with its level, only granted ones come with the swap.
	-- ult is saved after the skills, so a row with an ult never gets a fifth regular skill.
	local TIER2_PROFESSIONS = {
		{id = "rider", tier = 2, from = {"H00B"}, to = "H00N", mentor = "h2M1", minLevel = 40,
			skills = {"A013", "A2R1", "A2R2", "A2R3"}, ult = "A2R4"},
		{id = "sorcerer", tier = 2, from = {"H00H"}, to = "H00U", mentor = "h2M2", minLevel = 40,
			skills = {"A2S1", "A2S2", "A2S3", "A2S4"}, inherits = {A2S1 = "A01M"}, ult = "A2S5"},
		{id = "prophet", tier = 2, from = {"H00E"}, to = "H00V", mentor = "h2M3", minLevel = 40,
			skills = {"A016", "A2P1", "A2P2", "A2P4"}, ult = "A2P3"},
		{id = "defender", tier = 2, from = {"H00A"}, to = "H00M", mentor = "h2M4", minLevel = 40,
			skills = {"A2D1", "A2D5", "A2D3", "A2D4"}, inherits = {A2D1 = "A008"}, ult = "A2D6"},
		{id = "fallen", tier = 2, from = {"H00A"}, to = "H000", mentor = "h2M5", minLevel = 40,
			skills = {"A2F1", "A2F2", "A2F3", "A2F4"}, inherits = {A2F1 = "A009"}, ult = "A2F5"},
		{id = "paladin", tier = 2, from = {"H00A"}, to = "H00P", mentor = "h2M6", minLevel = 40,
			skills = {"A00Q", "A2L1", "A2L2", "A2L3"}, ult = "A2L4"},
		{id = "overlord", tier = 2, from = {"H00J"}, to = "H003", mentor = "h2M7", minLevel = 40,
			skills = {"A01I", "A2O1", "A2O2", "A2O3"}, ult = "A2O4"},
		{id = "warcrafter", tier = 2, from = {"H00F"}, to = "H2W0", mentor = "h2M8", minLevel = 40,
			skills = {"A01R", "A2W1", "A2W2", "A2W3"}, ult = "A2W6"},
		{id = "seer", tier = 2, from = {"H00F"}, to = "H00S", mentor = "h2M9", minLevel = 40,
			skills = {"A2E1", "A2E2", "A2E3", "A2E4"}, inherits = {A2E1 = "A00T"}, ult = "A2E5"},
		{id = "soul_warden", tier = 2, from = {"H00D"}, to = "H00X", mentor = "h2MA", minLevel = 40,
			skills = {"A2U4", "A2U1", "A2U2", "A2U3"}, inherits = {A2U4 = "A01B"}, ult = "A2U5"},
		{id = "keeper", tier = 2, from = {"H00G"}, to = "H00T", mentor = "h2MB", minLevel = 40,
			skills = {"A2K1", "A2K5", "A2K3", "A2K4"}, inherits = {A2K1 = "A00R"}, ult = "A2K2"},
		{id = "herald", tier = 2, from = {"H00C"}, to = "H00Q", mentor = "h2MC", minLevel = 40,
			skills = {"A2H1", "A2H2", "A2H3", "A2H4"}, inherits = {A2H1 = "A05T"}, ult = "A2H6"},
		{id = "sniper", tier = 2, from = {"H00I"}, to = "H00W", mentor = "h2MD", minLevel = 40,
			skills = {"A01L", "A2N1", "A2N2", "A2N3"}, ult = "A2N5"},
		{id = "damned", tier = 2, from = {"H00L"}, to = "H02L", mentor = "h2ME", minLevel = 40,
			skills = {"A019", "A2M1", "A2M2", "A2M3"}, ult = "A2M4"},
	}

	Professions.MENTOR_RANGE = MENTOR_RANGE
	-- An upgraded skill starts at UPGRADE_LEVEL when its parent was at UPGRADE_FROM or more, else at 1.
	Professions.UPGRADE_FROM = 3
	Professions.UPGRADE_LEVEL = 2

	-- Append only, also inside each skills list: save v2 stores a base hero's learned skill levels in this order.
	local BASE_SKILLS = {
		{hero = "H001", skills = {"A005", "A006"}},
		{hero = "H004", skills = {"A02Z", "A02U"}},
		{hero = "H00K", skills = {"A000", "A001"}},
		{hero = "H002", skills = {"A01S", "A003"}},
	}

	local function isRawcode(code, prefix)
		return type(code) == "string" and #code == 4 and code:sub(1, 1) == prefix and code:match("^%w+$") ~= nil
	end

	local function isPositiveInteger(n)
		return math.type(n) == "integer" and n >= 1
	end

	function Professions.compile(rows)
		local list, byId, byTarget, taught = {}, {}, {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Professions: row " .. i .. " (" .. tostring(row.id) .. ")"
			if type(row.id) ~= "string" or row.id == "" then
				error(name .. ": id must be a non-empty string", 2)
			end
			if byId[row.id] ~= nil then
				error(name .. ": id used twice", 2)
			end
			if not isPositiveInteger(row.tier) then
				error(name .. ": tier must be a positive integer", 2)
			end
			if not isRawcode(row.to, "H") then
				error(name .. ": to is not a hero rawcode", 2)
			end
			if byTarget[row.to] ~= nil then
				error(name .. ": " .. row.to .. " is already the hero of " .. byTarget[row.to].id, 2)
			end
			if (row.book ~= nil or row.tier == 1) and not isRawcode(row.book, "I") then
				error(name .. ": book is not an item rawcode", 2)
			end
			if row.questDone ~= nil and type(row.questDone) ~= "function" then
				error(name .. ": questDone must be a function", 2)
			end
			if type(row.mentor) ~= "string" or #row.mentor ~= 4 or row.mentor:match("^%w+$") == nil then
				error(name .. ": mentor is not a unit rawcode", 2)
			end
			if not isPositiveInteger(row.minLevel) then
				error(name .. ": minLevel must be a positive integer", 2)
			end
			if type(row.from) ~= "table" or #row.from == 0 then
				error(name .. ": from is empty", 2)
			end
			local profession = {
				index = i, id = row.id, tier = row.tier, code = row.to, toId = FourCC(row.to), book = row.book,
				bookId = row.book ~= nil and FourCC(row.book) or nil, mentor = row.mentor, mentorId = FourCC(row.mentor),
				minLevel = row.minLevel, questDone = row.questDone, from = {}, fromIds = {}, skills = {}, skillByCode = {},
			}
			for j = 1, #row.from do
				local code = row.from[j]
				if not isRawcode(code, "H") then
					error(name .. ": from " .. tostring(code) .. " is not a hero rawcode", 2)
				end
				if code == row.to then
					error(name .. ": from and to are the same hero", 2)
				end
				local key = row.mentor .. " " .. code .. " " .. tostring(row.book)
				if taught[key] ~= nil then
					error(name .. ": mentor " .. row.mentor .. " already teaches " .. taught[key] .. " to " .. code .. " for book " .. tostring(row.book), 2)
				end
				taught[key] = row.id
				profession.from[j] = code
				profession.fromIds[j] = FourCC(code)
			end
			if type(row.skills) ~= "table" or #row.skills == 0 then
				error(name .. ": no skills", 2)
			end
			if row.requirements ~= nil then
				error(name .. ": requirements are gone, a profession grants every skill when taken", 2)
			end
			local seen = {}
			for j = 1, #row.skills do
				local code = row.skills[j]
				if not isRawcode(code, "A") then
					error(name .. ": skill " .. tostring(code) .. " is not an ability rawcode", 2)
				end
				if seen[code] then
					error(name .. ": skill " .. code .. " listed twice", 2)
				end
				seen[code] = true
				profession.skills[j] = {code = code, id = FourCC(code), tier = row.tier}
				profession.skillByCode[code] = profession.skills[j]
			end
			local granted = row.granted or row.skills
			if type(granted) ~= "table" or #granted == 0 then
				error(name .. ": granted is empty", 2)
			end
			for j = 1, #granted do
				local skill = profession.skillByCode[granted[j]]
				if skill == nil then
					error(name .. ": granted skill " .. tostring(granted[j]) .. " is not in skills", 2)
				end
				skill.granted = true
			end
			if row.inherits ~= nil and type(row.inherits) ~= "table" then
				error(name .. ": inherits must be a table", 2)
			end
			for upgrade, parent in pairs(row.inherits or {}) do
				local skill = profession.skillByCode[upgrade]
				if skill == nil then
					error(name .. ": inherited skill " .. tostring(upgrade) .. " is not in skills", 2)
				end
				if not isRawcode(parent, "A") then
					error(name .. ": " .. upgrade .. " inherits from " .. tostring(parent) .. ", not an ability rawcode", 2)
				end
				skill.parent = parent
				skill.parentId = FourCC(parent)
			end
			profession.saved = {}
			for j = 1, #profession.skills do
				profession.saved[j] = profession.skills[j]
			end
			if row.ult ~= nil then
				if row.tier < 2 then
					error(name .. ": only tier 2 and up has an ult", 2)
				end
				if not isRawcode(row.ult, "A") then
					error(name .. ": ult " .. tostring(row.ult) .. " is not an ability rawcode", 2)
				end
				if seen[row.ult] then
					error(name .. ": ult " .. row.ult .. " is also a regular skill", 2)
				end
				profession.ult = {code = row.ult, id = FourCC(row.ult), tier = row.tier, ultimate = true}
				profession.saved[#profession.saved + 1] = profession.ult
			end
			byId[row.id] = profession
			byTarget[row.to] = profession
			list[i] = profession
		end
		-- Tier 1 starts from a base hero; tier n from a tier n - 1 profession hero.
		for i = 1, #list do
			local profession = list[i]
			for j = 1, #profession.from do
				local source = byTarget[profession.from[j]]
				local sourceTier = source ~= nil and source.tier or 0
				if sourceTier ~= profession.tier - 1 then
					error("Professions: " .. profession.id .. " (tier " .. profession.tier .. ") cannot start from " .. profession.from[j] .. " (tier " .. sourceTier .. ")", 2)
				end
			end
		end
		-- Lowest tier first, so a parent's skill tiers are known when a kept skill takes its tier.
		local order = {}
		for i = 1, #list do
			order[i] = list[i]
		end
		table.sort(order, function(a, b)
			if a.tier ~= b.tier then
				return a.tier < b.tier
			end
			return a.index < b.index
		end)
		for i = 1, #order do
			local profession = order[i]
			local name = "Professions: " .. profession.id
			for j = 1, #profession.skills do
				local skill = profession.skills[j]
				local keptTier = nil
				for p = 1, #profession.from do
					local parent = byTarget[profession.from[p]]
					local same = parent ~= nil and parent.skillByCode[skill.code] or nil
					if skill.parent ~= nil then
						if parent == nil or parent.skillByCode[skill.parent] == nil then
							error(name .. ": " .. skill.code .. " upgrades " .. skill.parent .. ", which " .. profession.from[p] .. " does not have", 2)
						end
						if same ~= nil then
							error(name .. ": " .. skill.code .. " is kept from " .. parent.id .. " and cannot also be an upgrade", 2)
						end
					elseif same ~= nil then
						if keptTier ~= nil and keptTier ~= same.tier then
							error(name .. ": kept skill " .. skill.code .. " has different tiers in its parents", 2)
						end
						keptTier = same.tier
					end
				end
				if keptTier ~= nil then
					if #profession.from > 1 then
						for p = 1, #profession.from do
							if byTarget[profession.from[p]].skillByCode[skill.code] == nil then
								error(name .. ": kept skill " .. skill.code .. " is missing in " .. profession.from[p], 2)
							end
						end
					end
					if not skill.granted then
						error(name .. ": kept skill " .. skill.code .. " must be granted", 2)
					end
					skill.kept = true
					skill.tier = keptTier
				end
			end
		end
		return list
	end

	function Professions.compileBaseSkills(rows, professionList)
		local isProfession = {}
		for i = 1, #professionList do
			isProfession[professionList[i].code] = true
		end
		local list, byHero = {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Professions: base skills row " .. i .. " (" .. tostring(row.hero) .. ")"
			if not isRawcode(row.hero, "H") then
				error(name .. ": hero is not a hero rawcode", 2)
			end
			if byHero[row.hero] ~= nil then
				error(name .. ": hero listed twice", 2)
			end
			if isProfession[row.hero] then
				error(name .. ": hero is a profession hero", 2)
			end
			if type(row.skills) ~= "table" or #row.skills == 0 then
				error(name .. ": no skills", 2)
			end
			local entry = {code = row.hero, id = FourCC(row.hero), skills = {}}
			local seen = {}
			for j = 1, #row.skills do
				local code = row.skills[j]
				if not isRawcode(code, "A") then
					error(name .. ": skill " .. tostring(code) .. " is not an ability rawcode", 2)
				end
				if seen[code] then
					error(name .. ": skill " .. code .. " listed twice", 2)
				end
				seen[code] = true
				entry.skills[j] = {code = code, id = FourCC(code)}
			end
			byHero[row.hero] = entry
			list[i] = entry
		end
		return list
	end

	-- Rows grouped by mentor in table order; candidates keep table order (the first one whose checks pass wins).
	function Professions.byMentor(list)
		local groups, byCode = {}, {}
		for i = 1, #list do
			local profession = list[i]
			local group = byCode[profession.mentor]
			if group == nil then
				group = {mentor = profession.mentor, mentorId = profession.mentorId, candidates = {}}
				byCode[profession.mentor] = group
				groups[#groups + 1] = group
			end
			group.candidates[#group.candidates + 1] = profession
		end
		return groups
	end

	-- exists = {hero = fn(code), item = fn(code), ability = fn(code), mentors = fn(code) -> placed count}.
	function Professions.verify(list, baseList, exists)
		local problems = {}
		local function need(ok, text)
			if not ok then
				problems[#problems + 1] = text
			end
		end
		local function skills(name, entries)
			for j = 1, #entries do
				need(exists.ability(entries[j].code), name .. ": skill " .. entries[j].code .. " is not an ability")
			end
		end
		for i = 1, #list do
			local profession = list[i]
			local name = "Professions: " .. profession.id
			need(exists.hero(profession.code), name .. ": to " .. profession.code .. " is not a hero type")
			for j = 1, #profession.from do
				need(exists.hero(profession.from[j]), name .. ": from " .. profession.from[j] .. " is not a hero type")
			end
			if profession.book ~= nil then
				need(exists.item(profession.book), name .. ": book " .. profession.book .. " is not an item type")
			end
			local placed = exists.mentors(profession.mentor)
			need(placed == 1, name .. ": mentor " .. profession.mentor .. " is placed " .. placed .. " times on the map, needs exactly 1")
			skills(name, profession.saved)
		end
		for i = 1, #baseList do
			local name = "Professions: base skills of " .. baseList[i].code
			need(exists.hero(baseList[i].code), name .. ": not a hero type")
			skills(name, baseList[i].skills)
		end
		return problems
	end

	local byHero, baseByHero, nextByHero = {}, {}, {}

	function Professions.install(list, baseList)
		Professions.list = list
		Professions.baseList = baseList
		byHero, baseByHero, nextByHero = {}, {}, {}
		for i = 1, #list do
			byHero[list[i].toId] = list[i]
		end
		for i = 1, #list do
			local profession = list[i]
			for j = 1, #profession.fromIds do
				local parent = byHero[profession.fromIds[j]]
				if parent ~= nil then
					local next = nextByHero[parent.toId]
					if next == nil then
						next = {}
						nextByHero[parent.toId] = next
					end
					next[#next + 1] = profession
				end
			end
		end
		for i = 1, #baseList do
			baseByHero[baseList[i].id] = baseList[i]
		end
	end

	local rows = {}
	for i = 1, #PROFESSIONS do
		rows[#rows + 1] = PROFESSIONS[i]
	end
	for i = 1, #TIER2_PROFESSIONS do
		rows[#rows + 1] = TIER2_PROFESSIONS[i]
	end
	local compiled = Professions.compile(rows)
	Professions.install(compiled, Professions.compileBaseSkills(BASE_SKILLS, compiled))

	function Professions.of(heroTypeId)
		return byHero[heroTypeId]
	end

	local NO_SKILLS = {}

	function Professions.nextOf(heroTypeId)
		return nextByHero[heroTypeId] or NO_SKILLS
	end

	-- The skills save v2 stores for a hero type, in save order; learned = true for base skills bought with skill points.
	function Professions.savedSkills(heroTypeId)
		local profession = byHero[heroTypeId]
		if profession ~= nil then
			return profession.saved, false
		end
		local base = baseByHero[heroTypeId]
		if base ~= nil then
			return base.skills, true
		end
		return NO_SKILLS, false
	end

	local function startsFrom(profession, heroTypeId)
		for i = 1, #profession.fromIds do
			if profession.fromIds[i] == heroTypeId then
				return true
			end
		end
		return false
	end

	-- First failing check of one profession: "base", "level", "book" or "quest"; nil when it can be taken.
	function Professions.check(profession, heroTypeId, level, hasItem, questDone)
		if not startsFrom(profession, heroTypeId) then
			return "base"
		end
		if level < profession.minLevel then
			return "level"
		end
		if profession.bookId ~= nil and not hasItem(profession.bookId) then
			return "book"
		end
		if questDone ~= nil and not questDone(profession) then
			return "quest"
		end
		return nil
	end

	-- Candidates share one mentor. The reason reported is the one of the first candidate for this base hero, if any.
	function Professions.choose(candidates, heroTypeId, level, hasItem, questDone)
		local reason, closest = nil, nil
		for i = 1, #candidates do
			local failed = Professions.check(candidates[i], heroTypeId, level, hasItem, questDone)
			if failed == nil then
				return candidates[i]
			end
			if closest == nil or (reason == "base" and failed ~= "base") then
				reason, closest = failed, candidates[i]
			end
		end
		return nil, reason, closest
	end

	function Professions.transitionLevels(profession, oldLevelOf)
		local levels = {}
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			local level = 0
			if skill.granted then
				level = 1
				if skill.kept then
					level = math.max(oldLevelOf(skill.id), 1)
				elseif skill.parentId ~= nil and oldLevelOf(skill.parentId) >= Professions.UPGRADE_FROM then
					level = Professions.UPGRADE_LEVEL
				end
			end
			levels[i] = level
		end
		if profession.ult ~= nil then
			levels[#profession.skills + 1] = 0
		end
		return levels
	end

	-- levels in savedSkills order; a missing ult level (older save codes) leaves the ult locked.
	function Professions.applyLevels(hero, levels)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return
		end
		for i = 1, #profession.skills do
			local id, level = profession.skills[i].id, levels[i] or 0
			if level > 0 then
				if GetUnitAbilityLevel(hero, id) == 0 then
					UnitAddAbility(hero, id)
				end
				if level > 1 then
					SetUnitAbilityLevel(hero, id, level)
				end
			end
		end
		if profession.ult ~= nil then
			Ultimates.set(hero, levels[#profession.skills + 1] or 0)
		end
	end

	function Professions.levelOf(hero, skill)
		if skill.ultimate then
			return Ultimates.level(hero)
		end
		return GetUnitAbilityLevel(hero, skill.id)
	end

	-- Current levels of the hero's profession skills in the row's skills order (0 = not held); nil for a base hero.
	function Professions.skillLevels(hero)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return nil
		end
		local levels = {}
		for i = 1, #profession.skills do
			levels[i] = GetUnitAbilityLevel(hero, profession.skills[i].id)
		end
		return levels
	end

	function Professions.grantSkills(hero)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return
		end
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			if skill.granted and GetUnitAbilityLevel(hero, skill.id) == 0 then
				UnitAddAbility(hero, skill.id)
			end
		end
		if profession.ult ~= nil and GetUnitAbilityLevel(hero, profession.ult.id) == 0 then
			Ultimates.set(hero, 0)
		end
	end

	local function heldItem(unit, itemId)
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and GetItemTypeId(item) == itemId then
				return item
			end
		end
		return nil
	end

	local function joinNames(codes)
		local names = {}
		for i = 1, #codes do
			names[i] = GetObjectName(FourCC(codes[i]))
		end
		return table.concat(names, " or ")
	end

	function Professions.message(reason, profession, mentorId)
		local title = "|cffffcc00" .. GetObjectName(profession.toId) .. "|r"
		if reason == "base" then
			return title .. " can only be learned by: " .. joinNames(profession.from) .. "."
		elseif reason == "level" then
			return title .. " requires hero level " .. profession.minLevel .. "."
		elseif reason == "quest" then
			return title .. ": " .. GetObjectName(profession.mentorId) .. " has a task for you first."
		elseif reason == "ready" then
			return "You can become " .. title .. ". Return to " .. GetObjectName(mentorId) .. "."
		elseif reason == "seek" then
			return "To become " .. title .. ", find " .. GetObjectName(profession.mentorId) .. "."
		end
		return title .. " requires " .. GetObjectName(profession.bookId) .. " in the hero's inventory."
	end

	function Professions.newlyReady(heroTypeId, level, told)
		local ready = {}
		local next = Professions.nextOf(heroTypeId)
		for i = 1, #next do
			if level >= next[i].minLevel and not told[next[i]] then
				told[next[i]] = true
				ready[#ready + 1] = next[i]
			end
		end
		return ready
	end

	function Professions.swap(old, profession)
		local owner = GetOwningPlayer(old)
		local pid = GetConvertedPlayerId(owner)
		local x, y, facing = GetUnitX(old), GetUnitY(old), GetUnitFacing(old)
		local level, xp = GetHeroLevel(old), GetHeroXP(old)
		local levels = Professions.transitionLevels(profession, function(id)
			return GetUnitAbilityLevel(old, id)
		end)
		if profession.bookId ~= nil then
			local book = heldItem(old, profession.bookId)
			if book ~= nil then
				RemoveItem(book)
			end
		end
		local hero = CreateUnit(owner, profession.toId, x, y, facing)
		-- Level before items: a level-1 hero rejects every item that needs a higher level.
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		if xp > GetHeroXP(hero) then
			SetHeroXP(hero, xp, false)
		end
		udg_HeroPlayer[pid] = hero
		udg_PetHero[pid] = hero
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(old, slot)
			if item ~= nil then
				UnitRemoveItem(old, item)
				UnitAddItem(hero, item)
				if UnitItemInSlot(hero, slot) ~= item and UnitHasItem(hero, item) then
					UnitDropItemSlot(hero, item, slot)
				end
			end
		end
		RemoveUnit(old)
		SetUnitPosition(hero, x, y)
		Items.refresh(hero)
		Professions.applyLevels(hero, levels)
		local pet = udg_Pet[pid]
		if pet ~= nil and udg_PetShow[pid] == 1 then
			IssueTargetOrderById(pet, ORDER_PATROL, hero)
		end
		SelectUnitForPlayerSingle(hero, owner)
		if GetLocalPlayer() == owner then
			PanCameraToTimed(x, y, 0.00)
		end
		DestroyEffect(AddSpecialEffect(SWAP_PUFF, x, y))
		local light = AddSpecialEffectTarget(SWAP_LIGHT, hero, "origin")
		local t = CreateTimer()
		TimerStart(t, 2.00, false, function()
			DestroyTimer(t)
			DestroyEffect(light)
		end)
		SetUnitAnimation(hero, "spell")
		QueueUnitAnimation(hero, "stand")
		return hero
	end

	local mentorUnits = {}

	function Professions.mentorOf(profession)
		return mentorUnits[profession.mentor]
	end

	local function guide(unit, current)
		local owner = GetOwningPlayer(unit)
		local next = Professions.nextOf(current.toId)
		for i = 1, #next do
			if GetHeroLevel(unit) >= next[i].minLevel then
				DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message("seek", next[i]))
				local mentor = mentorUnits[next[i].mentor]
				if mentor ~= nil then
					PingMinimapForPlayer(owner, GetUnitX(mentor), GetUnitY(mentor), 5.00)
				end
			end
		end
	end

	local function onEnter(candidates)
		local unit = GetTriggerUnit()
		local owner = GetOwningPlayer(unit)
		if unit ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] then
			return
		end
		-- The swapped-in hero is created next to the mentor and comes into range too.
		local current = byHero[GetUnitTypeId(unit)]
		for i = 1, #candidates do
			if current ~= nil and candidates[i].toId == current.toId then
				guide(unit, current)
				return
			end
		end
		local profession, reason, closest = Professions.choose(candidates, GetUnitTypeId(unit), GetHeroLevel(unit), function(itemId)
			return heldItem(unit, itemId) ~= nil
		end, function(candidate)
			return candidate.questDone == nil or candidate.questDone(unit)
		end)
		if profession == nil then
			DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message(reason, closest))
			return
		end
		Professions.swap(unit, profession)
	end

	local told = {}

	local function onLevel(hero)
		local owner = GetOwningPlayer(hero)
		local current = byHero[GetUnitTypeId(hero)]
		if current == nil or hero ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] then
			return
		end
		local seen = told[hero]
		if seen == nil then
			seen = {}
			told[hero] = seen
		end
		local ready = Professions.newlyReady(current.toId, GetHeroLevel(hero), seen)
		for i = 1, #ready do
			DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message("ready", ready[i], current.mentorId))
		end
	end

	-- Probes object data and the placed mentors; returns the problems and the mentor unit of each mentor type.
	function Professions.verifyInGame(list, baseList)
		local x, y = GetRectCenterX(gg_rct________________110), GetRectCenterY(gg_rct________________110)
		local neutral = Player(PLAYER_NEUTRAL_PASSIVE)
		local probe = CreateUnit(neutral, FourCC(PROBE), x, y, bj_UNIT_FACING)
		local wanted, placed, first = {}, {}, {}
		for i = 1, #list do
			wanted[list[i].mentorId] = true
		end
		local group = CreateGroup()
		for slot = 0, bj_MAX_PLAYER_SLOTS - 1 do
			GroupEnumUnitsOfPlayer(group, Player(slot), nil)
			ForGroup(group, function()
				local unit = GetEnumUnit()
				local typeId = GetUnitTypeId(unit)
				if wanted[typeId] then
					placed[typeId] = (placed[typeId] or 0) + 1
					first[typeId] = first[typeId] or unit
				end
			end)
			GroupClear(group)
		end
		DestroyGroup(group)
		local function memo(probeFn)
			local known = {}
			return function(code)
				if known[code] == nil then
					known[code] = probeFn(FourCC(code))
				end
				return known[code]
			end
		end
		local problems = Professions.verify(list, baseList, {
			hero = memo(function(id)
				local unit = CreateUnit(neutral, id, x, y, bj_UNIT_FACING)
				if unit == nil then
					return false
				end
				local ok = IsUnitType(unit, UNIT_TYPE_HERO)
				RemoveUnit(unit)
				return ok
			end),
			item = memo(function(id)
				local item = CreateItem(id, x, y)
				if item == nil then
					return false
				end
				RemoveItem(item)
				return true
			end),
			ability = memo(function(id)
				if not UnitAddAbility(probe, id) then
					return false
				end
				UnitRemoveAbility(probe, id)
				return true
			end),
			mentors = function(code)
				return placed[FourCC(code)] or 0
			end,
		})
		RemoveUnit(probe)
		local mentors = {}
		for i = 1, #list do
			mentors[list[i].mentor] = first[list[i].mentorId]
		end
		return problems, mentors
	end


	function Professions.init()
		local list = Professions.list
		local problems, mentors = Professions.verifyInGame(list, Professions.baseList)
		if #problems > 0 then
			error(table.concat(problems, "; "))
		end
		mentorUnits = mentors
		local groups = Professions.byMentor(list)
		for i = 1, #groups do
			local candidates = groups[i].candidates
			local trigger = CreateTrigger()
			TriggerRegisterUnitInRange(trigger, mentors[groups[i].mentor], MENTOR_RANGE, nil)
			TriggerAddAction(trigger, function()
				onEnter(candidates)
			end)
		end
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, onLevel)
		OnUnitDeindex(function()
			told[GetIndexedUnit()] = nil
		end)
	end
end
Ultimates = {
	TOME = "I2U1",
	TECH = "R2U0",
	-- Hero level the Ultimate Tome needs for ultimate level n.
	LEVELS = {50, 55, 60},
}

do
	local TOME = FourCC(Ultimates.TOME)
	local TECH = FourCC(Ultimates.TECH)
	local LEARN_EFFECT = "Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl"
	local levels = {}

	-- The next ultimate level a tome gives, or nil and why: "profession", "none", "max" or "level" (plus the hero level needed).
	function Ultimates.plan(profession, current, heroLevel)
		if profession == nil or profession.tier < 2 then
			return nil, "profession"
		end
		if profession.ult == nil then
			return nil, "none"
		end
		local nextLevel = current + 1
		if nextLevel > #Ultimates.LEVELS then
			return nil, "max"
		end
		if heroLevel < Ultimates.LEVELS[nextLevel] then
			return nil, "level", Ultimates.LEVELS[nextLevel]
		end
		return nextLevel
	end

	function Ultimates.message(reason, profession, value)
		if reason == "profession" then
			return "Only tier-2 profession heroes can use the Ultimate Tome."
		elseif reason == "none" then
			return "|cffffcc00" .. GetObjectName(profession.toId) .. "|r has no ultimate yet."
		end
		local name = "|cffffcc00" .. GetAbilityName(profession.ult.id) .. "|r"
		if reason == "max" then
			return name .. " is already at its highest level."
		elseif reason == "level" then
			return name .. " needs hero level " .. value .. " for the next Ultimate Tome."
		elseif reason == "learned" then
			return name .. " is now level " .. value .. "."
		end
		error("Ultimates.message: unknown reason " .. tostring(reason))
	end

	-- 0 = locked: the ability stays on the hero at level 1, dark until the tome is used.
	function Ultimates.level(hero)
		return levels[hero] or 0
	end

	function Ultimates.locked(hero)
		local profession = Professions.of(GetUnitTypeId(hero))
		return profession ~= nil and profession.ult ~= nil and Ultimates.level(hero) == 0
	end

	-- The lock is the player's tech requirement, so it follows the player's one hero.
	local function syncTech(player, unlocked)
		local have = GetPlayerTechCount(player, TECH, true)
		if unlocked and have == 0 then
			SetPlayerTechResearched(player, TECH, 1)
		elseif not unlocked and have > 0 then
			BlzDecPlayerTechResearched(player, TECH, have)
		end
	end

	function Ultimates.set(hero, level)
		local profession = Professions.of(GetUnitTypeId(hero))
		if profession == nil or profession.ult == nil then
			return
		end
		local id = profession.ult.id
		if GetUnitAbilityLevel(hero, id) == 0 then
			UnitAddAbility(hero, id)
		end
		SetUnitAbilityLevel(hero, id, math.max(level, 1))
		levels[hero] = level
		syncTech(GetOwningPlayer(hero), level > 0)
	end

	local function onUse(unit)
		local item = GetManipulatedItem()
		if GetItemTypeId(item) ~= TOME then
			return
		end
		local player = GetOwningPlayer(unit)
		local profession = Professions.of(GetUnitTypeId(unit))
		local nextLevel, reason, need = Ultimates.plan(profession, Ultimates.level(unit), GetHeroLevel(unit))
		if nextLevel == nil then
			DisplayTimedTextToPlayer(player, 0, 0, 20.00, Ultimates.message(reason, profession, need))
			return
		end
		RemoveItem(item)
		Ultimates.set(unit, nextLevel)
		DestroyEffect(AddSpecialEffectTarget(LEARN_EFFECT, unit, "origin"))
		DisplayTimedTextToPlayer(player, 0, 0, 20.00, Ultimates.message("learned", profession, nextLevel))
	end

	function Ultimates.init()
		Events.onUnit(EVENT_PLAYER_UNIT_USE_ITEM, onUse)
		OnUnitDeindex(function()
			levels[GetIndexedUnit()] = nil
		end)
	end
end
Respawn = {}

do
	local deaths = {}

	-- A revive that came first (Resurrection) ends the pending respawn: its dialog goes at once, the sleep returns quietly.
	function Respawn.revived(hero)
		local i = GetConvertedPlayerId(GetOwningPlayer(hero))
		local death = deaths[i]
		if death == nil or death.hero ~= hero or death.done then
			return
		end
		death.done = true
		DestroyTimerDialog(death.dialog)
		PauseTimer(death.timer)
	end

	local function inside(r, x, y)
		return r ~= nil and x >= GetRectMinX(r) and x <= GetRectMaxX(r) and y >= GetRectMinY(r) and y <= GetRectMaxY(r)
	end

	-- A hero who dies inside a zone rect revives at that zone's spawn; a zone with a missing rect is skipped.
	function Respawn.spawnRect(x, y)
		if gg_rct_GravewatchRespawn ~= nil and (inside(gg_rct_DeadlyWay, x, y) or inside(gg_rct_DeadlyWaySouth, x, y)) then
			return gg_rct_GravewatchRespawn
		end
		return gg_rct_HeroSpawn1stVillage
	end

	function Respawn.pending(hero)
		local death = deaths[GetConvertedPlayerId(GetOwningPlayer(hero))]
		return death ~= nil and death.hero == hero and not death.done
	end

	function Trig_RespawnConditions()
		return GetDyingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
	end

	function Trig_RespawnActions()
		local hero = GetDyingUnit()
		local owner = GetOwningPlayer(hero)
		local i = GetConvertedPlayerId(owner)
		local spawn = Respawn.spawnRect(GetUnitX(hero), GetUnitY(hero))
		StartTimerBJ(udg_ReviveHeroSeconds[i], false, 10.00)
		udg_DeathTimer[i] = CreateTimerDialogBJ(GetLastCreatedTimerBJ(), GetPlayerName(owner))
		TimerDialogDisplayForPlayerBJ(true, udg_DeathTimer[i], owner)
		local death = {hero = hero, dialog = udg_DeathTimer[i], timer = udg_ReviveHeroSeconds[i]}
		deaths[i] = death
		TriggerSleepAction(10.00)
		if death.done or deaths[i] ~= death then
			return
		end
		death.done = true
		DestroyTimerDialog(death.dialog)
		if UnitAlive(hero) then
			return
		end
		ReviveHero(hero, GetRectCenterX(spawn), GetRectCenterY(spawn), true)
		if GetLocalPlayer() == owner then
			PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 1.00)
		end
		SelectUnitForPlayerSingle(hero, owner)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl", hero, "origin"))
	end

	function InitTrig_Respawn()
		gg_trg_Respawn = CreateTrigger()
		TriggerRegisterAnyUnitEventBJ(gg_trg_Respawn, EVENT_PLAYER_UNIT_DEATH)
		TriggerAddCondition(gg_trg_Respawn, Condition(Trig_RespawnConditions))
		TriggerAddAction(gg_trg_Respawn, Trig_RespawnActions)
	end
end
-- Trigger: PetToggleShow
--
-- PetShow
-- 0 - hidden
-- 1 - follow
-- 2 - cooldown
local PET_BLINK_TARGET = "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl"
local PET_BLINK_CASTER = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl"

local function petBlinkTo(pet, x, y)
	DestroyEffect(AddSpecialEffect(PET_BLINK_TARGET, GetUnitX(pet), GetUnitY(pet)))
	SetUnitPosition(pet, x, y)
	DestroyEffect(AddSpecialEffectTarget(PET_BLINK_CASTER, pet, "chest"))
end

local function petBlinkToRect(pet, r)
	local x = GetRandomReal(GetRectMinX(r), GetRectMaxX(r))
	local y = GetRandomReal(GetRectMinY(r), GetRectMaxY(r))
	petBlinkTo(pet, x, y)
end

function Trig_PetToggleShowConditions()
	return (IsUnitAliveBJ(udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]) == true) and (udg_PetShow[GetConvertedPlayerId(GetTriggerPlayer())] ~= 2)
end

function Trig_PetToggleShowActions()
	local i = GetConvertedPlayerId(GetTriggerPlayer())
	local pet = udg_Pet[i]
	if udg_PetShow[i] == 0 then
		udg_PetShow[i] = 2
		local hero = udg_PetHero[i]
		petBlinkTo(pet, GetUnitX(hero), GetUnitY(hero))
		TriggerSleepAction(2)
		udg_PetShow[i] = 1
	elseif udg_PetShow[i] == 1 then
		udg_PetShow[i] = 2
		petBlinkToRect(pet, gg_rct________________098)
		TriggerSleepAction(2)
		udg_PetShow[i] = 0
	end
end

function InitTrig_PetToggleShow()
	gg_trg_PetToggleShow = CreateTrigger()
	for i = 0, 6 do
		TriggerRegisterPlayerEventEndCinematic(gg_trg_PetToggleShow, Player(i))
	end
	TriggerAddCondition(gg_trg_PetToggleShow, Condition(Trig_PetToggleShowConditions))
	TriggerAddAction(gg_trg_PetToggleShow, Trig_PetToggleShowActions)
end

local function petDistance(i)
	local hero, pet = udg_PetHero[i], udg_Pet[i]
	local dx, dy = GetUnitX(hero) - GetUnitX(pet), GetUnitY(hero) - GetUnitY(pet)
	return SquareRoot(dx * dx + dy * dy)
end

-- Trigger: PetTPNear
function Trig_PetTPNearActions()
	for i = 1, 7 do
		if petDistance(i) >= 650.00 and udg_PetShow[i] == 1 then
			local hero = udg_PetHero[i]
			local x = GetRandomReal(GetUnitX(hero) - 75.00, GetUnitX(hero) + 75.00)
			local y = GetRandomReal(GetUnitY(hero) - 75.00, GetUnitY(hero) + 75.00)
			petBlinkTo(udg_Pet[i], x, y)
		end
	end
end

function InitTrig_PetTPNear()
	gg_trg_PetTPNear = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetTPNear, 2)
	TriggerAddAction(gg_trg_PetTPNear, Trig_PetTPNearActions)
end

-- Trigger: PetFollow
function Trig_PetFollowActions()
	for i = 1, 7 do
		if petDistance(i) >= 300.00 and udg_PetShow[i] == 1 then
			IssueTargetOrderById(udg_Pet[i], 851990, udg_PetHero[i])
		end
	end
end

function InitTrig_PetFollow()
	gg_trg_PetFollow = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetFollow, 2.00)
	TriggerAddAction(gg_trg_PetFollow, Trig_PetFollowActions)
end

local function petRunAway(owner, message)
	local i = GetConvertedPlayerId(owner)
	DisplayTextToPlayer(owner, 0, 0, message)
	udg_PetShow[i] = 0
	petBlinkToRect(udg_Pet[i], gg_rct________________098)
end

-- Only the hero and the pet put a shown pet to flight; summons and dummies of the owner do not.
local function petFightsWith(u)
	local i = GetConvertedPlayerId(GetOwningPlayer(u))
	return (u == udg_PetHero[i] or u == udg_Pet[i]) and udg_PetShow[i] == 1
end

-- Trigger: PetAfraidAttack
function Trig_PetAfraidAttackConditions()
	return GetOwningPlayer(GetAttacker()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and petFightsWith(GetAttackedUnitBJ())
end

function Trig_PetAfraidAttackActions()
	petRunAway(GetOwningPlayer(GetAttackedUnitBJ()), "|Cffffcc00You can't use a pet during a battle|r")
end

function InitTrig_PetAfraidAttack()
	gg_trg_PetAfraidAttack = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttack, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttack, Condition(Trig_PetAfraidAttackConditions))
	TriggerAddAction(gg_trg_PetAfraidAttack, Trig_PetAfraidAttackActions)
end

-- Trigger: PetAfraidAttaced
function Trig_PetAfraidAttacedConditions()
	return GetOwningPlayer(GetAttackedUnitBJ()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and petFightsWith(GetAttacker())
end

function Trig_PetAfraidAttacedActions()
	petRunAway(GetOwningPlayer(GetAttacker()), "|Cffffcc00You can't use a pet during a battle|r")
end

function InitTrig_PetAfraidAttaced()
	gg_trg_PetAfraidAttaced = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetAfraidAttaced, EVENT_PLAYER_UNIT_ATTACKED)
	TriggerAddCondition(gg_trg_PetAfraidAttaced, Condition(Trig_PetAfraidAttacedConditions))
	TriggerAddAction(gg_trg_PetAfraidAttaced, Trig_PetAfraidAttacedActions)
end

-- Trigger: PetAfraidCast
function Trig_PetAfraidCastActions(caster, _, target)
	local pid = GetConvertedPlayerId(GetOwningPlayer(caster))
	if caster == udg_PetHero[pid] and target ~= nil and GetOwningPlayer(target) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and udg_PetShow[pid] == 1 then
		petRunAway(GetOwningPlayer(caster), "|Cffffcc00You can't use a pet during a battle|r")
	end
end

function InitTrig_PetAfraidCast()
	Spells.onCast(Trig_PetAfraidCastActions)
end

-- Trigger: PetSyncHP
function Trig_PetSyncHPActions()
	for i = 1, 7 do
		if R2I(GetUnitLifePercent(udg_PetHero[i])) >= 5 then
			SetUnitLifePercentBJ(udg_Pet[i], GetUnitLifePercent(udg_PetHero[i]))
			SetUnitManaPercentBJ(udg_Pet[i], GetUnitManaPercent(udg_PetHero[i]))
		end
	end
end

function InitTrig_PetSyncHP()
	gg_trg_PetSyncHP = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_PetSyncHP, 0.50)
	TriggerAddAction(gg_trg_PetSyncHP, Trig_PetSyncHPActions)
end

-- Trigger: PetPotions
function Trig_PetPotionsConditions()
	return GetTriggerUnit() == udg_Pet[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]
end

local PET_POTIONS = {
	[FourCC("I017")] = {life = 125}, [FourCC("I566")] = {life = 300}, [FourCC("I568")] = {life = 600}, [FourCC("I56A")] = {life = 1000},
	[FourCC("I018")] = {mana = 50}, [FourCC("I567")] = {mana = 120}, [FourCC("I569")] = {mana = 240}, [FourCC("I56B")] = {mana = 400},
}

function Trig_PetPotionsActions()
	local hero = udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetTriggerUnit()))]
	local potion = PET_POTIONS[GetItemTypeId(GetManipulatedItem())]
	if potion == nil then
		return
	end
	if potion.life then
		Heal.apply(GetTriggerUnit(), hero, potion.life)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Heal\\HealTarget.mdl", hero, "chest"))
	else
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MANA) + potion.mana)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIma\\AImaTarget.mdl", hero, "chest"))
	end
end

function InitTrig_PetPotions()
	gg_trg_PetPotions = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetPotions, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_PetPotions, Condition(Trig_PetPotionsConditions))
	TriggerAddAction(gg_trg_PetPotions, Trig_PetPotionsActions)
end

-- Trigger: PetTPTown
local PET_TELEPORT = FourCC("A04X")
local PET_TELEPORT_TICK = 0.10
local PET_TELEPORT_TICKS = 50
local PET_TELEPORT_EFFECT = "Abilities\\Spells\\Human\\MassTeleport\\MassTeleportTarget.mdl"
local petTeleporting = {}

function Trig_PetTPTownConditions()
	return GetSpellAbilityId() == PET_TELEPORT
end

-- The hero stands still for 5 s; death, a new hero unit or any lost life cancels and gives the cooldown back.
function Trig_PetTPTownActions()
	local pet = GetTriggerUnit()
	local owner = GetOwningPlayer(pet)
	local i = GetConvertedPlayerId(owner)
	local hero = udg_HeroPlayer[i]
	if petTeleporting[i] then
		return
	end
	if hero == nil or not UnitAlive(hero) then
		BlzEndUnitAbilityCooldown(pet, PET_TELEPORT)
		return
	end
	petTeleporting[i] = true
	BlzPauseUnitEx(hero, true)
	local fx = AddSpecialEffectTarget(PET_TELEPORT_EFFECT, hero, "origin")
	local life = GetWidgetLife(hero)
	local ticks = 0
	local timer = CreateTimer()
	TimerStart(timer, PET_TELEPORT_TICK, true, function()
		ticks = ticks + 1
		local current = GetWidgetLife(hero)
		local interrupted = not UnitAlive(hero) or udg_HeroPlayer[i] ~= hero or current < life - 0.5
		life = math.max(life, current)
		if not interrupted and ticks < PET_TELEPORT_TICKS then
			return
		end
		PauseTimer(timer)
		DestroyTimer(timer)
		DestroyEffect(fx)
		BlzPauseUnitEx(hero, false)
		petTeleporting[i] = nil
		if interrupted then
			BlzEndUnitAbilityCooldown(pet, PET_TELEPORT)
			DisplayTextToPlayer(owner, 0, 0, "|cffffcc00Teleport interrupted|r")
			return
		end
		TeleportPlayerHeroes(owner, Respawn.spawnRect(GetUnitX(hero), GetUnitY(hero)))
	end)
end

function InitTrig_PetTPTown()
	gg_trg_PetTPTown = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetTPTown, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_PetTPTown, Condition(Trig_PetTPTownConditions))
	TriggerAddAction(gg_trg_PetTPTown, Trig_PetTPTownActions)
end

-- Trigger: PetLevel
function Trig_PetLevelConditions()
	return GetLevelingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetLevelingUnit()))]
end

-- SetHeroLevel does nothing while hero XP is suspended; the pet keeps XP suspended so only its hero levels it.
function PetSyncLevel(pet, hero)
	if pet == nil or hero == nil then
		return
	end
	local target = GetHeroLevel(hero) + 5
	SuspendHeroXP(pet, false)
	local level = GetHeroLevel(pet)
	if target > level then
		SetHeroLevel(pet, target, false)
	elseif target < level then
		UnitStripHeroLevel(pet, level - target)
	end
	SuspendHeroXP(pet, true)
end

function Trig_PetLevelActions()
	local hero = GetLevelingUnit()
	PetSyncLevel(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(hero))], hero)
end

function InitTrig_PetLevel()
	gg_trg_PetLevel = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetLevel, EVENT_PLAYER_HERO_LEVEL)
	TriggerAddCondition(gg_trg_PetLevel, Condition(Trig_PetLevelConditions))
	TriggerAddAction(gg_trg_PetLevel, Trig_PetLevelActions)
end

-- Trigger: PetHeroDead
function Trig_PetHeroDeadConditions()
	return GetDyingUnit() == udg_PetHero[GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))]
end

function Trig_PetHeroDeadActions()
	local i = GetConvertedPlayerId(GetOwningPlayer(GetDyingUnit()))
	udg_PetShow[i] = 0
	petBlinkToRect(udg_Pet[i], gg_rct________________110)
end

function InitTrig_PetHeroDead()
	gg_trg_PetHeroDead = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_PetHeroDead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_PetHeroDead, Condition(Trig_PetHeroDeadConditions))
	TriggerAddAction(gg_trg_PetHeroDead, Trig_PetHeroDeadActions)
end
SkillScaling = {
	LEVELS = 5,
}

do
	local ROWS = {
		{code = "A009", kind = "damage", shape = "nuke", stat = "STR", damage = "physical", flat = {50, 70, 85, 100, 120}, k = {1.15, 1.30, 1.40, 1.45, 1.45}},
		{code = "A01J", kind = "damage", shape = "nuke", stat = "INT", flat = {60, 85, 105, 130, 145}, k = {1.30, 1.45, 1.50, 1.60, 1.60}, castTime = 2.0, label = "Magic of Darkness"},
		{code = "A01K", kind = "damage", shape = "drain", stat = "INT", flat = {70, 100, 120, 145, 175}, k = {1.45, 1.60, 1.75, 1.80, 1.80}, selfHeal = 0.5},
		{code = "A01I", kind = "damage", shape = "dot", stat = "INT", flat = {55, 75, 100, 115, 135}, k = {1.15, 1.30, 1.35, 1.45, 1.50}, duration = 3, ticks = 3},
		{code = "A00T", kind = "damage", shape = "nuke", stat = "INT", flat = {55, 75, 100, 120, 135}, k = {1.15, 1.30, 1.35, 1.45, 1.50}, castTime = 1.5, label = "Lightning Strike"},
		{code = "A01H", kind = "damage", shape = "nuke", stat = "INT", flat = {45, 70, 85, 105, 120}, k = {1.00, 1.15, 1.20, 1.30, 1.35}, castTime = 1.5, label = "Storm Magic"},
		{code = "A00W", kind = "damage", shape = "dot", stat = "INT", flat = {85, 120, 150, 195, 225}, k = {1.80, 2.10, 2.25, 2.35, 2.50}, duration = 5, ticks = 5},
		{code = "A01M", kind = "damage", shape = "dot", stat = "INT", flat = {105, 145, 190, 235, 265}, k = {2.20, 2.55, 2.65, 2.80, 2.85}, duration = 3, ticks = 3, castTime = 2.0, label = "Fire Magic"},
		{code = "A01G", kind = "damage", shape = "nuke", stat = "INT", flat = {90, 125, 170, 200, 235}, k = {2.00, 2.20, 2.35, 2.40, 2.55}, castTime = 1.5, label = "Ice Magic"},
		{code = "A01F", kind = "damage", shape = "dot", stat = "AGI", damage = "physical", flat = {70, 100, 130, 160, 180}, k = {1.75, 2.05, 2.20, 2.35, 2.50}, duration = 1.5, ticks = 3},
		{code = "A01N", kind = "damage", shape = "aoe", stat = "AGI", damage = "physical", flat = {30, 40, 55, 60, 75}, k = {0.70, 0.85, 0.90, 1.00, 1.00}, maxTargets = {3, 4, 5, 6, 7}},
		{code = "A01D", kind = "damage", shape = "aoe", stat = "STR", damage = "physical", flat = {35, 50, 70, 80, 100}, k = {0.70, 0.85, 0.85, 0.90, 0.85}},
		{code = "A01C", kind = "damage", shape = "aoe", stat = "INT", flat = {40, 55, 75, 90, 105}, k = {0.85, 1.00, 1.00, 1.05, 1.05}},
		{code = "A05T", kind = "damage", shape = "backstab", stat = "INT", damage = "physical", flat = {60, 85, 115, 135, 160}, k = {1.45, 1.65, 1.75, 1.80, 1.90}},
		{code = "A016", kind = "heal", shape = "heal", stat = "INT", flat = {45, 60, 80, 95, 110}, k = {0.95, 1.10, 1.15, 1.20, 1.25}, castTime = 1.5, label = "Magic of Light"},
		{code = "A01O", kind = "heal", shape = "chain", stat = "INT", flat = {85, 125, 160, 190, 225}, k = {1.95, 2.15, 2.30, 2.40, 2.45}, targets = 3, growth = 1.2, castTime = 2.0, label = "Stream of Light"},
		{code = "A00R", kind = "heal", shape = "hot", stat = "INT", flat = {90, 120, 155, 190, 225}, k = {1.90, 2.15, 2.30, 2.40, 2.45}, duration = 7, ticks = 7},
		{code = "A01R", kind = "heal", shape = "hot", stat = "INT", flat = {65, 95, 125, 155, 180}, k = {1.45, 1.65, 1.75, 1.85, 1.95}, duration = 10, ticks = 10},
		-- Tier 2: levels 1-2 as designed, 3-5 by the tier-2 curve (a list where level 2 is off the curve).
		{code = "A2R1", tier = 2, kind = "damage", shape = "momentum", stat = "STR", damage = "physical", flat = 40, k = {0.40, 0.45, 0.50, 0.55, 0.60}},
		{code = "A2R2", tier = 2, kind = "damage", shape = "trample", stat = "STR", damage = "physical", flat = 95, k = 0.80,
			armor = {-4, -5, -6, -7, -8}, shred = 6, perStack = 0.10},
		{code = "A2S1", tier = 2, kind = "damage", shape = "flamestrike", stat = "INT", flat = 140, k = 1.20, castTime = 1.5,
			second = {kind = "damage", stat = "INT", flat = 80, k = 0.65}},
		{code = "A2S2", tier = 2, kind = "damage", shape = "burst", stat = "INT", flat = 200, k = 1.65},
		{code = "A2S3", tier = 2, kind = "damage", shape = "nova", stat = "INT", flat = 130, k = 1.05},
		{code = "A2D3", tier = 2, kind = "damage", shape = "charge", stat = "ARMOR", damage = "physical", flat = 160, k = 3.5},
		{code = "A2D5", tier = 2, kind = "damage", shape = "slam", stat = "ARMOR", damage = "physical", flat = 120, k = 3.0},
		{code = "A2D4", tier = 2, kind = "damage", shape = "retribution", stat = "STR", flat = {15, 17, 19, 21, 23}, k = {0.10, 0.12, 0.14, 0.16, 0.18}},
		{code = "A2P1", tier = 2, kind = "heal", shape = "sanctuary", stat = "INT", flat = {20, 22, 24, 26, 28}, k = {0.20, 0.22, 0.24, 0.26, 0.28}},
		{code = "A2P4", tier = 2, kind = "damage", shape = "holynova", stat = "INT", flat = 80, k = 0.70,
			second = {kind = "heal", stat = "INT", flat = 120, k = 1.00}},
		{code = "A2F1", tier = 2, kind = "damage", shape = "darkstrike", stat = "ATK", damage = "physical", flat = {145, 165, 180, 195, 215}, k = 0.95,
			second = {kind = "heal", stat = "STR", flat = 40, k = {0.40, 0.45, 0.50, 0.55, 0.60}}},
		{code = "A2L1", tier = 2, kind = "damage", shape = "holyshock", stat = "STR", flat = 95, k = 0.80,
			second = {kind = "heal", stat = "INT", flat = 125, k = 1.75}},
		{code = "A2L2", tier = 2, kind = "damage", shape = "seal", stat = "STR", flat = 125, k = 1.05, duration = 6, ticks = 6,
			second = {kind = "heal", stat = "INT", flat = 190, k = 2.60}},
		{code = "A2L3", tier = 2, kind = "heal", shape = "brand", stat = "INT", flat = {30, 35, 40, 45, 50}, k = {0.50, 0.55, 0.60, 0.65, 0.70}},
		{code = "A2L4", tier = 2, levels = 3, kind = "heal", shape = "aegis", stat = "INT", flat = {300, 350, 400}, k = {3.0, 3.1, 3.2}},
		{code = "A2O1", tier = 2, kind = "damage", shape = "siphon", stat = "INT", flat = 285, k = 2.35},
		{code = "A2O2", tier = 2, kind = "damage", shape = "hex", stat = "INT", flat = 275, k = 2.30, duration = 12, ticks = 12},
		{code = "A2O3", tier = 2, kind = "damage", shape = "radiance", stat = "INT", flat = {10, 11, 12, 13, 14}, k = {0.08, 0.09, 0.10, 0.11, 0.12}},
		{code = "A2W2", tier = 2, kind = "damage", shape = "cloud", stat = "INT", flat = {20, 25, 30, 35, 40}, k = {0.20, 0.25, 0.30, 0.35, 0.40}},
		{code = "A2E1", tier = 2, kind = "damage", shape = "chainlightning", stat = "INT", flat = 220, k = 1.85, castTime = 1.5},
		{code = "A2E2", tier = 2, kind = "damage", shape = "earthsplitter", stat = "INT", flat = 170, k = 1.40},
		{code = "A2E3", tier = 2, kind = "damage", shape = "stormshield", stat = "INT", flat = {10, 11, 12, 13, 14}, k = {0.08, 0.09, 0.10, 0.11, 0.12}},
		{code = "A2E4", tier = 2, kind = "damage", shape = "stormtotem", stat = "INT", flat = {20, 22, 24, 26, 28}, k = {0.15, 0.17, 0.19, 0.21, 0.23}},
		{code = "A2U1", tier = 2, kind = "damage", shape = "leap", stat = "S", damage = "physical", flat = 130, k = 1.10},
		{code = "A2U2", tier = 2, kind = "damage", shape = "maul", stat = "S", damage = "physical", flat = 130, k = 1.05},
		{code = "A2K1", tier = 2, kind = "heal", shape = "lifebloom", stat = "INT", flat = 105, k = 0.85,
			second = {kind = "heal", stat = "INT", flat = 50, k = {0.40, 0.45, 0.50, 0.55, 0.60}}},
		{code = "A2K2", tier = 2, levels = 3, kind = "heal", shape = "grove", stat = "INT", flat = {10, 12, 14}, k = {0.10, 0.12, 0.14}, castTime = 2.0,
			second = {kind = "heal", stat = "INT", flat = {150, 150, 150}, k = {1.50, 1.50, 1.50}}},
		{code = "A2K5", tier = 2, kind = "damage", shape = "swarm", stat = "INT", flat = 180, k = 1.50, duration = 6, ticks = 6},
		{code = "A2K3", tier = 2, kind = "damage", shape = "thornbind", stat = "INT", flat = 195, k = 1.65, castTime = 1.5},
		{code = "A2H1", tier = 2, kind = "damage", shape = "ambush", stat = "AGI", damage = "physical", flat = 170, k = 1.00,
			terms = {{stat = "ATK", k = 0.50}}},
		{code = "A2N1", tier = 2, kind = "damage", shape = "piercing", stat = "AGI", damage = "physical", flat = 250, k = 2.05},
		{code = "A2N2", tier = 2, kind = "damage", shape = "fallback", stat = "AGI", damage = "physical", flat = 190, k = 1.55},
		{code = "A2N3", tier = 2, kind = "damage", shape = "hawk", stat = "AGI", damage = "physical", flat = {15, 17, 19, 21, 23}, k = {0.25, 0.27, 0.29, 0.31, 0.33}},
		{code = "A2M1", tier = 2, kind = "damage", shape = "brand", stat = "INT", flat = 50, k = {0.45, 0.50, 0.55, 0.60, 0.65}},
		{code = "A2M2", tier = 2, kind = "damage", shape = "spirit_drain", stat = "INT", flat = 275, k = 2.30},
		-- Ultimates have 3 levels; levels 4-5 repeat level 3 only to keep the row shape.
		{code = "A2O4", tier = 2, kind = "damage", shape = "plague", stat = "INT", flat = {400, 460, 520, 520, 520}, k = {3.0, 3.1, 3.2, 3.2, 3.2}, castTime = 2.0},
		{code = "A2E5", tier = 2, kind = "damage", shape = "maelstrom", stat = "INT", flat = {45, 50, 55, 55, 55}, k = {0.40, 0.45, 0.50, 0.50, 0.50}, castTime = 2.0},
		{code = "A2R4", tier = 2, kind = "damage", shape = "whirlwind", stat = "STR", damage = "physical", flat = {50, 56, 62, 62, 62}, k = {0.45, 0.50, 0.55, 0.55, 0.55}},
		{code = "A2S5", tier = 2, kind = "damage", shape = "meteor", stat = "INT", flat = {450, 510, 570, 570, 570}, k = {3.6, 3.7, 3.8, 3.8, 3.8}, castTime = 2.0},
		{code = "A2N5", tier = 2, kind = "damage", shape = "deadeye", stat = "AGI", flat = {500, 575, 650, 650, 650}, k = {4.0, 4.1, 4.2, 4.2, 4.2}},
	}

	-- S is the higher of STR and AGI (Soul Warden).
	local STATS = {STR = true, AGI = true, INT = true, ATK = true, ARMOR = true, S = true}
	-- Attack damage and armor grow on their own, so their coefficients stay flat over the levels.
	local GROWS_ALONE = {ATK = true, ARMOR = true}
	local KINDS = {damage = true, heal = true}

	local function round5(x)
		return math.floor(x / 5 + 0.5) * 5
	end

	local function round2(x)
		return math.floor(x * 100 + 0.5) / 100
	end

	-- Tier-2 levels after the first: flat +12 % of level 1 each (rounded to 5), k +0.05 each (+0.01 below 0.5).
	function SkillScaling.curveFlat(flat1)
		local out = {}
		for n = 1, SkillScaling.LEVELS do
			out[n] = n == 1 and flat1 or round5(flat1 * (1 + 0.12 * (n - 1)))
		end
		return out
	end

	function SkillScaling.curveK(k1, stat)
		local step = GROWS_ALONE[stat] and 0 or (k1 >= 0.5 and 0.05 or 0.01)
		local out = {}
		for n = 1, SkillScaling.LEVELS do
			out[n] = round2(k1 + step * (n - 1))
		end
		return out
	end

	function SkillScaling.linear(v1, v2)
		local out = {}
		for n = 1, SkillScaling.LEVELS do
			out[n] = v1 + (v2 - v1) * (n - 1)
		end
		return out
	end

	-- A number for flat or k is its level 1 value; the tier-2 curve gives the rest. Ultimates list their 3 levels.
	local function compileSet(set, name, levels)
		if not KINDS[set.kind] then
			error(name .. ": kind must be damage or heal", 3)
		end
		if not STATS[set.stat] then
			error(name .. ": unknown stat " .. tostring(set.stat), 3)
		end
		if type(set.flat) == "number" then
			set.flat = SkillScaling.curveFlat(set.flat)
		end
		if type(set.k) == "number" then
			set.k = SkillScaling.curveK(set.k, set.stat)
		end
		if type(set.flat) ~= "table" or type(set.k) ~= "table" or #set.flat ~= levels or #set.k ~= levels then
			error(name .. ": needs " .. levels .. " levels", 3)
		end
		set.terms = set.terms or {}
		for i = 1, #set.terms do
			local term = set.terms[i]
			if not STATS[term.stat] then
				error(name .. ": term " .. i .. " has an unknown stat " .. tostring(term.stat), 3)
			end
			if type(term.k) == "number" then
				term.k = SkillScaling.curveK(term.k, term.stat)
			end
			if type(term.k) ~= "table" or #term.k ~= levels then
				error(name .. ": term " .. i .. " needs " .. levels .. " levels", 3)
			end
		end
	end

	function SkillScaling.compile(rows)
		local byCode = {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "SkillScaling: " .. tostring(row.code)
			if byCode[row.code] ~= nil then
				error(name .. " listed twice", 2)
			end
			local levels = row.levels or SkillScaling.LEVELS
			compileSet(row, name, levels)
			if row.second ~= nil then
				compileSet(row.second, name .. " second set", levels)
			end
			if (row.shape == "dot" or row.shape == "hot") and not (row.duration and row.ticks) then
				error(name .. " needs duration and ticks", 2)
			end
			byCode[row.code] = row
		end
		return byCode
	end

	local byCode = SkillScaling.compile(ROWS)

	SkillScaling.ROWS = ROWS

	function SkillScaling.row(code)
		return byCode[code]
	end

	-- Heals return the base amount: Heal.apply adds heal power itself.
	function SkillScaling.compute(set, level, statValue, spellPower, termValues)
		local amount = set.flat[level] + set.k[level] * statValue
		local terms = set.terms
		if terms ~= nil then
			for i = 1, #terms do
				amount = amount + terms[i].k[level] * termValues[i]
			end
		end
		if set.kind == "damage" then
			amount = amount * (1.00 + (spellPower or 0.00))
		end
		return amount
	end

	function SkillScaling.statOf(unit, stat)
		if stat == "STR" then
			return GetHeroStr(unit, true)
		elseif stat == "AGI" then
			return GetHeroAgi(unit, true)
		elseif stat == "ATK" then
			return Stats.attackDamage(unit)
		elseif stat == "ARMOR" then
			return BlzGetUnitArmor(unit)
		elseif stat == "S" then
			return math.max(GetHeroStr(unit, true), GetHeroAgi(unit, true))
		end
		return GetHeroInt(unit, true)
	end

	function SkillScaling.amount(caster, row, level, which)
		local set = which ~= nil and row[which] or row
		local power = set.kind == "damage" and Stats.get(caster, "spellPower") or 0.00
		local termValues = nil
		if #set.terms > 0 then
			termValues = {}
			for i = 1, #set.terms do
				termValues[i] = SkillScaling.statOf(caster, set.terms[i].stat)
			end
		end
		return SkillScaling.compute(set, level, SkillScaling.statOf(caster, set.stat), power, termValues)
	end

	-- Shares of a chain heal: each target gets growth times the previous one, all of them sum to the total.
	function SkillScaling.chainShares(total, targets, growth)
		local weights, sum = {}, 0.00
		for i = 1, targets do
			weights[i] = growth ^ (i - 1)
			sum = sum + weights[i]
		end
		for i = 1, targets do
			weights[i] = total * weights[i] / sum
		end
		return weights
	end
end
HeroPassives = {
	TICK = 1.00,
	BLOCK_CHANCE = 25,
	BLOCK_MINIMUM = 3.00,
}

do
	local SPIRIT_OF_STRUGGLE = {0.08, 0.10, 0.12, 0.14, 0.16}
	local DRUID_BLOCK = {5.0, 7.5, 10.0, 12.5, 15.0}
	local BRAND_OF_LIGHT = {0.04, 0.05, 0.06, 0.07, 0.08}

	function HeroPassives.spiritBonus(level, baseStr)
		return math.floor(SPIRIT_OF_STRUGGLE[level] * baseStr + 0.5)
	end

	function HeroPassives.brandBonus(level, base)
		return math.floor(BRAND_OF_LIGHT[level] * base + 0.5)
	end

	function HeroPassives.steelArmor(level, str)
		return level + HeroPassives.steelArmorFromStr(str)
	end

	function HeroPassives.steelArmorFromStr(str)
		return 0.04 * str
	end

	function HeroPassives.courage(level, str)
		return math.floor(level + 1 + 0.02 * str + 0.5)
	end

	function HeroPassives.druidBlock(level, str)
		return DRUID_BLOCK[level] + 0.10 * str
	end

	function HeroPassives.blocked(amount, block, minimum)
		if amount <= minimum then
			return amount
		end
		return math.max(amount - block, minimum)
	end

	-- In this order: Spirit of Struggle and Brand of Light change stats, the others (and Steel Armor after them) read them. Base stats keep a bonus from feeding itself.
	local FIELDS = {
		{code = "A01E", field = "Istr", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.spiritBonus(level, GetHeroStr(hero, false))
		end},
		{code = "A2L3", field = "Istr", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.brandBonus(level, GetHeroStr(hero, false))
		end},
		{code = "A2L3", field = "Iint", int = true, reapply = true, value = function(hero, level)
			return HeroPassives.brandBonus(level, GetHeroInt(hero, false))
		end},

		{code = "A00Q", field = "Roa2", int = true, value = function(hero, level)
			return HeroPassives.courage(level, GetHeroStr(hero, true))
		end},
	}
	for i = 1, #FIELDS do
		FIELDS[i].id = FourCC(FIELDS[i].code)
	end
	local DRUID_ARMOUR = FourCC("A01B")
	local STEEL_ARMOR = FourCC("A008")

	local applied = {}

	-- A stat bonus takes a new field value only when the ability level changes, so step away and back.
	local function reapply(hero, id, level)
		local other = level < 5 and level + 1 or level - 1
		SetUnitAbilityLevel(hero, id, other)
		SetUnitAbilityLevel(hero, id, level)
	end

	-- Steel Armor's aura reads its object data (the flat part, level), never a per-unit field, so the STR part goes into
	-- the unit's base defense as a tracked delta.
	local function refreshSteelArmor(hero)
		local level = GetUnitAbilityLevel(hero, STEEL_ARMOR)
		local bonus = level > 0 and HeroPassives.steelArmorFromStr(GetHeroStr(hero, true)) or 0.00
		UnitDeltas.set(hero, "A008", "armor", bonus)
	end

	function HeroPassives.refresh(hero)
		if hero == nil or GetUnitTypeId(hero) == 0 then
			return
		end
		local state = applied[hero]
		if state == nil then
			state = {}
			applied[hero] = state
		end
		for i = 1, #FIELDS do
			local row = FIELDS[i]
			local level = GetUnitAbilityLevel(hero, row.id)
			if level > 0 then
				local value = row.value(hero, level)
				local key = row.code .. row.field
				local last = state[key]
				if last == nil or last.level ~= level or last.value ~= value then

					local ability = BlzGetUnitAbility(hero, row.id)
					if row.int then
						BlzSetAbilityIntegerLevelField(ability, row.handle, level - 1, value)
					else
						BlzSetAbilityRealLevelField(ability, row.handle, level - 1, value)
					end
					if row.reapply then
						reapply(hero, row.id, level)
					end

					state[key] = {level = level, value = value}
				end
			end
		end
		refreshSteelArmor(hero)
		Defender.refreshBulwark(hero)
		Fallen.refresh(hero)
		SoulWarden.refresh(hero)
	end

	local function onBeforeDamage(event)
		if not event.isAttack or event.target == nil then
			return
		end
		local level = GetUnitAbilityLevel(event.target, DRUID_ARMOUR)
		if level == 0 or GetRandomInt(1, 100) > HeroPassives.BLOCK_CHANCE then
			return
		end
		event.amount = HeroPassives.blocked(event.amount, HeroPassives.druidBlock(level, GetHeroStr(event.target, true)), HeroPassives.BLOCK_MINIMUM)
	end

	local function refreshHeroes()
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and UnitAlive(hero) then
				HeroPassives.refresh(hero)
			end
		end
	end

	function HeroPassives.init()
		for i = 1, #FIELDS do
			local row = FIELDS[i]
			if row.int then
				row.handle = ConvertAbilityIntegerLevelField(FourCC(row.field))
			else
				row.handle = ConvertAbilityRealLevelField(FourCC(row.field))
			end
		end
		Damage.onBefore(onBeforeDamage)
		Items.onChanged(HeroPassives.refresh)
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, HeroPassives.refresh)
		OnUnitDeindex(function()
			applied[GetIndexedUnit()] = nil
		end)
		TimerStart(CreateTimer(), HeroPassives.TICK, true, refreshHeroes)
	end
end
Spells.register("A005", function(caster, target)
	Damage.deal(caster, target, BlzGetUnitArmor(caster) * 10, Damage.PHYSICAL)
end)
Spells.register("A01S", function(caster, target, level)
	Damage.deal(caster, target, Stats.attackDamage(caster) * (1.75 + 0.25 * level), Damage.PHYSICAL)
end)

-- The missile and 0.1 s stun come from the dummy copy A3E1; the damage lands when its missile (800/s) arrives.
Spells.register("A003", function(caster, target, level)
	local stats = GetHeroStr(caster, true) + GetHeroAgi(caster, true) + GetHeroInt(caster, true)
	local damage = stats * (0.80 + 0.20 * level) * (Stats.get(caster, "spellPower") + 1.00)
	local dx = GetUnitX(target) - GetUnitX(caster)
	local dy = GetUnitY(target) - GetUnitY(caster)
	DummyCast.target(caster, "A3E1", level, "thunderbolt", target)
	local hit = CreateTimer()
	TimerStart(hit, SquareRoot(dx * dx + dy * dy) / 800.00, false, function()
		DestroyTimer(hit)
		Damage.deal(caster, target, damage, Damage.ELEMENTAL)
	end)
end, {castTime = 1.00, label = "Nature Strike"})
do
	local BOLT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local HEAL = "Abilities\\Spells\\Orc\\HealingWave\\HealingWaveTarget.mdl"

	Spells.register("A001", function(caster, target, level)
		local base = GetHeroInt(caster, true) + 10.00 * level
		DestroyEffect(AddSpecialEffectTarget(BOLT, target, "origin"))
		Damage.deal(caster, target, base * (Stats.get(caster, "spellPower") + 1.00), Damage.ELEMENTAL)
	end, {castTime = 1.00, label = "Magic Strike"})

	Spells.register("A000", function(caster, target, level)
		DestroyEffect(AddSpecialEffectTarget(HEAL, target, "origin"))
		Heal.apply(caster, target, GetHeroInt(caster, true) + 10.00 * level)
	end, {castTime = 1.00, label = "Weak Healing"})
end
do
	local BACKSTAB_WINDOW = 3.00
	local LIGHTNING_TIME = 0.50
	local backstabs = {}

	-- Looks the stock base gave before the skill moved onto Channel: a dummy copy of the old ability, or art and lightning.
	local LOOKS = {
		A00T = {lightning = "CLPB", art = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"},
		A01J = {dummy = "A3E2", order = "thunderbolt"},
		A01H = {dummy = "A3E3", order = "thunderbolt"},
		A01G = {dummy = "A3E4", order = "acidbomb"},
		A01M = {dummy = "A3E5", order = "shadowstrike"},
		A016 = {art = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"},
		A01O = {lightning = "HWPB", bounce = "HWSB", art = "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl"},
	}

	local function kindOf(row)
		return row.damage == "physical" and Damage.PHYSICAL or Damage.ELEMENTAL
	end

	local function isEnemy(caster, target)
		return target ~= nil and UnitAlive(target) and IsUnitEnemy(target, GetOwningPlayer(caster))
	end

	local function overTime(row, fn)
		local t = CreateTimer()
		local tick = 0
		TimerStart(t, row.duration / row.ticks, true, function()
			tick = tick + 1
			if not fn() or tick >= row.ticks then
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	local function areaOf(caster, row, level, fallback)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		return radius > 0 and radius or fallback
	end

	local function flash(kind, from, to)
		local bolt = AddLightningEx(kind, true, GetUnitX(from), GetUnitY(from), BlzGetUnitZ(from) + 60.00,
			GetUnitX(to), GetUnitY(to), BlzGetUnitZ(to) + 60.00)
		local t = CreateTimer()
		TimerStart(t, LIGHTNING_TIME, false, function()
			DestroyTimer(t)
			DestroyLightning(bolt)
		end)
	end

	local function show(look, caster, target, level)
		if look == nil or target == nil or not UnitAlive(target) then
			return
		end
		if look.lightning ~= nil then
			flash(look.lightning, caster, target)
		end
		if look.art ~= nil then
			DestroyEffect(AddSpecialEffectTarget(look.art, target, "origin"))
		end
		if look.dummy ~= nil then
			DummyCast.target(caster, look.dummy, level, look.order, target)
		end
	end

	local SHAPES = {}

	function SHAPES.nuke(row, caster, target, level)
		if isEnemy(caster, target) then
			Damage.deal(caster, target, SkillScaling.amount(caster, row, level), kindOf(row))
		end
	end

	function SHAPES.dot(row, caster, target, level)
		if not isEnemy(caster, target) then
			return
		end
		local perTick = SkillScaling.amount(caster, row, level) / row.ticks
		local kind = kindOf(row)
		overTime(row, function()
			if not UnitAlive(target) then
				return false
			end
			Damage.deal(caster, target, perTick, kind)
			return true
		end)
	end

	function SHAPES.aoe(row, caster, target, level)
		local amount = SkillScaling.amount(caster, row, level)
		local kind = kindOf(row)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), areaOf(caster, row, level, 250.00), Targets.enemiesOf(caster))
		local count = row.maxTargets and math.min(#list, row.maxTargets[level]) or #list
		for i = 1, count do
			Damage.deal(caster, list[i].unit, amount, kind)
		end
	end

	-- Death Coil also lets the Warlock target himself; the self-heal comes either way, without spell power.
	function SHAPES.drain(row, caster, target, level)
		if target ~= caster and isEnemy(caster, target) then
			Damage.deal(caster, target, SkillScaling.amount(caster, row, level), kindOf(row))
		end
		local base = SkillScaling.compute(row, level, SkillScaling.statOf(caster, row.stat), 0.00)
		Heal.apply(caster, caster, base * row.selfHeal)
	end

	-- Holy Light base: the engine also lets enemy undead be targeted; the spell only heals, so they are left alone.
	function SHAPES.heal(row, caster, target, level)
		if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		Heal.apply(caster, target, SkillScaling.amount(caster, row, level))
	end

	function SHAPES.hot(row, caster, target, level)
		if target == nil or not UnitAlive(target) then
			return
		end
		local perTick = SkillScaling.amount(caster, row, level) / row.ticks
		overTime(row, function()
			if not UnitAlive(target) then
				return false
			end
			Heal.apply(caster, target, perTick)
			return true
		end)
	end

	function SHAPES.chain(row, caster, target, level)
		if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local shares = SkillScaling.chainShares(SkillScaling.amount(caster, row, level), row.targets, row.growth)
		local radius = areaOf(caster, row, level, 500.00)
		local owner = GetOwningPlayer(caster)
		local healed = {}
		local look = LOOKS[row.code]
		local from, current = caster, target
		for i = 1, row.targets do
			if look ~= nil then
				flash(i == 1 and look.lightning or look.bounce, from, current)
				DestroyEffect(AddSpecialEffectTarget(look.art, current, "origin"))
			end
			Heal.apply(caster, current, shares[i])
			healed[current] = true
			local bounce = Targets.near(GetUnitX(current), GetUnitY(current), radius, function(u)
				return not healed[u] and UnitAlive(u) and not IsUnitEnemy(u, owner) and not IsUnitHidden(u)
					and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
					and GetUnitState(u, UNIT_STATE_LIFE) < GetUnitState(u, UNIT_STATE_MAX_LIFE)
			end)[1]
			if bounce == nil then
				return
			end
			from, current = current, bounce.unit
		end
	end

	-- Wind Walk breaks when the attack lands, so the buff is checked when the attack starts and the bonus follows the hit.
	local function onAttacked(target)
		local attacker = GetAttacker()
		local row = SkillScaling.row("A05T")
		local level = GetUnitAbilityLevel(attacker, row.id)
		if level > 0 and GetUnitAbilityLevel(attacker, FourCC("BOwk")) > 0 then
			backstabs[attacker] = {target = target, level = level, at = Clock.now()}
		end
	end

	local function onDamage(event)
		local pending = backstabs[event.source]
		if pending == nil or not event.isAttack or pending.target ~= event.target then
			return
		end
		backstabs[event.source] = nil
		if Clock.now() - pending.at <= BACKSTAB_WINDOW then
			local row = SkillScaling.row("A05T")
			Damage.deal(event.source, event.target, SkillScaling.amount(event.source, row, pending.level), kindOf(row))
		end
	end

	for i = 1, #SkillScaling.ROWS do
		local row = SkillScaling.ROWS[i]
		row.id = FourCC(row.code)
		local shape = SHAPES[row.shape]
		if shape then
			local look = LOOKS[row.code]
			local opts = row.castTime ~= nil and {castTime = row.castTime, label = row.label} or nil
			Spells.register(row.code, function(caster, target, level)
				shape(row, caster, target, level)
				if row.shape ~= "chain" then
					show(look, caster, target, level)
				end
			end, opts)
		end
	end
	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
	Damage.onAfter(onDamage)
end
Rider = {
	MAX_STACKS = 5,
	WINDOW = 3.00,
	WHIRL_STEP = 0.50,
}

do
	local MOMENTUM = FourCC("A2R1")
	local CLEAVE = FourCC("A2R3")
	local cleaveFactor = nil
	local WHIRL_EFFECT = "Abilities\\Spells\\NightElf\\Cyclone\\CycloneTarget.mdl"
	local CRUSH_EFFECT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local states = {}
	local whirls = {}

	-- The attack that finds the stacks full is the Crushing Blow; it resets them instead of adding one.
	function Rider.step(state, now)
		if state.at == nil or now - state.at > Rider.WINDOW then
			state.stacks = 0
		end
		state.at = now
		if state.stacks >= Rider.MAX_STACKS then
			state.stacks = 0
			return true
		end
		state.stacks = state.stacks + 1
		return false
	end

	function Rider.take(state, now)
		local stacks = 0
		if state.at ~= nil and now - state.at <= Rider.WINDOW then
			stacks = state.stacks
		end
		state.stacks = 0
		return stacks
	end

	function Rider.trampleMultiplier(stacks, perStack)
		return 1.00 + perStack * stacks
	end

	local function stateOf(unit)
		local state = states[unit]
		if state == nil then
			state = {stacks = 0}
			states[unit] = state
		end
		return state
	end

	function Rider.stacks(unit)
		local state = states[unit]
		if state == nil or state.at == nil or Clock.now() - state.at > Rider.WINDOW then
			return 0
		end
		return state.stacks
	end

	-- Stock cleave splashes the original hit only, so the bonus reaches the cleave targets by script.
	local function crush(rider, target, level)
		local row = SkillScaling.row("A2R1")
		local bonus = SkillScaling.amount(rider, row, level)
		DestroyEffect(AddSpecialEffectTarget(CRUSH_EFFECT, target, "origin"))
		Damage.deal(rider, target, bonus, Damage.PHYSICAL)
		local cleave = GetUnitAbilityLevel(rider, CLEAVE)
		if cleave == 0 then
			return
		end
		local ability = BlzGetUnitAbility(rider, CLEAVE)
		local factor = BlzGetAbilityRealLevelField(ability, cleaveFactor, cleave - 1)
		local radius = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_AREA_OF_EFFECT, cleave - 1)
		local list = Targets.near(GetUnitX(target), GetUnitY(target), radius, Targets.enemiesOf(rider))
		for i = 1, #list do
			if list[i].unit ~= target then
				Damage.deal(rider, list[i].unit, bonus * factor, Damage.PHYSICAL)
			end
		end
	end

	local function onDamage(event)
		if not event.isAttack or event.source == nil then
			return
		end
		local level = GetUnitAbilityLevel(event.source, MOMENTUM)
		if level == 0 or not IsUnitEnemy(event.target, GetOwningPlayer(event.source)) then
			return
		end
		if Rider.step(stateOf(event.source), Clock.now()) then
			crush(event.source, event.target, level)
		end
	end

	local function trample(caster, _, level)
		local row = SkillScaling.row("A2R2")
		local stacks = Rider.take(stateOf(caster), Clock.now())
		local amount = SkillScaling.amount(caster, row, level) * Rider.trampleMultiplier(stacks, row.perStack)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), radius, Targets.enemiesOf(caster))
		for i = 1, #list do
			Damage.deal(caster, list[i].unit, amount, Damage.PHYSICAL)
			UnitDeltas.timed(list[i].unit, "armor", row.armor[level], row.shred)
		end
	end

	function Rider.whirlPulses(duration)
		return math.floor(duration / Rider.WHIRL_STEP + 0.5)
	end

	function Rider.whirling(unit)
		return whirls[unit] ~= nil
	end

	-- No stock spin (Bladestorm makes the hero spell immune): an effect shows it, the pulses are the damage.
	local function whirlwind(caster, _, level)
		local row = SkillScaling.row("A2R4")
		local ability = BlzGetUnitAbility(caster, row.id)
		local radius = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local pulses = Rider.whirlPulses(BlzGetAbilityRealLevelField(ability, ABILITY_RLF_DURATION_HERO, level - 1))
		local old = whirls[caster]
		if old ~= nil then
			PauseTimer(old.timer)
			DestroyTimer(old.timer)
			DestroyEffect(old.effect)
		end
		local t = CreateTimer()
		local whirl = {timer = t, effect = AddSpecialEffectTarget(WHIRL_EFFECT, caster, "origin")}
		whirls[caster] = whirl
		local done = 0
		TimerStart(t, Rider.WHIRL_STEP, true, function()
			done = done + 1
			if UnitAlive(caster) then
				local amount = SkillScaling.amount(caster, row, level)
				local list = Targets.near(GetUnitX(caster), GetUnitY(caster), radius, Targets.enemiesOf(caster))
				for i = 1, #list do
					Damage.deal(caster, list[i].unit, amount, Damage.PHYSICAL)
				end
			end
			if done >= pulses or not UnitAlive(caster) then
				PauseTimer(t)
				DestroyTimer(t)
				DestroyEffect(whirl.effect)
				if whirls[caster] == whirl then
					whirls[caster] = nil
				end
			end
		end)
	end

	Spells.register("A2R2", trample)
	Spells.register("A2R4", whirlwind)
	Damage.onAfter(onDamage)

	function Rider.init()
		cleaveFactor = ConvertAbilityRealLevelField(FourCC("nca1"))
		OnUnitDeindex(function()
			states[GetIndexedUnit()] = nil
		end)
	end
end
Sorcerer = {
	FIRE = "fire",
	FROST = "frost",
	THERMAL_SHOCK = 1.30,
	NOVA_MAIN = 1.50,
	BURST_PLAIN = 1.25,
	BURST_BURN = 0.30,
	FLAME_DELAY = 0.80,
	BURN_TIME = 3.00,
	BURN_TICKS = 3,
	CHILL_TIME = 4.50,
	MAX_ALLIES = 4,
	AURA_RANGE = 900.00,
	METEOR_DELAY = 1.50,
	METEOR_BURN = 0.25,
	METEOR_BURN_TIME = 4.00,
	METEOR_BURN_TICKS = 4,
}

do
	local ARCANE_AURA = FourCC("A2S4")
	local BURST_STUN = "A2S6"
	local FLAME_EFFECT = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrike1.mdl"
	local FLAME_TARGET = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrikeTarget.mdl"
	local FLAME_EMBERS = "Abilities\\Spells\\Human\\FlameStrike\\FlameStrikeEmbers.mdl"
	local METEOR_STUN = "A2S7"
	local METEOR_EFFECT = "Units\\Demon\\Infernal\\InfernalBirth.mdl"
	local GROUND_FIRE = "Environment\\LargeBuildingFire\\LargeBuildingFire1.mdl"
	local AURA_POWER ={0.03, 0.04, 0.05, 0.06, 0.07}
	local attunement = {}

	-- Thermal Shock: fire on a chilled enemy or frost on a burning one.
	function Sorcerer.shock(element, burning, chilled)
		if (element == Sorcerer.FIRE and chilled) or (element == Sorcerer.FROST and burning) then
			return Sorcerer.THERMAL_SHOCK
		end
		return 1.00
	end

	-- Returns the damage multiplier and the burn share of one Elemental Burst for the attunement it spends.
	function Sorcerer.burst(element)
		if element == Sorcerer.FIRE then
			return 1.00, Sorcerer.BURST_BURN
		elseif element == Sorcerer.FROST then
			return 1.00, 0.00
		end
		return Sorcerer.BURST_PLAIN, 0.00
	end

	function Sorcerer.auraPower(level, allies)
		return AURA_POWER[level] * math.min(allies, Sorcerer.MAX_ALLIES)
	end

	function Sorcerer.attunement(unit)
		return attunement[unit]
	end

	function Sorcerer.attune(unit, element)
		attunement[unit] = element
	end

	local function burning(u)
		return SkillMarks.get(u, "sorcerer_burn") ~= nil
	end

	local function chilled(u)
		return SkillMarks.get(u, "sorcerer_chill") ~= nil
	end

	-- Longer than the stock 3 s slow: covers Flamestrike's cast point, cast time and landing delay.
	local function chill(u)
		SkillMarks.add(u, "sorcerer_chill", {duration = Sorcerer.CHILL_TIME})
	end

	local function burn(caster, target, total)
		SkillMarks.add(target, "sorcerer_burn", {duration = Sorcerer.BURN_TIME})
		local perTick = total / Sorcerer.BURN_TICKS
		local t = CreateTimer()
		local tick = 0
		TimerStart(t, Sorcerer.BURN_TIME / Sorcerer.BURN_TICKS, true, function()
			tick = tick + 1
			if UnitAlive(target) then
				Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
			end
			if tick >= Sorcerer.BURN_TICKS or not UnitAlive(target) then
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	local function areaOf(caster, id, level)
		return BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
	end

	local function flamestrike(caster, _, level, x, y)
		local row = SkillScaling.row("A2S1")
		attunement[caster] = Sorcerer.FIRE
		local radius = areaOf(caster, row.id, level)
		local mark = AddSpecialEffect(FLAME_TARGET, x, y)
		local t = CreateTimer()
		TimerStart(t, Sorcerer.FLAME_DELAY, false, function()
			DestroyTimer(t)
			DestroyEffect(mark)
			if GetUnitTypeId(caster) == 0 then
				return
			end
			DestroyEffect(AddSpecialEffect(FLAME_EFFECT, x, y))
			local embers = AddSpecialEffect(FLAME_EMBERS, x, y)
			local fade = CreateTimer()
			TimerStart(fade, Sorcerer.BURN_TIME, false, function()
				DestroyTimer(fade)
				DestroyEffect(embers)
			end)
			local impact = SkillScaling.amount(caster, row, level)
			local burnTotal = SkillScaling.amount(caster, row, level, "second")
			local list = Targets.near(x, y, radius, Targets.enemiesOf(caster))
			for i = 1, #list do
				local u = list[i].unit
				Damage.deal(caster, u, impact * Sorcerer.shock(Sorcerer.FIRE, false, chilled(u)), Damage.ELEMENTAL)
				if UnitAlive(u) then
					burn(caster, u, burnTotal)
				end
			end
		end)
	end

	local function frostNova(caster, target, level)
		if target == nil or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2S3")
		attunement[caster] = Sorcerer.FROST
		local amount = SkillScaling.amount(caster, row, level)
		local list = Targets.near(GetUnitX(target), GetUnitY(target), areaOf(caster, row.id, level), Targets.enemiesOf(caster))
		local hitMain = false
		for i = 1, #list do
			local u = list[i].unit
			local main = u == target and Sorcerer.NOVA_MAIN or 1.00
			hitMain = hitMain or u == target
			Damage.deal(caster, u, amount * main * Sorcerer.shock(Sorcerer.FROST, burning(u), false), Damage.ELEMENTAL)
			chill(u)
		end
		if not hitMain and UnitAlive(target) then
			Damage.deal(caster, target, amount * Sorcerer.NOVA_MAIN * Sorcerer.shock(Sorcerer.FROST, burning(target), false), Damage.ELEMENTAL)
			chill(target)
		end
	end

	local function elementalBurst(caster, _, level)
		local row = SkillScaling.row("A2S2")
		local element = attunement[caster]
		attunement[caster] = nil
		local multiplier, burnShare = Sorcerer.burst(element)
		local amount = SkillScaling.amount(caster, row, level) * multiplier
		local x, y = GetUnitX(caster), GetUnitY(caster)
		local list = Targets.near(x, y, areaOf(caster, row.id, level), Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			Damage.deal(caster, u, amount, Damage.ELEMENTAL)
			if burnShare > 0 and UnitAlive(u) then
				burn(caster, u, amount * burnShare)
			end
			if element == Sorcerer.FROST and UnitAlive(u) then
				Sorcerer.lastStun = DummyCast.target(caster, BURST_STUN, 1, "creepthunderbolt", u)
			end
		end
	end

	local function alliedHeroesNear(hero)
		local owner = GetOwningPlayer(hero)
		local count = 0
		for i = 1, 7 do
			local other = udg_HeroPlayer[i]
			if other ~= nil and other ~= hero and UnitAlive(other) and not IsUnitEnemy(other, owner) then
				local dx, dy = GetUnitX(other) - GetUnitX(hero), GetUnitY(other) - GetUnitY(hero)
				if dx * dx + dy * dy <= Sorcerer.AURA_RANGE * Sorcerer.AURA_RANGE then
					count = count + 1
				end
			end
		end
		return count
	end

	local function telegraph(x, y, radius)
		local style = BossFx.STYLES.red
		local points = BossGeo.ringPoints(x, y, radius, BossFx.RING_SPACING)
		local list = {}
		for i = 1, #points do
			list[i] = AddSpecialEffect(style.model, points[i].x, points[i].y)
			BlzSetSpecialEffectScale(list[i], style.scale)
		end
		return list
	end

	-- Missile models explode on death; hidden first, the ring just vanishes.
	local function clearTelegraph(list)
		for i = 1, #list do
			BlzSetSpecialEffectAlpha(list[i], 0)
			DestroyEffect(list[i])
		end
	end

	-- Only enemies inside the circle when it lands are hit.
	local function meteor(caster, _, level, x, y)
		local row = SkillScaling.row("A2S5")
		attunement[caster] = Sorcerer.FIRE
		local radius = areaOf(caster, row.id, level)
		local ring = telegraph(x, y, radius)
		local falling = AddSpecialEffect(METEOR_EFFECT, x, y)
		local t = CreateTimer()
		TimerStart(t, Sorcerer.METEOR_DELAY, false, function()
			DestroyTimer(t)
			clearTelegraph(ring)
			DestroyEffect(falling)
			if GetUnitTypeId(caster) == 0 then
				return
			end
			local impact = SkillScaling.amount(caster, row, level)
			local list = Targets.near(x, y, radius, Targets.enemiesOf(caster))
			for i = 1, #list do
				local u = list[i].unit
				Damage.deal(caster, u, impact, Damage.ELEMENTAL)
				if UnitAlive(u) then
					DummyCast.target(caster, METEOR_STUN, 1, "creepthunderbolt", u)
				end
			end
			local perTick = impact * Sorcerer.METEOR_BURN / Sorcerer.METEOR_BURN_TICKS
			Zones.start({
				owner = caster, x = x, y = y, radius = radius, duration = Sorcerer.METEOR_BURN_TIME,
				interval = Sorcerer.METEOR_BURN_TIME / Sorcerer.METEOR_BURN_TICKS, tag = "meteor_fire", effect = GROUND_FIRE,
				onTick = function(zone)
					if GetUnitTypeId(caster) == 0 then
						return
					end
					local inside = Zones.units(zone, Targets.enemiesOf(caster))
					for i = 1, #inside do
						Damage.deal(caster, inside[i].unit, perTick, Damage.ELEMENTAL)
					end
				end,
			})
		end)
	end

	Spells.register("A2S1", flamestrike, {castTime = SkillScaling.row("A2S1").castTime})
	Spells.register("A2S5", meteor, {castTime = SkillScaling.row("A2S5").castTime})
	Spells.register("A2S2", elementalBurst)
	Spells.register("A2S3", frostNova)

	function Sorcerer.init()
		Stats.addSource(function(unit, totals)
			local level = GetUnitAbilityLevel(unit, ARCANE_AURA)
			if level > 0 then
				totals.spellPower = totals.spellPower + Sorcerer.auraPower(level, alliedHeroesNear(unit))
			end
		end)
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			attunement[u] = nil
		end)
		TimerStart(CreateTimer(), 1.00, true, function()
			for i = 1, 7 do
				local hero = udg_HeroPlayer[i]
				if hero ~= nil and GetUnitAbilityLevel(hero, ARCANE_AURA) > 0 then
					Stats.refresh(hero)
				end
			end
		end)
	end
end
Prophet = {
	SANCTUARY_TIME = 6.00,
	WELLSPRING_TIME = 10.00,
	REGEN_STEP = 0.50,
	CHANNEL_TIME = 3.00,
	REVIVE_SHARE = {0.30, 0.40, 0.50},
}

do
	local WELLSPRING = FourCC("A2P2")
	local RESURRECTION = FourCC("A2P3")
	local SANCTUARY_EFFECT = "Abilities\\Spells\\NightElf\\Tranquility\\Tranquility.mdl"
	local REVIVE_EFFECT = "Abilities\\Spells\\Human\\Resurrect\\ResurrectTarget.mdl"
	local REDUCTION = {0.10, 0.12, 0.14, 0.16, 0.18}
	local REGEN = {3, 4, 5, 6, 7}
	local CAP = {150, 200, 250, 300, 350}
	local NOVA_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local NOVA_CASTER = "Abilities\\Spells\\Human\\Resurrect\\ResurrectCaster.mdl"
	local REVIVE_SHARE = Prophet.REVIVE_SHARE
	local springs = {}

	function Prophet.refund(cost, cap)
		return math.max(0, math.min(cost, cap))
	end

	function Prophet.reduction(level)
		return REDUCTION[level]
	end

	local function sanctuary(caster, _, level, x, y)
		local row = SkillScaling.row("A2P1")
		local amount = SkillScaling.amount(caster, row, level)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = Prophet.SANCTUARY_TIME, interval = 1.00,
			tag = "sanctuary", effect = SANCTUARY_EFFECT, data = {reduction = REDUCTION[level]},
			onTick = function(zone)
				local list = Zones.units(zone, Targets.alliesOf(caster))
				for i = 1, #list do
					Heal.apply(caster, list[i].unit, amount)
				end
			end,
		})
	end

	local function onBeforeDamage(event)
		if event.target == nil then
			return
		end
		local zone = Zones.covering(event.target, "sanctuary", true)
		if zone ~= nil then
			event.amount = event.amount * (1.00 - zone.data.reduction)
		end
	end

	function Prophet.springOf(unit)
		for i = 1, #springs do
			if springs[i].unit == unit then
				return springs[i]
			end
		end
		return nil
	end

	local function wellspring(caster, target, level)
		if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local spring = Prophet.springOf(target)
		if spring == nil then
			spring = {unit = target}
			springs[#springs + 1] = spring
		end
		spring.ends = Clock.now() + Prophet.WELLSPRING_TIME
		spring.regen = REGEN[level]
		spring.cap = CAP[level]
		spring.used = false
	end

	local function tickSprings()
		local now = Clock.now()
		for i = #springs, 1, -1 do
			local spring = springs[i]
			if spring.ends <= now or not UnitAlive(spring.unit) then
				table.remove(springs, i)
			else
				local mana = GetUnitState(spring.unit, UNIT_STATE_MANA)
				SetUnitState(spring.unit, UNIT_STATE_MANA, mana + spring.regen * Prophet.REGEN_STEP)
			end
		end
	end

	local function onSpell(caster, abilityId, _, level)
		if abilityId == WELLSPRING then
			return
		end
		local spring = Prophet.springOf(caster)
		if spring == nil or spring.used or spring.ends <= Clock.now() then
			return
		end
		local cost = level > 0 and BlzGetUnitAbilityManaCost(caster, abilityId, level - 1) or 0
		local refund = Prophet.refund(cost, spring.cap)
		if refund <= 0 then
			return
		end
		spring.used = true
		SetUnitState(caster, UNIT_STATE_MANA, GetUnitState(caster, UNIT_STATE_MANA) + refund)
	end

	function Prophet.deadHeroesNear(caster, x, y, radius)
		local owner = GetOwningPlayer(caster)
		local out = {}
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and GetUnitTypeId(hero) ~= 0 and not UnitAlive(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - x, GetUnitY(hero) - y
				if dx * dx + dy * dy <= radius * radius then
					out[#out + 1] = hero
				end
			end
		end
		return out
	end

	local function revive(caster, level, x, y, radius)
		local heroes = Prophet.deadHeroesNear(caster, x, y, radius)
		for i = 1, #heroes do
			local hero = heroes[i]
			local hx, hy = GetUnitX(hero), GetUnitY(hero)
			if ReviveHero(hero, hx, hy, false) then
				SetWidgetLife(hero, math.max(1.00, GetUnitState(hero, UNIT_STATE_MAX_LIFE) * REVIVE_SHARE[level]))
				SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA) * REVIVE_SHARE[level])
				DestroyEffect(AddSpecialEffectTarget(REVIVE_EFFECT, hero, "origin"))
				Respawn.revived(hero)
			end
		end
	end

	local function resurrection(caster, _, level, x, y)
		if not UnitAlive(caster) then
			return
		end
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, RESURRECTION), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		revive(caster, level, x, y, radius)
	end

	local function holyNova(caster, _, level)
		local row = SkillScaling.row("A2P4")
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(NOVA_CASTER, x, y))
		local heal = SkillScaling.amount(caster, row, level, "second")
		local allies = Targets.near(x, y, radius, Targets.alliesOf(caster))
		for i = 1, #allies do
			local u = allies[i].unit
			if GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
				DestroyEffect(AddSpecialEffectTarget(NOVA_EFFECT, u, "origin"))
				Heal.apply(caster, u, heal)
			end
		end
		local damage = SkillScaling.amount(caster, row, level)
		local enemies = Targets.near(x, y, radius, Targets.enemiesOf(caster))
		for i = 1, #enemies do
			DestroyEffect(AddSpecialEffectTarget(NOVA_EFFECT, enemies[i].unit, "origin"))
			Damage.deal(caster, enemies[i].unit, damage, Damage.ELEMENTAL)
		end
	end

	Spells.register("A2P1", sanctuary)
	Spells.register("A2P2", wellspring)
	Spells.register("A2P3", resurrection, {castTime = Prophet.CHANNEL_TIME})
	Spells.register("A2P4", holyNova)
	Damage.onBefore(onBeforeDamage)
	Spells.onCast(onSpell)

	function Prophet.init()
		TimerStart(CreateTimer(), Prophet.REGEN_STEP, true, tickSprings)
	end
end
Defender = {
	WALL_RANGE = 400.00,
	WALL_ATTACK = 0.75,
	WALL_REDUCTION = {0.25, 0.30, 0.35},
	WALL_SHARE = {0.20, 0.25, 0.30},
	WALL_DURATION = {10.00, 12.00, 14.00},
	SLAM_WEAKEN = {0.20, 0.22, 0.24, 0.26, 0.28},
	SLAM_STUN = {1.00, 1.00, 1.25, 1.25, 1.50},
	SLAM_WEAKEN_TIME = 6.00,
	CHARGE_GAP = 90.00,
	CHARGE_TIME = 0.30,
	TAUNT_STEP = 1.00,
	RETRIBUTION_RANGE = 250.00,
	RETRIBUTION_COOLDOWN = 0.50,
	BULWARK_STR = 0.05,
}

do
	local RETRIBUTION = FourCC("A2D4")
	local ORDER_ATTACK = 851983
	local CHARGE_EFFECT = "Abilities\\Spells\\Human\\Thunderclap\\ThunderClapCaster.mdl"
	local SLAM_EFFECT = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local SLAM_STUN = "A2D7"
	local WEAKENED = "shield_slam"
	local TAUNT = {3.0, 3.5, 4.0, 4.5, 5.0}
	local BULWARK_HP = {0.06, 0.08, 0.10, 0.12, 0.14}
	local redirecting = false
	local lastProc = {}
	local walls = {}

	function Defender.wallSplit(amount, share)
		local moved = amount * share
		return amount - moved, moved
	end

	function Defender.retributionReady(last, now)
		return last == nil or now - last >= Defender.RETRIBUTION_COOLDOWN
	end

	function Defender.bulwarkLife(maxLife, ownDelta, level)
		return math.floor((maxLife - ownDelta) * BULWARK_HP[level] + 0.5)
	end

	-- The wall is timed here; the buff is only the visual, so a dispel cannot end it early.
	local function wallOf(unit)
		local wall = unit ~= nil and walls[unit] or nil
		if wall ~= nil and wall.ends > Clock.now() and UnitAlive(unit) then
			return wall
		end
		return nil
	end

	local function inStance(unit)
		return wallOf(unit) ~= nil
	end

	function Defender.wallLeft(unit)
		local wall = wallOf(unit)
		return wall ~= nil and wall.ends - Clock.now() or 0
	end

	local function isPlayerHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function guardOf(target)
		local owner = GetOwningPlayer(target)
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and hero ~= target and inStance(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - GetUnitX(target), GetUnitY(hero) - GetUnitY(target)
				if dx * dx + dy * dy <= Defender.WALL_RANGE * Defender.WALL_RANGE then
					return hero
				end
			end
		end
		return nil
	end

	-- Runs before Difficulty scales hostile damage, so both parts of a shared hit are scaled once.
	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target == nil then
			return
		end
		local wall = wallOf(target)
		if wall ~= nil then
			event.amount = event.amount * (1.00 - Defender.WALL_REDUCTION[wall.level])
		end
		if event.isAttack and inStance(source) then
			event.amount = event.amount * Defender.WALL_ATTACK
		end
		local weakened = source ~= nil and not redirecting and SkillMarks.get(source, WEAKENED) or nil
		if weakened ~= nil then
			event.amount = event.amount * (1.00 - weakened.data.weaken)
		end
		-- A shared hit is never shared again.
		if redirecting or source == nil or event.amount <= 0 or not isPlayerHero(target) or not IsUnitEnemy(source, GetOwningPlayer(target)) then
			return
		end
		local guard = guardOf(target)
		if guard == nil then
			return
		end
		local kept, moved = Defender.wallSplit(event.amount, Defender.WALL_SHARE[walls[guard].level])
		event.amount = kept
		redirecting = true
		SafeCall(Damage.deal, source, guard, moved, Damage.PHYSICAL)
		redirecting = false
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if not event.isAttack or source == nil or target == nil then
			return
		end
		local level = GetUnitAbilityLevel(target, RETRIBUTION)
		if level == 0 or not UnitAlive(source) or not IsUnitEnemy(source, GetOwningPlayer(target)) then
			return
		end
		local dx, dy = GetUnitX(source) - GetUnitX(target), GetUnitY(source) - GetUnitY(target)
		if dx * dx + dy * dy > Defender.RETRIBUTION_RANGE * Defender.RETRIBUTION_RANGE then
			return
		end
		local procs = lastProc[target]
		if procs == nil then
			procs = {}
			lastProc[target] = procs
		end
		local now = Clock.now()
		if not Defender.retributionReady(procs[source], now) then
			return
		end
		procs[source] = now
		Damage.deal(target, source, SkillScaling.amount(target, SkillScaling.row("A2D4"), level), Damage.ELEMENTAL)
	end

	local function taunt(defender, units, duration)
		local steps = math.max(1, math.floor(duration / Defender.TAUNT_STEP + 0.5))
		local done = 0
		local function order()
			for i = 1, #units do
				local u = units[i]
				if UnitAlive(u) and not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
					IssueTargetOrderById(u, ORDER_ATTACK, defender)
				end
			end
		end
		order()
		local t = CreateTimer()
		TimerStart(t, Defender.TAUNT_STEP, true, function()
			done = done + 1
			if done >= steps or not UnitAlive(defender) then
				PauseTimer(t)
				DestroyTimer(t)
				return
			end
			order()
		end)
	end

	local function shieldCharge(caster, target, level)
		if target == nil or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2D3")
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local x, y = Targets.pointBefore(GetUnitX(caster), GetUnitY(caster), GetUnitX(target), GetUnitY(target), Defender.CHARGE_GAP)
		Dash.move(caster, x, y, {duration = Defender.CHARGE_TIME, onLand = function(unit)
			if not UnitAlive(target) then
				return
			end
			local amount = SkillScaling.amount(unit, row, level)
			DestroyEffect(AddSpecialEffect(CHARGE_EFFECT, GetUnitX(target), GetUnitY(target)))
			local list = Targets.near(GetUnitX(target), GetUnitY(target), radius, Targets.enemiesOf(unit))
			local hit, taunted = false, {}
			for i = 1, #list do
				Damage.deal(unit, list[i].unit, amount, Damage.PHYSICAL)
				taunted[#taunted + 1] = list[i].unit
				hit = hit or list[i].unit == target
			end
			if not hit then
				Damage.deal(unit, target, amount, Damage.PHYSICAL)
				taunted[#taunted + 1] = target
			end
			taunt(unit, taunted, TAUNT[level])
		end})
	end

	local function shieldWall(caster, _, level)
		walls[caster] = {level = level, ends = Clock.now() + Defender.WALL_DURATION[level]}
	end

	local function shieldSlam(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		DestroyEffect(AddSpecialEffectTarget(SLAM_EFFECT, target, "origin"))
		Damage.deal(caster, target, SkillScaling.amount(caster, SkillScaling.row("A2D5"), level), Damage.PHYSICAL)
		if not UnitAlive(target) then
			return
		end
		DummyCast.target(caster, SLAM_STUN, level, "creepthunderbolt", target)
		local mark = SkillMarks.add(target, WEAKENED, {duration = Defender.SLAM_WEAKEN_TIME})
		mark.data.weaken = Defender.SLAM_WEAKEN[level]
	end

	-- Bulwark: Had1 holds the flat armor; the STR part and the max HP share are tracked deltas.
	function Defender.refreshBulwark(hero)
		local level = GetUnitAbilityLevel(hero, FourCC("A2D1"))
		if level == 0 then
			UnitDeltas.set(hero, "A2D1", "armor", 0)
			UnitDeltas.set(hero, "A2D1", "maxLife", 0)
			return
		end
		UnitDeltas.set(hero, "A2D1", "armor", Defender.BULWARK_STR * GetHeroStr(hero, true))
		UnitDeltas.set(hero, "A2D1", "maxLife", Defender.bulwarkLife(BlzGetUnitMaxHP(hero), UnitDeltas.get(hero, "A2D1", "maxLife"), level))
	end

	Spells.register("A2D3", shieldCharge)
	Spells.register("A2D5", shieldSlam)
	Spells.register("A2D6", shieldWall)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Defender.init()
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(unit)
			walls[unit] = nil
		end)
		OnUnitDeindex(function()
			lastProc[GetIndexedUnit()] = nil
			walls[GetIndexedUnit()] = nil
		end)
	end
end
Fallen = {
	WRATH_STRIKE = 0.30,
	WARD_HEAL = 2.00,
	PER_SOUL = 0.15,
	HP_COST = 0.15,
	SOUL_WINDOW = 3.00,
	SOUL_LIFE = 60.00,
	SOUL_BONUS = 0.01,
	WRATH_TAKEN = 0.12,
	RAGE_DURATION = {8.00, 9.00, 10.00},
	RAGE_HEAL = {0.30, 0.40, 0.50},
}

do
	local STANCE = FourCC("A2F2")
	local PACT = FourCC("A2F3")
	local HARVEST = FourCC("A2F4")
	local WRATH = FourCC("B2F1")
	local PACT_BUFF = FourCC("B2F2")
	local SOULS = "fallen_soul"
	local STRIKE_EFFECT = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local SOUL_EFFECT = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local RAGE_EFFECT = "Abilities\\Spells\\Undead\\UnholyFrenzy\\UnholyFrenzyTarget.mdl"
	local WRATH_ATTACK = {0.15, 0.18, 0.21, 0.24, 0.27}
	local WRATH_SPEED = {0.15, 0.17, 0.19, 0.21, 0.23}
	local WRATH_MOVE = {0.10, 0.12, 0.14, 0.16, 0.18}
	local WRATH_SELF_HIT = {0.10, 0.12, 0.14, 0.16, 0.18}
	local WARD_REDUCTION = {0.12, 0.15, 0.18, 0.21, 0.24}
	local WARD_LEECH = {0.10, 0.12, 0.14, 0.16, 0.18}
	local LIFESTEAL = {0.20, 0.25, 0.30, 0.35, 0.40}
	local MAX_SOULS = {3, 4, 5, 6, 7}
	local lastHit = {}
	local rages = {}

	-- Returns the damage and the self-heal of one Dark Strike.
	function Fallen.strike(damage, heal, wrath, souls)
		local soul = 1.00 + Fallen.PER_SOUL * souls
		if wrath then
			return damage * (1.00 + Fallen.WRATH_STRIKE) * soul, heal * soul
		end
		return damage * soul, heal * Fallen.WARD_HEAL * soul
	end

	function Fallen.pactLife(life)
		return math.max(1.00, life * (1.00 - Fallen.HP_COST))
	end

	-- The Wrath self-hit is a life cost, never a kill.
	function Fallen.selfHitLife(life, dealt, share)
		return math.max(1.00, life - dealt * share)
	end

	function Fallen.soulFrom(hit, now)
		return hit ~= nil and now - hit.at <= Fallen.SOUL_WINDOW
	end

	function Fallen.speeds(level, wrath, souls)
		local attack, move = Fallen.SOUL_BONUS * souls, Fallen.SOUL_BONUS * souls
		if level > 0 and wrath then
			attack, move = attack + WRATH_SPEED[level], move + WRATH_MOVE[level]
		end
		return attack, move
	end

	function Fallen.rageFloor(amount, life)
		return math.min(amount, math.max(life - 1.00, 0.00))
	end

	function Fallen.wrathBonus(level)
		return WRATH_ATTACK[level]
	end

	function Fallen.wrathSpeed(level)
		return WRATH_SPEED[level]
	end

	function Fallen.wrathMove(level)
		return WRATH_MOVE[level]
	end

	function Fallen.selfHit(level)
		return WRATH_SELF_HIT[level]
	end

	function Fallen.wardReduction(level)
		return WARD_REDUCTION[level]
	end

	function Fallen.wardLeech(level)
		return WARD_LEECH[level]
	end

	function Fallen.lifesteal(level)
		return LIFESTEAL[level]
	end

	function Fallen.maxSouls(level)
		return MAX_SOULS[level]
	end

	function Fallen.inWrath(unit)
		return GetUnitAbilityLevel(unit, WRATH) > 0
	end

	function Fallen.souls(unit)
		return SkillMarks.stacks(unit, SOULS)
	end

	function Fallen.raging(unit)
		local rage = rages[unit]
		return rage ~= nil and rage.ends > Clock.now()
	end

	function Fallen.rageTaken(unit)
		local rage = rages[unit]
		return rage ~= nil and rage.taken or 0
	end

	function Fallen.refresh(hero)
		local level = GetUnitAbilityLevel(hero, STANCE)
		local attack, move = Fallen.speeds(level, level > 0 and Fallen.inWrath(hero), Fallen.souls(hero))
		if attack == 0 and UnitDeltas.get(hero, "A2F2", "attackCooldown") == 0 and UnitDeltas.get(hero, "A2F2", "moveSpeed") == 0 then
			return
		end
		local cooldown = UnitDeltas.base(hero, "attackCooldown")
		UnitDeltas.set(hero, "A2F2", "attackCooldown", cooldown / (1.00 + attack) - cooldown)
		UnitDeltas.set(hero, "A2F2", "moveSpeed", UnitDeltas.base(hero, "moveSpeed") * move)
	end

	-- Ward is the stance whenever Wrath (the toggle buff) is off.
	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target ~= nil then
			local level = GetUnitAbilityLevel(target, STANCE)
			if level > 0 then
				if Fallen.inWrath(target) then
					event.amount = event.amount * (1.00 + Fallen.WRATH_TAKEN)
				else
					event.amount = event.amount * (1.00 - WARD_REDUCTION[level])
				end
			end
		end
		if event.isAttack and source ~= nil then
			local level = GetUnitAbilityLevel(source, STANCE)
			if level > 0 and Fallen.inWrath(source) then
				event.amount = event.amount * (1.00 + WRATH_ATTACK[level])
			end
			local souls = Fallen.souls(source)
			if souls > 0 then
				event.amount = event.amount * (1.00 + Fallen.SOUL_BONUS * souls)
			end
		end
	end

	-- What he would have taken counts for the heal-back, the floor only keeps him alive.
	local function onFinalDamage(event)
		local target = event.target
		if target == nil or not Fallen.raging(target) or event.amount <= 0 then
			return
		end
		rages[target].taken = rages[target].taken + event.amount
		event.amount = Fallen.rageFloor(event.amount, GetWidgetLife(target))
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if source == nil or target == nil or event.amount <= 0 then
			return
		end
		local ward = GetUnitAbilityLevel(target, STANCE)
		if ward > 0 and not Fallen.inWrath(target) and UnitAlive(target) then
			Heal.apply(target, target, event.amount * WARD_LEECH[ward])
		end
		if event.isAttack then
			local wrath = GetUnitAbilityLevel(source, STANCE)
			if wrath > 0 and Fallen.inWrath(source) and UnitAlive(source) then
				SetWidgetLife(source, Fallen.selfHitLife(GetWidgetLife(source), event.amount, WRATH_SELF_HIT[wrath]))
			end
			if GetUnitAbilityLevel(source, PACT_BUFF) > 0 then
				local level = GetUnitAbilityLevel(source, PACT)
				if level > 0 then
					Heal.apply(source, source, event.amount * LIFESTEAL[level])
				end
			end
		end
		if GetUnitAbilityLevel(source, HARVEST) > 0 and IsUnitEnemy(target, GetOwningPlayer(source)) then
			lastHit[target] = {fallen = source, at = Clock.now()}
		end
	end

	local function showSoul(fallen, souls)
		local tag = CreateTextTag()
		SetTextTagText(tag, "+1 soul (" .. souls .. ")", 0.023)
		SetTextTagPosUnit(tag, fallen, 40.00)
		SetTextTagColor(tag, 170, 140, 255, 255)
		SetTextTagVelocity(tag, 0.00, 0.03)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.00)
		SetTextTagFadepoint(tag, 1.00)
	end

	local function dropRage(unit)
		if rages[unit] ~= nil then
			DestroyTimer(rages[unit].timer)
			DestroyEffect(rages[unit].effect)
			rages[unit] = nil
		end
	end

	local function onDeath(dying)
		dropRage(dying)
		local hit = lastHit[dying]
		lastHit[dying] = nil
		if not Fallen.soulFrom(hit, Clock.now()) then
			return
		end
		local fallen = hit.fallen
		local level = GetUnitAbilityLevel(fallen, HARVEST)
		if level == 0 or not UnitAlive(fallen) then
			return
		end
		local mark = SkillMarks.add(fallen, SOULS, {stacks = 1, max = MAX_SOULS[level], duration = Fallen.SOUL_LIFE, onExpire = function()
			Fallen.refresh(fallen)
		end})
		DestroyEffect(AddSpecialEffectTarget(SOUL_EFFECT, fallen, "chest"))
		showSoul(fallen, mark.stacks)
		Fallen.refresh(fallen)
	end

	local function darkStrike(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2F1")
		local souls = SkillMarks.consume(caster, SOULS)
		Fallen.refresh(caster)
		local damage, heal = Fallen.strike(SkillScaling.amount(caster, row, level), SkillScaling.amount(caster, row, level, "second"),
			Fallen.inWrath(caster), souls)
		DestroyEffect(AddSpecialEffectTarget(STRIKE_EFFECT, target, "chest"))
		Damage.deal(caster, target, damage, Damage.PHYSICAL)
		Heal.apply(caster, caster, heal)
	end

	-- The life price is not damage: nothing reacts to it and it never kills.
	local function bloodPact(caster)
		SetWidgetLife(caster, Fallen.pactLife(GetWidgetLife(caster)))
	end

	local function endRage(unit)
		local rage = rages[unit]
		if rage == nil then
			return
		end
		rages[unit] = nil
		DestroyTimer(rage.timer)
		DestroyEffect(rage.effect)
		if UnitAlive(unit) and rage.taken > 0 then
			Heal.apply(unit, unit, rage.taken * Fallen.RAGE_HEAL[rage.level])
		end
	end

	local function deathlessRage(caster, _, level)
		endRage(caster)
		local rage = {level = level, taken = 0.00, ends = Clock.now() + Fallen.RAGE_DURATION[level], timer = CreateTimer(),
			effect = AddSpecialEffectTarget(RAGE_EFFECT, caster, "overhead")}
		rages[caster] = rage
		TimerStart(rage.timer, Fallen.RAGE_DURATION[level], false, function()
			endRage(caster)
		end)
	end

	local function onOrder(unit)
		local order = GetIssuedOrderId()
		if (order ~= OrderId("immolation") and order ~= OrderId("unimmolation")) or GetUnitAbilityLevel(unit, STANCE) == 0 then
			return
		end
		local t = CreateTimer()
		TimerStart(t, 0.10, false, function()
			DestroyTimer(t)
			Fallen.refresh(unit)
		end)
	end

	Spells.register("A2F1", darkStrike)
	Spells.register("A2F3", bloodPact)
	Spells.register("A2F5", deathlessRage)
	Damage.onBefore(onBeforeDamage)
	Damage.onFinal(onFinalDamage)
	Damage.onAfter(onAfterDamage)
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
	Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_ORDER, onOrder)

	function Fallen.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			lastHit[unit] = nil
			dropRage(unit)
		end)
	end
end
Paladin = {
	BRAND_TIME = 5.00,
	AEGIS_TIME = {3.00, 3.50, 4.00},
}

do
	local BRAND = FourCC("A2L3")
	local BRAND_MARK = "paladin_brand"
	local CHANCE = {20, 22, 24, 26, 28}
	local HOLY_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local BRAND_EFFECT = "Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl"
	local AEGIS_EFFECT = "Abilities\\Spells\\Human\\DivineShield\\DivineShieldTarget.mdl"
	local AEGIS_HEAL_EFFECT = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"
	local seals = {}
	local aegises = {}

	function Paladin.chance(level)
		return CHANCE[level]
	end

	-- Tests replace it to force or block the brand.
	function Paladin.roll(chance)
		return GetRandomInt(1, 100) <= chance
	end

	local function valid(target)
		return target ~= nil and UnitAlive(target) and not IsUnitType(target, UNIT_TYPE_STRUCTURE)
	end

	local function holyShock(caster, target, level)
		if not valid(target) then
			return
		end
		local row = SkillScaling.row("A2L1")
		DestroyEffect(AddSpecialEffectTarget(HOLY_EFFECT, target, "origin"))
		if IsUnitEnemy(target, GetOwningPlayer(caster)) then
			Damage.deal(caster, target, SkillScaling.amount(caster, row, level), Damage.ELEMENTAL)
		else
			Heal.apply(caster, target, SkillScaling.amount(caster, row, level, "second"))
		end
	end

	function Paladin.sealOf(unit)
		return seals[unit]
	end

	-- One Seal per unit: a new one replaces the old.
	local function seal(caster, target, level)
		if not valid(target) then
			return
		end
		local row = SkillScaling.row("A2L2")
		local enemy = IsUnitEnemy(target, GetOwningPlayer(caster))
		local total = enemy and SkillScaling.amount(caster, row, level) or SkillScaling.amount(caster, row, level, "second")
		local perTick = total / row.ticks
		local old = seals[target]
		if old ~= nil then
			PauseTimer(old.timer)
			DestroyTimer(old.timer)
		end
		local state = {timer = CreateTimer(), done = 0, enemy = enemy}
		seals[target] = state
		TimerStart(state.timer, row.duration / row.ticks, true, function()
			state.done = state.done + 1
			local live = UnitAlive(target) and GetUnitTypeId(caster) ~= 0
			if live then
				if enemy then
					Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
				else
					Heal.apply(caster, target, perTick)
				end
			end
			if state.done >= row.ticks or not live then
				PauseTimer(state.timer)
				DestroyTimer(state.timer)
				if seals[target] == state then
					seals[target] = nil
				end
			end
		end)
	end

	local function isPlayerHero(unit)
		return unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	-- The brand pays out to another allied hero's attack; the attack that brands never pays itself.
	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if not event.isAttack or source == nil or target == nil or not IsUnitEnemy(target, GetOwningPlayer(source)) then
			return
		end
		local mark = SkillMarks.get(target, BRAND_MARK)
		if mark ~= nil and mark.owner ~= source and isPlayerHero(source) and GetUnitTypeId(mark.owner) ~= 0
			and not IsUnitEnemy(source, GetOwningPlayer(mark.owner)) then
			SkillMarks.consume(target, BRAND_MARK, mark.owner)
			Heal.apply(mark.owner, source, SkillScaling.amount(mark.owner, SkillScaling.row("A2L3"), mark.data.level))
		end
		local level = GetUnitAbilityLevel(source, BRAND)
		if level > 0 and Paladin.roll(CHANCE[level]) then
			SkillMarks.add(target, BRAND_MARK, {owner = source, max = 1, duration = Paladin.BRAND_TIME, data = {level = level}})
			DestroyEffect(AddSpecialEffectTarget(BRAND_EFFECT, target, "overhead"))
		end
	end

	function Paladin.branded(unit)
		return SkillMarks.get(unit, BRAND_MARK) ~= nil
	end

	function Paladin.aegisLeft(unit)
		local aegis = aegises[unit]
		return aegis ~= nil and math.max(0, aegis.ends - Clock.now()) or 0
	end

	local function endAegis(target, aegis)
		if aegises[target] == aegis then
			aegises[target] = nil
		end
		DestroyTimer(aegis.timer)
		DestroyEffect(aegis.effect)
	end

	-- The heal comes when the immunity ends, with the Paladin's INT at that moment; a recast restarts it.
	local function divineAegis(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) or not IsUnitType(target, UNIT_TYPE_HERO) then
			return
		end
		local old = aegises[target]
		if old ~= nil then
			endAegis(target, old)
		end
		local duration = Paladin.AEGIS_TIME[level]
		local aegis = {ends = Clock.now() + duration, timer = CreateTimer(), effect = AddSpecialEffectTarget(AEGIS_EFFECT, target, "origin")}
		aegises[target] = aegis
		TimerStart(aegis.timer, duration, false, function()
			endAegis(target, aegis)
			if UnitAlive(target) and GetUnitTypeId(caster) ~= 0 then
				DestroyEffect(AddSpecialEffectTarget(AEGIS_HEAL_EFFECT, target, "origin"))
				Heal.apply(caster, target, SkillScaling.amount(caster, SkillScaling.row("A2L4"), level))
			end
		end)
	end

	local function onBeforeDamage(event)
		if event.target ~= nil and Paladin.aegisLeft(event.target) > 0 then
			event.amount = 0
		end
	end

	Spells.register("A2L1", holyShock)
	Spells.register("A2L2", seal)
	Spells.register("A2L4", divineAegis)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Paladin.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			seals[unit] = nil
			if aegises[unit] ~= nil then
				endAegis(unit, aegises[unit])
			end
		end)
	end
end
Overlord = {
	SIPHON_STEP = 0.50,
	SIPHON_TICKS = 8,
	SIPHON_RANGE = 800.00,
	SIPHON_HEAL = 0.40,
	HEX_STEP = 1.00,
	HEX_JUMP = 450.00,
	RADIANCE_STEP = 1.00,
	PLAGUE_TIME = 10.00,
	PLAGUE_TICKS = 10,
	PLAGUE_RANGE = 500.00,
	PLAGUE_HEAL = 0.05,
}

do
	local RADIANCE = FourCC("A2O3")
	local RADIANCE_RANGE = {300, 325, 350, 375, 400}
	local JUMP_EFFECT = "Abilities\\Spells\\Undead\\AnimateDead\\AnimateDeadTarget.mdl"
	local RADIANCE_EFFECT = "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl"
	local PLAGUE_EFFECT = "Abilities\\Spells\\Undead\\DeathandDecay\\DeathandDecayTarget.mdl"
	local PLAGUE_TARGET_EFFECT = "Abilities\\Spells\\Undead\\PlagueCloud\\PlagueCloudtarget.mdl"
	local PLAGUE = "plague"
	local hexes = {}

	function Overlord.radianceRange(level)
		return RADIANCE_RANGE[level]
	end

	function Overlord.siphonTick(total)
		return total / Overlord.SIPHON_TICKS
	end

	local function soulSiphon(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local perTick = Overlord.siphonTick(SkillScaling.amount(caster, SkillScaling.row("A2O1"), level))
		local drain = OrderId("drain")
		Channel.track(caster, {
			interval = Overlord.SIPHON_STEP, ticks = Overlord.SIPHON_TICKS, order = drain, target = target,
			breakRange = Overlord.SIPHON_RANGE,
			onTick = function()
				Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
				Heal.apply(caster, caster, perTick * Overlord.SIPHON_HEAL)
			end,
			onEnd = function(_, reason)
				if reason == "range" and GetUnitCurrentOrder(caster) == drain then
					IssueImmediateOrder(caster, "stop")
				end
			end,
		})
	end

	function Overlord.hexOf(unit, caster)
		for i = 1, #hexes do
			local hex = hexes[i]
			if hex.target == unit and (caster == nil or hex.caster == caster) then
				return hex
			end
		end
		return nil
	end

	local function endHex(hex)
		if hex.ended then
			return
		end
		hex.ended = true
		PauseTimer(hex.timer)
		DestroyTimer(hex.timer)
		for i = #hexes, 1, -1 do
			if hexes[i] == hex then
				table.remove(hexes, i)
			end
		end
	end

	local function hexOfDecay(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2O2")
		local old = Overlord.hexOf(target, caster)
		if old ~= nil then
			endHex(old)
		end
		local hex = {caster = caster, target = target, left = row.ticks, perTick = SkillScaling.amount(caster, row, level) / row.ticks, timer = CreateTimer()}
		hexes[#hexes + 1] = hex
		TimerStart(hex.timer, row.duration / row.ticks, true, function()
			if GetUnitTypeId(hex.caster) == 0 or not UnitAlive(hex.target) then
				endHex(hex)
				return
			end
			hex.left = hex.left - 1
			Damage.deal(hex.caster, hex.target, hex.perTick, Damage.ELEMENTAL)
			if hex.left <= 0 then
				endHex(hex)
			end
		end)
	end

	-- The mark outlives the last tick, so a kill by the last tick still heals.
	local function plagueNova(caster, _, level)
		local perTick = SkillScaling.amount(caster, SkillScaling.row("A2O4"), level) / Overlord.PLAGUE_TICKS
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(PLAGUE_EFFECT, x, y))
		local list = Targets.near(x, y, Overlord.PLAGUE_RANGE, Targets.enemiesOf(caster))
		if #list == 0 then
			return
		end
		local victims = {}
		for i = 1, #list do
			local u = list[i].unit
			SkillMarks.add(u, PLAGUE, {owner = caster, max = 1, duration = Overlord.PLAGUE_TIME + 0.50})
			victims[i] = {unit = u, effect = AddSpecialEffectTarget(PLAGUE_TARGET_EFFECT, u, "overhead")}
		end
		local t = CreateTimer()
		local tick = 0
		TimerStart(t, Overlord.PLAGUE_TIME / Overlord.PLAGUE_TICKS, true, function()
			tick = tick + 1
			local gone = GetUnitTypeId(caster) == 0
			for i = 1, #victims do
				if not gone and UnitAlive(victims[i].unit) then
					Damage.deal(caster, victims[i].unit, perTick, Damage.ELEMENTAL)
				end
			end
			if gone or tick >= Overlord.PLAGUE_TICKS then
				for i = 1, #victims do
					DestroyEffect(victims[i].effect)
				end
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	-- The hex moves with its remaining ticks to the nearest enemy that does not carry this Overlord's hex yet.
	local function onDeath(dying)
		local plague = SkillMarks.get(dying, PLAGUE)
		if plague ~= nil then
			SkillMarks.remove(dying, PLAGUE, plague.owner)
			if UnitAlive(plague.owner) then
				Heal.apply(plague.owner, plague.owner, BlzGetUnitMaxHP(plague.owner) * Overlord.PLAGUE_HEAL)
			end
		end
		local moving = {}
		for i = 1, #hexes do
			if hexes[i].target == dying then
				moving[#moving + 1] = hexes[i]
			end
		end
		for i = 1, #moving do
			local hex = moving[i]
			local enemy = Targets.enemiesOf(hex.caster)
			local next = Targets.near(GetUnitX(dying), GetUnitY(dying), Overlord.HEX_JUMP, function(u)
				return u ~= dying and enemy(u) and Overlord.hexOf(u, hex.caster) == nil
			end)[1]
			if next == nil or hex.left <= 0 or GetUnitTypeId(hex.caster) == 0 then
				endHex(hex)
			else
				hex.target = next.unit
				DestroyEffect(AddSpecialEffectTarget(JUMP_EFFECT, next.unit, "origin"))
			end
		end
	end

	local function radiate(hero, level)
		local amount = SkillScaling.amount(hero, SkillScaling.row("A2O3"), level)
		local list = Targets.near(GetUnitX(hero), GetUnitY(hero), RADIANCE_RANGE[level], Targets.enemiesOf(hero))
		for i = 1, #list do
			DestroyEffect(AddSpecialEffectTarget(RADIANCE_EFFECT, list[i].unit, "chest"))
			Damage.deal(hero, list[i].unit, amount, Damage.ELEMENTAL)
		end
	end

	Spells.register("A2O1", soulSiphon)
	Spells.register("A2O2", hexOfDecay)
	Spells.register("A2O4", plagueNova, {castTime = SkillScaling.row("A2O4").castTime})
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)

	function Overlord.init()
		TimerStart(CreateTimer(), Overlord.RADIANCE_STEP, true, function()
			for i = 1, 7 do
				local hero = udg_HeroPlayer[i]
				if hero ~= nil and UnitAlive(hero) then
					local level = GetUnitAbilityLevel(hero, RADIANCE)
					if level > 0 then
						radiate(hero, level)
					end
				end
			end
		end)
	end
end
Warcrafter = {
	BANNER_TIME = 12.00,
	BANNER_RANGE = 450.00,
	CLOUD_TIME = 6.00,
	CLOUD_RANGE = 250.00,
	CLOUD_HEIGHT = 350.00,
	LINK_RANGE = 600.00,
	LINK_MAX = 5,
	DRUMS_RANGE = 900.00,
	DRUMS_TIME = 12.00,
}

do
	local BANNER_AURA = FourCC("A2W4")
	local CLOUD_AURA = FourCC("A2W5")
	local CLOUD_BUFF = FourCC("B2W2")
	local BANNER_BONUS = {0.10, 0.12, 0.14, 0.16, 0.18}
	local LINK_TIME = {6.00, 8.00, 10.00, 12.00, 14.00}
	local LINK_REDUCTION = {0.00, 0.10, 0.12, 0.14, 0.16}
	local ZAP_EFFECT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local DRUMS_DUMMY = "A2W7"
	local DRUMS = "war_drums"
	local DRUMS_DAMAGE = {0.10, 0.12, 0.14}
	local LINK_EFFECT = "Abilities\\Spells\\Orc\\SpiritLink\\SpiritLinkTarget.mdl"
	local links = {}

	function Warcrafter.bannerBonus(level)
		return BANNER_BONUS[level]
	end

	function Warcrafter.linkTime(level)
		return LINK_TIME[level]
	end

	function Warcrafter.linkReduction(level)
		return LINK_REDUCTION[level]
	end

	-- available[i]: life another member can give (above 1 HP); what they cannot take stays on the target.
	function Warcrafter.split(amount, available)
		local share = amount / (#available + 1)
		local kept, taken = amount, {}
		for i = 1, #available do
			taken[i] = math.max(0.00, math.min(share, available[i]))
			kept = kept - taken[i]
		end
		return kept, taken
	end

	local function warBanner(caster, _, level, x, y)
		local zone = Zones.start({
			owner = caster, x = x, y = y, radius = Warcrafter.BANNER_RANGE, duration = Warcrafter.BANNER_TIME,
			tag = "war_banner", ward = "n2W1", data = {bonus = BANNER_BONUS[level]},
		})
		if zone.ward ~= nil then
			SetUnitAbilityLevel(zone.ward, BANNER_AURA, level)
		end
	end

	local function onBeforeBanner(event)
		local source = event.source
		if source == nil or event.amount <= 0 or IsUnitType(source, UNIT_TYPE_STRUCTURE) then
			return
		end
		local zone = Zones.covering(source, "war_banner", true)
		if zone ~= nil then
			event.amount = event.amount * (1.00 + zone.data.bonus)
		end
	end

	local function zap(caster, zone, amount)
		local list = Zones.units(zone, Targets.enemiesOf(caster))
		if #list == 0 or GetUnitTypeId(caster) == 0 then
			return
		end
		local pick = list[GetRandomInt(1, #list)].unit
		local bolt = AddLightningEx("CLPB", true, zone.x, zone.y, Warcrafter.CLOUD_HEIGHT, GetUnitX(pick), GetUnitY(pick), 60.00)
		local t = CreateTimer()
		TimerStart(t, 0.25, false, function()
			DestroyLightning(bolt)
			DestroyTimer(t)
		end)
		DestroyEffect(AddSpecialEffectTarget(ZAP_EFFECT, pick, "origin"))
		Damage.deal(caster, pick, amount, Damage.ELEMENTAL)
	end

	local function thunderCloud(caster, _, level, x, y)
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2W2"), level)
		local zone = Zones.start({
			owner = caster, x = x, y = y, radius = Warcrafter.CLOUD_RANGE, duration = Warcrafter.CLOUD_TIME, interval = 1.00,
			tag = "thunder_cloud", ward = "n2W2",
			onTick = function(z)
				zap(caster, z, amount)
			end,
			-- An aura buff outlives its removed ward by up to 2 s; the slow must end with the cloud.
			onEnd = function(z)
				local list = Targets.near(z.x, z.y, z.radius + 200.00, Targets.enemiesOf(caster))
				for i = 1, #list do
					UnitRemoveAbility(list[i].unit, CLOUD_BUFF)
				end
			end,
		})
		if zone.ward ~= nil then
			SetUnitAbilityLevel(zone.ward, CLOUD_AURA, level)
		end
	end

	function Warcrafter.linkOf(unit)
		local link = links[unit]
		if link == nil or link.ended then
			return nil
		end
		return link
	end

	local function endLink(link)
		if link.ended then
			return
		end
		link.ended = true
		for i = 1, #link.members do
			if links[link.members[i]] == link then
				links[link.members[i]] = nil
			end
		end
		for i = 1, #link.effects do
			DestroyEffect(link.effects[i])
		end
	end

	local function spiritLink(caster, _, level)
		local owner = GetOwningPlayer(caster)
		local candidates = {}
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and hero ~= caster and UnitAlive(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - GetUnitX(caster), GetUnitY(hero) - GetUnitY(caster)
				local d = dx * dx + dy * dy
				if d <= Warcrafter.LINK_RANGE * Warcrafter.LINK_RANGE then
					candidates[#candidates + 1] = {unit = hero, d = d, n = #candidates}
				end
			end
		end
		Targets.sort(candidates)
		local link = {members = {caster}, reduction = LINK_REDUCTION[level], effects = {}}
		for i = 1, math.min(#candidates, Warcrafter.LINK_MAX - 1) do
			link.members[#link.members + 1] = candidates[i].unit
		end
		for i = 1, #link.members do
			local member = link.members[i]
			local old = links[member]
			if old ~= nil and old ~= link then
				for j = #old.members, 1, -1 do
					if old.members[j] == member then
						table.remove(old.members, j)
					end
				end
			end
			links[member] = link
			link.effects[#link.effects + 1] = AddSpecialEffectTarget(LINK_EFFECT, member, "chest")
		end
		local t = CreateTimer()
		TimerStart(t, LINK_TIME[level], false, function()
			DestroyTimer(t)
			endLink(link)
		end)
	end

	-- Registered after Difficulty, so the shares move the damage as it lands; a life change is never damage again.
	local function onBeforeLink(event)
		local target, source = event.target, event.source
		if target == nil or event.amount <= 0 then
			return
		end
		local link = Warcrafter.linkOf(target)
		if link == nil or (source ~= nil and not IsUnitEnemy(source, GetOwningPlayer(target))) then
			return
		end
		local others, available = {}, {}
		for i = 1, #link.members do
			local member = link.members[i]
			if member ~= target and UnitAlive(member) then
				others[#others + 1] = member
				available[#available + 1] = GetWidgetLife(member) - 1.00
			end
		end
		local kept, taken = Warcrafter.split(event.amount * (1.00 - link.reduction), available)
		for i = 1, #others do
			if taken[i] > 0 then
				SetWidgetLife(others[i], GetWidgetLife(others[i]) - taken[i])
			end
		end
		event.amount = kept
	end

	function Warcrafter.drumsDamage(level)
		return DRUMS_DAMAGE[level]
	end

	local function warDrums(caster, _, level)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), Warcrafter.DRUMS_RANGE, Targets.alliesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			DummyCast.target(caster, DRUMS_DUMMY, level, "bloodlust", u)
			local mark = SkillMarks.add(u, DRUMS, {owner = caster, max = 1, duration = Warcrafter.DRUMS_TIME})
			mark.data.bonus = DRUMS_DAMAGE[level]
		end
	end

	local function onBeforeDrums(event)
		local source = event.source
		if source == nil or event.amount <= 0 then
			return
		end
		local mark = SkillMarks.get(source, DRUMS)
		if mark ~= nil then
			event.amount = event.amount * (1.00 + mark.data.bonus)
		end
	end

	Spells.register("A2W1", warBanner)
	Spells.register("A2W6", warDrums)
	Damage.onBefore(onBeforeDrums)
	Spells.register("A2W2", thunderCloud)
	Spells.register("A2W3", spiritLink)
	Damage.onBefore(onBeforeBanner)

	function Warcrafter.init()
		Damage.onBefore(onBeforeLink)
		OnUnitDeindex(function()
			links[GetIndexedUnit()] = nil
		end)
	end
end
Seer = {
	BOUNCE_RANGE = 500.00,
	FALLOFF = 0.25,
	STATIC_MAX = 3,
	STATIC_TIME = 8.00,
	SPLIT_LENGTH = 800.00,
	SPLIT_HALF_WIDTH = 125.00,
	PER_STATIC = 0.20,
	SHIELD_RANGE = 200.00,
	SHIELD_TIME = 8.00,
	TOTEM_TIME = 15.00,
	TOTEM_STEP = 1.50,
	TOTEM_RANGE = 600.00,
	ECHO_RANGE = 800.00,
	ECHO = 0.50,
	MAELSTROM_TIME = 6.00,
	MAELSTROM_STEP = 0.50,
	MAELSTROM_HEIGHT = 300.00,
}

do
	local BOUNCES = {2, 3, 3, 4, 4}
	local STATIC = "seer_static"
	local HIT_EFFECT = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"
	local MAELSTROM_BUFF = FourCC("B8E1")
	local shields = {}
	local totems = {}
	local maelstroms = {}

	function Seer.bounces(level)
		return BOUNCES[level]
	end

	-- Share of the base amount for each hit of one chain: 1, 0.75, 0.5625, ...
	function Seer.chainShares(bounces)
		local out, share = {}, 1.00
		for i = 1, bounces + 1 do
			out[i] = share
			share = share * (1.00 - Seer.FALLOFF)
		end
		return out
	end

	function Seer.splitMultiplier(static)
		return 1.00 + Seer.PER_STATIC * static
	end

	function Seer.static(unit, seer)
		return SkillMarks.stacks(unit, STATIC, seer)
	end

	local function addStatic(unit, seer)
		if UnitAlive(unit) then
			SkillMarks.add(unit, STATIC, {owner = seer, stacks = 1, max = Seer.STATIC_MAX, duration = Seer.STATIC_TIME})
		end
	end

	local function bolt(x, y, z, target)
		local lightning = AddLightningEx("CLPB", true, x, y, z, GetUnitX(target), GetUnitY(target), 60.00)
		local t = CreateTimer()
		TimerStart(t, 0.25, false, function()
			DestroyLightning(lightning)
			DestroyTimer(t)
		end)
		DestroyEffect(AddSpecialEffectTarget(HIT_EFFECT, target, "origin"))
	end

	local function chain(caster, first, amount, bounces, x, y, z)
		local enemy = Targets.enemiesOf(caster)
		local shares = Seer.chainShares(bounces)
		local hit = {}
		local current = first
		for i = 1, #shares do
			bolt(x, y, z, current)
			hit[current] = true
			Damage.deal(caster, current, amount * shares[i], Damage.ELEMENTAL)
			addStatic(current, caster)
			x, y, z = GetUnitX(current), GetUnitY(current), 60.00
			local next = Targets.near(x, y, Seer.BOUNCE_RANGE, function(u)
				return not hit[u] and enemy(u)
			end)[1]
			if next == nil then
				return
			end
			current = next.unit
		end
	end

	local function liveTotem(caster)
		local zone = totems[caster]
		if zone == nil or zone.stopped then
			return nil
		end
		return zone
	end

	-- A live totem of the Seer within ECHO_RANGE of him casts a weaker copy from itself.
	local function chainLightning(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E1"), level)
		local tx, ty = GetUnitX(target), GetUnitY(target)
		chain(caster, target, amount, BOUNCES[level], GetUnitX(caster), GetUnitY(caster), 80.00)
		local totem = liveTotem(caster)
		if totem == nil then
			return
		end
		local dx, dy = totem.x - GetUnitX(caster), totem.y - GetUnitY(caster)
		if dx * dx + dy * dy > Seer.ECHO_RANGE * Seer.ECHO_RANGE then
			return
		end
		local first = target
		if not UnitAlive(first) then
			local next = Targets.near(tx, ty, Seer.BOUNCE_RANGE, Targets.enemiesOf(caster))[1]
			first = next and next.unit
		end
		if first ~= nil then
			chain(caster, first, amount * Seer.ECHO, BOUNCES[level], totem.x, totem.y, 120.00)
		end
	end

	function Seer.splitLine(caster, x, y)
		local cx, cy = GetUnitX(caster), GetUnitY(caster)
		local dx, dy = x - cx, y - cy
		local length = math.sqrt(dx * dx + dy * dy)
		if length < 1.00 then
			local facing = GetUnitFacing(caster) * bj_DEGTORAD
			dx, dy, length = Cos(facing), Sin(facing), 1.00
		end
		return cx, cy, cx + dx / length * Seer.SPLIT_LENGTH, cy + dy / length * Seer.SPLIT_LENGTH
	end

	local function earthsplitter(caster, target, level, x, y)
		if target ~= nil then
			x, y = GetUnitX(target), GetUnitY(target)
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E2"), level)
		local x1, y1, x2, y2 = Seer.splitLine(caster, x, y)
		local list = Targets.line(x1, y1, x2, y2, Seer.SPLIT_HALF_WIDTH, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			local static = SkillMarks.consume(u, STATIC, caster)
			Damage.deal(caster, u, amount * Seer.splitMultiplier(static), Damage.ELEMENTAL)
		end
	end

	function Seer.shieldOf(unit)
		local zone = shields[unit]
		if zone == nil or zone.stopped then
			return nil
		end
		return zone
	end

	local function stormShield(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local old = Seer.shieldOf(target)
		if old ~= nil then
			Zones.stop(old)
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E3"), level)
		shields[target] = Zones.start({
			owner = caster, follow = target, radius = Seer.SHIELD_RANGE, duration = Seer.SHIELD_TIME, interval = 1.00,
			tag = "storm_shield",
			onTick = function(zone)
				if GetUnitTypeId(caster) == 0 then
					return
				end
				local list = Zones.units(zone, Targets.enemiesOf(caster))
				for i = 1, #list do
					Damage.deal(caster, list[i].unit, amount, Damage.ELEMENTAL)
					if zone.ticks % 2 == 0 then
						addStatic(list[i].unit, caster)
					end
				end
			end,
		})
	end

	function Seer.totemOf(caster)
		return liveTotem(caster)
	end

	local function stormTotem(caster, _, level, x, y)
		local old = liveTotem(caster)
		if old ~= nil then
			Zones.stop(old)
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2E4"), level)
		local zone = Zones.start({
			owner = caster, x = x, y = y, radius = Seer.TOTEM_RANGE, duration = Seer.TOTEM_TIME, interval = Seer.TOTEM_STEP,
			tag = "storm_totem", ward = "n2E1",
			onTick = function(z)
				if GetUnitTypeId(caster) == 0 then
					return
				end
				local nearest = Zones.units(z, Targets.enemiesOf(caster))[1]
				if nearest ~= nil then
					bolt(z.x, z.y, 120.00, nearest.unit)
					Damage.deal(caster, nearest.unit, amount, Damage.ELEMENTAL)
				end
			end,
			onEnd = function(z)
				if totems[caster] == z then
					totems[caster] = nil
				end
			end,
		})
		totems[caster] = zone
	end

	function Seer.maelstromOf(caster)
		local zone = maelstroms[caster]
		if zone == nil or zone.stopped then
			return nil
		end
		return zone
	end

	-- The slow is the ward's aura, whose buff outlives the ward, so the end strips it.
	local function maelstrom(caster, _, level, x, y)
		local row = SkillScaling.row("A2E5")
		local amount = SkillScaling.amount(caster, row, level)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local old = Seer.maelstromOf(caster)
		if old ~= nil then
			Zones.stop(old)
		end
		maelstroms[caster] = Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = Seer.MAELSTROM_TIME, interval = Seer.MAELSTROM_STEP,
			tag = "maelstrom", ward = "n8E1",
			onTick = function(zone)
				if GetUnitTypeId(caster) == 0 then
					return
				end
				local list = Zones.units(zone, Targets.enemiesOf(caster))
				if #list == 0 then
					return
				end
				local pick = list[GetRandomInt(1, #list)].unit
				bolt(zone.x, zone.y, Seer.MAELSTROM_HEIGHT, pick)
				Damage.deal(caster, pick, amount, Damage.ELEMENTAL)
				addStatic(pick, caster)
			end,
			onEnd = function(zone)
				if maelstroms[caster] == zone then
					maelstroms[caster] = nil
				end
				local list = Targets.near(zone.x, zone.y, zone.radius + 200.00, Targets.enemiesOf(caster))
				for i = 1, #list do
					UnitRemoveAbility(list[i].unit, MAELSTROM_BUFF)
				end
			end,
		})
	end

	Spells.register("A2E1", chainLightning, {castTime = SkillScaling.row("A2E1").castTime})
	Spells.register("A2E5", maelstrom, {castTime = SkillScaling.row("A2E5").castTime})
	Spells.register("A2E2", earthsplitter)
	Spells.register("A2E3", stormShield)
	Spells.register("A2E4", stormTotem)

	function Seer.init()
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			shields[u] = nil
			totems[u] = nil
			maelstroms[u] = nil
		end)
	end
end
SoulWarden = {
	LEAP_TIME = 0.35,
	LEAP_HEIGHT = 160.00,
	BOUND_TIME = 6.00,
	REND_TIME = 6.00,
	MAUL_RANGE = 300.00,
	MAUL_SPLASH = 0.60,
	MAUL_STUN = "A2U8",
	BLEED_SHARE = 0.40,
	BLEED_RENT = 1.50,
	BLEED_TICKS = 4,
	FORM_TIME = 15.00,
	FORM_SCALE = 1.30,
	FORM_BLOCK = 15,
	FORM_WOLF_SPEED = 0.25,
	FORM_WOLF_MOVE = 0.15,
	BLOCK_FLAT = 20.00,
	BLOCK_STR = 0.25,
	BLOCK_MINIMUM = 3.00,
	PRIMAL_SHARE = 0.25,
	BEAST_TAUNT = 300.00,
	BEAST_TAUNT_STEP = 3.00,
	BEAST_LEASH = 700.00,
	BEAST_DURATION = {20.00, 25.00, 30.00},
	BEAR = "n6U1",
	WOLF = "n6U2",
}

do
	local PRIMAL = FourCC("A2U4")
	local BOUND = "spirit_bound"
	local REND = "spirit_rend"
	local BEAR_AURA = FourCC("A2U6")
	local WOLF_AURA = FourCC("A2U7")
	local BOUND_REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local REND_BONUS = {0.15, 0.17, 0.19, 0.21, 0.23}
	local FORM_REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local FORM_LIFESTEAL = {0.15, 0.17, 0.19, 0.21, 0.23}
	local BLOCK_CHANCE = {25, 27, 29, 31, 33}
	local WOLF_SPEED = {0.10, 0.12, 0.14, 0.16, 0.18}
	local DODGE_CHANCE = {8, 9, 10, 11, 12}
	local LEAP_EFFECT = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local BOUND_EFFECT = "Abilities\\Spells\\NightElf\\SpiritOfVengeance\\SpiritOfVengeanceBirthMissile.mdl"
	local REND_EFFECT = "Objects\\Spawnmodels\\Critters\\Albatross\\CritterBloodAlbatross.mdl"
	local MAUL_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local BEAST_EFFECT = "Abilities\\Spells\\Orc\\FeralSpirit\\feralspirittarget.mdl"
	local ORDER_ATTACK = 851983
	local forms = {}
	local modes = {}
	local beasts = {}

	function SoulWarden.roll(chance)
		return GetRandomInt(1, 100) <= chance
	end

	-- Primal Balance: base damage that makes every STR, AGI and INT point worth PRIMAL_SHARE attack, minus what the engine gives for the primary.
	function SoulWarden.primalDelta(str, agi, int, engineBonus)
		return math.floor(SoulWarden.PRIMAL_SHARE * (str + agi + int)) - engineBonus
	end

	function SoulWarden.modeOf(str, agi)
		return str >= agi and "bear" or "wolf"
	end

	function SoulWarden.mode(unit)
		return SoulWarden.modeOf(GetHeroStr(unit, true), GetHeroAgi(unit, true))
	end

	function SoulWarden.speedDelta(cooldown, bonus)
		return cooldown / (1.00 + bonus) - cooldown
	end

	function SoulWarden.boundFactor(reduction, targetBoundIt)
		if reduction == nil or targetBoundIt then
			return 1.00
		end
		return 1.00 - reduction
	end

	function SoulWarden.formReduction(level)
		return FORM_REDUCTION[level]
	end

	function SoulWarden.boundReduction(level)
		return BOUND_REDUCTION[level]
	end

	function SoulWarden.rendBonus(level)
		return REND_BONUS[level]
	end

	function SoulWarden.formLifesteal(level)
		return FORM_LIFESTEAL[level]
	end

	function SoulWarden.wolfSpeed(level)
		return WOLF_SPEED[level]
	end

	function SoulWarden.dodgeChance(level)
		return DODGE_CHANCE[level]
	end

	function SoulWarden.block(str)
		return SoulWarden.BLOCK_FLAT + SoulWarden.BLOCK_STR * str
	end

	function SoulWarden.formOf(unit)
		local form = forms[unit]
		if form ~= nil and form.ends > Clock.now() then
			return form
		end
		return nil
	end

	function SoulWarden.inForm(unit)
		return SoulWarden.formOf(unit) ~= nil
	end

	function SoulWarden.blockChance(unit)
		local level = GetUnitAbilityLevel(unit, PRIMAL)
		if level == 0 then
			return 0
		end
		local form = SoulWarden.formOf(unit)
		return BLOCK_CHANCE[level] + ((form ~= nil and form.mode == "bear") and SoulWarden.FORM_BLOCK or 0)
	end

	function SoulWarden.beastsOf(unit)
		local list = beasts[unit]
		return list ~= nil and list.units or {}
	end

	local function floating(unit, text, r, g, b)
		local tag = CreateTextTag()
		SetTextTagText(tag, text, 0.023)
		SetTextTagPosUnit(tag, unit, 40.00)
		SetTextTagColor(tag, r, g, b, 255)
		SetTextTagVelocity(tag, 0.00, 0.03)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.00)
		SetTextTagFadepoint(tag, 1.00)
	end

	local function showMode(hero, mode)
		local shown = modes[hero]
		if shown == mode then
			return
		end
		if shown ~= nil then
			UnitRemoveAbility(hero, shown == "bear" and BEAR_AURA or WOLF_AURA)
		end
		modes[hero] = mode
		if mode == nil then
			return
		end
		UnitAddAbility(hero, mode == "bear" and BEAR_AURA or WOLF_AURA)
		if mode == "bear" then
			floating(hero, "Bear mode", 200, 150, 80)
		else
			floating(hero, "Wolf mode", 140, 200, 255)
		end
	end

	function SoulWarden.refresh(hero)
		local level = GetUnitAbilityLevel(hero, PRIMAL)
		if level == 0 then
			if modes[hero] ~= nil or UnitDeltas.get(hero, "A2U4", "baseDamage") ~= 0 then
				UnitDeltas.set(hero, "A2U4", "baseDamage", 0)
				UnitDeltas.set(hero, "A2U4", "attackCooldown", 0)
				UnitDeltas.set(hero, "A2U4", "moveSpeed", 0)
				showMode(hero, nil)
			end
			return
		end
		local str, agi, int = GetHeroStr(hero, true), GetHeroAgi(hero, true), GetHeroInt(hero, true)
		local mode = SoulWarden.modeOf(str, agi)
		UnitDeltas.set(hero, "A2U4", "baseDamage", SoulWarden.primalDelta(str, agi, int, math.floor(Stats.primaryAttributeDamage(hero))))
		local speed, move = 0.00, 0.00
		if mode == "wolf" then
			speed = WOLF_SPEED[level]
		end
		local form = SoulWarden.formOf(hero)
		if form ~= nil and form.mode == "wolf" then
			speed = speed + SoulWarden.FORM_WOLF_SPEED
			move = SoulWarden.FORM_WOLF_MOVE
		end
		UnitDeltas.set(hero, "A2U4", "attackCooldown", SoulWarden.speedDelta(UnitDeltas.base(hero, "attackCooldown"), speed))
		UnitDeltas.set(hero, "A2U4", "moveSpeed", UnitDeltas.base(hero, "moveSpeed") * move)
		showMode(hero, mode)
	end

	local function bind(warden, target, level)
		local mark = SkillMarks.add(target, BOUND, {owner = warden, max = 1, duration = SoulWarden.BOUND_TIME})
		mark.data.reduction = BOUND_REDUCTION[level]
		DestroyEffect(AddSpecialEffectTarget(BOUND_EFFECT, target, "overhead"))
	end

	local function rend(warden, target, level)
		local mark = SkillMarks.add(target, REND, {owner = warden, max = 1, duration = SoulWarden.REND_TIME})
		mark.data.bonus = REND_BONUS[level]
		DestroyEffect(AddSpecialEffectTarget(REND_EFFECT, target, "chest"))
	end

	local function areaOf(caster, id, level, fallback)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		return radius > 0 and radius or fallback
	end

	local function spiritLeap(caster, _, level, x, y)
		local row = SkillScaling.row("A2U1")
		local radius = areaOf(caster, row.id, level, 200.00)
		Dash.move(caster, x, y, {duration = SoulWarden.LEAP_TIME, height = SoulWarden.LEAP_HEIGHT, onLand = function(unit, lx, ly)
			DestroyEffect(AddSpecialEffect(LEAP_EFFECT, lx, ly))
			local amount = SkillScaling.amount(unit, row, level)
			local mode = SoulWarden.mode(unit)
			local list = Targets.near(lx, ly, radius, Targets.enemiesOf(unit))
			for i = 1, #list do
				local u = list[i].unit
				Damage.deal(unit, u, amount, Damage.PHYSICAL)
				if UnitAlive(u) then
					if mode == "bear" then
						bind(unit, u, level)
					else
						rend(unit, u, level)
					end
				end
			end
		end})
	end

	local function bleed(caster, target, total)
		local tick = total / SoulWarden.BLEED_TICKS
		local done = 0
		local t = CreateTimer()
		TimerStart(t, 1.00, true, function()
			done = done + 1
			if UnitAlive(target) and GetUnitTypeId(caster) ~= 0 then
				Damage.deal(caster, target, tick, Damage.PHYSICAL)
			end
			if done >= SoulWarden.BLEED_TICKS or not UnitAlive(target) then
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	local function maul(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2U2"), level)
		local mode = SoulWarden.mode(caster)
		local rent = SkillMarks.get(target, REND, caster) ~= nil
		DestroyEffect(AddSpecialEffectTarget(MAUL_EFFECT, target, "origin"))
		Damage.deal(caster, target, amount, Damage.PHYSICAL)
		if mode == "wolf" then
			if UnitAlive(target) then
				bleed(caster, target, amount * SoulWarden.BLEED_SHARE * (rent and SoulWarden.BLEED_RENT or 1.00))
			end
			return
		end
		if UnitAlive(target) then
			DummyCast.target(caster, SoulWarden.MAUL_STUN, 1, "creepthunderbolt", target)
		end
		local form = SoulWarden.formOf(caster)
		if form == nil or form.mode ~= "bear" then
			return
		end
		local enemies = Targets.enemiesOf(caster)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), SoulWarden.MAUL_RANGE, function(u)
			return u ~= target and enemies(u) and SkillMarks.get(u, BOUND, caster) ~= nil
		end)
		for i = 1, #list do
			Damage.deal(caster, list[i].unit, amount * SoulWarden.MAUL_SPLASH, Damage.PHYSICAL)
		end
	end

	-- SetUnitScale alone leaves UNIT_RF_SCALING_VALUE at the object value, so the next read would lose the form.
	local function setScale(unit, scale)
		SetUnitScale(unit, scale, scale, scale)
		BlzSetUnitRealField(unit, UNIT_RF_SCALING_VALUE, scale)
	end

	local function endForm(unit)
		local form = forms[unit]
		if form == nil then
			return
		end
		forms[unit] = nil
		DestroyTimer(form.timer)
		if GetUnitTypeId(unit) ~= 0 then
			if form.scaled then
				setScale(unit, form.scale)
			end
			SoulWarden.refresh(unit)
		end
	end

	local function spiritForm(caster, _, level)
		local form = forms[caster]
		if form == nil then
			form = {scale = BlzGetUnitRealField(caster, UNIT_RF_SCALING_VALUE), timer = CreateTimer()}
			forms[caster] = form
		end
		form.mode = SoulWarden.mode(caster)
		form.level = level
		form.ends = Clock.now() + SoulWarden.FORM_TIME
		if form.mode == "bear" and not form.scaled then
			form.scaled = true
			setScale(caster, form.scale * SoulWarden.FORM_SCALE)
		elseif form.mode == "wolf" and form.scaled then
			form.scaled = false
			setScale(caster, form.scale)
		end
		TimerStart(form.timer, SoulWarden.FORM_TIME, false, function()
			endForm(caster)
		end)
		SoulWarden.refresh(caster)
	end

	local function clearBeasts(warden)
		local list = beasts[warden]
		if list == nil then
			return
		end
		beasts[warden] = nil
		DestroyTimer(list.timer)
		for i = 1, #list.units do
			if UnitAlive(list.units[i]) then
				KillUnit(list.units[i])
			end
		end
	end

	local function taunt(bear)
		local list = Targets.near(GetUnitX(bear), GetUnitY(bear), SoulWarden.BEAST_TAUNT, Targets.enemiesOf(bear))
		for i = 1, #list do
			local u = list[i].unit
			if not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
				IssueTargetOrderById(u, ORDER_ATTACK, bear)
			end
		end
	end

	function SoulWarden.beastStats(mode, str, agi)
		if mode == "bear" then
			return {life = 1500 + 15 * str, damage = 30 + 0.3 * str}, 1
		end
		return {life = 600 + 6 * agi, damage = 40 + 0.4 * agi}, 2
	end

	local function spiritBeast(caster, _, level)
		clearBeasts(caster)
		local mode = SoulWarden.mode(caster)
		local stats, count = SoulWarden.beastStats(mode, GetHeroStr(caster, true), GetHeroAgi(caster, true))
		local code = mode == "bear" and SoulWarden.BEAR or SoulWarden.WOLF
		local duration = SoulWarden.BEAST_DURATION[level]
		local list = {mode = mode, units = {}, timer = CreateTimer(), steps = 0}
		beasts[caster] = list
		local facing = GetUnitFacing(caster) * bj_DEGTORAD
		for i = 1, count do
			local side = count == 1 and 0 or (i == 1 and -1 or 1)
			local x = GetUnitX(caster) + 120 * Cos(facing) - 80 * side * Sin(facing)
			local y = GetUnitY(caster) + 120 * Sin(facing) + 80 * side * Cos(facing)
			-- One average point of the unit's 1d1 dice is part of the attack.
			local u = Zones.summon(GetOwningPlayer(caster), code, x, y, duration, {life = stats.life, damage = stats.damage - 1})
			DestroyEffect(AddSpecialEffect(BEAST_EFFECT, x, y))
			list.units[#list.units + 1] = u
		end
		if mode == "bear" then
			taunt(list.units[1])
		end
		TimerStart(list.timer, 1.00, true, function()
			list.steps = list.steps + 1
			local alive = 0
			for i = 1, #list.units do
				local u = list.units[i]
				if UnitAlive(u) then
					alive = alive + 1
					local dx, dy = GetUnitX(u) - GetUnitX(caster), GetUnitY(u) - GetUnitY(caster)
					if dx * dx + dy * dy > SoulWarden.BEAST_LEASH * SoulWarden.BEAST_LEASH then
						IssuePointOrder(u, "attack", GetUnitX(caster), GetUnitY(caster))
					end
					if list.mode == "bear" and list.steps % math.floor(SoulWarden.BEAST_TAUNT_STEP + 0.5) == 0 then
						taunt(u)
					end
				end
			end
			if alive == 0 or not UnitAlive(caster) then
				clearBeasts(caster)
			end
		end)
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target == nil then
			return
		end
		local form = SoulWarden.formOf(target)
		if form ~= nil and form.mode == "bear" then
			event.amount = event.amount * (1.00 - FORM_REDUCTION[form.level])
		end
		if source == nil then
			return
		end
		local mark = SkillMarks.get(source, BOUND)
		if mark ~= nil then
			event.amount = event.amount * SoulWarden.boundFactor(mark.data.reduction, SkillMarks.get(source, BOUND, target) ~= nil)
		end
		local rent = SkillMarks.get(target, REND, source)
		if rent ~= nil then
			event.amount = event.amount * (1.00 + rent.data.bonus)
		end
	end

	-- Registered in init, after Difficulty, so the block takes a flat amount off the final hit like Druid Armour.
	local function onPrimalBalance(event)
		local target = event.target
		if not event.isAttack or target == nil or event.amount <= 0 then
			return
		end
		local level = GetUnitAbilityLevel(target, PRIMAL)
		if level == 0 then
			return
		end
		if SoulWarden.mode(target) == "bear" then
			if SoulWarden.roll(SoulWarden.blockChance(target)) then
				event.amount = HeroPassives.blocked(event.amount, SoulWarden.block(GetHeroStr(target, true)), SoulWarden.BLOCK_MINIMUM)
			end
		elseif SoulWarden.roll(DODGE_CHANCE[level]) then
			event.amount = 0.00
			floating(target, "dodge", 140, 200, 255)
		end
	end

	local function onAfterDamage(event)
		local source = event.source
		if not event.isAttack or source == nil or event.amount <= 0 then
			return
		end
		local form = SoulWarden.formOf(source)
		if form ~= nil and form.mode == "wolf" then
			Heal.apply(source, source, event.amount * FORM_LIFESTEAL[form.level])
		end
	end

	Spells.register("A2U1", spiritLeap)
	Spells.register("A2U2", maul)
	Spells.register("A2U3", spiritForm)
	Spells.register("A2U5", spiritBeast)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function SoulWarden.init()
		Damage.onBefore(onPrimalBalance)
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			if forms[unit] ~= nil then
				DestroyTimer(forms[unit].timer)
				forms[unit] = nil
			end
			modes[unit] = nil
			if beasts[unit] ~= nil then
				clearBeasts(unit)
			end
		end)
	end
end
Keeper = {
	BLOOM_TIME = 8.00,
	BLOOM_TICK = 1.00,
	MAX_STACKS = 3,
	LOW_LIFE = 0.35,
	BARK_TIME = 10.00,
	BARK_HEAL = 1.25,
	THORN_SHARE = 0.50,
	THORN_RANGE = 700.00,
	GROVE_RANGE = 400.00,
	TREANT_LIFE_INT = 8.00,
	TREANT_ATTACK_INT = 0.25,
	SWARM_SILENCE = "A2K6",
	THORN_ROOT = "A3D1",
}

do
	local BLOOM_BUFF = FourCC("B2K1")
	local BARK_REDUCTION = {0.15, 0.18, 0.21, 0.24, 0.27}
	local GROVE_TIME = {30, 35, 40}
	local TREANT_LIFE = {600, 700, 800}
	local TREANT_ATTACK = {24, 26, 28}
	local BLOOM_EFFECT = "Abilities\\Spells\\NightElf\\Tranquility\\TranquilityTarget.mdl"
	local BARK_EFFECT = "Abilities\\Spells\\NightElf\\Barkskin\\BarkSkinTarget.mdl"
	local THORN_EFFECT = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl"
	local GROVE_EFFECT = "Abilities\\Spells\\NightElf\\Rejuvenation\\RejuvenationTarget.mdl"
	local SWARM_EFFECT = "Abilities\\Spells\\Undead\\CarrionSwarm\\CarrionSwarmDamage.mdl"
	local blooms = {}
	local barks = {}
	local treants = {}
	local swarms = {}

	-- Each cast adds a stack up to the cap and restarts the time; the latest cast sets the amounts.
	function Keeper.addStack(state, now, perTick, bloom)
		state.stacks = math.min(Keeper.MAX_STACKS, (state.stacks or 0) + 1)
		state.ends = now + Keeper.BLOOM_TIME
		state.perTick, state.bloom = perTick, bloom
		return state
	end

	function Keeper.dropsLow(life, amount, maxLife)
		return life - amount < maxLife * Keeper.LOW_LIFE
	end

	function Keeper.treantStats(level, int)
		return TREANT_LIFE[level] + Keeper.TREANT_LIFE_INT * int, TREANT_ATTACK[level] + Keeper.TREANT_ATTACK_INT * int
	end

	function Keeper.groveTime(level)
		return GROVE_TIME[level]
	end

	function Keeper.barkReduction(level)
		return BARK_REDUCTION[level]
	end

	function Keeper.bloomOf(unit)
		return blooms[unit]
	end

	function Keeper.barked(unit)
		local bark = barks[unit]
		return bark ~= nil and bark.ends > Clock.now()
	end

	local function healFactor(unit)
		return Keeper.barked(unit) and Keeper.BARK_HEAL or 1.00
	end

	local function stop(target, state)
		if blooms[target] == state then
			blooms[target] = nil
		end
		PauseTimer(state.timer)
		DestroyTimer(state.timer)
	end

	local function bloom(target, state)
		stop(target, state)
		if UnitAlive(target) then
			DestroyEffect(AddSpecialEffectTarget(BLOOM_EFFECT, target, "origin"))
			Heal.apply(state.keeper, target, state.stacks * state.bloom * healFactor(target))
			UnitRemoveAbility(target, BLOOM_BUFF)
		end
	end

	local function tick(target, state)
		if blooms[target] ~= state then
			return
		end
		if not UnitAlive(target) then
			stop(target, state)
			return
		end
		Heal.apply(state.keeper, target, state.stacks * state.perTick * healFactor(target))
		if Clock.now() >= state.ends - 0.05 then
			bloom(target, state)
		end
	end

	local function lifebloom(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2K1")
		local state = blooms[target]
		if state == nil then
			state = {stacks = 0, timer = CreateTimer()}
			blooms[target] = state
			TimerStart(state.timer, Keeper.BLOOM_TICK, true, function()
				tick(target, state)
			end)
		end
		state.keeper = caster
		local ticks = Keeper.BLOOM_TIME / Keeper.BLOOM_TICK
		Keeper.addStack(state, Clock.now(), SkillScaling.amount(caster, row, level) / ticks, SkillScaling.amount(caster, row, level, "second"))
	end

	-- The hit has not landed yet, so a bloom from it can still save the ally.
	local function onAfterDamage(event)
		local target = event.target
		local state = target ~= nil and blooms[target] or nil
		if state == nil or event.amount <= 0 then
			return
		end
		if Keeper.dropsLow(GetWidgetLife(target), event.amount, GetUnitState(target, UNIT_STATE_MAX_LIFE)) then
			bloom(target, state)
		end
	end

	local function thornbind(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2K3"), level)
		if not DummyCast.target(caster, Keeper.THORN_ROOT, 1, "entanglingroots", target) then
			DestroyEffect(AddSpecialEffectTarget(THORN_EFFECT, target, "origin"))
		end
		local _, landed = Damage.deal(caster, target, amount, Damage.ELEMENTAL)
		local ally = Targets.mostInjuredHero(caster, Keeper.THORN_RANGE)
		if ally ~= nil and landed ~= nil and landed > 0 then
			Heal.apply(caster, ally, landed * Keeper.THORN_SHARE)
		end
	end

	local function endBark(unit)
		local bark = barks[unit]
		if bark == nil then
			return
		end
		barks[unit] = nil
		DestroyTimer(bark.timer)
		DestroyEffect(bark.effect)
	end

	local function barkskin(caster, target, level)
		if target == nil or not UnitAlive(target) or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local bark = barks[target]
		if bark == nil then
			bark = {timer = CreateTimer(), effect = AddSpecialEffectTarget(BARK_EFFECT, target, "chest")}
			barks[target] = bark
		end
		bark.ends = Clock.now() + Keeper.BARK_TIME
		bark.reduction = BARK_REDUCTION[level]
		TimerStart(bark.timer, Keeper.BARK_TIME, false, function()
			endBark(target)
		end)
	end

	local function onBeforeDamage(event)
		local target = event.target
		if target ~= nil and Keeper.barked(target) then
			event.amount = event.amount * (1.00 - barks[target].reduction)
		end
	end

	function Keeper.treantOf(keeper)
		return treants[keeper]
	end

	local function grove(caster, _, level, x, y)
		local old = treants[caster]
		if old ~= nil and UnitAlive(old) then
			KillUnit(old)
		end
		local life, attack = Keeper.treantStats(level, GetHeroInt(caster, true))
		local duration = GROVE_TIME[level]
		local treant = Zones.summon(GetOwningPlayer(caster), "n2K1", x, y, duration, {life = life, damage = attack})
		treants[caster] = treant
		local row = SkillScaling.row("A2K2")
		local radius = Keeper.GROVE_RANGE
		local landing = SkillScaling.amount(caster, row, level, "second")
		local near = Targets.near(x, y, radius, Targets.alliesOf(caster))
		for i = 1, #near do
			local u = near[i].unit
			if u ~= treant and GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
				DestroyEffect(AddSpecialEffectTarget(GROVE_EFFECT, u, "origin"))
				Heal.apply(caster, u, landing)
			end
		end
		Zones.start({
			owner = caster, x = x, y = y, radius = radius, duration = duration, interval = 1.00, follow = treant, tag = "grove",
			onTick = function(zone)
				local per = SkillScaling.amount(caster, row, level)
				local list = Zones.units(zone, Targets.alliesOf(caster))
				for i = 1, #list do
					local u = list[i].unit
					if GetWidgetLife(u) < GetUnitState(u, UNIT_STATE_MAX_LIFE) then
						DestroyEffect(AddSpecialEffectTarget(GROVE_EFFECT, u, "origin"))
						Heal.apply(caster, u, per)
					end
				end
			end,
		})
	end

	function Keeper.swarmOf(unit)
		return swarms[unit]
	end

	local function endSwarm(target, state)
		if swarms[target] == state then
			swarms[target] = nil
		end
		PauseTimer(state.timer)
		DestroyTimer(state.timer)
	end

	-- One swarm per enemy: a new one replaces the old.
	local function insectSwarm(caster, _, level, x, y)
		local row = SkillScaling.row("A2K5")
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local perTick = SkillScaling.amount(caster, row, level) / row.ticks
		local list = Targets.near(x, y, radius, Targets.enemiesOf(caster))
		if #list > 0 then
			DummyCast.point(caster, Keeper.SWARM_SILENCE, 1, "silence", x, y)
		end
		for i = 1, #list do
			local target = list[i].unit
			local old = swarms[target]
			if old ~= nil then
				endSwarm(target, old)
			end
			local state = {timer = CreateTimer(), done = 0}
			swarms[target] = state
			TimerStart(state.timer, row.duration / row.ticks, true, function()
				state.done = state.done + 1
				local live = UnitAlive(target) and GetUnitTypeId(caster) ~= 0
				if live then
					DestroyEffect(AddSpecialEffectTarget(SWARM_EFFECT, target, "chest"))
					Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
				end
				if state.done >= row.ticks or not live then
					endSwarm(target, state)
				end
			end)
		end
	end

	Spells.register("A2K1", lifebloom)
	Spells.register("A2K2", grove, {castTime = SkillScaling.row("A2K2").castTime})
	Spells.register("A2K3", thornbind, {castTime = SkillScaling.row("A2K3").castTime})
	Spells.register("A2K4", barkskin)
	Spells.register("A2K5", insectSwarm)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Keeper.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			local state = blooms[unit]
			if state ~= nil then
				stop(unit, state)
			end
			endBark(unit)
			treants[unit] = nil
			if swarms[unit] ~= nil then
				endSwarm(unit, swarms[unit])
			end
		end)
	end
end
Herald = {
	AMBUSH_WINDOW = 3.00,
	EXPOSE_TIME = 6.00,
	EXPOSE_BONUS = 0.10,
	CRESCENDO_TIME = 4.00,
	CRIT_BASE = 1.60,
	CRIT_AGI = 0.003,
	RALLY_RANGE = 400.00,
}

do
	local AMBUSH = FourCC("A2H1")
	local WAR_SONG = FourCC("A2H2")
	local PRECISION = FourCC("A2H3")
	local CRESCENDO = FourCC("A2H5")
	local RALLYING_VERSE = FourCC("A2H4")
	local FINALE_AURA = FourCC("A2H7")
	local FINALE_TIME = {10.00, 12.00, 14.00}
	local WIND_WALK_BUFF = FourCC("BOwk")
	local EXPOSED = "exposed"
	local RALLIED = "rallied"
	local CRIT_CHANCE = {0.15, 0.18, 0.21, 0.24, 0.27}
	local RALLY_BONUS = {0.15, 0.20, 0.25, 0.30, 0.35}
	local RALLY_TIME = {4, 5, 6, 7, 8}
	local AMBUSH_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local RALLY_EFFECT = "Abilities\\Spells\\Other\\GeneralAuraTarget\\GeneralAuraTarget.mdl"
	local pending = {}
	local crescendos = {}
	local finales = {}

	function Herald.critMultiplier(agi)
		return Herald.CRIT_BASE + Herald.CRIT_AGI * agi
	end

	function Herald.critChance(level)
		return CRIT_CHANCE[level]
	end

	function Herald.rally(level)
		return RALLY_BONUS[level], RALLY_TIME[level]
	end

	-- Multiplier of one attack: the Herald crits a target he Exposed (or by chance), allies hit it 10 % harder.
	function Herald.attackFactor(exposedBySource, exposedByAlly, crit, critMultiplier)
		if exposedBySource or crit then
			return critMultiplier
		end
		if exposedByAlly then
			return 1.00 + Herald.EXPOSE_BONUS
		end
		return 1.00
	end

	local function showCrit(target, amount)
		local tag = CreateTextTag()
		SetTextTagText(tag, I2S(R2I(amount + 0.50)) .. "!", 0.026)
		SetTextTagPosUnit(tag, target, 40.00)
		SetTextTagColor(tag, 255, 40, 40, 255)
		SetTextTagVelocity(tag, 0.00, 0.04)
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.00)
		SetTextTagFadepoint(tag, 1.20)
	end

	function Herald.crescendoOn(unit)
		return crescendos[unit] ~= nil
	end

	local function endCrescendo(unit)
		local c = crescendos[unit]
		if c == nil then
			return
		end
		crescendos[unit] = nil
		DestroyTimer(c.timer)
		if c.added and GetUnitTypeId(unit) ~= 0 then
			UnitRemoveAbility(unit, CRESCENDO)
		end
	end

	-- A second, hidden copy of the aura with its own buff doubles War Song; only a copy added here is removed.
	local function crescendo(herald, duration)
		local level = GetUnitAbilityLevel(herald, WAR_SONG)
		if level == 0 then
			return
		end
		local now = Clock.now()
		local c = crescendos[herald]
		if c == nil then
			c = {timer = CreateTimer(), added = UnitAddAbility(herald, CRESCENDO), ends = now}
			crescendos[herald] = c
		end
		if c.added then
			SetUnitAbilityLevel(herald, CRESCENDO, level)
		end
		c.ends = math.max(c.ends, now + duration)
		TimerStart(c.timer, c.ends - now, false, function()
			endCrescendo(herald)
		end)
	end

	-- Wind Walk breaks when the attack lands, so the buff is read when the attack starts.
	local function onAttacked(target)
		local attacker = GetAttacker()
		local level = GetUnitAbilityLevel(attacker, AMBUSH)
		if level > 0 and GetUnitAbilityLevel(attacker, WIND_WALK_BUFF) > 0 then
			pending[attacker] = {target = target, level = level, at = Clock.now()}
		end
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if source == nil or target == nil then
			return
		end
		local rallied = SkillMarks.get(source, RALLIED)
		if rallied ~= nil then
			event.amount = event.amount * (1.00 + rallied.data.bonus)
		end
		if not event.isAttack then
			return
		end
		local bySource = SkillMarks.get(target, EXPOSED, source) ~= nil
		local exposed = SkillMarks.get(target, EXPOSED)
		local byAlly = exposed ~= nil and not bySource and IsUnitAlly(source, GetOwningPlayer(exposed.owner))
		local level = GetUnitAbilityLevel(source, PRECISION)
		local finale = finales[source] ~= nil
		local crit = finale or (level > 0 and GetRandomReal(0.00, 1.00) < CRIT_CHANCE[level])
		local isHerald = bySource or level > 0 or finale
		local factor = Herald.attackFactor(bySource, byAlly, crit, isHerald and Herald.critMultiplier(GetHeroAgi(source, true)) or 1.00)
		if factor ~= 1.00 then
			event.amount = event.amount * factor
			if bySource or crit then
				showCrit(target, event.amount)
			end
		end
	end

	local function onAfterDamage(event)
		local hit = pending[event.source]
		if hit == nil or not event.isAttack or hit.target ~= event.target then
			return
		end
		pending[event.source] = nil
		if Clock.now() - hit.at > Herald.AMBUSH_WINDOW or not UnitAlive(event.target) then
			return
		end
		local herald, target = event.source, event.target
		DestroyEffect(AddSpecialEffectTarget(AMBUSH_EFFECT, target, "origin"))
		Damage.deal(herald, target, SkillScaling.amount(herald, SkillScaling.row("A2H1"), hit.level), Damage.PHYSICAL)
		if UnitAlive(target) then
			SkillMarks.add(target, EXPOSED, {owner = herald, max = 1, duration = Herald.EXPOSE_TIME})
		end
		crescendo(herald, Herald.CRESCENDO_TIME)
	end

	local function rallyingVerse(caster, _, level)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), Herald.RALLY_RANGE, Targets.alliesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			UnitRemoveBuffs(u, false, true)
			local mark = SkillMarks.add(u, RALLIED, {owner = caster, max = 1, duration = RALLY_TIME[level]})
			mark.data.bonus = RALLY_BONUS[level]
			DestroyEffect(AddSpecialEffectTarget(RALLY_EFFECT, u, "origin"))
		end
	end

	function Herald.finaleLeft(unit)
		local f = finales[unit]
		return f ~= nil and math.max(0.00, f.ends - Clock.now()) or 0.00
	end

	local function endFinale(unit)
		local f = finales[unit]
		if f == nil then
			return
		end
		finales[unit] = nil
		DestroyTimer(f.timer)
		if f.added and GetUnitTypeId(unit) ~= 0 then
			UnitRemoveAbility(unit, FINALE_AURA)
		end
	end

	-- War Song x 3 = its own aura, the Crescendo copy kept up for the whole finale, and a third copy.
	local function finalCrescendo(herald, _, level)
		local duration = FINALE_TIME[level]
		endFinale(herald)
		local song = GetUnitAbilityLevel(herald, WAR_SONG)
		local f = {timer = CreateTimer(), ends = Clock.now() + duration, added = song > 0 and UnitAddAbility(herald, FINALE_AURA)}
		if f.added then
			SetUnitAbilityLevel(herald, FINALE_AURA, song)
		end
		finales[herald] = f
		TimerStart(f.timer, duration, false, function()
			endFinale(herald)
		end)
		crescendo(herald, duration)
		local verse = GetUnitAbilityLevel(herald, RALLYING_VERSE)
		if verse > 0 then
			rallyingVerse(herald, nil, verse)
		end
	end

	Spells.register("A2H4", rallyingVerse)
	Spells.register("A2H6", finalCrescendo)
	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Herald.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			pending[unit] = nil
			endCrescendo(unit)
			endFinale(unit)
		end)
	end
end
Sniper = {
	SHOT_LENGTH = 1000.00,
	SHOT_HALF_WIDTH = 100.00,
	SHOT_FALLOFF = 0.80,
	LEAP_TIME = 0.25,
	SLOW_RADIUS = 250.00,
	EMPOWER_TIME = 4.00,
	HAWK_TIME = 45.00,
	HAWK_STEP = 0.50,
	HAWK_LEASH = 500.00,
	SHRED_TIME = 6.00,
	AIM_TIME = 1.50,
}

do
	local SLOW = "A2N4"
	local HAWK = "n2N1"
	local SHRED = "hawk_shred"
	local SHRED_MAX = {3, 4, 5, 6, 7}
	local EMPOWER_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local SHOT_EFFECT = "Abilities\\Weapons\\MoonPriestessMissile\\MoonPriestessMissile.mdl"
	local DEADEYE = FourCC("A2N5")
	local AIM_LINE = "SPLK"
	local DEADEYE_EFFECT = "Abilities\\Weapons\\Mortar\\MortarMissile.mdl"
	local aims = {}
	local empowered = {}
	local hawks = {}
	local hawkList = {}
	local hawkOf = {}
	local lastTarget = {}
	local hawkTimer = nil

	-- The n-th enemy along the line (1-based) takes 20 % less than the one before.
	function Sniper.falloff(n)
		return Sniper.SHOT_FALLOFF ^ (n - 1)
	end

	function Sniper.shredMax(level)
		return SHRED_MAX[level]
	end

	function Sniper.shotEnd(x, y, tx, ty, facing)
		local dx, dy = tx - x, ty - y
		local length = math.sqrt(dx * dx + dy * dy)
		if length < 1.00 then
			dx, dy, length = math.cos(facing), math.sin(facing), 1.00
		end
		return x + dx / length * Sniper.SHOT_LENGTH, y + dy / length * Sniper.SHOT_LENGTH
	end

	function Sniper.empowered(unit)
		local e = empowered[unit]
		return e ~= nil and e.ends > Clock.now()
	end

	function Sniper.hawkOf(sniper)
		return hawkOf[sniper]
	end

	local function piercingShot(caster, target, level, x, y)
		if target ~= nil then
			x, y = GetUnitX(target), GetUnitY(target)
		end
		local cx, cy = GetUnitX(caster), GetUnitY(caster)
		local ex, ey = Sniper.shotEnd(cx, cy, x, y, GetUnitFacing(caster) * bj_DEGTORAD)
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2N1"), level)
		local list = Targets.line(cx, cy, ex, ey, Sniper.SHOT_HALF_WIDTH, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			DestroyEffect(AddSpecialEffectTarget(SHOT_EFFECT, u, "chest"))
			Damage.deal(caster, u, amount * Sniper.falloff(i), Damage.PHYSICAL)
		end
	end

	local function fallBack(caster, _, level, x, y)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), Sniper.SLOW_RADIUS, Targets.enemiesOf(caster))
		for i = 1, #list do
			DummyCast.target(caster, SLOW, 1, "slow", list[i].unit)
		end
		empowered[caster] = {ends = Clock.now() + Sniper.EMPOWER_TIME, level = level}
		Dash.move(caster, x, y, {duration = Sniper.LEAP_TIME})
	end

	local function shred(sniper, target, level)
		local key = "hawk " .. GetHandleId(sniper)
		local mark = SkillMarks.add(target, SHRED, {owner = sniper, max = SHRED_MAX[level], duration = Sniper.SHRED_TIME, onExpire = function()
			if GetUnitTypeId(target) ~= 0 then
				UnitDeltas.set(target, key, "armor", 0)
			end
		end})
		UnitDeltas.set(target, key, "armor", -mark.stacks)
	end

	local function onBeforeDamage(event)
		if event.isAttack and hawks[event.source] ~= nil then
			event.amount = 0.00
		end
	end

	-- The hawk's own hit is zeroed; the Sniper deals the scripted hit so kill credit and spell power are his.
	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if not event.isAttack or source == nil or target == nil then
			return
		end
		local hawk = hawks[source]
		if hawk ~= nil then
			if UnitAlive(hawk.sniper) and UnitAlive(target) then
				Damage.deal(hawk.sniper, target, SkillScaling.amount(hawk.sniper, SkillScaling.row("A2N3"), hawk.level), Damage.PHYSICAL)
				if UnitAlive(target) then
					shred(hawk.sniper, target, hawk.level)
				end
			end
			return
		end
		local e = empowered[source]
		if e == nil or not IsUnitEnemy(target, GetOwningPlayer(source)) then
			return
		end
		empowered[source] = nil
		if e.ends > Clock.now() then
			DestroyEffect(AddSpecialEffectTarget(EMPOWER_EFFECT, target, "origin"))
			Damage.deal(source, target, SkillScaling.amount(source, SkillScaling.row("A2N2"), e.level), Damage.PHYSICAL)
		end
	end

	local function onAttacked(target)
		local attacker = GetAttacker()
		if hawkOf[attacker] ~= nil then
			lastTarget[attacker] = target
		end
	end

	local function dismiss(hawk)
		local h = hawks[hawk]
		if h == nil then
			return
		end
		hawks[hawk] = nil
		for i = #hawkList, 1, -1 do
			if hawkList[i] == hawk then
				table.remove(hawkList, i)
			end
		end
		if hawkOf[h.sniper] == hawk then
			hawkOf[h.sniper] = nil
		end
		if UnitAlive(hawk) then
			KillUnit(hawk)
		end
	end

	-- An array, not pairs(): orders must go out in the same order on every client.
	local function steer()
		for i = #hawkList, 1, -1 do
			local hawk = hawkList[i]
			local h = hawks[hawk]
			local sniper = h.sniper
			if not UnitAlive(hawk) or not UnitAlive(sniper) then
				dismiss(hawk)
			else
				local target = lastTarget[sniper]
				if target ~= nil and UnitAlive(target) and IsUnitEnemy(target, GetOwningPlayer(sniper)) then
					if h.target ~= target or GetUnitCurrentOrder(hawk) ~= OrderId("attack") then
						h.target = target
						IssueTargetOrder(hawk, "attack", target)
					end
				else
					lastTarget[sniper] = nil
					h.target = nil
					local dx, dy = GetUnitX(hawk) - GetUnitX(sniper), GetUnitY(hawk) - GetUnitY(sniper)
					if dx * dx + dy * dy > Sniper.HAWK_LEASH * Sniper.HAWK_LEASH then
						IssueTargetOrder(hawk, "move", sniper)
					end
				end
			end
		end
	end

	local function hawkCompanion(caster, _, level)
		local old = hawkOf[caster]
		if old ~= nil then
			dismiss(old)
		end
		local hawk = Zones.summon(GetOwningPlayer(caster), HAWK, GetUnitX(caster), GetUnitY(caster), Sniper.HAWK_TIME)
		hawks[hawk] = {sniper = caster, level = level}
		hawkList[#hawkList + 1] = hawk
		hawkOf[caster] = hawk
		if hawkTimer == nil then
			hawkTimer = CreateTimer()
			TimerStart(hawkTimer, Sniper.HAWK_STEP, true, steer)
		end
		steer()
	end

	function Sniper.aimOf(caster)
		return aims[caster]
	end

	local function stopAim(caster)
		local aim = aims[caster]
		if aim == nil then
			return
		end
		aims[caster] = nil
		PauseTimer(aim.timer)
		DestroyTimer(aim.timer)
		DestroyLightning(aim.line)
	end

	local function startAim(caster, target, level)
		stopAim(caster)
		if target == nil then
			return
		end
		local line = AddLightningEx(AIM_LINE, true, GetUnitX(caster), GetUnitY(caster), BlzGetUnitZ(caster) + 60.00,
			GetUnitX(target), GetUnitY(target), BlzGetUnitZ(target) + 60.00)
		SetLightningColor(line, 1.00, 0.10, 0.10, 1.00)
		local aim = {target = target, level = level, line = line, timer = CreateTimer()}
		aims[caster] = aim
		TimerStart(aim.timer, 0.05, true, function()
			MoveLightningEx(line, true, GetUnitX(caster), GetUnitY(caster), BlzGetUnitZ(caster) + 60.00,
				GetUnitX(target), GetUnitY(target), BlzGetUnitZ(target) + 60.00)
		end)
	end

	local function onAim(event, state)
		if state.id ~= DEADEYE then
			return
		end
		if event == "start" then
			startAim(state.caster, state.target, state.level)
		else
			stopAim(state.caster)
		end
	end

	local function deadeye(caster, target, level)
		if target == nil or not UnitAlive(caster) or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		DestroyEffect(AddSpecialEffectTarget(DEADEYE_EFFECT, target, "chest"))
		Damage.deal(caster, target, SkillScaling.amount(caster, SkillScaling.row("A2N5"), level), Damage.ELEMENTAL)
	end

	Spells.register("A2N1", piercingShot)
	Spells.register("A2N5", deadeye, {castTime = Sniper.AIM_TIME})
	Cast.on(onAim)
	Spells.register("A2N2", fallBack)
	Spells.register("A2N3", hawkCompanion)
	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Sniper.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			empowered[unit] = nil
			lastTarget[unit] = nil
			stopAim(unit)
			if hawks[unit] ~= nil then
				dismiss(unit)
			end
		end)
	end
end
Damned = {
	BRAND_TIME = 10.00,
	DRAIN_TICKS = 5,
	DRAIN_STEP = 0.10,
	DRAIN_BREAK = 750.00,
	DRAIN_HEAL_RANGE = 600.00,
	WAIL_RANGE = 400.00,
	WAIL_TIME = 5.00,
	FEAR_STEP = 0.20,
	FEAR_RUN = 300.00,
	REQUIEM_RANGE = 600.00,
	REQUIEM_TIME = 8.00,
	REQUIEM_FEAR = 2.00,
}

do
	local BRAND = "doom_brand"
	local WAILED = "wailed"
	local BRAND_HEROES = {4, 5, 6, 7, 7}
	local FEAR = {1.50, 1.75, 2.00, 2.25, 2.50}
	local WAIL_BONUS = {0.12, 0.15, 0.18, 0.21, 0.24}
	local REQUIEM = "requiem"
	local REQUIEM_SLOW = "A2M5"
	local REQUIEM_BONUS = {0.20, 0.25, 0.30}
	local REQUIEM_EFFECT = "Abilities\\Spells\\Undead\\DeathandDecay\\DeathandDecayTarget.mdl"
	local BRAND_EFFECT = "Abilities\\Spells\\Other\\HowlOfTerror\\HowlTarget.mdl"
	local BRAND_HIT_EFFECT = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local WAIL_EFFECT = "Abilities\\Spells\\Undead\\HowlOfTerror\\HowlCaster.mdl"
	local drains = {}
	local feared = {}
	local branding = false

	-- One bonus per distinct allied hero until the cap; returns true when this hit earns it.
	function Damned.brandHit(data, hero)
		if data.seen[hero] or data.count >= data.max then
			return false
		end
		data.seen[hero] = true
		data.count = data.count + 1
		return true
	end

	function Damned.wail(level)
		return FEAR[level], WAIL_BONUS[level]
	end

	function Damned.brandHeroes(level)
		return BRAND_HEROES[level]
	end

	function Damned.fleePoint(fromX, fromY, x, y, run)
		local dx, dy = x - fromX, y - fromY
		local length = math.sqrt(dx * dx + dy * dy)
		if length < 1.00 then
			dx, dy, length = 1.00, 0.00, 1.00
		end
		return x + dx / length * run, y + dy / length * run
	end

	function Damned.feared(unit)
		local ends = feared[unit]
		return ends ~= nil and ends > Clock.now()
	end

	function Damned.drainOf(caster)
		return drains[caster]
	end

	local function playerHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function doomBrand(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local mark = SkillMarks.add(target, BRAND, {owner = caster, max = 1, duration = Damned.BRAND_TIME})
		mark.data.bonus = SkillScaling.amount(caster, SkillScaling.row("A2M1"), level)
		mark.data.max = BRAND_HEROES[level]
		mark.data.seen = {}
		mark.data.count = 0
		DestroyEffect(AddSpecialEffectTarget(BRAND_EFFECT, target, "overhead"))
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if branding or source == nil or target == nil or event.amount <= 0 then
			return
		end
		local mark = SkillMarks.get(target, BRAND)
		if mark == nil or not playerHero(source) or IsUnitEnemy(source, GetOwningPlayer(mark.owner)) then
			return
		end
		if not Damned.brandHit(mark.data, source) then
			return
		end
		DestroyEffect(AddSpecialEffectTarget(BRAND_HIT_EFFECT, target, "origin"))
		branding = true
		SafeCall(Damage.deal, mark.owner, target, mark.data.bonus, Damage.ELEMENTAL)
		branding = false
	end

	local function stopDrain(caster)
		local drain = drains[caster]
		if drain == nil then
			return
		end
		drains[caster] = nil
		PauseTimer(drain.timer)
		DestroyTimer(drain.timer)
		DestroyLightning(drain.bolt)
	end

	local function stepDrain(caster, drain)
		local target = drain.target
		if not UnitAlive(caster) or not UnitAlive(target) then
			stopDrain(caster)
			return
		end
		local cx, cy, tx, ty = GetUnitX(caster), GetUnitY(caster), GetUnitX(target), GetUnitY(target)
		local dx, dy = tx - cx, ty - cy
		if dx * dx + dy * dy > Damned.DRAIN_BREAK * Damned.DRAIN_BREAK then
			stopDrain(caster)
			return
		end
		MoveLightningEx(drain.bolt, true, cx, cy, BlzGetUnitZ(caster) + 60.00, tx, ty, BlzGetUnitZ(target) + 60.00)
		drain.steps = drain.steps + 1
		if drain.steps < drain.stepsPerTick then
			return
		end
		drain.steps = 0
		drain.ticks = drain.ticks + 1
		local _, landed = Damage.deal(caster, target, drain.perTick, Damage.ELEMENTAL)
		local ally = Targets.mostInjuredHero(caster, Damned.DRAIN_HEAL_RANGE)
		if ally ~= nil and landed ~= nil and landed > 0 then
			Heal.apply(caster, ally, landed)
		end
		if drain.ticks >= Damned.DRAIN_TICKS then
			stopDrain(caster)
		end
	end

	local function drainSpirit(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		stopDrain(caster)
		local total = SkillScaling.amount(caster, SkillScaling.row("A2M2"), level)
		local drain = {
			target = target, perTick = total / Damned.DRAIN_TICKS, ticks = 0, steps = 0,
			stepsPerTick = math.floor(1.00 / Damned.DRAIN_STEP + 0.5), timer = CreateTimer(),
			bolt = AddLightningEx("DRAL", true, GetUnitX(caster), GetUnitY(caster), BlzGetUnitZ(caster) + 60.00,
				GetUnitX(target), GetUnitY(target), BlzGetUnitZ(target) + 60.00),
		}
		drains[caster] = drain
		TimerStart(drain.timer, Damned.DRAIN_STEP, true, function()
			stepDrain(caster, drain)
		end)
	end

	local function fear(unit, fromX, fromY, duration)
		local ends = Clock.now() + duration
		if feared[unit] ~= nil and feared[unit] >= ends then
			return
		end
		local fresh = feared[unit] == nil
		feared[unit] = ends
		if not fresh then
			return
		end
		local t = CreateTimer()
		local function run()
			if not UnitAlive(unit) or feared[unit] == nil or feared[unit] <= Clock.now() then
				feared[unit] = nil
				PauseTimer(t)
				DestroyTimer(t)
				if UnitAlive(unit) then
					IssueImmediateOrder(unit, "stop")
				end
				return
			end
			IssuePointOrder(unit, "move", Damned.fleePoint(fromX, fromY, GetUnitX(unit), GetUnitY(unit), Damned.FEAR_RUN))
		end
		run()
		TimerStart(t, Damned.FEAR_STEP, true, run)
	end

	local function wail(caster, _, level)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(WAIL_EFFECT, x, y))
		local list = Targets.near(x, y, Damned.WAIL_RANGE, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			local mark = SkillMarks.add(u, WAILED, {owner = caster, max = 1, duration = Damned.WAIL_TIME})
			mark.data.bonus = math.max(mark.data.bonus or 0.00, WAIL_BONUS[level])
			if not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
				fear(u, x, y, FEAR[level])
			end
		end
	end

	function Damned.requiem(level)
		return REQUIEM_BONUS[level]
	end

	local function requiem(caster, _, level)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(REQUIEM_EFFECT, x, y))
		local list = Targets.near(x, y, Damned.REQUIEM_RANGE, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			local mark = SkillMarks.add(u, REQUIEM, {owner = caster, max = 1, duration = Damned.REQUIEM_TIME})
			mark.data.bonus = math.max(mark.data.bonus or 0.00, REQUIEM_BONUS[level])
			DummyCast.target(caster, REQUIEM_SLOW, 1, "slow", u)
			if not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
				fear(u, x, y, Damned.REQUIEM_FEAR)
			end
		end
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if source ~= nil and event.isAttack and Damned.feared(source) then
			event.amount = 0.00
			return
		end
		if target == nil then
			return
		end
		local mark = SkillMarks.get(target, WAILED)
		if mark ~= nil then
			event.amount = event.amount * (1.00 + mark.data.bonus)
		end
		local doomed = SkillMarks.get(target, REQUIEM)
		if doomed ~= nil then
			event.amount = event.amount * (1.00 + doomed.data.bonus)
		end
	end

	Spells.register("A2M1", doomBrand)
	Spells.register("A2M2", drainSpirit)
	Spells.register("A2M3", wail)
	Spells.register("A2M4", requiem)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Damned.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			stopDrain(unit)
			feared[unit] = nil
		end)
	end
end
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
do
	local playerForces = {}

	function QuestPlayerForce(p)
		local id = GetPlayerId(p)
		if playerForces[id] == nil then
			playerForces[id] = CreateForce()
			ForceAddPlayer(playerForces[id], p)
		end
		return playerForces[id]
	end
end

local function withAlliesOf(p, action)
	local allies = CreateForce()
	ForceEnumAllies(allies, p, nil)
	action(allies)
	DestroyForce(allies)
end

function QuestMessageAllies(p, messageType, message)
	withAlliesOf(p, function(allies)
		QuestMessageBJ(allies, messageType, message)
	end)
end

function DisplayTextToAllies(p, message)
	withAlliesOf(p, function(allies)
		DisplayTextToForce(allies, message)
	end)
end

-- Trigger: Setup System
--
-- By: Felipe Gormadoc
function Trig_Setup_SystemActions()
	-- total number of existing quests using this system.
	udg_Number_Total_Quest = 9
	-- put here the message that is displayed to the player when he gets a new quest.
	udg_New_Quest_Message = "|cffffcc00New Quest|r"
	-- put here the message that is displayed to the player when he kill all the required monsters.
	udg_Complete_Quest_Message = "|cFF999999Come back for your reward.|r"
	-- put here the message that is displayed to the player when he complete the mission and get your reward.
	udg_End_Quest_Message = "|cff00ff00Quest completed!|r"
	udg_Quest_DescriptionR_End = "Come back for your reward"
	-- don't mess
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Number_Total_Quest
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_Quest_Index[GetForLoopIndexA()] = 100 * GetForLoopIndexA()
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	ConditionalTriggerExecute(gg_trg_Setup_Quests_1_to_10)
	ConditionalTriggerExecute(gg_trg_Setup_Quests_QMarks)
end

function InitTrig_Setup_System()
	gg_trg_Setup_System = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Setup_System, 2.00)
	TriggerAddAction(gg_trg_Setup_System, Trig_Setup_SystemActions)
end

-- Trigger: Setup Quests QMarks
function Trig_Setup_Quests_QMarksActions()
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02I_0246, "war3mapImported\\QuestYellow0.mdx")
	udg_Q_Mark[udg_Quest_Index[1]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[4]] = bj_lastCreatedEffect
	AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h02A_0101, "war3mapImported\\QuestYellow0_Portrait.mdx")
	udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
end

function InitTrig_Setup_Quests_QMarks()
	gg_trg_Setup_Quests_QMarks = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_QMarks)
	TriggerAddAction(gg_trg_Setup_Quests_QMarks, Trig_Setup_Quests_QMarksActions)
end

-- Trigger: Setup Quests 1 to 10
--
-- By: Felipe Gormadoc
function Trig_Setup_Quests_1_to_10Actions()
	-- ---------------------------------------------- Quest 1 --------------------------------------------------
	udg_Quest_Number = 1
	-- choose the item that represents the quest in NPC.
	-- insert here the quest name.
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	-- put here the description that will appear in the menu of quests.
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF4FAD00Part 1|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Forest wolves|r"
	-- put here the path of the icon that will be used in the quest within the f9 menu.
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	-- insert here the name that will appear on the creep count.
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Forest wolves|r"
	-- Objective Options
	-- define the kind of creep who should be killed.
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n001")
	-- and here the amount.
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	-- Reward Options
	-- the amount of reward in gold
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 100
	-- the amount of reward in Lumber
	udg_Reward_Lumber[udg_Quest_Index[udg_Quest_Number]] = 0
	-- the amount of reward in Experience.
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 100
	-- Reward Items Options
	-- items will reward this quest?
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = false
	-- Choose a maximum of 6 items for the quest reward.
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = GetItemTypeId(nil)
	-- if the items they possess loads set here.
	-- if you have no loads, leave the value at 0.
	udg_Charges_Item1[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item2[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item3[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item4[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item5[udg_Quest_Index[udg_Quest_Number]] = 0
	udg_Charges_Item6[udg_Quest_Index[udg_Quest_Number]] = 0
	-- ---------------------------------------------- Quest 2 --------------------------------------------------
	udg_Quest_Number = 2
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFFF9040Part 2|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Old wolves|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Old wolves|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n005")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 2 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 150
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 150
	-- ---------------------------------------------- Quest 3 --------------------------------------------------
	udg_Quest_Number = 3
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02I_0246
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wolves"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Wolfern|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNTimberWolf.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Wolfern|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n004")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 150
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00C")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00D")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I008")
	-- ---------------------------------------------- Quest 4 --------------------------------------------------
	udg_Quest_Number = 4
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFF4FAD00Part 1|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Collect the |cFFC22700blood|r of |cffffcc00Beorns|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Beorns|r |cFF999999(blood)|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n009")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 5 + udg_PlayersCount
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 250
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00K")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00I")
	-- ---------------------------------------------- Quest 5 --------------------------------------------------
	udg_Quest_Number = 5
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFFF9040Part 2|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Use the wand on 3 |cffffcc00Evil beorns|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Evil beorns|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = GetUnitTypeId(nil)
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 3
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 200
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 350
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00A")
	-- ---------------------------------------------- Quest 6 --------------------------------------------------
	udg_Quest_Number = 6
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h01Q_0026
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 20
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Wild Forest"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (5-10th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cffffcc00Bernaoz|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNFurbolg.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Bernaoz|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00G")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 250
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00K")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I015")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01L")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02C")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01P")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01P")
	-- ---------------------------------------------- Quest 7 --------------------------------------------------
	udg_Quest_Number = 7
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02A_0101
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 30
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Spider Queen"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Items (10th Level)|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Kill |cFF4D4464Amatista|r |Cff999999Black Queen|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNSpider.blp"
	udg_Creep_Name[udg_Quest_Index[udg_Quest_Number]] = "|cFF4D4464Amatista|r |Cff999999Black Queen|r"
	udg_Type_Creeps[udg_Quest_Index[udg_Quest_Number]] = FourCC("n00E")
	udg_Kills_Total[udg_Quest_Index[udg_Quest_Number]] = 1
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 550
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 1550
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00J")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00L")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I01O")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I00L")
	-- ---------------------------------------------- Quest 9 --------------------------------------------------
	udg_Quest_Number = 9
	udg_Quest_Giver_Unit[udg_Quest_Index[udg_Quest_Number]] = gg_unit_h02A_0101
	udg_Quest_Reward_Lvl[udg_Quest_Index[udg_Quest_Number]] = 40
	udg_Quest_Name[udg_Quest_Index[udg_Quest_Number]] = "Battle Plans"
	udg_Quest_Description[udg_Quest_Index[udg_Quest_Number]] = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold|n|cffffcc00Set items|r"
	udg_Quest_DescriptionR[udg_Quest_Index[udg_Quest_Number]] = "Talk to |cffffcc00Eydirsgul|r"
	udg_Quest_Dif[udg_Quest_Index[udg_Quest_Number]] = "|cFFC22700Raid|r"
	udg_Quest_Icon[udg_Quest_Index[udg_Quest_Number]] = "ReplaceableTextures\\CommandButtons\\BTNScout.blp"
	udg_Reward_Gold[udg_Quest_Index[udg_Quest_Number]] = 1100
	udg_Reward_Exp[udg_Quest_Index[udg_Quest_Number]] = 5500
	udg_Item_As_a_Reward[udg_Quest_Index[udg_Quest_Number]] = true
	udg_Reward_Item1[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02B")
	udg_Reward_Item2[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02M")
	udg_Reward_Item3[udg_Quest_Index[udg_Quest_Number]] = FourCC("I028")
	udg_Reward_Item4[udg_Quest_Index[udg_Quest_Number]] = FourCC("I027")
	udg_Reward_Item5[udg_Quest_Index[udg_Quest_Number]] = FourCC("I02O")
	udg_Reward_Item6[udg_Quest_Index[udg_Quest_Number]] = FourCC("I021")
end

function InitTrig_Setup_Quests_1_to_10()
	gg_trg_Setup_Quests_1_to_10 = CreateTrigger()
	DisableTrigger(gg_trg_Setup_Quests_1_to_10)
	TriggerAddAction(gg_trg_Setup_Quests_1_to_10, Trig_Setup_Quests_1_to_10Actions)
end
-- Trigger: Quest 1 wolf
--
-- By: Felipe Gormadoc
function Trig_Quest_1_wolfConditions()
	return (IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))
end

function Trig_Quest_1_wolfActions()
	udg_Quest_Number = udg_Quest_Index[1]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00Kerso|r: You look like you can fight, stranger. |cffffcc00Forest wolves|r have come right up to our fields, and we cannot work the land. Thin the pack and I will pay what I can.")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
	end
	-- COMPLETE QUEST
end

function InitTrig_Quest_1_wolf()
	gg_trg_Quest_1_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_1_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_1_wolf, Condition(Trig_Quest_1_wolfConditions))
	TriggerAddAction(gg_trg_Quest_1_wolf, Trig_Quest_1_wolfActions)
end

-- Trigger: Quest 2 wolf
--
-- By: Felipe Gormadoc
function Trig_Quest_2_wolfConditions()
	return ((IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[1]]) == true)
end

function Trig_Quest_2_wolfActions()
	udg_Quest_Number = udg_Quest_Index[2]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00Kerso|r: That helped, but the pack is still here. The |cffffcc00Old wolves|r lead the hunts, and the young ones follow them. Kill the old ones and the rest may lose heart.")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_2_wolf()
	gg_trg_Quest_2_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_2_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_2_wolf, Condition(Trig_Quest_2_wolfConditions))
	TriggerAddAction(gg_trg_Quest_2_wolf, Trig_Quest_2_wolfActions)
end

-- Trigger: Quest 3 wolf
--
-- By: Felipe Gormadoc
function Trig_Quest_3_wolfConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[2]]) == true)
end

function Trig_Quest_3_wolfActions()
	udg_Quest_Number = udg_Quest_Index[3]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00Kerso|r: Now we know who is behind all this: |cffffcc00Wolfern|r, the leader of the pack. Kill him and the pack will fall apart. He is no ordinary wolf, so do not hunt him alone.")
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00Kerso|r: Wolfern is dead! The fields are ours again, thank you. Now go and speak to |cffffcc00Eydirsgul|r, the Nature's Guardian, who has work for someone like you.")
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[4]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[4]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[4]] = bj_lastCreatedEffect
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_3_wolf()
	gg_trg_Quest_3_wolf = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_3_wolf, 150.00, gg_unit_h02I_0246)
	TriggerAddCondition(gg_trg_Quest_3_wolf, Condition(Trig_Quest_3_wolfConditions))
	TriggerAddAction(gg_trg_Quest_3_wolf, Trig_Quest_3_wolfActions)
end
-- Trigger: Quest 4 beorn
--
-- By: Felipe Gormadoc
function Trig_Quest_4_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[3]]) == true) or Chain.carries(GetTriggerUnit(), "I02L")) or (udg_Quest_Part[udg_Quest_Index[4]] >= 1))
end

function Trig_Quest_4_beornActions()
	udg_Quest_Number = udg_Quest_Index[4]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: Strange beasts have come to these woods, and they attack everything they see. I must know what they are. Kill the young ones, the |cffffcc00Beorns|r, and bring me their |cFFC22700blood|r.")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			Chain.useTrophy(GetTriggerUnit(), "I02L", Chain.legacyDone(3))
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DisableTrigger(gg_trg_Quest_4_beorn_add)
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_4_beorn()
	gg_trg_Quest_4_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_4_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_4_beorn, Condition(Trig_Quest_4_beornConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn, Trig_Quest_4_beornActions)
end

-- Trigger: Quest 4 beorn add
function Trig_Quest_4_beorn_addConditions()
	return (udg_Quest_Part[udg_Quest_Index[4]] == 1) and (GetUnitTypeId(GetDyingUnit()) == udg_Type_Creeps[udg_Quest_Index[4]])
end

function Trig_Quest_4_beorn_addActions()
	DestroyEffect(AddSpecialEffectTarget("Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl", GetDyingUnit(), "chest"))
	TriggerSleepAction(0.10)
	DestroyEffect(AddSpecialEffectTarget("Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl", GetDyingUnit(), "chest"))
	TriggerSleepAction(0.10)
	DestroyEffect(AddSpecialEffectTarget("Objects\\Spawnmodels\\Other\\PandarenBrewmasterBlood\\PandarenBrewmasterBlood.mdl", GetDyingUnit(), "chest"))
	TriggerSleepAction(0.10)
end

function InitTrig_Quest_4_beorn_add()
	gg_trg_Quest_4_beorn_add = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_4_beorn_add, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Quest_4_beorn_add, Condition(Trig_Quest_4_beorn_addConditions))
	TriggerAddAction(gg_trg_Quest_4_beorn_add, Trig_Quest_4_beorn_addActions)
end

-- Trigger: Quest 5 beorn
--
-- By: Felipe Gormadoc
function Trig_Quest_5_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[4]]) == true)
end

function Trig_Quest_5_beornActions()
	udg_Quest_Number = udg_Quest_Index[5]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: This cannot be! This is the blood of night elves, twisted into beasts. Take this |cffffcc00Wand of Healing|r and use it on three |cffffcc00Evil beorns|r. Perhaps they can still be saved.")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			CreateItem(FourCC("I011"), GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DisableTrigger(gg_trg_Quest_5_beorn_action)
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_5_beorn()
	gg_trg_Quest_5_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_5_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_5_beorn, Condition(Trig_Quest_5_beornConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn, Trig_Quest_5_beornActions)
end

-- Trigger: Quest 5 beorn action
function Trig_Quest_5_beorn_actionConditions()
	return (GetSpellAbilityId() == FourCC("A02Q")) and (GetUnitTypeId(GetSpellTargetUnit()) == FourCC("n007"))
end

function Trig_Quest_5_beorn_actionActions()
	local quest = udg_Quest_Index[5]
	local caster = GetSpellAbilityUnit()
	local target = GetSpellTargetUnit()
	if udg_Quest_Part[quest] ~= 1 then
		return
	end
	udg_Kills_Actual[quest] = udg_Kills_Actual[quest] + 1
	udg_Kills_Message = "|cffffcc00You enchanted|r " .. I2S(udg_Kills_Actual[quest]) .. "/" .. I2S(udg_Kills_Total[quest]) .. " " .. udg_Creep_Name[quest]
	local allies = CreateForce()
	ForceEnumAllies(allies, GetOwningPlayer(caster), nil)
	DisplayTextToForce(allies, udg_Kills_Message)
	TriggerSleepAction(2.00)
	-- Another cast may have completed the quest during the wait.
	if udg_Quest_Part[quest] == 1 and udg_Kills_Actual[quest] >= udg_Kills_Total[quest] then
		DestroyEffect(udg_Q_Mark[quest])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[quest], "war3mapImported\\QuestYellow1.mdx")
		udg_Q_Mark[quest] = bj_lastCreatedEffect
		QuestMessageBJ(allies, bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
		QuestItemSetCompleted(udg_Quest_Req[quest], true)
		CreateQuestItemBJ(udg_Quest[quest], udg_Quest_DescriptionR_End)
		RemoveItem(GetItemOfTypeFromUnitBJ(caster, FourCC("I011")))
		udg_Quest_Req[quest] = GetLastCreatedQuestItemBJ()
		udg_Quest_Part[quest] = 2
	end
	DestroyForce(allies)
	KillUnit(target)
end

function InitTrig_Quest_5_beorn_action()
	gg_trg_Quest_5_beorn_action = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_5_beorn_action, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Quest_5_beorn_action, Condition(Trig_Quest_5_beorn_actionConditions))
	TriggerAddAction(gg_trg_Quest_5_beorn_action, Trig_Quest_5_beorn_actionActions)
end

-- Trigger: Quest 6 beorn
--
-- By: Felipe Gormadoc
function Trig_Quest_6_beornConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (IsQuestCompleted(udg_Quest[udg_Quest_Index[5]]) == true)
end

function Trig_Quest_6_beornActions()
	udg_Quest_Number = udg_Quest_Index[6]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: The wand does not work... I feared as much. My eagles have seen a huge beorn deep in the forest. I think it is the beast of the old legends, returned: |cffffcc00Bernaoz|r. Take my rune, find him and kill him.")
			SetUnitAnimation(gg_unit_h01Q_0026, "spell")
			DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Items\\ResourceItems\\ResourceEffectTarget.mdl", GetRectCenterX(gg_rct_Eidirsgul), GetRectCenterY(gg_rct_Eidirsgul)))
			CreateItem(FourCC("I02D"), GetRectCenterX(gg_rct_Eidirsgul), GetRectCenterY(gg_rct_Eidirsgul))
			ResetUnitAnimation(gg_unit_h01Q_0026)
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[7]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[7]] = bj_lastCreatedEffect
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "|cffffcc00Eydirsgul|r: Bernaoz is dead? I never doubted you. But a beast like him does not wake without a reason. More and more evil is stirring in our world, and someone has to find out what is behind it. Or who.")
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_COMPLETED, "|cffffcc00Eydirsgul|r: Take the portal to |cFF77BBFFMiddlestone|r, find the |cffffcc00King|r and tell him what you have seen here. In his castle you will also find |cffffcc00mentors|r who can teach you new abilities.")
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_6_beorn()
	gg_trg_Quest_6_beorn = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_6_beorn, 150.00, gg_unit_h01Q_0026)
	TriggerAddCondition(gg_trg_Quest_6_beorn, Condition(Trig_Quest_6_beornConditions))
	TriggerAddAction(gg_trg_Quest_6_beorn, Trig_Quest_6_beornActions)
end
-- Trigger: Quest 7 Amatista
--
-- By: Felipe Gormadoc
function Trig_Quest_7_AmatistaConditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[6]]) == true) or Chain.carries(GetTriggerUnit(), "I02K")) or (udg_Quest_Part[udg_Quest_Index[7]] >= 1))
end

function Trig_Quest_7_AmatistaActions()
	udg_Quest_Number = udg_Quest_Index[7]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00King Alred|r: Heroes, a shadow lies over my realm. |cFF4D4464Amatista|r, the |cff999999Black Queen|r, has made her lair deep in the Poisonous Lands. Her brood poisons the land and hunts my people. Enter her lair and kill her.")
			Chain.useTrophy(GetTriggerUnit(), "I02K", Chain.legacyDone(6))
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 2 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00King Alred|r: You have done it! |cFF4D4464Amatista|r is dead, and the Poisonous Lands will heal in time. The people of Middlestone can live without fear. Accept these |cffffcc00gifts|r with my thanks.")
		AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[9]], "war3mapImported\\QuestYellow0.mdx")
		udg_Q_Mark[udg_Quest_Index[9]] = bj_lastCreatedEffect
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_7_Amatista()
	gg_trg_Quest_7_Amatista = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_7_Amatista, 150.00, gg_unit_h02A_0101)
	TriggerAddCondition(gg_trg_Quest_7_Amatista, Condition(Trig_Quest_7_AmatistaConditions))
	TriggerAddAction(gg_trg_Quest_7_Amatista, Trig_Quest_7_AmatistaActions)
end
-- Trigger: Quest 9 Noaru prt 1
function Trig_Quest_9_Noaru_prt_1Conditions()
	return ((IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (GetUnitTypeId(GetTriggerUnit()) ~= FourCC("U002"))) and (((IsQuestCompleted(udg_Quest[udg_Quest_Index[7]]) == true) or Chain.carries(GetTriggerUnit(), "I02J")) or (udg_Quest_Part[udg_Quest_Index[9]] >= 1))
end

function Trig_Quest_9_Noaru_prt_1Actions()
	udg_Quest_Number = udg_Quest_Index[9]
	-- START QUEST
	if udg_Quest_Part[udg_Quest_Number] == 0 then
		if (GetHeroLevel(GetEnteringUnit()) <= udg_Quest_Reward_Lvl[udg_Quest_Number]) and (GetHeroLevel(GetEnteringUnit()) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
			udg_Quest_Part[udg_Quest_Number] = 1
			-- DYNAMIC
			QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00King Alred|r: Heroes, a new threat rises in the Magic Grove. |cffffcc00Noaru|r, the Arcane Singer, has claimed the grove and bends its magic to his will. His power grows every day. Go to |cffffcc00Eydirsgul|r and learn how he can be stopped.")
			DestroyEffect(udg_Q_Mark[udg_Quest_Number])
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[7]])
			AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Number], "war3mapImported\\QuestYellow1_Portrait.mdx")
			udg_Q_Mark[udg_Quest_Number] = bj_lastCreatedEffect
			Chain.useTrophy(GetTriggerUnit(), "I02J", Chain.legacyDone(7))
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h01Q_0026, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[91]] = bj_lastCreatedEffect
			-- STATIC
			CreateQuestBJ(bj_QUESTTYPE_OPT_DISCOVERED, udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")), udg_Quest_Description[udg_Quest_Number], udg_Quest_Icon[udg_Quest_Number])
			udg_Quest[udg_Quest_Number] = GetLastCreatedQuestBJ()
			CreateQuestItemBJ(GetLastCreatedQuestBJ(), udg_Quest_DescriptionR[udg_Quest_Number])
			udg_Quest_Req[udg_Quest_Number] = GetLastCreatedQuestItemBJ()
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_DISCOVERED, udg_New_Quest_Message .. (": " .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
		else
			QuestMessageBJ(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
			DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(GetTriggerUnit())), "|cFF77BBFFYour level is outside this quest's range.|r")
		end
	end
	-- COMPLETE QUEST
	if udg_Quest_Part[udg_Quest_Number] == 4 then
		-- DYNAMIC
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_DISCOVERED, "|cffffcc00King Alred|r: It is done! Noaru has fallen, and the Magic Grove is free. The Stranger's advice was true, and your courage did the rest. Middlestone is in your debt. Take this reward, you will need it for what lies ahead.")
		-- STATIC
		DisableTrigger(GetTriggeringTrigger())
		udg_Quest_Part[udg_Quest_Number] = 3
		QuestSetCompleted(udg_Quest[udg_Quest_Number], true)
		QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Number], true)
		QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, udg_End_Quest_Message)
		DestroyEffect(udg_Q_Mark[udg_Quest_Number])
		QuestKit.refreshAll()
		-- REWARD EXP
		bj_forLoopAIndex = 1
		bj_forLoopAIndexEnd = 7
		while true do
			if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
			if ((GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) <= udg_Quest_Reward_Lvl[udg_Quest_Number])) and (GetHeroLevel(udg_HeroPlayer[GetForLoopIndexA()]) >= (udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) then
				AdjustPlayerStateBJ(udg_Reward_Gold[udg_Quest_Number], ConvertedPlayer(GetForLoopIndexA()), PLAYER_STATE_RESOURCE_GOLD)
				AddHeroXPSwapped(udg_Reward_Exp[udg_Quest_Number], udg_HeroPlayer[GetForLoopIndexA()], true)
			else
				QuestMessageBJ(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), bj_QUESTMESSAGE_DISCOVERED, (("(Level |cffffcc00" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number] - 20)) .. (("-" .. I2S(udg_Quest_Reward_Lvl[udg_Quest_Number])) .. "|r) ")) .. ("" .. (udg_Quest_Name[udg_Quest_Number] .. (" [" .. (udg_Quest_Dif[udg_Quest_Number] .. "]")))))
				DisplayTextToForce(QuestPlayerForce(ConvertedPlayer(GetForLoopIndexA())), "|cFF77BBFFYour level is outside this quest's range, no reward.|r\n")
			end
			bj_forLoopAIndex = bj_forLoopAIndex + 1
		end
		-- REWARD ITEMS
		if GetRandomInt(1, 100) <= 70 then
			udg_TempInt = GetRandomInt(1, 6)
			if udg_TempInt == 1 then
				CreateItem(udg_Reward_Item1[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 2 then
				CreateItem(udg_Reward_Item2[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 3 then
				CreateItem(udg_Reward_Item3[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 4 then
				CreateItem(udg_Reward_Item4[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 5 then
				CreateItem(udg_Reward_Item5[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
			if udg_TempInt == 6 then
				CreateItem(udg_Reward_Item6[udg_Quest_Number], GetUnitX(GetTriggerUnit()), GetUnitY(GetTriggerUnit()))
			end
		end
	end
end

function InitTrig_Quest_9_Noaru_prt_1()
	gg_trg_Quest_9_Noaru_prt_1 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_1, 150.00, gg_unit_h02A_0101)
	TriggerAddCondition(gg_trg_Quest_9_Noaru_prt_1, Condition(Trig_Quest_9_Noaru_prt_1Conditions))
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_1, Trig_Quest_9_Noaru_prt_1Actions)
end

-- Trigger: Quest 9 Noaru prt 2
function Trig_Quest_9_Noaru_prt_2Actions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] == 1) then
		if GetHeroLevel(GetEnteringUnit()) <= 35 then
			DisableTrigger(GetTriggeringTrigger())
			udg_Quest_Part[udg_Quest_Index[9]] = 2
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
			AddSpecialEffectTargetUnitBJ("overhead", gg_unit_h009_0164, "war3mapImported\\QuestYellow1.mdx")
			udg_Q_Mark[udg_Quest_Index[91]] = bj_lastCreatedEffect
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Eydirsgul|r: So the King has sent you about Noaru. Be careful, heroes: he commands the magic of the whole grove. Before you face him, find the |cffffcc00Stranger|r, a druid who keeps to the edge of the Magic Grove. Only he knows how Noaru can be beaten.")
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "Find the |cffffcc00Stranger|r")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
		end
	end
end

function InitTrig_Quest_9_Noaru_prt_2()
	gg_trg_Quest_9_Noaru_prt_2 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_2, 150.00, gg_unit_h01Q_0026)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_2, Trig_Quest_9_Noaru_prt_2Actions)
end

-- Trigger: Quest 9 Noaru prt 3
--
-- By: Felipe Gormadoc
function Trig_Quest_9_Noaru_prt_3Actions()
	if (IsUnitType(GetEnteringUnit(), UNIT_TYPE_HERO) == true) and (udg_Quest_Part[udg_Quest_Index[9]] == 2) then
		if GetHeroLevel(GetEnteringUnit()) <= 35 then
			DisableTrigger(GetTriggeringTrigger())
			udg_Quest_Part[udg_Quest_Index[9]] = 3
			DestroyEffect(udg_Q_Mark[udg_Quest_Index[91]])
			QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[9]], true)
			QuestMessageAllies(GetOwningPlayer(GetTriggerUnit()), bj_QUESTMESSAGE_UPDATED, "|cffffcc00Stranger|r: So Eydirsgul fears what I fear. Listen: kill the spirit birds before they reach |cffffcc00Noaru|r, for they heal him. Near death he turns into a spirit and calls down the stars, and no weapon can touch him until the five servants he summons are dead.")
			CreateQuestItemBJ(udg_Quest[udg_Quest_Index[9]], "Kill |cffffcc00Noaru|r")
			udg_Quest_Req[udg_Quest_Index[9]] = GetLastCreatedQuestItemBJ()
			udg_Type_Creeps[udg_Quest_Index[9]] = FourCC("n008")
			udg_Kills_Total[udg_Quest_Index[9]] = 1
		end
	end
end

function InitTrig_Quest_9_Noaru_prt_3()
	gg_trg_Quest_9_Noaru_prt_3 = CreateTrigger()
	TriggerRegisterUnitInRangeSimple(gg_trg_Quest_9_Noaru_prt_3, 150.00, gg_unit_h009_0164)
	TriggerAddAction(gg_trg_Quest_9_Noaru_prt_3, Trig_Quest_9_Noaru_prt_3Actions)
end
QuestKit = {}

do
	local RANGE = 150.00
	local LEVEL_WINDOW = 20
	local MARK_AVAILABLE = "war3mapImported\\QuestYellow0.mdx"
	local MARK_ACTIVE = "war3mapImported\\QuestYellow1_Portrait.mdx"
	local MARK_READY = "war3mapImported\\QuestYellow1.mdx"
	local REWARD_TEXT = "|cffffcc00Reward|r:|n|cFF660C6EExperience|r|n|cFFFFC850Gold"
	local NEW_QUEST = "|cffffcc00New Quest|r"
	local COME_BACK = "|cFF999999Come back for your reward.|r"
	local COME_BACK_ITEM = "Come back for your reward"
	local QUEST_DONE = "|cff00ff00Quest completed!|r"
	local LEVEL_WRONG = "|cFF77BBFFYour level is outside this quest's range.|r"
	local LEVEL_WRONG_REWARD = "|cFF77BBFFYour level is outside this quest's range, no reward.|r"

	QuestKit.IDLE, QuestKit.ACTIVE, QuestKit.DONE, QuestKit.COMPLETED = 0, 1, 2, 3

	local ROW_KEYS = {
		id = true, plan = true, giver = true, name = true, tag = true, objective = true, icon = true, creep = true,
		kill = true, count = true, visit = true, collect = true, perPlayer = true, repeatable = true,
		level = true, minLevel = true, gold = true, exp = true, items = true, startText = true, endText = true, onComplete = true,
		heroItem = true, pass = true, acceptAbove = true, zone = true, onAccept = true,
	}
	local PASS_KEYS = {quest = true, legacy = true, trophy = true}
	local COLLECT_KEYS = {item = true, count = true, from = true, chance = true}

	local givers = {}
	local giverById = {}
	local quests = {}
	local questById = {}

	QuestKit.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	local function isCode(code)
		return type(code) == "string" and code:match("^%w%w%w%w$") ~= nil
	end

	local function isChance(chance)
		return type(chance) == "number" and chance > 0 and chance <= 100
	end

	function QuestKit.giver(def)
		assert(type(def.id) == "string" and giverById[def.id] == nil, "QuestKit.giver: missing or duplicate id " .. tostring(def.id))
		def.quests = {}
		def.visits = {}
		givers[#givers + 1] = def
		giverById[def.id] = def
		return def
	end

	local function compileCollect(c, name)
		assert(type(c) == "table", name .. ": collect must be a table")
		for key in pairs(c) do
			assert(COLLECT_KEYS[key], name .. ": unknown collect field " .. tostring(key))
		end
		assert(isCode(c.item), name .. ": collect item " .. tostring(c.item) .. " is not a rawcode")
		assert(math.type(c.count) == "integer" and c.count >= 1, name .. ": collect count must be a positive integer")
		local from = nil
		if c.from ~= nil then
			assert(type(c.from) == "table" and #c.from > 0, name .. ": collect from must list unit types")
			assert(isChance(c.chance), name .. ": collect chance must be above 0 and at most 100")
			from = {}
			for i = 1, #c.from do
				assert(isCode(c.from[i]), name .. ": collect from " .. tostring(c.from[i]) .. " is not a rawcode")
				from[FourCC(c.from[i])] = true
			end
		else
			assert(c.chance == nil, name .. ": collect chance needs from")
		end
		return {code = c.item, typeId = FourCC(c.item), count = c.count, from = from, chance = c.chance}
	end

	local function compileItems(items, name)
		assert(type(items) == "table" and #items > 0, name .. ": items must list {item, chance} entries")
		local list, sum = {}, 0
		for i = 1, #items do
			local entry = items[i]
			assert(type(entry) == "table" and isCode(entry[1]), name .. ": items entry " .. i .. " is not an item rawcode")
			assert(isChance(entry[2]) and entry[3] == nil, name .. ": items entry " .. i .. " chance must be above 0 and at most 100")
			sum = sum + entry[2]
			list[i] = {code = entry[1], typeId = FourCC(entry[1]), chance = entry[2]}
		end
		assert(sum <= 100, name .. ": items chances add up to more than 100")
		return list
	end

	function QuestKit.define(def)
		assert(type(def.id) == "string" and questById[def.id] == nil, "QuestKit.define: missing or duplicate id " .. tostring(def.id))
		local name = "QuestKit.define " .. def.id
		for key in pairs(def) do
			assert(ROW_KEYS[key], name .. ": unknown field " .. tostring(key))
		end
		local giver = giverById[def.giver]
		assert(giver, name .. ": unknown giver " .. tostring(def.giver))
		local objectives = (def.kill ~= nil and 1 or 0) + (def.visit ~= nil and 1 or 0) + (def.collect ~= nil and 1 or 0)
		assert(objectives == 1, name .. ": needs exactly one of kill, visit, collect")
		assert(math.type(def.level) == "integer", name .. ": level must be an integer")
		def.minLevel = def.minLevel or def.level - LEVEL_WINDOW
		assert(math.type(def.minLevel) == "integer" and def.minLevel <= def.level, name .. ": minLevel must be an integer not above level")
		def.killIds = {}
		if def.kill ~= nil then
			assert(type(def.count) == "number" and type(def.kill) == "table", name .. ": needs count and kill")
			for i = 1, #def.kill do
				def.killIds[FourCC(def.kill[i])] = true
			end
		else
			assert(def.count == nil, name .. ": count belongs to kill quests")
		end
		if def.visit ~= nil then
			local target = giverById[def.visit]
			assert(target and target ~= giver, name .. ": visit must name another giver, not " .. tostring(def.visit))
			assert(not def.perPlayer, name .. ": perPlayer does not apply to visit")
			target.visits[#target.visits + 1] = def
		end
		if def.collect ~= nil then
			def.collectRow = compileCollect(def.collect, name)
		end
		if def.items ~= nil then
			def.rewardItems = compileItems(def.items, name)
		end
		if def.heroItem ~= nil then
			assert(isCode(def.heroItem), name .. ": heroItem " .. tostring(def.heroItem) .. " is not an item rawcode")
			def.heroItemId = FourCC(def.heroItem)
		end
		if def.pass ~= nil then
			assert(type(def.pass) == "table", name .. ": pass must be a table")
			for key in pairs(def.pass) do
				assert(PASS_KEYS[key], name .. ": unknown pass field " .. tostring(key))
			end
			assert((def.pass.quest ~= nil) ~= (def.pass.legacy ~= nil), name .. ": pass needs exactly one of quest, legacy")
			assert(def.pass.quest == nil or type(def.pass.quest) == "string", name .. ": pass quest must be a quest id")
			assert(def.pass.legacy == nil or math.type(def.pass.legacy) == "integer", name .. ": pass legacy must be a quest number")
			assert(def.pass.trophy == nil or isCode(def.pass.trophy), name .. ": pass trophy " .. tostring(def.pass.trophy) .. " is not an item rawcode")
			def.trophyId = def.pass.trophy and FourCC(def.pass.trophy)
		end
		assert(def.zone == nil or type(def.zone) == "string", name .. ": zone must be a zone id")
		assert(def.acceptAbove == nil or def.acceptAbove == true, name .. ": acceptAbove must be true or absent")
		assert(def.onAccept == nil or type(def.onAccept) == "function", name .. ": onAccept must be a function")
		def.giverDef = giver
		def.state = QuestKit.IDLE
		def.kills = 0
		def.total = 0
		giver.quests[#giver.quests + 1] = def
		quests[#quests + 1] = def
		questById[def.id] = def
		return def
	end

	-- One random number over the summed chances: at most one item, exactly the listed chance each.
	function QuestKit.rollItem(list, random)
		if list == nil then
			return nil
		end
		local r, upTo = random(), 0
		for i = 1, #list do
			upTo = upTo + list[i].chance
			if r <= upTo then
				return list[i]
			end
		end
		return nil
	end

	-- Charges are taken in slot order; an item with 0 charges counts as one.
	function QuestKit.takePlan(slots, typeId, count)
		local held, plan = 0, {}
		for i = 1, #slots do
			local entry = slots[i]
			if entry.typeId == typeId then
				local units = math.max(entry.charges, 1)
				local take = math.min(units, count - held)
				if take > 0 then
					plan[#plan + 1] = {slot = entry, take = take, remove = take == units}
				end
				held = held + units
			end
		end
		return held >= count and plan or nil, held
	end

	local OBJECTIVE_KEYS = {kill = true, collect = true, count = true, label = true}

	-- Objectives of a personal quest, all tracked at once: kill = {types} or collect = "<item>", count, label.
	function QuestKit.compileObjectives(list, name)
		assert(type(list) == "table" and #list > 0, name .. ": objectives must be a non-empty list")
		local out = {}
		for i = 1, #list do
			local o = list[i]
			local where = name .. ": objective " .. i
			assert(type(o) == "table", where .. " must be a table")
			for key in pairs(o) do
				assert(OBJECTIVE_KEYS[key], where .. ": unknown field " .. tostring(key))
			end
			assert(type(o.label) == "string" and o.label ~= "", where .. ": label must be a non-empty string")
			assert(math.type(o.count) == "integer" and o.count >= 1, where .. ": count must be a positive integer")
			assert((o.kill ~= nil) ~= (o.collect ~= nil), where .. ": needs exactly one of kill, collect")
			local entry = {label = o.label, count = o.count}
			if o.kill ~= nil then
				assert(type(o.kill) == "table" and #o.kill > 0, where .. ": kill must list unit types")
				entry.killIds = {}
				for j = 1, #o.kill do
					assert(isCode(o.kill[j]), where .. ": kill " .. tostring(o.kill[j]) .. " is not a rawcode")
					entry.killIds[FourCC(o.kill[j])] = true
				end
			else
				assert(isCode(o.collect), where .. ": collect " .. tostring(o.collect) .. " is not a rawcode")
				entry.code = o.collect
				entry.typeId = FourCC(o.collect)
			end
			out[i] = entry
		end
		return out
	end

	function QuestKit.newProgress(objectives)
		local counts = {}
		for i = 1, #objectives do
			counts[i] = 0
		end
		return {counts = counts}
	end

	-- One death counts once: for the first unfinished kill objective that lists its type. Returns that index.
	function QuestKit.creditKill(objectives, progress, typeId)
		for i = 1, #objectives do
			local o = objectives[i]
			if o.killIds ~= nil and o.killIds[typeId] and progress.counts[i] < o.count then
				progress.counts[i] = progress.counts[i] + 1
				return i
			end
		end
		return nil
	end

	-- Hands in every collect objective the slots fully cover; returns the removal plans and the handed-in indices.
	function QuestKit.handInObjectives(objectives, progress, slots)
		local plans, handed = {}, {}
		for i = 1, #objectives do
			local o = objectives[i]
			if o.typeId ~= nil and progress.counts[i] < o.count then
				local plan = QuestKit.takePlan(slots, o.typeId, o.count)
				if plan ~= nil then
					progress.counts[i] = o.count
					handed[#handed + 1] = i
					for j = 1, #plan do
						plans[#plans + 1] = plan[j]
						plan[j].slot.charges = math.max(plan[j].slot.charges, 1) - plan[j].take
						if plan[j].remove then
							plan[j].slot.typeId = nil
						end
					end
				end
			end
		end
		return plans, handed
	end

	function QuestKit.objectivesDone(objectives, progress)
		for i = 1, #objectives do
			if progress.counts[i] < objectives[i].count then
				return false
			end
		end
		return true
	end

	local function title(q)
		return q.name .. " [" .. q.tag .. "]"
	end

	local function inWindow(q, hero)
		local level = GetHeroLevel(hero)
		return level >= q.minLevel and level <= q.level
	end

	local function levelLine(q)
		return "(Level |cffffcc00" .. q.minLevel .. "-" .. q.level .. "|r) " .. title(q)
	end

	local function addSlots(slots, unit)
		if unit == nil then
			return
		end
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil then
				slots[#slots + 1] = {typeId = GetItemTypeId(item), charges = GetItemCharges(item), item = item}
			end
		end
	end

	-- The hero's slots, then its pet's open bag (as Craft counts them).
	local function slotsOf(hero)
		local slots = {}
		addSlots(slots, hero)
		addSlots(slots, udg_Pet[GetConvertedPlayerId(GetOwningPlayer(hero))])
		return slots
	end

	function QuestKit.carries(hero, typeId)
		local slots = slotsOf(hero)
		for i = 1, #slots do
			if slots[i].typeId == typeId then
				return true
			end
		end
		return false
	end

	function QuestKit.takeOne(hero, typeId)
		local plan = QuestKit.takePlan(slotsOf(hero), typeId, 1)
		if plan == nil then
			return false
		end
		local step = plan[1]
		if step.remove then
			RemoveItem(step.slot.item)
		else
			SetItemCharges(step.slot.item, GetItemCharges(step.slot.item) - 1)
		end
		return true
	end

	local function passedBefore(q)
		local p = q.pass
		if p == nil then
			return true
		end
		if p.legacy ~= nil then
			return Chain.legacyDone(p.legacy)
		end
		local before = questById[p.quest]
		return before ~= nil and before.state == QuestKit.COMPLETED
	end

	local function zoneOpen(q)
		return q.zone == nil or Chain.isOpen(q.zone)
	end

	local function offered(q)
		return q.state == QuestKit.IDLE and not q.blocked and zoneOpen(q) and passedBefore(q)
	end

	local function refreshMark(giver)
		if giver.mark then
			DestroyEffect(giver.mark)
			giver.mark = nil
		end
		local ready, available, active = false, false, false
		for i = 1, #giver.quests do
			local state = giver.quests[i].state
			ready = ready or state == QuestKit.DONE
			available = available or offered(giver.quests[i])
			active = active or state == QuestKit.ACTIVE
		end
		for i = 1, #giver.visits do
			ready = ready or giver.visits[i].state == QuestKit.ACTIVE
		end
		local model = (ready and MARK_READY) or (available and MARK_AVAILABLE) or (active and MARK_ACTIVE) or nil
		if giver.hideMark ~= nil and giver.hideMark() then
			model = nil
		end
		if model and giver.unit then
			giver.mark = AddSpecialEffectTarget(model, giver.unit, "overhead")
		end
		giver.markModel = model
	end

	local function goal(q)
		local base = (q.visit and 1) or (q.collectRow and q.collectRow.count) or q.count
		return base + (q.perPlayer and udg_PlayersCount or 0)
	end

	local function start(q, hero)
		if q.trophyId ~= nil and not passedBefore(q) then
			QuestKit.takeOne(hero, q.trophyId)
		end
		q.state = QuestKit.ACTIVE
		q.kills = 0
		q.total = goal(q)
		if q.handle then
			DestroyQuest(q.handle)
		end
		q.handle = CreateQuest()
		QuestSetTitle(q.handle, title(q))
		QuestSetDescription(q.handle, REWARD_TEXT)
		QuestSetIconPath(q.handle, q.icon)
		QuestSetRequired(q.handle, false)
		QuestSetDiscovered(q.handle, true)
		q.item = QuestCreateItem(q.handle)
		QuestItemSetDescription(q.item, q.objective)
		FlashQuestDialogButton()
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, q.startText)
		QuestMessageAllies(GetOwningPlayer(hero), bj_QUESTMESSAGE_DISCOVERED, NEW_QUEST .. ": " .. title(q))
		if q.onAccept then
			q.onAccept(q, hero)
		end
	end

	local function reward(q, hero)
		QuestMessageBJ(GetPlayersAll(), bj_QUESTMESSAGE_UPDATED, q.endText)
		QuestSetCompleted(q.handle, true)
		QuestItemSetCompleted(q.item, true)
		QuestMessageAllies(GetOwningPlayer(hero), bj_QUESTMESSAGE_UPDATED, QUEST_DONE)
		-- Shared progress: every playing hero in the level window is paid, wherever it is (same as the GUI quests).
		for i = 1, 7 do
			local p = Player(i - 1)
			if GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
				local h = udg_HeroPlayer[i]
				if h and inWindow(q, h) then
					SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD) + q.gold)
					AddHeroXP(h, q.exp, true)
					if q.heroItemId ~= nil then
						local it = CreateItem(q.heroItemId, GetUnitX(h), GetUnitY(h))
						Items.bind(it, p)
						UnitAddItem(h, it)
					end
				else
					QuestMessageBJ(QuestPlayerForce(p), bj_QUESTMESSAGE_DISCOVERED, levelLine(q))
					DisplayTextToForce(QuestPlayerForce(p), LEVEL_WRONG_REWARD)
				end
			end
		end
		local won = QuestKit.rollItem(q.rewardItems, QuestKit.random)
		if won then
			Items.bind(CreateItem(won.typeId, GetUnitX(hero), GetUnitY(hero)), GetOwningPlayer(hero))
		end
		if q.repeatable then
			q.state = QuestKit.IDLE
			q.kills = 0
		else
			q.state = QuestKit.COMPLETED
		end
		if q.onComplete then
			q.onComplete(q, hero)
		end
	end

	local function handIn(q, hero)
		local owner = GetOwningPlayer(hero)
		local plan, held = QuestKit.takePlan(slotsOf(hero), q.collectRow.typeId, q.total)
		if plan == nil then
			DisplayTextToAllies(owner, "|cffffcc00You have|r " .. held .. "/" .. q.total .. " " .. q.creep)
			return false
		end
		for i = 1, #plan do
			local step = plan[i]
			if step.remove then
				RemoveItem(step.slot.item)
			else
				SetItemCharges(step.slot.item, GetItemCharges(step.slot.item) - step.take)
			end
		end
		q.kills = q.total
		return true
	end

	-- A visit to a giver that is not on the map could never be turned in, so such a quest is never offered.
	function QuestKit.blockUnreachable()
		for i = 1, #quests do
			local q = quests[i]
			q.blocked = q.visit ~= nil and giverById[q.visit].unit == nil or nil
		end
	end

	local function canAccept(q, hero)
		local level = GetHeroLevel(hero)
		return level >= q.minLevel and (level <= q.level or q.acceptAbove == true)
	end

	-- One-shot rows before repeatables, so a repeatable never blocks a chain; the first one the hero can accept starts.
	-- A row waits for its zone's gate and for its pass (the previous quest completed, or the trophy carried).
	local function nextQuest(giver, hero)
		local first, closed = nil, nil
		for round = 1, 2 do
			for i = 1, #giver.quests do
				local q = giver.quests[i]
				if q.state == QuestKit.IDLE and not q.blocked and (q.repeatable == true) == (round == 2) then
					if not zoneOpen(q) then
						closed = closed or q
					elseif passedBefore(q) or (q.trophyId ~= nil and QuestKit.carries(hero, q.trophyId)) then
						first = first or q
						if canAccept(q, hero) then
							return q
						end
					end
				end
			end
		end
		return nil, first, closed
	end

	-- One action per approach: turn in everything that is done, otherwise start the next open quest.
	function QuestKit.approach(giverId, hero)
		local giver = giverById[giverId]
		local touched = {giver}
		local turnedIn = false
		for i = 1, #giver.visits do
			local q = giver.visits[i]
			if q.state == QuestKit.ACTIVE then
				q.kills = q.total
				reward(q, hero)
				turnedIn = true
				touched[#touched + 1] = q.giverDef
			end
		end
		for i = 1, #giver.quests do
			local q = giver.quests[i]
			if q.state == QuestKit.DONE or (q.state == QuestKit.ACTIVE and q.collectRow and handIn(q, hero)) then
				reward(q, hero)
				turnedIn = true
			end
		end
		if not turnedIn then
			local q, outside, closed = nextQuest(giver, hero)
			if q then
				start(q, hero)
				if q.visit then
					touched[#touched + 1] = giverById[q.visit]
				end
			elseif outside then
				local force = QuestPlayerForce(GetOwningPlayer(hero))
				QuestMessageBJ(force, bj_QUESTMESSAGE_DISCOVERED, levelLine(outside))
				DisplayTextToForce(force, LEVEL_WRONG)
			elseif closed then
				DisplayTextToForce(QuestPlayerForce(GetOwningPlayer(hero)), Chain.closedText(closed.zone))
			end
		end
		for i = 1, #touched do
			refreshMark(touched[i])
		end
	end

	function QuestKit.onDeath(dying, killer)
		local typeId = GetUnitTypeId(dying)
		for i = 1, #quests do
			local q = quests[i]
			local c = q.collectRow
			if q.state == QuestKit.ACTIVE and c and c.from and c.from[typeId] and not IsUnitHidden(dying) and QuestKit.random() <= c.chance then
				CreateItem(c.typeId, GetUnitX(dying), GetUnitY(dying))
			end
			if q.state == QuestKit.ACTIVE and q.killIds[typeId] and q.kills < q.total then
				q.kills = q.kills + 1
				local owner = killer and GetOwningPlayer(killer)
				if owner then
					DisplayTextToAllies(owner, "|cffffcc00You killed|r " .. q.kills .. "/" .. q.total .. " " .. q.creep)
				end
				if q.kills == q.total then
					q.state = QuestKit.DONE
					QuestItemSetCompleted(q.item, true)
					q.item = QuestCreateItem(q.handle)
					QuestItemSetDescription(q.item, COME_BACK_ITEM)
					if owner then
						QuestMessageAllies(owner, bj_QUESTMESSAGE_UPDATED, COME_BACK)
					end
					refreshMark(q.giverDef)
				end
			end
		end
	end

	function QuestKit.get(id)
		return questById[id]
	end

	function QuestKit.giverUnit(id)
		return giverById[id].unit
	end

	function QuestKit.giverMark(id)
		return giverById[id].markModel
	end

	function QuestKit.refreshAll()
		for i = 1, #givers do
			refreshMark(givers[i])
		end
	end

	-- Every quest a pass names must exist; returns the unknown ones.
	function QuestKit.unknownPasses()
		local unknown = {}
		for i = 1, #quests do
			local p = quests[i].pass
			if p ~= nil and p.quest ~= nil and questById[p.quest] == nil then
				unknown[#unknown + 1] = quests[i].id .. " -> " .. p.quest
			end
		end
		return unknown
	end

	local function findByType(code)
		local found = nil
		local g = CreateGroup()
		GroupEnumUnitsInRect(g, bj_mapInitialPlayableArea, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if found == nil and GetUnitTypeId(u) == FourCC(code) then
				found = u
			end
		end)
		DestroyGroup(g)
		return found
	end

	-- Without coordinates the giver is the unit of its type anywhere on the map (one NPC per type).
	local function findGiver(giver)
		if giver.x == nil then
			return findByType(giver.type)
		end
		local best, bestDistance = nil, 64.00
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, giver.x, giver.y, bestDistance, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(giver.type) then
				local dx, dy = GetUnitX(u) - giver.x, GetUnitY(u) - giver.y
				local d = math.sqrt(dx * dx + dy * dy)
				if d <= bestDistance then
					best, bestDistance = u, d
				end
			end
		end)
		DestroyGroup(g)
		return best
	end

	function QuestKit.unknownItems(probe)
		local unknown, checked = {}, {}
		local function check(entry)
			if not checked[entry.code] then
				checked[entry.code] = true
				if not probe(entry.typeId) then
					unknown[#unknown + 1] = entry.code
				end
			end
		end
		for i = 1, #quests do
			local q = quests[i]
			if q.collectRow then
				check(q.collectRow)
			end
			for j = 1, #(q.rewardItems or {}) do
				check(q.rewardItems[j])
			end
			if q.heroItemId ~= nil then
				check({code = q.heroItem, typeId = q.heroItemId})
			end
			if q.trophyId ~= nil then
				check({code = q.pass.trophy, typeId = q.trophyId})
			end
		end
		return unknown
	end

	function QuestKit.init()
		local unknown = QuestKit.unknownItems(function(typeId)
			local item = CreateItem(typeId, 0, 0)
			if item == nil then
				return false
			end
			RemoveItem(item)
			return true
		end)
		assert(#unknown == 0, "QuestKit: unknown item types " .. table.concat(unknown, ", "))
		local passes = QuestKit.unknownPasses()
		assert(#passes == 0, "QuestKit: passes name unknown quests " .. table.concat(passes, ", "))
		local missing = {}
		for i = 1, #givers do
			local giver = givers[i]
			giver.unit = findGiver(giver)
			if giver.unit == nil then
				missing[#missing + 1] = giver.id .. " (" .. giver.type .. ")"
			else
				if giver.rename ~= nil then
					if IsUnitType(giver.unit, UNIT_TYPE_HERO) then
						BlzSetHeroProperName(giver.unit, giver.rename)
					else
						BlzSetUnitName(giver.unit, giver.rename)
					end
				end
				local t = CreateTrigger()
				TriggerRegisterUnitInRange(t, giver.unit, RANGE, nil)
				TriggerAddAction(t, function()
					local hero = GetTriggerUnit()
					if IsUnitType(hero, UNIT_TYPE_HERO) and GetUnitTypeId(hero) ~= FourCC("U002") then
						QuestKit.approach(giver.id, hero)
					end
				end)
			end
		end
		QuestKit.blockUnreachable()
		for i = 1, #givers do
			refreshMark(givers[i])
		end
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(dying)
			QuestKit.onDeath(dying, GetKillingUnit())
		end)
		if #missing > 0 then
			error("QuestKit: givers not found, their quests are off: " .. table.concat(missing, ", "))
		end
	end
end
QuestKit.giver{id = "frozen_valley", type = "nwzd", x = -18466.5, y = -8899.8}
QuestKit.giver{id = "fv_spirits", type = "npn5", x = -17597.1, y = -8841.0, rename = "Spirit Warden"}
QuestKit.giver{id = "fv_watch", type = "Efur", x = -18009.2, y = -8544.3, rename = "Watch Keeper"}

QuestKit.define{
	id = "askara",
	plan = 15,
	giver = "frozen_valley",
	name = "Voice of the Valley",
	tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF5A788CAskara|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNSilence.blp",
	creep = "|cFF5A788CAskara|r",
	kill = {"ndqp"},
	count = 1,
	pass = {quest = "fv_road"},
	acceptAbove = true,
	level = 45,
	gold = 1300,
	exp = 6500,
	startText = "|cffffcc00Dark Wizard|r: Heroes, the Frozen Valley has lost its voice. |cFF5A788CAskara|r, a demoness who came with the frost, steals every word spoken near her lair and calls the dead to her side. Silence her for good, and the valley may speak again.",
	endText = "|cffffcc00Dark Wizard|r: |cFF5A788CAskara|r is gone, and I hear the wind again. You have my thanks, heroes. Take this reward, you have earned it.",
}

QuestKit.define{
	id = "cronk",
	plan = 16,
	giver = "frozen_valley",
	name = "Pack Leader",
	tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF705098Cronk|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNSpiritWolf.blp",
	creep = "|cFF705098Cronk|r",
	kill = {"nsw3"},
	count = 1,
	pass = Chain.pass("askara"),
	acceptAbove = true,
	level = 45,
	gold = 1500,
	exp = 7500,
	startText = "|cffffcc00Dark Wizard|r: Hear that howling? |cFF705098Cronk|r leads the wolves of the Frozen Valley, and when he is wounded his pack comes running. Hunt him down before the pack grows bold enough to reach the town.",
	endText = "|cffffcc00Dark Wizard|r: The howling has stopped. Without |cFF705098Cronk|r the wolves will scatter. Well done, heroes, here is your reward.",
}

QuestKit.define{
	id = "balar",
	plan = 17,
	giver = "frozen_valley",
	name = "Heart of Winter",
	tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF982803Balar|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNGlacier.blp",
	creep = "|cFF982803Balar|r",
	kill = {"nfov"},
	count = 1,
	pass = Chain.pass("cronk"),
	acceptAbove = true,
	level = 45,
	gold = 1800,
	exp = 9000,
	startText = "|cffffcc00Dark Wizard|r: Deep in the south of the valley sleeps |cFF982803Balar|r, the heart of this endless winter. His frost freezes everything that comes close, and his rage grows as he bleeds. Gather your strongest allies and end him.",
	endText = "|cffffcc00Dark Wizard|r: You have done the impossible! With |cFF982803Balar|r fallen, the Frozen Valley may see spring one day. Accept this reward, heroes of Restoria.",
}

QuestKit.define{
	id = "fv_ghosts",
	plan = 18,
	giver = "fv_spirits",
	name = "Restless Spirits",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Cold Ghosts|r and |cffffcc00Frost Wraiths|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBansheeRanger.blp",
	creep = "|cffffcc00Ghosts|r |cFF999999(Ectoplasm)|r",
	kill = {"ngh2", "n019"},
	count = 8,
	perPlayer = true,
	repeatable = true,
	zone = "frozen_valley",
	minLevel = 35,
	level = 45,
	gold = 900,
	exp = 4000,
	startText = "|cffffcc00Spirit Warden|r: The ghosts of the Frozen Valley never rest. Cold Ghosts and Frost Wraiths drift through the hills and freeze anyone who strays from the road. Thin their numbers and bring me their |cffffcc00Ectoplasm|r.",
	endText = "|cffffcc00Spirit Warden|r: Fine work. The road is safer for a while, but the spirits always return. Come back when you are ready to hunt again.",
}

QuestKit.define{
	id = "fv_guardians",
	plan = 19,
	giver = "fv_watch",
	name = "Fallen Watch",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Fallen Guardians|r and |cffffcc00Frostbound Guardians|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNRevenant.blp",
	creep = "|cffffcc00Guardians|r |cFF999999(Frozen Shards)|r",
	kill = {"ndmu", "n01A"},
	count = 6,
	perPlayer = true,
	repeatable = true,
	zone = "frozen_valley",
	minLevel = 37,
	level = 45,
	gold = 1000,
	exp = 4500,
	startText = "|cffffcc00Watch Keeper|r: Once these guardians watched over the valley. Now the frost holds them, and they strike down every traveller. Free them from their watch and bring me their |cffffcc00Frozen Shards|r.",
	endText = "|cffffcc00Watch Keeper|r: The watch grows thinner. Thank you, heroes. The frost will raise new guardians soon, so come back again.",
}
-- The legacy Q7 / Q9 marks sit on the King until Battle Plans is turned in.
QuestKit.giver{id = "king_alred", type = "h02A", x = -205.3, y = 5087.4, hideMark = function()
	local amatista = udg_Quest_Part[udg_Quest_Index[7]]
	return not Chain.legacyDone(9) or amatista == 1 or amatista == 2
end}
QuestKit.giver{id = "prince_noah", type = "h02B", x = -439.3, y = 4709.6}
QuestKit.giver{id = "erida", type = "h029", x = 86.3, y = 4601.3}

QuestKit.define{
	id = "bc_orders",
	plan = 12,
	giver = "king_alred",
	name = "Sealed Orders",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Collect |cffffcc00Sealed Orders|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
	creep = "|cffffcc00Sealed Orders|r",
	collect = {item = "I585", count = 3, from = {"n00J", "n00K"}, chance = 25},
	pass = Chain.pass("noaru"),
	acceptAbove = true,
	minLevel = 25,
	level = 35,
	gold = 900,
	exp = 3000,
	onAccept = function()
		Chain.open("bandit_camps")
	end,
	startText = "|cffffcc00King Alred|r: The western road is lost to |cFF573D13Cospar|r and his bandits. His runners carry |cffffcc00Sealed Orders|r. Bring me three from his Bandits and Burgals and we will learn where he hides. My guards have opened the gate to the Bandit Camps.",
	endText = "|cffffcc00King Alred|r: These orders name the hill where |cFF573D13Cospar|r keeps his camp. Now we know where to strike.",
}

QuestKit.define{
	id = "bc_cospar",
	plan = 12,
	giver = "king_alred",
	name = "The Bandit Lord",
	tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF573D13Cospar|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBanditLord.blp",
	creep = "|cFF573D13Cospar|r",
	kill = {"n000"},
	count = 1,
	pass = {quest = "bc_orders"},
	acceptAbove = true,
	minLevel = 25,
	level = 35,
	gold = 1200,
	exp = 5500,
	items = {{"I588", 10}, {"I589", 10}, {"I58A", 10}},
	startText = "|cffffcc00King Alred|r: |cFF573D13Cospar|r leads his men himself. He plants powder charges at your feet and calls his crossbowmen from the hills. Go to his camp and end his rule of the road.",
	endText = "|cffffcc00King Alred|r: The Bandit Lord is dead and the road is safe again. Middlestone thanks you, heroes.",
}

QuestKit.define{
	id = "fv_road",
	plan = 15,
	giver = "king_alred",
	name = "The Frozen Road",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Find the |cffffcc00Dark Wizard|r in Icy Hills",
	icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
	visit = "frozen_valley",
	pass = Chain.pass("cospar"),
	acceptAbove = true,
	minLevel = 33,
	level = 45,
	gold = 500,
	exp = 3000,
	onAccept = function()
		Chain.open("frozen_valley")
	end,
	startText = "|cffffcc00King Alred|r: South of the Bandit Camps lies the Frozen Valley, where winter never ends. A |cffffcc00Dark Wizard|r in the town of Icy Hills watches it for me. The ice gate is open now. Go to him.",
	endText = "|cffffcc00Dark Wizard|r: The King sent you? Good. The valley needs heroes. Rest by the fire, then come back to me.",
}

QuestKit.define{
	id = "bc_draenei",
	plan = 12,
	giver = "prince_noah",
	name = "Hired Blades",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Kill |cffffcc00Draenei|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNDranai.blp",
	creep = "|cffffcc00Draenei|r",
	kill = {"ndrd", "ndrf", "ndrw", "ndrs"},
	count = 5,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 600,
	exp = 1500,
	items = {{"I58B", 15}},
	startText = "|cffffcc00Prince Noah|r: Exiled draenei guard the eastern road for |cFF573D13Cospar|r. He pays them with a relic he stole from their own people. Without these blades his camp is weaker. Kill five of them.",
	endText = "|cffffcc00Prince Noah|r: The draenei will think twice before taking his coin again. Well fought.",
}

QuestKit.define{
	id = "bc_wanted",
	plan = 12,
	giver = "prince_noah",
	name = "Wanted Road Bandits",
	tag = "|cFFFFCC00Part 2|r",
	objective = "Kill |cffffcc00Bandits|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBandit.blp",
	creep = "|cffffcc00Bandits|r",
	kill = {"n00J"},
	count = 6,
	perPlayer = true,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 700,
	exp = 2000,
	items = {{"I58C", 15}},
	startText = "|cffffcc00Prince Noah|r: My father posted a bounty on the men who rob travellers by the camps. Every merchant on the road knows their faces. Hunt down the |cffffcc00Bandits|r and claim it.",
	endText = "|cffffcc00Prince Noah|r: The road is quieter already. Here is the bounty, as promised.",
}

QuestKit.define{
	id = "bc_road",
	plan = 13,
	giver = "prince_noah",
	name = "Road Bounty",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Bandits|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBandit.blp",
	creep = "|cffffcc00Bandits|r",
	kill = {"n00J"},
	count = 8,
	perPlayer = true,
	repeatable = true,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 700,
	exp = 2000,
	startText = "|cffffcc00Prince Noah|r: New faces join the bandits every week. The bounty stands for as long as they keep coming. Thin their ranks.",
	endText = "|cffffcc00Prince Noah|r: Good hunting. Come back when the road needs you again.",
}

QuestKit.define{
	id = "bc_goods",
	plan = 12,
	giver = "erida",
	name = "Recovered Goods",
	tag = "|cFFFFCC00Part 3|r",
	objective = "Collect |cffffcc00Stolen Goods|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNChestOfGold.blp",
	creep = "|cffffcc00Stolen Goods|r",
	collect = {item = "I586", count = 6, from = {"n00K"}, chance = 35},
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 800,
	exp = 2500,
	items = {{"I58D", 15}},
	startText = "|cffffcc00Erida|r: The Burgals raided a caravan bound for Middlestone. The merchant swears he will open a shop here if his wares come back. Take six |cffffcc00Stolen Goods|r from the |cffffcc00Burgals|r.",
	endText = "|cffffcc00Erida|r: Everything is here. The merchant will be glad, and so am I. Thank you.",
}

QuestKit.define{
	id = "bc_burgal",
	plan = 14,
	giver = "erida",
	name = "Burgal Bounty",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Burgals|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBandit.blp",
	creep = "|cffffcc00Burgals|r",
	kill = {"n00K"},
	count = 6,
	perPlayer = true,
	repeatable = true,
	zone = "bandit_camps",
	minLevel = 27,
	level = 35,
	gold = 750,
	exp = 2200,
	startText = "|cffffcc00Erida|r: The Burgals still prey on every cart that leaves the city. Drive them off the road again, and I will see that you are paid.",
	endText = "|cffffcc00Erida|r: The carts got through today. Come back when the Burgals return.",
}

QuestKit.define{
	id = "bc_powder",
	plan = 14,
	giver = "erida",
	name = "Powder Run",
	tag = "|cFF999999Repeatable|r",
	objective = "Collect |cffffcc00Black Powder|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNBarrel.blp",
	creep = "|cffffcc00Black Powder|r",
	collect = {item = "I587", count = 15, from = {"n00J", "n00K"}, chance = 75},
	repeatable = true,
	zone = "bandit_camps",
	minLevel = 25,
	level = 35,
	gold = 600,
	exp = 1800,
	startText = "|cffffcc00Erida|r: The bandits carry |cffffcc00Black Powder|r for the charges they plant on the road. Every pouch we take is one less blast under a cart. Bring me fifteen from the |cffffcc00Bandits|r and |cffffcc00Burgals|r.",
	endText = "|cffffcc00Erida|r: Fifteen pouches, and none of them will go off under a cart now. The guards will sink it in the river. Come back if you find more.",
}
QuestKit.giver{id = "priestess", type = "h02D", x = 149.8, y = 4957.4}
QuestKit.giver{id = "rilai", type = "h02C", x = -447.8, y = 5212.1}
QuestKit.giver{id = "garr", type = "h005", x = 14.5, y = 5204.3}

QuestKit.define{
	id = "spider_venom",
	plan = 8,
	giver = "priestess",
	name = "Spider Venom",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cFFffcc00Poisonous spiders|r and collect their venom",
	icon = "ReplaceableTextures\\CommandButtons\\BTNCorrosiveBreath.blp",
	creep = "|cFFffcc00Poisonous spiders|r |cFF999999(Venom Sacs)|r",
	kill = {"n00D"},
	count = 3,
	perPlayer = true,
	repeatable = true,
	minLevel = 10,
	level = 20,
	gold = 450,
	exp = 1200,
	items = {{"I02E", 11.67}, {"I02F", 11.67}, {"I01M", 11.67}, {"I01N", 11.67}, {"I020", 11.67}},
	startText = "|cffffcc00Priestess of the Moon|r: Heroes, the |cffffcc00Poisonous spiders|r of Amatista's brood are spreading through the Poisonous Lands. Their webs choke the sacred groves and cut us off from Elune. Kill them and bring me their |cffffcc00Venom Sacs|r.",
	endText = "|cffffcc00Priestess of the Moon|r: You have brought the venom sacs! Elune's light shines a little brighter already. But there are more spiders than I feared. Come back when you are ready to hunt again.",
}

QuestKit.define{
	id = "sowuh_energy",
	plan = 10,
	giver = "rilai",
	name = "Mysterious Energy",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Sowuh|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp",
	creep = "|cffffcc00Sowuh|r |cFF999999(Blighted Core)|r",
	kill = {"n006"},
	count = 5,
	perPlayer = true,
	repeatable = true,
	minLevel = 15,
	level = 27,
	gold = 650,
	exp = 2500,
	items = {{"I01S", 11.67}, {"I02R", 11.67}, {"I02T", 11.67}, {"I02V", 11.67}, {"I01T", 11.67}, {"I025", 11.67}},
	startText = "|cffffcc00Rilai|r: Heroes, I need your help. The |cffffcc00Sowuh|r of the Magic Grove are full of a strange energy that Noaru's magic left in them, and it drives them to attack. Hunt them and bring me their |cffffcc00Blighted Cores|r so I can study it.",
	endText = "|cffffcc00Rilai|r: These cores still hum with power... Thank you, heroes, the grove is a little calmer now. But the Sowuh are many. Come back when you are ready to hunt again.",
}

QuestKit.define{
	id = "owl_rage",
	plan = 11,
	giver = "garr",
	name = "Mysterious Rage",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cFFffcc00Wild Owls|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNOwlBear.blp",
	creep = "|cFFffcc00Wild Owls|r |cFF999999(Tainted Feathers)|r",
	kill = {"n003"},
	count = 8,
	perPlayer = true,
	repeatable = true,
	minLevel = 15,
	level = 27,
	gold = 650,
	exp = 2500,
	items = {{"I022", 11.67}, {"I01A", 11.67}, {"I02W", 11.67}, {"I02Q", 11.67}, {"I02X", 11.67}, {"I02S", 11.67}},
	startText = "|cffffcc00Garr|r: Greetings, adventurers! The |cffffcc00Wild Owls|r of the Magic Grove have gone mad with rage since Noaru came, and they tear at everything that moves. Hunt them and bring me their |cffffcc00Tainted Feathers|r. I want to know what drives them.",
	endText = "|cffffcc00Garr|r: Fine feathers, and foul ones too! Good work, heroes. The owls will be back, so come again when you are ready for another hunt.",
}
QuestKit.giver{id = "dw_halvar", type = "h5H0"}
QuestKit.giver{id = "dw_maelin", type = "h5M0"}

QuestKit.define{
	id = "dw_road",
	plan = 20,
	giver = "frozen_valley",
	name = "The Deadly Way",
	tag = "|cFFFFCC00Part 1|r",
	objective = "Find |cffffcc00Warden Halvar|r in Gravewatch",
	icon = "ReplaceableTextures\\CommandButtons\\BTNScrollUber.blp",
	visit = "dw_halvar",
	pass = Chain.pass("balar"),
	acceptAbove = true,
	onAccept = function()
		Chain.open("the_deadly_way")
	end,
	minLevel = 45,
	level = 55,
	gold = 600,
	exp = 4000,
	startText = "|cffffcc00Dark Wizard|r: Balar's winter was not the end of the road. South of his lair the dead walk on a rotting island, and the outpost of Gravewatch holds its shore. Take the teleport and find |cffffcc00Warden Halvar|r there.",
	endText = "|cffffcc00Warden Halvar|r: The wizard sent you? Good. Gravewatch needs every blade it can get. Rest, then come back to me.",
}

QuestKit.define{
	id = "dw_bones",
	plan = 20,
	giver = "dw_halvar",
	name = "Restless Bones",
	tag = "|cFFFFCC00Part 2|r",
	objective = "Destroy |cffffcc00Bone Piles|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNSkeletonWarrior.blp",
	creep = "|cffffcc00Bone Piles|r",
	kill = {"n5C2"},
	pass = {quest = "dw_road"},
	acceptAbove = true,
	count = 6,
	perPlayer = true,
	minLevel = 45,
	level = 55,
	gold = 1200,
	exp = 7000,
	items = {{"I502", 15}},
	startText = "|cffffcc00Warden Halvar|r: The Bonewalkers of the Boneyard do not stay dead. When one falls, its bones crawl back together. Smash the |cffffcc00Bone Piles|r before they rise and the Boneyard will be quiet.",
	endText = "|cffffcc00Warden Halvar|r: Fewer bones are walking now. You learn fast. Something feeds them, though, and I mean to find out what.",
}

QuestKit.define{
	id = "dw_choir",
	plan = 20,
	giver = "dw_halvar",
	name = "Silence the Choir",
	tag = "|cFFFFCC00Part 3|r",
	objective = "Kill |cffffcc00Necrotic Acolytes|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNNecromancer.blp",
	creep = "|cffffcc00Necrotic Acolytes|r",
	kill = {"n5C5"},
	pass = {quest = "dw_bones"},
	acceptAbove = true,
	count = 5,
	perPlayer = true,
	minLevel = 45,
	level = 55,
	gold = 1300,
	exp = 7500,
	items = {{"I504", 15}},
	startText = "|cffffcc00Warden Halvar|r: The |cffffcc00Necrotic Acolytes|r chant over the dead and mend every wound we deal. Strike the casters first and break their chant. Without them the dead will fall and stay down.",
	endText = "|cffffcc00Warden Halvar|r: The chanting has stopped. Sister Maelin says the sap still flows, though. Speak with her.",
}

QuestKit.define{
	id = "dw_grif",
	plan = 20,
	giver = "dw_halvar",
	name = "The Fallen Tree",
	tag = "|cFFC22700Raid|r",
	objective = "Kill |cFF6B8E23Grif|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNCorruptedAncientProtector.blp",
	creep = "|cFF6B8E23Grif|r",
	kill = {"n5G0"},
	pass = {quest = "dw_sap"},
	acceptAbove = true,
	count = 1,
	minLevel = 45,
	level = 55,
	gold = 3000,
	exp = 28000,
	items = {{"I512", 10}, {"I514", 10}, {"I518", 10}},
	heroItem = "I2U1",
	startText = "|cffffcc00Warden Halvar|r: The sap comes from |cFF6B8E23Grif|r, an Eternity Tree that fell to the plague. Its roots grab anyone who stands close and drink them dry, so run when they reach for you. Cut the rot at its heart.",
	endText = "|cffffcc00Warden Halvar|r: The Withered Heart is silent. Without Grif's sap the dead will weaken. Gravewatch owes you everything, heroes.",
	onComplete = function()
		DisplayTimedTextToForce(GetPlayersAll(), 120.00, "|cffffcc00ORPGamer|r: Well played! Alpha test completed, stay tuned for updates...\n\nMail me at |cffffcc00restoria.orpg@gmail.com|r with your feedback!\n\nGood luck, have fun!")
	end,
}

QuestKit.define{
	id = "dw_skeletons",
	plan = 21,
	giver = "dw_halvar",
	name = "Bones of the Way",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Bonewalkers|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNSkeletonOrc.blp",
	creep = "|cffffcc00Bonewalkers|r",
	kill = {"n5C1"},
	count = 8,
	perPlayer = true,
	repeatable = true,
	zone = "the_deadly_way",
	minLevel = 45,
	level = 55,
	gold = 1200,
	exp = 6000,
	startText = "|cffffcc00Warden Halvar|r: The Boneyard never empties. Every night more |cffffcc00Bonewalkers|r climb out of the graves and march on our walls. Cut them down before they reach the palisade.",
	endText = "|cffffcc00Warden Halvar|r: Good work. The walls hold for another night. Come back when the graves stir again.",
}

QuestKit.define{
	id = "dw_sap",
	plan = 20,
	giver = "dw_maelin",
	name = "Black Sap",
	tag = "|cFFFFCC00Part 4|r",
	objective = "Collect |cFF6B8E23Black Sap Vials|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNPotionGreenSmall.blp",
	creep = "|cFF6B8E23Black Sap Vials|r",
	collect = {item = "I544", count = 8, from = {"n5C4", "n5C7"}, chance = 35},
	pass = {quest = "dw_choir"},
	acceptAbove = true,
	minLevel = 45,
	level = 55,
	gold = 1500,
	exp = 8500,
	items = {{"I505", 15}},
	startText = "|cffffcc00Sister Maelin|r: The ghouls and abominations reek of a black sap. If I can study it, I can learn where it comes from. Bring me eight |cFF6B8E23Black Sap Vials|r from the |cffffcc00Plague Ghouls|r and |cffffcc00Plague Abominations|r.",
	endText = "|cffffcc00Sister Maelin|r: This sap is the blood of a tree, a great one. It can only be Grif, the fallen Eternity Tree. Tell the Warden.",
}

QuestKit.define{
	id = "dw_carrion",
	plan = 22,
	giver = "dw_maelin",
	name = "Carrion Hunt",
	tag = "|cFF999999Repeatable|r",
	objective = "Kill |cffffcc00Plague Ghouls|r and |cffffcc00Wailing Banshees|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNGhoul.blp",
	creep = "|cffffcc00Ghouls and Banshees|r",
	kill = {"n5C4", "n5C6"},
	count = 8,
	perPlayer = true,
	repeatable = true,
	zone = "the_deadly_way",
	minLevel = 45,
	level = 55,
	gold = 1400,
	exp = 7000,
	startText = "|cffffcc00Sister Maelin|r: The |cffffcc00Plague Ghouls|r feed in the fields and the |cffffcc00Wailing Banshees|r sing over them. Thin both, and the sick in Gravewatch may sleep tonight.",
	endText = "|cffffcc00Sister Maelin|r: The fields are quieter. Thank you. They always come back, so come back too.",
}

QuestKit.define{
	id = "dw_dust",
	plan = 22,
	giver = "dw_maelin",
	name = "Grave Dust",
	tag = "|cFF999999Repeatable|r",
	objective = "Collect |cffffcc00Grave Dust|r",
	icon = "ReplaceableTextures\\CommandButtons\\BTNDustOfAppearance.blp",
	creep = "|cffffcc00Grave Dust|r",
	collect = {item = "I540", count = 20},
	repeatable = true,
	zone = "the_deadly_way",
	minLevel = 45,
	level = 55,
	gold = 1000,
	exp = 5000,
	startText = "|cffffcc00Sister Maelin|r: Grave Dust keeps the wards of Gravewatch burning. Every creature on the island carries some. Bring me twenty pinches and I will pay you well.",
	endText = "|cffffcc00Sister Maelin|r: The wards will burn bright tonight. I will need more soon.",
}
Tier2Quests = {}

do
	local CREDIT_RANGE = 1500.00
	local TEXT_TIME = 30.00
	local NEW_QUEST = "|cffffcc00New Quest|r"
	local QUEST_DONE = "|cff00ff00Quest completed!|r"

	local DRAENEI = {"ndrf", "ndrw", "ndrs", "ndrd", "ndrp", "ndrm", "ndrh"}
	local BANDITS = {"n00J", "n00K"}

	-- Keyed by profession id; a row whose profession is not on the map is never used.
	local QUESTS = {
		{id = "fallen", name = "Into the Frost", icon = "ReplaceableTextures\\CommandButtons\\BTNRevenant.blp",
			objectives = {{kill = {"n019", "n01A"}, count = 20, label = "Frost Wraiths or Frostbound Guardians"}},
			startText = "Strength that fears its own end is no strength at all. Walk among the frozen dead of the Frozen Valley and break 20 Frost Wraiths or Frostbound Guardians. Come back when the cold no longer frightens you.",
			endText = "You have walked with the dead and returned. Take the oath of the Fallen."},
		{id = "defender", name = "Shield Against the Silence", icon = "ReplaceableTextures\\CommandButtons\\BTNSilence.blp",
			objectives = {{kill = {"ndqp"}, count = 1, label = "Askara"}},
			startText = "A Defender stands where others fall. Askara silences every voice in the Frozen Valley and calls the dead to her side. Stand before her, take her blows, and bring her down.",
			endText = "Askara is silent forever, and you are still standing. That is the whole lesson. You are a Defender now."},
		{id = "paladin", name = "Light in the Valley", icon = "ReplaceableTextures\\CommandButtons\\BTNHolyBolt.blp",
			objectives = {
				{kill = {"ngh2"}, count = 10, label = "Cold Ghosts"},
				{kill = {"ndmu"}, count = 15, label = "Fallen Guardians"},
			},
			startText = "Light that only heals is half a blessing. The Frozen Valley is full of restless souls: lay 10 Cold Ghosts and 15 Fallen Guardians to rest, and return to me.",
			endText = "The valley is a little warmer for your passing. Rise as a Paladin."},
		{id = "overlord", name = "The Seers' Secrets", icon = "ReplaceableTextures\\CommandButtons\\BTNDeathCoil.blp",
			objectives = {{kill = {"ndrs"}, count = 5, label = "Draenei Seers"}},
			startText = "The draenei seers guard secrets an Overlord must own. Hunt down 5 Draenei Seers and take what they know. Their kin will return to their camp, so be patient.",
			endText = "Their secrets are yours now. Use them well, Overlord."},
		{id = "warcrafter", name = "The Runebound Pact", icon = "ReplaceableTextures\\CommandButtons\\BTNAmuletOftheWild.blp",
			objectives = {{collect = "I033", count = 1, label = "Runebound Amulet"}},
			startText = "A Warcrafter seals every pact with runes. Buy a Runebound Amulet and bring it to me, and I will bind your spirit to the war drums.",
			endText = "The runes accept you. The drums of war answer to a Warcrafter now."},
		{id = "seer", name = "Visions of the Draenei", icon = "ReplaceableTextures\\CommandButtons\\BTNOrbOfLightning.blp",
			objectives = {{kill = DRAENEI, count = 35, label = "Draenei"}},
			startText = "The draenei see the storm before it comes. Break 35 of them, any you find, and their visions will flow to you. Return when the sky speaks to you.",
			endText = "You see the lightning before it falls. Welcome, Seer."},
		{id = "rider", name = "Run with the Pack", icon = "ReplaceableTextures\\CommandButtons\\BTNSpiritWolf.blp",
			objectives = {{kill = {"nsw3"}, count = 1, label = "Cronk"}},
			startText = "A Rider leads the charge, and a leader must beat the strongest of the pack. Hunt Cronk, the Hound of the Hounds, in the Frozen Valley and come back to me.",
			endText = "The pack has a new leader. Mount up, Rider."},
		{id = "soul_warden", name = "Spirits of the Road", icon = "ReplaceableTextures\\CommandButtons\\BTNSpiritOfVengeance.blp",
			objectives = {{kill = BANDITS, count = 30, label = "Bandits or Burgals"}},
			startText = "Every robbed traveller leaves a restless spirit on the road. Strike down 30 Bandits or Burgals at the Bandit Camps, and their wrath will become yours.",
			endText = "The spirits of the road ride with you now. Let them see your Wrath."},
		{id = "keeper", name = "Shards of Winter", icon = "ReplaceableTextures\\CommandButtons\\BTNGlacier.blp",
			objectives = {{collect = "I03I", count = 10, label = "Frost Shards"}},
			startText = "A Keeper tends life even where winter rules. Bring me 10 Frost Shards from the Frozen Valley, and I will teach you to make them bloom.",
			endText = "Even ice can grow under your hands. You are a Keeper now."},
		{id = "sorcerer", name = "Wild Energy", icon = "ReplaceableTextures\\CommandButtons\\BTNWispSplode.blp",
			objectives = {{kill = {"n006", "n003"}, count = 50, label = "Sowuh or Wild Owls"}},
			startText = "The owls of the Magic Grove hold wild energy that a Sorcerer must learn to master. Destroy 50 Sowuh or Wild Owls and feel their power flow into you. They return to their woods quickly.",
			endText = "The wild energy obeys you. You are a Sorcerer now."},
		{id = "herald", name = "The Dawnlight Chalice", icon = "ReplaceableTextures\\CommandButtons\\BTNPotionOfRestoration.blp",
			objectives = {{collect = "I032", count = 1, label = "Dawnlight Chalice"}},
			startText = "Every Herald carries the light of dawn. Buy a Dawnlight Chalice and bring it to me, and the first light will travel with you.",
			endText = "The dawn walks beside you. Go, Herald."},
		{id = "prophet", name = "The Bandit Lord", icon = "ReplaceableTextures\\CommandButtons\\BTNHeroBlademaster.blp",
			objectives = {{kill = {"n000"}, count = 1, label = "Cospar"}},
			startText = "A Prophet sees the end of every tyrant. Cospar, the Bandits Lord, still rules his camp. Gather your companions, bring his end about and return to me.",
			endText = "You saw his end, and it came. You are a Prophet now."},
		{id = "sniper", name = "Marksman's Mark", icon = "ReplaceableTextures\\CommandButtons\\BTNMarksmanship.blp",
			objectives = {{kill = {"n00K"}, count = 20, label = "Burgals"}},
			startText = "A Sniper never misses twice. The Burgals of the Bandit Camps are your practice: take down 20 of them and come back with a steady hand.",
			endText = "Twenty marks, twenty hits. You are a Sniper now."},
		{id = "damned", name = "Cold Company", icon = "ReplaceableTextures\\CommandButtons\\BTNBansheeRanger.blp",
			objectives = {{kill = {"ngh2"}, count = 25, label = "Cold Ghosts"}},
			startText = "The Damned keep company with the dead. Free 25 Cold Ghosts in the Frozen Valley and bind their cold to your curse.",
			endText = "Their cold is yours to command. You are one of the Damned now."},
	}

	local byId = {}

	function Tier2Quests.compile(rows)
		local list, ids = {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Tier2Quests: row " .. i .. " (" .. tostring(row.id) .. ")"
			assert(type(row.id) == "string" and ids[row.id] == nil, name .. ": missing or duplicate id")
			assert(type(row.name) == "string" and type(row.icon) == "string", name .. ": needs name and icon")
			assert(type(row.startText) == "string" and type(row.endText) == "string", name .. ": needs startText and endText")
			local quest = {id = row.id, name = row.name, icon = row.icon, startText = row.startText, endText = row.endText,
				objectives = QuestKit.compileObjectives(row.objectives, name)}
			ids[row.id] = quest
			list[i] = quest
		end
		return list, ids
	end

	Tier2Quests.list, byId = Tier2Quests.compile(QUESTS)

	function Tier2Quests.get(id)
		return byId[id]
	end

	-- records[pid][profession id] = {progress, completed, handle, items}
	local records = {}

	local function recordOf(player, id)
		local pid = GetPlayerId(player)
		local own = records[pid]
		if own == nil then
			own = {}
			records[pid] = own
		end
		return own, own[id]
	end

	function Tier2Quests.record(player, id)
		return select(2, recordOf(player, id))
	end

	local function line(quest, i, count)
		local o = quest.objectives[i]
		local verb = o.typeId ~= nil and "Bring" or "Kill"
		return verb .. " |cffffcc00" .. o.label .. "|r (" .. count .. "/" .. o.count .. ")"
	end

	local function say(player, text)
		DisplayTimedTextToPlayer(player, 0, 0, TEXT_TIME, text)
	end

	local function speaker(profession)
		return GetObjectName(profession.mentorId) .. ": "
	end

	local function openLog(player, quest, record)
		local handle = CreateQuest()
		QuestSetTitle(handle, quest.name .. " [|cFFC22700Transition|r]")
		QuestSetDescription(handle, "|cffffcc00Reward|r: a new profession")
		QuestSetIconPath(handle, quest.icon)
		QuestSetRequired(handle, false)
		QuestSetDiscovered(handle, true)
		-- Quest handles are global; the entry is shown only on its owner's screen.
		QuestSetEnabled(handle, GetLocalPlayer() == player)
		record.handle = handle
		record.items = {}
		for i = 1, #quest.objectives do
			record.items[i] = QuestCreateItem(handle)
			QuestItemSetDescription(record.items[i], line(quest, i, 0))
		end
		if GetLocalPlayer() == player then
			FlashQuestDialogButton()
		end
	end

	local function refreshItem(quest, record, i)
		if record.items ~= nil and record.items[i] ~= nil then
			QuestItemSetDescription(record.items[i], line(quest, i, record.progress.counts[i]))
			QuestItemSetCompleted(record.items[i], record.progress.counts[i] >= quest.objectives[i].count)
		end
	end

	local function start(player, quest, profession)
		local own = recordOf(player, quest.id)
		local record = {progress = QuestKit.newProgress(quest.objectives), completed = false}
		own[quest.id] = record
		openLog(player, quest, record)
		say(player, speaker(profession) .. quest.startText)
		say(player, NEW_QUEST .. ": " .. quest.name)
		for i = 1, #quest.objectives do
			say(player, line(quest, i, 0))
		end
		return record
	end

	local function finish(player, quest, record, profession)
		record.completed = true
		if record.handle ~= nil then
			QuestSetCompleted(record.handle, true)
		end
		say(player, speaker(profession) .. quest.endText)
		say(player, QUEST_DONE)
	end

	local function slotsOf(hero)
		local slots = {}
		local function add(unit)
			if unit == nil then
				return
			end
			for slot = 0, bj_MAX_INVENTORY - 1 do
				local item = UnitItemInSlot(unit, slot)
				if item ~= nil then
					slots[#slots + 1] = {typeId = GetItemTypeId(item), charges = GetItemCharges(item), item = item}
				end
			end
		end
		add(hero)
		add(udg_Pet[GetConvertedPlayerId(GetOwningPlayer(hero))])
		return slots
	end

	local function handIn(player, quest, record, hero)
		local plans, handed = QuestKit.handInObjectives(quest.objectives, record.progress, slotsOf(hero))
		for i = 1, #plans do
			local step = plans[i]
			if step.remove then
				RemoveItem(step.slot.item)
			else
				SetItemCharges(step.slot.item, GetItemCharges(step.slot.item) - step.take)
			end
		end
		for i = 1, #handed do
			refreshItem(quest, record, handed[i])
			say(player, "|cffffcc00Handed in|r: " .. quest.objectives[handed[i]].label)
		end
	end

	-- The profession's questDone hook, called at the tier-2 mentor once base, level and book checks pass.
	function Tier2Quests.atMentor(profession, hero)
		local player = GetOwningPlayer(hero)
		local quest = byId[profession.id]
		if quest == nil then
			return false
		end
		local _, record = recordOf(player, quest.id)
		if record == nil then
			start(player, quest, profession)
			return false
		end
		if record.completed then
			return true
		end
		handIn(player, quest, record, hero)
		if QuestKit.objectivesDone(quest.objectives, record.progress) then
			finish(player, quest, record, profession)
			return true
		end
		for i = 1, #quest.objectives do
			if record.progress.counts[i] < quest.objectives[i].count then
				say(player, line(quest, i, record.progress.counts[i]))
			end
		end
		return false
	end

	local function credit(player, typeId)
		local own = records[GetPlayerId(player)]
		if own == nil then
			return
		end
		for q = 1, #Tier2Quests.list do
			local quest = Tier2Quests.list[q]
			local record = own[quest.id]
			if record ~= nil and not record.completed then
				local i = QuestKit.creditKill(quest.objectives, record.progress, typeId)
				if i ~= nil then
					refreshItem(quest, record, i)
					say(player, "|cffffcc00" .. quest.name .. "|r: " .. line(quest, i, record.progress.counts[i]))
					if QuestKit.objectivesDone(quest.objectives, record.progress) then
						say(player, "|cFF999999Return to your mentor.|r")
					end
				end
			end
		end
	end

	-- Party credit: the killer's owner and every player whose hero is alive within CREDIT_RANGE of the death.
	function Tier2Quests.onDeath(dying, killer)
		if IsUnitHidden(dying) then
			return
		end
		local typeId = GetUnitTypeId(dying)
		local x, y = GetUnitX(dying), GetUnitY(dying)
		local killerOwner = killer ~= nil and GetOwningPlayer(killer) or nil
		for pid = 0, bj_MAX_PLAYERS - 1 do
			local player = Player(pid)
			if records[pid] ~= nil then
				local hero = udg_HeroPlayer[pid + 1]
				local near = false
				if hero ~= nil and UnitAlive(hero) then
					local dx, dy = GetUnitX(hero) - x, GetUnitY(hero) - y
					near = dx * dx + dy * dy <= CREDIT_RANGE * CREDIT_RANGE
				end
				if near or killerOwner == player then
					credit(player, typeId)
				end
			end
		end
	end

	-- Test and dev bypass: the quest counts as finished for this player.
	function Tier2Quests.complete(player, id)
		local own = recordOf(player, id)
		local record = own[id]
		if record == nil then
			local quest = byId[id]
			record = {progress = QuestKit.newProgress(quest ~= nil and quest.objectives or {}), completed = true}
			own[id] = record
		end
		record.completed = true
		if record.handle ~= nil then
			QuestSetCompleted(record.handle, true)
		end
	end

	function Tier2Quests.reset(player, id)
		local own, record = recordOf(player, id)
		if record ~= nil and record.handle ~= nil then
			DestroyQuest(record.handle)
		end
		own[id] = nil
	end

	-- Gates every tier-2 or higher row once; a row with its own questDone keeps it.
	function Tier2Quests.install(professions)
		local gated = 0
		for i = 1, #professions do
			local profession = professions[i]
			if profession.tier >= 2 and profession.questDone == nil then
				profession.questDone = function(hero)
					return Tier2Quests.atMentor(profession, hero)
				end
				gated = gated + 1
			end
		end
		return gated
	end

	Tier2Quests.install(Professions.list)

	function Tier2Quests.unknownItems(probe)
		local unknown = {}
		for q = 1, #Tier2Quests.list do
			local objectives = Tier2Quests.list[q].objectives
			for i = 1, #objectives do
				if objectives[i].typeId ~= nil and not probe(objectives[i].typeId) then
					unknown[#unknown + 1] = objectives[i].code
				end
			end
		end
		return unknown
	end

	function Tier2Quests.init()
		local unknown = Tier2Quests.unknownItems(function(typeId)
			local item = CreateItem(typeId, 0, 0)
			if item == nil then
				return false
			end
			RemoveItem(item)
			return true
		end)
		assert(#unknown == 0, "Tier2Quests: unknown item types " .. table.concat(unknown, ", "))
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(dying)
			Tier2Quests.onDeath(dying, GetKillingUnit())
		end)
		if not DEV_MODE then
			return
		end
		local trig = CreateTrigger()
		for i = 0, bj_MAX_PLAYERS - 1 do
			TriggerRegisterPlayerChatEvent(trig, Player(i), "-t2q", true)
		end
		TriggerAddAction(trig, function()
			local player = GetTriggerPlayer()
			local own = records[GetPlayerId(player)] or {}
			for q = 1, #Tier2Quests.list do
				local id = Tier2Quests.list[q].id
				if own[id] ~= nil and not own[id].completed then
					Tier2Quests.complete(player, id)
					say(player, "|cffffcc00" .. Tier2Quests.list[q].name .. "|r: done (dev)")
				end
			end
		end)
	end
end
-- Trigger: Quest onKill
--
-- By: Felipe Gormadoc
function Trig_Quest_onKillActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = udg_Number_Total_Quest
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetUnitTypeId(GetTriggerUnit()) == udg_Type_Creeps[udg_Quest_Index[GetForLoopIndexA()]] then
			if (udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] >= 1) and (udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] < udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) then
				udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] = udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] + 1
				udg_Kills_Message = "|cffffcc00You killed|r " .. (I2S(udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]]) .. ("/" .. (I2S(udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]]) .. (" " .. udg_Creep_Name[udg_Quest_Index[GetForLoopIndexA()]]))))
				DisplayTextToAllies(GetOwningPlayer(GetKillingUnitBJ()), udg_Kills_Message)
				if udg_Kills_Actual[udg_Quest_Index[GetForLoopIndexA()]] == udg_Kills_Total[udg_Quest_Index[GetForLoopIndexA()]] then
					DestroyEffect(udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]])
					AddSpecialEffectTargetUnitBJ("overhead", udg_Quest_Giver_Unit[udg_Quest_Index[GetForLoopIndexA()]], "war3mapImported\\QuestYellow1.mdx")
					udg_Q_Mark[udg_Quest_Index[GetForLoopIndexA()]] = bj_lastCreatedEffect
					QuestMessageAllies(GetOwningPlayer(GetKillingUnitBJ()), bj_QUESTMESSAGE_UPDATED, udg_Complete_Quest_Message)
					QuestItemSetCompleted(udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]], true)
					CreateQuestItemBJ(udg_Quest[udg_Quest_Index[GetForLoopIndexA()]], udg_Quest_DescriptionR_End)
					udg_Quest_Req[udg_Quest_Index[GetForLoopIndexA()]] = GetLastCreatedQuestItemBJ()
					udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] = udg_Quest_Part[udg_Quest_Index[GetForLoopIndexA()]] + 1
				end
			end
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

function InitTrig_Quest_onKill()
	gg_trg_Quest_onKill = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Quest_onKill, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddAction(gg_trg_Quest_onKill, Trig_Quest_onKillActions)
end

-- Trigger: OpenGates
function Trig_OpenGatesActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 6
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetItemTypeId(UnitItemInSlotBJ(GetEnteringUnit(), GetForLoopIndexA())) == FourCC("I019") then
			ModifyGateBJ(bj_GATEOPERATION_OPEN, gg_dest_B004_12312)
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

function InitTrig_OpenGates()
	gg_trg_OpenGates = CreateTrigger()
	DisableTrigger(gg_trg_OpenGates)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_OpenGates, gg_rct_5lvlinst_enter)
	TriggerAddAction(gg_trg_OpenGates, Trig_OpenGatesActions)
end
-- Trigger: SecretAdd
function Trig_SecretAddActions()
	SetUnitInvulnerable(gg_unit_n00F_0106, true)
end

function InitTrig_SecretAdd()
	gg_trg_SecretAdd = CreateTrigger()
	TriggerAddAction(gg_trg_SecretAdd, Trig_SecretAddActions)
end
-- Trigger: Azus
function Trig_AzusConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I00E")
end

function Trig_AzusActions()
	udg_AzusBuff = true
	DisplayTextToForce(GetPlayersAll(), "Azus |cffffcc00Tree of Eternity|r: Thank you!")
end

function InitTrig_Azus()
	gg_trg_Azus = CreateTrigger()
	TriggerRegisterUnitEvent(gg_trg_Azus, gg_unit_h01P_0028, EVENT_UNIT_PICKUP_ITEM)
	TriggerAddCondition(gg_trg_Azus, Condition(Trig_AzusConditions))
	TriggerAddAction(gg_trg_Azus, Trig_AzusActions)
end

-- Trigger: AzusBuff
function Trig_AzusBuffConditions()
	return GetItemTypeId(GetManipulatedItem()) == FourCC("I005")
end

function Trig_AzusBuffActions()
	local u = GetManipulatingUnit()
	local dx = GetUnitX(u) - GetUnitX(gg_unit_h01P_0028)
	local dy = GetUnitY(u) - GetUnitY(gg_unit_h01P_0028)
	if udg_AzusBuff == true and math.abs(dx) <= 150.00 and math.abs(dy) <= 150.00 then
		IssueTargetOrder(gg_unit_h01P_0028, "innerfire", GetTriggerUnit())
	end
end

function InitTrig_AzusBuff()
	gg_trg_AzusBuff = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_AzusBuff, EVENT_PLAYER_UNIT_USE_ITEM)
	TriggerAddCondition(gg_trg_AzusBuff, Condition(Trig_AzusBuffConditions))
	TriggerAddAction(gg_trg_AzusBuff, Trig_AzusBuffActions)
end
Boss.define{
	id = "vulfern",
	lineHeight = 210.00,
	type = "n004",
	level = 5,
	name = "|cFF5B5B5EWolfern|r",
	lines = {
		intro = "Fresh meat wanders into my hunting grounds.",
	},
	home = "gg_rct_Rect_020",
	facing = 90.00,
	respawn = 240.00,
	leash = {radius = 1500.00, after = 10.00},
}

do
	local function isTarget(boss, u)
		return UnitAlive(u) and IsUnitEnemy(u, GetOwningPlayer(boss)) and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER
	end

	Spells.register("A02S", function(caster)
		if caster == Boss.unit("vulfern") then
			SetUnitAbilityLevel(caster, FourCC("A02S"), GetRandomInt(1, 3))
			IssueImmediateOrderById(caster, 852164)
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(boss)
		if boss ~= Boss.unit("vulfern") then
			return
		end
		IssueImmediateOrder(boss, "berserk")
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, GetUnitX(boss), GetUnitY(boss), 512.00, nil)
		local targets = {}
		ForGroup(g, function()
			local u = GetEnumUnit()
			if isTarget(boss, u) then
				targets[#targets + 1] = u
			end
		end)
		DestroyGroup(g)
		if #targets > 0 then
			IssueTargetOrder(boss, "attack", targets[GetRandomInt(1, #targets)])
		end
	end)
end
Boss.define{
	id = "bernaoz",
	lineHeight = 320.00,
	type = "n00G",
	level = 10,
	name = "|cFF4F4F2BBernaoz|r",
	lines = {
		intro = "Who dares wake the ancient beast?",
	},
	home = "gg_rct_Rect_039",
	facing = 45.00,
	respawn = 240.00,
	leash = {radius = 1500.00, after = 10.00},
	tempAbilities = {"A03Q"},
}

do
	local auraCast = 0

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(boss)
		if boss == Boss.unit("bernaoz") then
			IssueImmediateOrder(boss, "berserk")
		end
	end)

	-- A recast extends the aura: only the timer of the latest cast removes it.
	Spells.register("A03P", function(caster)
		if caster ~= Boss.unit("bernaoz") then
			return
		end
		auraCast = auraCast + 1
		local cast = auraCast
		UnitAddAbility(caster, FourCC("A03Q"))
		local expire = CreateTimer()
		TimerStart(expire, 9.00, false, function()
			DestroyTimer(expire)
			if auraCast == cast then
				UnitRemoveAbility(caster, FourCC("A03Q"))
			end
		end)
	end)
end
do
	local function wave(fight)
		local boss = fight.def.unit
		local x, y = GetRectCenterX(gg_rct________________113), GetRectCenterY(gg_rct________________113)
		for _, addType in ipairs({"n010", "n00Z"}) do
			local add = fight:spawn(addType, x, y)
			IssuePointOrderById(add, 851990, GetUnitX(boss), GetUnitY(boss))
		end
	end

	Boss.define{
		id = "taro",
		lineHeight = 320.00,
		type = "n00N",
		level = 12,
		name = "|cFF5A8A10Taro'zulag|r",
		lines = {
			intro = "Another hunter? No. You are the prey.",
			death = "This... cannot be...",
			phases = {adds1 = "Ha! Let us play! Kill them!", adds2 = "Still standing? Attack!", adds3 = "Now the final fight! Destroy them!"},
		},
		home = "gg_rct_Rect_040",
		facing = 290.00,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		keepAddsOnDeath = true,
		phases = {
			-- The original 2900 was above the boss's 2515 max HP, so phase 1 never fired.
			{id = "adds1", atLife = 0.90, run = wave},
			{id = "adds2", atLife = 1750 / 2515, run = wave},
			{id = "adds3", atLife = 850 / 2515, run = wave},
		},
		onDeath = function()
			EnableTrigger(gg_trg_OpenGates)
		end,
	}
end
Amatista = {}

do
	local SPIDERS = {"n014", "n015", "n014", "n015"}
	local POLL = 0.10

	Boss.define{
		id = "amatista",
		lineHeight = 210.00,
		type = "n00E",
		level = 20,
		name = "|cFF4D4464Amatista|r",
		lines = {
			intro = "Welcome to my web, little flies.",
		},
		home = "gg_rct________________064",
		facing = 332.63,
		respawn = 240.00,
		arena = {rect = "gg_rct_AmatistaArea", portals = {{from = "gg_rct_AmatistaEnter", to = "gg_rct_AmatistaEntrase"}}},
		tempAbilities = {"A040"},
		tuning = {
			eggDelay = {10.00, 15.00},
			hatchDelay = {9.00, 13.00},
			spiderStep = 1.00,
			walkTimeout = 20.00,
			poisonEvery = 9.00,
			markChance = 10,
			markTime = 10.00,
		},
		onStart = function(fight)
			Amatista.start(fight)
		end,
		onDeath = function()
			SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_RED)
		end,
		onRespawn = function()
			SetUnitColor(gg_unit_ncp3_0437, PLAYER_COLOR_GREEN)
		end,
	}

	local function between(range)
		return GetRandomReal(range[1], range[2])
	end

	local function enemiesInArena()
		local found = {}
		local g = CreateGroup()
		GroupEnumUnitsInRect(g, gg_rct_AmatistaArea, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if UnitAlive(u) and IsUnitEnemy(u, Player(PLAYER_NEUTRAL_AGGRESSIVE)) then
				found[#found + 1] = u
			end
		end)
		DestroyGroup(g)
		return found
	end

	local function takeRandom(list)
		if #list == 0 then
			return nil
		end
		return table.remove(list, GetRandomInt(1, #list))
	end

	function Amatista.ensnare(fight)
		local boss = fight.def.unit
		UnitRemoveAbility(boss, FourCC("B01A"))
		fight.snareTargets = enemiesInArena()
		local target = takeRandom(fight.snareTargets)
		if target then
			IssueTargetOrder(boss, "ensnare", target)
		end
	end

	function Amatista.ensnareMore(fight)
		local boss = fight.def.unit
		local targets = fight.snareTargets or {}
		for _ = 2, 4 do
			local target = takeRandom(targets)
			if target == nil then
				return
			end
			local dummy = fight:dummy("h01T", GetUnitX(boss), GetUnitY(boss), 5.00)
			UnitAddAbility(dummy, FourCC("A03Z"))
			IssueTargetOrder(dummy, "ensnare", target)
		end
	end

	function Amatista.poison(fight)
		local targets = enemiesInArena()
		if #targets == 0 then
			return
		end
		local target = targets[GetRandomInt(1, #targets)]
		local dummy = fight:spawn("h01T", GetUnitX(target), GetUnitY(target))
		local x, y = GetUnitX(dummy), GetUnitY(dummy)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Items\\OrbVenom\\OrbVenomSpecialArt.mdl", x, y))
		local bottle = fight:effect(AddSpecialEffect("Abilities\\Spells\\Other\\AcidBomb\\BottleImpact.mdl", x, y))
		local slow = fight:effect(AddSpecialEffect("Abilities\\Spells\\Human\\slow\\slowtarget.mdl", x, y))
		UnitAddAbility(dummy, FourCC("A042"))
		IssueImmediateOrder(dummy, "immolation")
		fight:emit("poison")
		fight:after(5.00, function()
			RemoveUnit(dummy)
			fight:destroy(bottle)
			fight:destroy(slow)
		end)
	end

	-- Polls instead of one long wait so the cycle notices an egg the players killed.
	local function waitUnless(wait, seconds, stop)
		local left = seconds
		while left > 0.01 do
			if stop() then
				return true
			end
			local step = math.min(POLL, left)
			wait(step)
			left = left - step
		end
		return stop()
	end

	local function walkTo(fight, wait, rect)
		local boss = fight.def.unit
		local x, y = GetRectCenterX(rect), GetRectCenterY(rect)
		UnitAddAbility(boss, FourCC("A040"))
		IssueImmediateOrder(boss, "windwalk")
		local waited, sinceOrder = 0.00, 0.75
		while not RectContainsUnit(rect, boss) do
			if waited >= fight.def.tuning.walkTimeout then
				UnitRemoveAbility(boss, FourCC("A040"))
				UnitRemoveBuffs(boss, true, false)
				IssueImmediateOrder(boss, "stop")
				fight:emit("walk_timeout")
				return false
			end
			if sinceOrder >= 1.00 then
				IssuePointOrder(boss, "move", x, y)
				sinceOrder = 0.00
			end
			wait(POLL)
			waited, sinceOrder = waited + POLL, sinceOrder + POLL
		end
		return true
	end

	local function layEgg(fight, wait, rect)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		UnitRemoveAbility(boss, FourCC("A040"))
		UnitRemoveBuffs(boss, true, false)
		IssueImmediateOrder(boss, "holdposition")
		SetUnitAnimation(boss, "spell")
		wait(0.15)
		local egg = fight:spawn("e002", GetRectCenterX(rect), GetRectCenterY(rect))
		local x, y = GetUnitX(egg), GetUnitY(egg)
		local life = BossShares.of("amatista", "eggLife")
		BlzSetUnitMaxHP(egg, life)
		SetUnitState(egg, UNIT_STATE_LIFE, life)
		fight.egg, fight.eggKiller = egg, nil
		local web = fight:effect(AddSpecialEffect("Abilities\\Spells\\Undead\\Web\\WebTarget.mdl", x, y))
		fight:emit("egg")
		local hatch = between(tuning.hatchDelay)
		local function eggDead()
			return not UnitAlive(egg)
		end
		wait(0.15)
		fight.toCenter = true
		IssuePointOrder(boss, "move", GetRectCenterX(gg_rct_Amatista_center), GetRectCenterY(gg_rct_Amatista_center))
		if not waitUnless(wait, hatch - 0.15, eggDead) then
			for i = 1, #SPIDERS do
				if i > 1 and waitUnless(wait, tuning.spiderStep, eggDead) then
					break
				end
				DestroyEffect(AddSpecialEffect("Objects\\Spawnmodels\\Undead\\UndeadBlood\\UndeadBloodCryptFiend.mdl", x, y))
				fight:spawn(SPIDERS[i], x, y)
				fight:emit("spider:" .. SPIDERS[i])
			end
			if UnitAlive(egg) then
				KillUnit(egg)
			end
		end
		fight.egg = nil
		fight:destroy(web)
		fight:emit("egg_dead")
		if fight.eggKiller then
			IssueTargetOrder(boss, "attack", fight.eggKiller)
		end
	end

	local function eggCycle(fight)
		return function(wait)
			local rects = {gg_rct_Amatista_spawnEgg1, gg_rct_Amatista_spawnEgg2, gg_rct_Amatista_spawnEgg3, gg_rct_Amatista_spawnEgg4}
			while true do
				wait(between(fight.def.tuning.eggDelay))
				local rect = rects[GetRandomInt(1, #rects)]
				fight.toCenter = false
				fight:emit("run")
				if walkTo(fight, wait, rect) then
					layEgg(fight, wait, rect)
				end
			end
		end
	end

	function Amatista.start(fight)
		local boss = fight.def.unit
		IssuePointOrder(boss, "patrol", GetRectCenterX(gg_rct_AmatistaEntrase), GetRectCenterY(gg_rct_AmatistaEntrase))
		fight:every(fight.def.tuning.poisonEvery, function()
			Amatista.poison(fight)
		end)
		fight:every(POLL, function()
			if fight.toCenter and RectContainsUnit(gg_rct_Amatista_center, boss) then
				fight.toCenter = false
				fight:emit("center")
				Amatista.ensnare(fight)
			end
		end)
		fight:run(eggCycle(fight))
	end

	function Amatista.drain(boss)
		Heal.apply(boss, boss, BossShares.of("amatista", "markHeal"))
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl", boss, "chest"))
	end

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		local fight = Boss.get("amatista").fight
		if fight and u == fight.egg then
			fight.eggKiller = GetKillingUnit()
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(target)
		local def = Boss.get("amatista")
		local fight, boss = def.fight, GetAttacker()
		if fight == nil or boss ~= def.unit then
			return
		end
		if target == fight.mark then
			Amatista.drain(boss)
		elseif fight.mark == nil and GetRandomInt(1, 100) <= def.tuning.markChance then
			fight.mark = target
			local parasite = fight:effect(AddSpecialEffectTarget("Abilities\\Spells\\Other\\Parasite\\ParasiteTarget.mdl", target, "overhead"))
			fight:emit("mark")
			fight:after(def.tuning.markTime, function()
				fight.mark = nil
				fight:destroy(parasite)
			end)
		end
	end)

	Spells.register("A03Z", function(caster)
		local def = Boss.get("amatista")
		if caster == def.unit and def.fight then
			Amatista.ensnareMore(def.fight)
		end
	end)
end
Noaru = {}

do
	local SOLO_WAVES = {"n006", "n003", "n006", "n00W", "n00Y"}
	local GROUP_WAVES = {"n003", "n006", "n003", "n00Y", "n00W"}
	local POLL = 0.10

	Boss.define{
		id = "noaru",
		lineHeight = 345.00,
		type = "n008",
		level = 27,
		name = "|cffff9040Noaru|r",
		lines = {
			intro = "Listen... the song of your end.",
			phases = {ultimate = "Hear my final song!"},
		},
		home = "gg_rct_SovuhResp",
		facing = 293.32,
		respawn = 240.00,
		arena = {rect = "gg_rct_SovuhArea", portals = {
			{from = "gg_rct_SovuhEnter", to = "gg_rct_SovuhIn"},
			{from = "gg_rct_Sovuh1", to = "gg_rct________________097", pan = 0.20},
			{from = "gg_rct_SovuhLeave", to = "gg_rct_HeroSpawn1stVillage", always = true},
		}},
		tempAbilities = {"A02T"},
		carry = {"I013", "I007"},
		tuning = {
			tpEvery = 22.00,
			birdEvery = 35.00,
			waveStep = 5.00,
			banishWait = 1.00,
		},
		phases = {
			{id = "ultimate", atLife = 1000 / BossShares.OLD_MAX_HP.noaru, run = function(fight)
				Noaru.ultimate(fight)
			end},
		},
		onStart = function(fight)
			Noaru.start(fight)
		end,
		onDeath = function()
			SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_RED)
		end,
		onRespawn = function()
			SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_GREEN)
		end,
	}

	local function corners()
		return {gg_rct________________091, gg_rct________________092, gg_rct________________093, gg_rct________________094, gg_rct________________095}
	end

	local function center(r)
		return GetRectCenterX(r), GetRectCenterY(r)
	end

	local function blink(x, y)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl", x, y))
	end

	function Noaru.teleport(fight)
		if fight.ultimate then
			fight:emit("tp_skip")
			return
		end
		local boss = fight.def.unit
		local x, y = GetUnitX(boss), GetUnitY(boss)
		SetUnitPosition(boss, center(gg_rct________________110))
		blink(x, y)
		fight:emit("tp")
		fight:run(function(wait)
			wait(0.50)
			fight:spawn("n00X", x, y)
			fight:emit("sphere")
			wait(1.00)
			-- The ultimate already placed the boss in the center.
			if fight.ultimate then
				return
			end
			local cx, cy = center(corners()[GetRandomInt(1, 5)])
			SetUnitPosition(boss, cx, cy)
			blink(cx, cy)
			fight:emit("tp_land")
		end)
	end

	local function birdArrived(fight, bird)
		local boss = fight.def.unit
		fight.bird = nil
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Orc\\Purge\\PurgeBuffTarget.mdl", GetUnitX(bird), GetUnitY(bird)))
		RemoveUnit(bird)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Avatar\\AvatarCaster.mdl", boss, "chest"))
		Heal.apply(boss, boss, BossShares.of("noaru", "birdHeal"))
		local x, y = center(gg_rct________________096)
		if GetRandomInt(1, 2) == 1 then
			DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Demon\\DemonBoltImpact\\DemonBoltImpact.mdl", fight:spawn("n00W", x, y), "chest"))
		else
			DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIlb\\AIlbSpecialArt.mdl", fight:spawn("n00Y", x, y), "chest"))
		end
		fight:emit("bird_end")
	end

	local function birdKilled(fight)
		local boss = fight.def.unit
		fight.bird = nil
		SetUnitState(boss, UNIT_STATE_LIFE, math.max(0.00, GetWidgetLife(boss) - BossShares.of("noaru", "birdKill")))
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl", boss, "chest"))
		fight:emit("bird_killed")
		Boss.check("noaru")
	end

	local function flyRoute(fight, bird)
		return function(wait)
			local route = corners()
			route[#route + 1] = gg_rct________________096
			for i = 1, #route do
				IssuePointOrderById(bird, ORDER_move, center(route[i]))
				while not RectContainsUnit(route[i], bird) do
					wait(POLL)
					if fight.bird ~= bird then
						return
					end
				end
			end
			birdArrived(fight, bird)
		end
	end

	function Noaru.bird(fight)
		if fight.bird then
			return nil
		end
		local r = gg_rct________________096
		local bird = fight:spawn("n00L", GetRandomReal(GetRectMinX(r), GetRectMaxX(r)), GetRandomReal(GetRectMinY(r), GetRectMaxY(r)))
		local life = BossShares.of("noaru", "birdLife")
		BlzSetUnitMaxHP(bird, life)
		SetUnitState(bird, UNIT_STATE_LIFE, life)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl", bird, "origin"))
		fight.bird = bird
		fight:emit("bird")
		fight:run(flyRoute(fight, bird))
		return bird
	end

	local function waves(fight)
		return function(wait)
			local boss = fight.def.unit
			local waited = 0.00
			while GetUnitAbilityLevel(boss, FourCC("BHbn")) == 0 and waited < fight.def.tuning.banishWait do
				wait(0.05)
				waited = waited + 0.05
			end
			fight:emit(GetUnitAbilityLevel(boss, FourCC("BHbn")) > 0 and "banish" or "banish_missed")
			SetUnitInvulnerable(boss, true)
			UnitAddAbility(boss, FourCC("A02T"))
			IssueImmediateOrder(boss, "starfall")
			local adds = udg_PlayerNumber == 1 and SOLO_WAVES or GROUP_WAVES
			local spots = corners()
			for i = 1, #adds do
				if i > 1 then
					wait(fight.def.tuning.waveStep)
				end
				local x, y = center(spots[i])
				fight.waveAdds[fight:spawn(adds[i], x, y)] = true
				fight:emit("wave:" .. adds[i])
			end
		end
	end

	-- Banish cannot target an invulnerable unit, so the boss turns invulnerable only after it lands.
	function Noaru.ultimate(fight)
		local boss = fight.def.unit
		local x, y = center(gg_rct________________096)
		fight.ultimate = true
		SetUnitPosition(boss, x, y)
		SetUnitFacing(boss, bj_UNIT_FACING)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl", x, y))
		local dummy = fight:dummy("h01T", x, y, 3.00)
		UnitAddAbility(dummy, FourCC("AHbn"))
		IssueTargetOrderById(dummy, ORDER_banish, boss)
		fight:run(waves(fight))
	end

	local function waveAddDied(fight)
		fight.waveDead = fight.waveDead + 1
		if fight.waveDead < #SOLO_WAVES then
			return
		end
		local boss = fight.def.unit
		fight.ultimate = false
		UnitRemoveBuffs(boss, true, true)
		SetUnitInvulnerable(boss, false)
		IssueImmediateOrder(boss, "stop")
		UnitRemoveAbility(boss, FourCC("A02T"))
		fight:emit("ultimate_end")
	end

	function Noaru.start(fight)
		local tuning = fight.def.tuning
		fight.waveAdds, fight.waveDead = {}, 0
		IssuePointOrderById(fight.def.unit, ORDER_patrol, center(gg_rct________________097))
		fight:every(tuning.tpEvery, function()
			Noaru.teleport(fight)
		end)
		fight:every(tuning.birdEvery, function()
			Noaru.bird(fight)
		end)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		if GetUnitTypeId(u) == FourCC("n00X") then
			DestroyEffect(AddSpecialEffect("Units\\NightElf\\Wisp\\WispExplode.mdl", GetUnitX(u), GetUnitY(u)))
		end
		local fight = Boss.get("noaru").fight
		if fight == nil then
			return
		end
		if u == fight.bird then
			birdKilled(fight)
		elseif fight.waveAdds[u] then
			fight.waveAdds[u] = nil
			waveAddDied(fight)
		end
	end)
end
-- Trigger: EnterOvo
function Trig_EnterOvoConditions()
	return Boss.get("noaru").state == Boss.DEAD
end

function Trig_EnterOvoActions()
	SetUnitPositionLoc(GetEnteringUnit(), GetRectCenter(gg_rct________________114))
	PanCameraToTimedLocForPlayer(GetOwningPlayer(GetEnteringUnit()), GetUnitLoc(GetEnteringUnit()), 0.20)
end

function InitTrig_EnterOvo()
	gg_trg_EnterOvo = CreateTrigger()
	DisableTrigger(gg_trg_EnterOvo)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_EnterOvo, gg_rct_Sovuh2)
	TriggerAddCondition(gg_trg_EnterOvo, Condition(Trig_EnterOvoConditions))
	TriggerAddAction(gg_trg_EnterOvo, Trig_EnterOvoActions)
end

-- Trigger: ovo7run1
--
-- earth
function Trig_ovo7run1Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run1Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[1] = 1
		udg_Rune7owner[1] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________046), "Objects\\Spawnmodels\\NightElf\\EntBirthTarget\\EntBirthTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run1()
	gg_trg_ovo7run1 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run1, gg_rct________________046)
	TriggerAddCondition(gg_trg_ovo7run1, Condition(Trig_ovo7run1Conditions))
	TriggerAddAction(gg_trg_ovo7run1, Trig_ovo7run1Actions)
end

-- Trigger: ovo7run2
--
-- arcane
function Trig_ovo7run2Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run2Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[2] = 1
		udg_Rune7owner[2] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________047), "Abilities\\Spells\\Human\\Invisibility\\InvisibilityTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run2()
	gg_trg_ovo7run2 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run2, gg_rct________________047)
	TriggerAddCondition(gg_trg_ovo7run2, Condition(Trig_ovo7run2Conditions))
	TriggerAddAction(gg_trg_ovo7run2, Trig_ovo7run2Actions)
end

-- Trigger: ovo7run3
--
-- fire
function Trig_ovo7run3Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run3Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[3] = 1
		udg_Rune7owner[3] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________048), "Abilities\\Spells\\Other\\Doom\\DoomDeath.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run3()
	gg_trg_ovo7run3 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run3, gg_rct________________048)
	TriggerAddCondition(gg_trg_ovo7run3, Condition(Trig_ovo7run3Conditions))
	TriggerAddAction(gg_trg_ovo7run3, Trig_ovo7run3Actions)
end

-- Trigger: ovo7run4
--
-- life
function Trig_ovo7run4Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run4Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[4] = 1
		udg_Rune7owner[4] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________049), "Abilities\\Spells\\Human\\ManaFlare\\ManaFlareBoltImpact.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run4()
	gg_trg_ovo7run4 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run4, gg_rct________________049)
	TriggerAddCondition(gg_trg_ovo7run4, Condition(Trig_ovo7run4Conditions))
	TriggerAddAction(gg_trg_ovo7run4, Trig_ovo7run4Actions)
end

-- Trigger: ovo7run5
--
-- dark
function Trig_ovo7run5Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run5Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[5] = 1
		udg_Rune7owner[5] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________050), "Abilities\\Spells\\Other\\HowlOfTerror\\HowlCaster.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run5()
	gg_trg_ovo7run5 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run5, gg_rct________________050)
	TriggerAddCondition(gg_trg_ovo7run5, Condition(Trig_ovo7run5Conditions))
	TriggerAddAction(gg_trg_ovo7run5, Trig_ovo7run5Actions)
end

-- Trigger: ovo7run6
--
-- water
function Trig_ovo7run6Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run6Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[6] = 1
		udg_Rune7owner[6] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________051), "Objects\\Spawnmodels\\Naga\\NagaDeath\\NagaDeath.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run6()
	gg_trg_ovo7run6 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run6, gg_rct________________051)
	TriggerAddCondition(gg_trg_ovo7run6, Condition(Trig_ovo7run6Conditions))
	TriggerAddAction(gg_trg_ovo7run6, Trig_ovo7run6Actions)
end

-- Trigger: ovo7run7
--
-- wind
function Trig_ovo7run7Conditions()
	return IsUnitType(GetTriggerUnit(), UNIT_TYPE_HERO) == true
end

function Trig_ovo7run7Actions()
	if udg_Sovuh7runCount <= 3 then
		udg_Sovuh7runCount = udg_Sovuh7runCount + 1
		udg_Sovuh7run[7] = 1
		udg_Rune7owner[7] = GetTriggerUnit()
		AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________052), "Abilities\\Spells\\Other\\Monsoon\\MonsoonBoltTarget.mdl")
		DestroyEffect(bj_lastCreatedEffect)
		DisableTrigger(GetTriggeringTrigger())
	else
		ConditionalTriggerExecute(gg_trg_ovo7runSkills)
	end
end

function InitTrig_ovo7run7()
	gg_trg_ovo7run7 = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_ovo7run7, gg_rct________________052)
	TriggerAddCondition(gg_trg_ovo7run7, Condition(Trig_ovo7run7Conditions))
	TriggerAddAction(gg_trg_ovo7run7, Trig_ovo7run7Actions)
end

-- Trigger: ovo7runSkills
function Trig_ovo7runSkillsActions()
	DisableTrigger(gg_trg_ovo7run1)
	DisableTrigger(gg_trg_ovo7run2)
	DisableTrigger(gg_trg_ovo7run3)
	DisableTrigger(gg_trg_ovo7run4)
	DisableTrigger(gg_trg_ovo7run5)
	DisableTrigger(gg_trg_ovo7run6)
	DisableTrigger(gg_trg_ovo7run7)
	AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________053), "Abilities\\Spells\\Human\\MarkOfChaos\\MarkOfChaosTarget.mdl")
	TriggerSleepAction(0.10)
	SetUnitPositionLoc(gg_unit_n00I_0434, GetRectCenter(gg_rct________________053))
end

function InitTrig_ovo7runSkills()
	gg_trg_ovo7runSkills = CreateTrigger()
	TriggerAddAction(gg_trg_ovo7runSkills, Trig_ovo7runSkillsActions)
end

-- Trigger: OvoSkills
function Trig_OvoSkillsActions()
end

function InitTrig_OvoSkills()
	gg_trg_OvoSkills = CreateTrigger()
	TriggerAddAction(gg_trg_OvoSkills, Trig_OvoSkillsActions)
end
Cospar = {}

do
	local MINE = "Units\\Creeps\\GoblinLandMine\\GoblinLandMine.mdl"
	local FUSE = "Abilities\\Spells\\Other\\BreathOfFire\\BreathOfFireDamage.mdl"
	local DUST = "Objects\\Spawnmodels\\Undead\\ImpaleTargetDust\\ImpaleTargetDust.mdl"
	local BLAST = "Objects\\Spawnmodels\\Other\\NeutralBuildingExplosion\\NeutralBuildingExplosion.mdl"
	local SMOKE = "Objects\\Spawnmodels\\Other\\ToonBoom\\ToonBoom.mdl"
	local DAZE = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local EXPOSED = "Abilities\\Spells\\Undead\\UnholyFrenzy\\UnholyFrenzyTarget.mdl"
	local DROP_IN = "Abilities\\Spells\\Orc\\MirrorImage\\MirrorImageCaster.mdl"
	local WAVE = "Abilities\\Spells\\Orc\\Shockwave\\ShockwaveMissile.mdl"
	local SHOOTER = "nass"
	local AIM_BEAM = "AFOD"
	local TICK = 0.10
	local WAVE_STEP = 0.05
	local FLASH = 2.00
	local SPREAD_MIN, SPREAD_MAX = 300.00, 700.00
	local RIDGE_ANGLE = 60.00

	local def = Boss.define{
		id = "cospar",
		lineHeight = 340.00,
		type = "n000",
		level = 35,
		name = "|cff573d13Cospar|r",
		lines = {
			intro = "Your gold or your life, stranger.",
			phases = {ambush1 = "To me, boys!", ambush2 = "Lads, put them down!"},
			shockwave = "Out of my way!",
		},
		home = "gg_rct_CosparHome",
		facing = 196.71,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			chargeFirst = 8.00,
			chargeEvery = 22.00,
			chargeFuse = 7.00,
			chargeRadius = 300.00,
			chargeShare = 0.45,
			defuseRadius = 120.00,
			defuseTime = 1.50,
			dazeTime = 3.00,
			exposeTaken = 1.25,
			exposeTime = 6.00,
			chargeEveryLate = 14.00,
			chargeFuseLate = 5.00,
			ambushDistance = 800.00,
			aimEvery = 9.00,
			aimTime = 4.00,
			aimShare = 0.40,
			flinchShare = 0.25,
			waveFirst = 14.00,
			waveEvery = 13.00,
			waveWarn = 2.00,
			waveLength = 800.00,
			waveWidth = 125.00,
			waveSpeed = 1050.00,
			waveShare = 0.30,
			waveGap = 1.50,
		},
		phases = {
			{id = "ambush1", atLife = 0.60, run = function(fight)
				Cospar.ambush(fight)
			end},
			{id = "ambush2", atLife = 0.30, run = function(fight)
				fight.late = true
				Cospar.ambush(fight)
			end},
		},
		onStart = function(fight)
			Cospar.start(fight)
		end,
	}

	local function removeFrom(list, item)
		for i = #list, 1, -1 do
			if list[i] == item then
				table.remove(list, i)
				return
			end
		end
	end

	-- Tests replace this to place charges on purpose.
	function Cospar.spots(fight, count)
		local boss = fight.def.unit
		local bx, by = GetUnitX(boss), GetUnitY(boss)
		local spots = {}
		local first = Boss.pickHeroes(fight, {avoidTarget = true, strict = true})[1]
		if first then
			spots[1] = {x = GetUnitX(first), y = GetUnitY(first)}
		end
		while #spots < count do
			local x, y = BossGeo.polar(bx, by, GetRandomReal(SPREAD_MIN, SPREAD_MAX), GetRandomReal(0.00, 360.00))
			spots[#spots + 1] = {x = x, y = y}
		end
		return spots
	end

	function Cospar.chargeCount(heroes)
		return 2 + heroes // 3
	end

	local function placeCharge(fight, x, y)
		local tuning = fight.def.tuning
		local fuse = fight.late and tuning.chargeFuseLate or tuning.chargeFuse
		DestroyEffect(AddSpecialEffect(DUST, x, y))
		local c = {x = x, y = y, standing = 0.00, blowsAt = Boss.now() + fuse}
		c.mine = fight:effect(AddSpecialEffect(MINE, x, y))
		c.spark = fight:effect(AddSpecialEffect(FUSE, x, y))
		c.circle = BossFx.circle(fight, x, y, tuning.chargeRadius, nil, "red")
		fight.charges[#fight.charges + 1] = c
		fight:emit("charge", {charge = c, x = x, y = y})
	end

	function Cospar.volley(fight)
		local boss = fight.def.unit
		local n = #Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		if n == 0 then
			return
		end
		SetUnitAnimation(boss, "spell")
		local spots = Cospar.spots(fight, Cospar.chargeCount(n))
		for i = 1, #spots do
			placeCharge(fight, spots[i].x, spots[i].y)
		end
	end

	local function clearCharge(fight, c)
		removeFrom(fight.charges, c)
		fight:destroy(c.mine)
		fight:destroy(c.spark)
		c.circle:remove()
		if c.flash then
			c.flash:remove()
		end
	end

	local function daze(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		SetUnitState(boss, UNIT_STATE_LIFE, math.max(1.00, GetWidgetLife(boss) - BossShares.of("cospar", "chargeBoss")))
		fight:pause(boss, tuning.dazeTime)
		local stun = fight:effect(AddSpecialEffectTarget(DAZE, boss, "overhead"))
		fight:after(tuning.dazeTime, function()
			fight:destroy(stun)
		end)
		-- One Exposed at a time: a second blast refreshes it instead of stacking.
		if fight.exposed then
			fight.exposed:remove()
			fight:destroy(fight.exposedArt)
		end
		fight.exposed = fight:modifier{unit = boss, taken = tuning.exposeTaken, seconds = tuning.exposeTime}
		local glow = fight:effect(AddSpecialEffectTarget(EXPOSED, boss, "chest"))
		fight.exposedArt = glow
		fight:after(tuning.exposeTime, function()
			fight:destroy(glow)
		end)
		fight:emit("cospar_dazed")
		Boss.check("cospar")
	end

	local function blast(fight, c)
		local tuning = fight.def.tuning
		local boss = fight.def.unit
		DestroyEffect(AddSpecialEffect(BLAST, c.x, c.y))
		local hit = Boss.hit(fight, Boss.heroesIn(c.x, c.y, tuning.chargeRadius), tuning.chargeShare, "charge")
		fight:emit("charge_blast", {charge = c, count = #hit})
		if UnitAlive(boss) and BossGeo.dist(GetUnitX(boss), GetUnitY(boss), c.x, c.y) <= tuning.chargeRadius then
			daze(fight)
		end
	end

	local function tickCharges(fight)
		local tuning = fight.def.tuning
		local now = Boss.now()
		local list = {table.unpack(fight.charges)}
		for i = 1, #list do
			local c = list[i]
			if tuning.defuseRadius > 0 and #Boss.heroesIn(c.x, c.y, tuning.defuseRadius) > 0 then
				c.standing = c.standing + TICK
			end
			if c.standing >= tuning.defuseTime - 0.001 then
				clearCharge(fight, c)
				DestroyEffect(AddSpecialEffect(SMOKE, c.x, c.y))
				fight:emit("charge_defused", {charge = c})
			elseif now >= c.blowsAt - 0.001 then
				clearCharge(fight, c)
				blast(fight, c)
			elseif c.flash == nil and now >= c.blowsAt - FLASH then
				c.flash = BossFx.circle(fight, c.x, c.y, tuning.chargeRadius - 40.00, nil, "flash")
			end
		end
	end

	local function endAim(fight, a)
		fight.aims[a.shooter] = nil
		fight:cancel(a.timer)
		a.beam:remove()
	end

	local function aim(fight, shooter)
		if not UnitAlive(shooter) or fight.aims[shooter] then
			return
		end
		local target = Boss.pickHeroes(fight, {avoidTarget = true})[1]
		if target == nil then
			return
		end
		local aimTime = fight.def.tuning.aimTime
		fight.aimSeq = fight.aimSeq + 1
		local a = {id = fight.aimSeq, shooter = shooter, target = target, taken = 0.00}
		a.beam = fight:lightning(AIM_BEAM, shooter, target)
		fight.aims[shooter] = a
		fight:emit("aim", {aim = a.id, shooter = shooter, target = target})
		a.timer = fight:after(aimTime, function()
			if fight.aims[shooter] ~= a then
				return
			end
			endAim(fight, a)
			if UnitAlive(shooter) and UnitAlive(target) then
				Boss.hit(fight, {target}, fight.def.tuning.aimShare, nil, shooter)
				fight:emit("aim_hit", {aim = a.id, shooter = shooter, target = target})
			end
		end)
	end

	function Cospar.ambush(fight)
		local tuning = fight.def.tuning
		local life = BossShares.of("cospar", "assassinLife")
		for _, side in ipairs({RIDGE_ANGLE, -RIDGE_ANGLE}) do
			local angle = def.facing + side
			local x, y = BossGeo.polar(def.homeX, def.homeY, tuning.ambushDistance, angle)
			DestroyEffect(AddSpecialEffect(DROP_IN, x, y))
			local u = fight:spawn(SHOOTER, x, y, angle + 180.00)
			BlzSetUnitMaxHP(u, life)
			SetUnitState(u, UNIT_STATE_LIFE, life)
			SetUnitMoveSpeed(u, 0.00)
			IssueImmediateOrder(u, "holdposition")
			fight.shooters[#fight.shooters + 1] = u
			fight:every(tuning.aimEvery, function()
				aim(fight, u)
			end)
		end
		fight:emit("ambush")
	end

	function Cospar.inBand(px, py, ax, ay, bx, by, width)
		local dx, dy = bx - ax, by - ay
		local length = math.sqrt(dx * dx + dy * dy)
		if length <= 0 then
			return false
		end
		local along = ((px - ax) * dx + (py - ay) * dy) / length
		local side = math.abs((px - ax) * dy - (py - ay) * dx) / length
		return along >= 0 and along <= length and side <= width
	end

	-- A wave never runs while a volley is thrown: its precast and travel keep waveGap clear of every throw.
	function Cospar.waveDelay(now, lastVolley, nextVolley, tuning)
		local busy = tuning.waveWarn + tuning.waveLength / tuning.waveSpeed
		if nextVolley and nextVolley - now < busy + tuning.waveGap then
			return nextVolley + tuning.waveGap - now
		end
		if lastVolley and now - lastVolley < tuning.waveGap then
			return lastVolley + tuning.waveGap - now
		end
		return 0.00
	end

	local function sweep(fight, ax, ay, angle, from, to, hit)
		local tuning = fight.def.tuning
		local fx, fy = BossGeo.polar(ax, ay, from, angle)
		local tx, ty = BossGeo.polar(ax, ay, to, angle)
		local fresh = {}
		local found = Boss.heroesIn((fx + tx) / 2, (fy + ty) / 2, (to - from) / 2 + tuning.waveWidth)
		for i = 1, #found do
			local h = found[i]
			if not hit[h] and Cospar.inBand(GetUnitX(h), GetUnitY(h), fx, fy, tx, ty, tuning.waveWidth) then
				hit[h] = true
				fresh[#fresh + 1] = h
			end
		end
		return Boss.hit(fight, fresh, tuning.waveShare, "shockwave")
	end

	-- The line is locked when the telegraph appears, so a hero who steps off it during the precast is safe.
	local function shockwave(fight, wait)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local target = Boss.pickHeroes(fight, {avoidTarget = true, range = tuning.waveLength})[1]
		if target == nil then
			return
		end
		fight.wave = true
		local ax, ay = GetUnitX(boss), GetUnitY(boss)
		local angle = BossGeo.angleTo(ax, ay, GetUnitX(target), GetUnitY(target))
		local bx, by = BossGeo.polar(ax, ay, tuning.waveLength, angle)
		IssueImmediateOrder(boss, "stop")
		BlzSetUnitFacingEx(boss, angle)
		local hold = fight:pause(boss)
		fight:say("shockwave")
		fight:castBar("Shockwave", tuning.waveWarn)
		fight:emit("shockwave", {target = target, x1 = ax, y1 = ay, x2 = bx, y2 = by})
		wait(tuning.waveWarn)
		hold:remove()
		SetUnitAnimation(boss, "spell")
		fight:emit("shockwave_fire")
		local missile = fight:effect(AddSpecialEffect(WAVE, ax, ay))
		BlzSetSpecialEffectYaw(missile, math.rad(angle))
		local travel = tuning.waveLength / tuning.waveSpeed
		local hit, count, done, reach = {}, 0, 0.00, 0.00
		repeat
			wait(WAVE_STEP)
			done = math.min(travel, done + WAVE_STEP)
			local was = reach
			reach = tuning.waveLength * done / travel
			local mx, my = BossGeo.polar(ax, ay, reach, angle)
			BlzSetSpecialEffectPosition(missile, mx, my, BossFx.groundZ(mx, my))
			count = count + #sweep(fight, ax, ay, angle, was, reach, hit)
		until done >= travel - 0.001
		fight:destroy(missile)
		fight.wave = false
		fight:emit("shockwave_end", {count = count})
	end

	function Cospar.start(fight)
		local tuning = fight.def.tuning
		fight.charges, fight.aims, fight.shooters, fight.aimSeq = {}, {}, {}, 0
		fight.nextVolley = Boss.now() + tuning.chargeFirst
		fight:every(TICK, function()
			tickCharges(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.chargeFirst)
			while true do
				while fight.wave do
					wait(TICK)
				end
				Cospar.volley(fight)
				local t = fight.def.tuning
				local every = fight.late and t.chargeEveryLate or t.chargeEvery
				fight.lastVolley, fight.nextVolley = Boss.now(), Boss.now() + every
				wait(every)
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.waveFirst)
			while true do
				while true do
					local delay = Cospar.waveDelay(Boss.now(), fight.lastVolley, fight.nextVolley, fight.def.tuning)
					if delay <= 0 and not BossFx.paused(fight.def.unit) then
						break
					end
					wait(math.max(delay, TICK))
				end
				local started = Boss.now()
				shockwave(fight, wait)
				wait(math.max(TICK, fight.def.tuning.waveEvery - (Boss.now() - started)))
			end
		end)
	end

	Damage.onAfter(function(event)
		local fight = def.fight
		local a = fight and fight.aims[event.target]
		if a == nil then
			return
		end
		a.taken = a.taken + event.amount
		if a.taken >= fight.def.tuning.flinchShare * BlzGetUnitMaxHP(a.shooter) then
			endAim(fight, a)
			fight:emit("aim_broken", {aim = a.id, shooter = a.shooter})
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		local fight = def.fight
		local a = fight and fight.aims[u]
		if a then
			endAim(fight, a)
		end
	end)
end
Askara = {}

do
	local SILENCE = FourCC("ANsi")
	local SILENCE_BUFF = FourCC("BNsi")
	local SILENCE_SCRUB = 500.00
	local CHAIN = "SPLK"
	local LINK_ART = "Abilities\\Spells\\Undead\\Possession\\PossessionTarget.mdl"
	local ANCHOR_ART = "Units\\Undead\\Shade\\Shade.mdl"
	local CAST_ART = "Abilities\\Spells\\Undead\\DarkRitual\\DarkRitualTarget.mdl"
	local SNAP_ART = "Abilities\\Spells\\Undead\\FrostArmor\\FrostArmorDamage.mdl"
	local TORMENT_ART = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local WAIL_ART = "Abilities\\Spells\\Other\\HowlOfTerror\\HowlCaster.mdl"
	local WARN_ART = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local MIRROR_ART = "Abilities\\Spells\\Items\\SpellShieldAmulet\\SpellShieldCaster.mdl"
	local TICK = 0.10
	local ANCHOR_DISTANCE = 300.00
	local tinted = {}

	local def = Boss.define{
		id = "askara",
		lineHeight = 250.00,
		type = "ndqp",
		level = 37,
		name = "|cFF5A788CAskara|r",
		lines = {
			intro = "Your suffering will be exquisite.",
			phases = {mirror = "Strike me, and taste your own pain.", torment = "Now you will know true torment!"},
		},
		home = "gg_rct_AskaraHome",
		facing = 1.09,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			linkFirst = 12.00,
			linkEvery = 30.00,
			linkTime = 8.00,
			linkBreak = 650.00,
			snapShare = 0.10,
			tormentShare = 0.45,
			linkEveryLate = 18.00,
			linkBreakLate = 550.00,
			wailFirst = 6.00,
			wailEvery = 20.00,
			wailCast = 2.00,
			wailRadius = 500.00,
			wailShare = 0.20,
			silenceFor = 3.00,
			mirrorEvery = 25.00,
			mirrorWarn = 1.50,
			mirrorTime = 5.00,
			mirrorReflect = 0.50,
			mirrorCap = 0.12,
			mirrorHeroCap = 0.30,
		},
		phases = {
			{id = "mirror", atLife = 0.50, run = function(fight)
				fight:every(fight.def.tuning.mirrorEvery, function()
					Askara.mirror(fight)
				end)
			end},
			{id = "torment", atLife = 0.20, run = function(fight)
				fight.late = true
			end},
		},
		onStart = function(fight)
			Askara.start(fight)
		end,
	}

	local function removeFrom(list, item)
		for i = #list, 1, -1 do
			if list[i] == item then
				table.remove(list, i)
				return
			end
		end
	end

	local function tint(boss, on)
		if on and not tinted[boss] then
			tinted[boss] = {
				BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_RED),
				BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_GREEN),
				BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_BLUE),
				BlzGetUnitIntegerField(boss, UNIT_IF_TINTING_COLOR_ALPHA),
			}
			SetUnitVertexColor(boss, 255, 80, 80, 255)
		elseif not on and tinted[boss] then
			local c = tinted[boss]
			tinted[boss] = nil
			-- A tint field the engine does not fill would read 0 and make her invisible.
			if c[4] <= 0 or c[1] + c[2] + c[3] == 0 then
				c = {255, 255, 255, 255}
			end
			SetUnitVertexColor(boss, c[1], c[2], c[3], c[4])
		end
	end

	function Askara.tinted(boss)
		return tinted[boss] ~= nil
	end

	-- Runtime duration/area fields of a stock Silence are ignored, so the buff is trimmed by script: hit heroes only, for silenceFor.
	local function silence(fight, heroes)
		if #heroes == 0 then
			return
		end
		local seconds = fight.def.tuning.silenceFor
		local hit, points = {}, {}
		for i = 1, #heroes do
			local h = heroes[i]
			local x, y = GetUnitX(h), GetUnitY(h)
			hit[h] = true
			points[i] = {x = x, y = y}
			local dummy = fight:dummy("h01T", x, y, 2.00)
			UnitAddAbility(dummy, SILENCE)
			BlzSetUnitAbilityManaCost(dummy, SILENCE, 0, 0)
			BlzSetUnitAbilityCooldown(dummy, SILENCE, 0, 0.00)
			IssuePointOrder(dummy, "silence", x, y)
		end
		-- Not fight-owned, so a reset never leaves a hero silenced longer.
		local t = CreateTimer()
		TimerStart(t, 0.20, false, function()
			local g = CreateGroup()
			for i = 1, #points do
				GroupEnumUnitsInRange(g, points[i].x, points[i].y, SILENCE_SCRUB, nil)
				ForGroup(g, function()
					local u = GetEnumUnit()
					if not hit[u] then
						UnitRemoveAbility(u, SILENCE_BUFF)
					end
				end)
				GroupClear(g)
			end
			DestroyGroup(g)
			TimerStart(t, math.max(seconds - 0.20, 0.00), false, function()
				for i = 1, #heroes do
					UnitRemoveAbility(heroes[i], SILENCE_BUFF)
				end
				DestroyTimer(t)
			end)
		end)
	end

	local function linkedHeroes(l)
		if l.anchor then
			return {l.a}
		end
		return {l.a, l.b}
	end

	local function newLink(fight, a, b, anchor)
		local l = {a = a, b = b, anchor = anchor, endsAt = Boss.now() + fight.def.tuning.linkTime}
		l.beam = fight:lightning(CHAIN, a, b)
		l.arts = {fight:effect(AddSpecialEffectTarget(LINK_ART, a, "overhead"))}
		if anchor then
			l.arts[2] = fight:effect(AddSpecialEffect(ANCHOR_ART, b.x, b.y))
		else
			l.arts[2] = fight:effect(AddSpecialEffectTarget(LINK_ART, b, "overhead"))
		end
		fight.links[#fight.links + 1] = l
		return l
	end

	local function endLink(fight, l)
		removeFrom(fight.links, l)
		l.beam:remove()
		for i = 1, #l.arts do
			fight:destroy(l.arts[i])
		end
	end

	function Askara.link(fight)
		local boss = fight.def.unit
		local heroes = Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		if #heroes == 0 then
			return
		end
		SetUnitAnimation(boss, "spell")
		DestroyEffect(AddSpecialEffectTarget(CAST_ART, boss, "origin"))
		-- A lone hero is chained to a Shade anchor it has to run away from.
		if #heroes == 1 then
			local h = heroes[1]
			local x, y = BossGeo.polar(GetUnitX(h), GetUnitY(h), ANCHOR_DISTANCE, GetRandomReal(0.00, 360.00))
			newLink(fight, h, BossFx.point(x, y), true)
			fight:emit("link", {a = h, x = x, y = y, anchor = true, target = fight.target})
			return
		end
		local linked = BossGeo.pickPairs(heroes, fight.target, GetRandomInt)
		for i = 1, #linked do
			newLink(fight, linked[i][1], linked[i][2], false)
			fight:emit("link", {a = linked[i][1], b = linked[i][2], target = fight.target})
		end
	end

	local function tickLinks(fight)
		local tuning = fight.def.tuning
		local boss = fight.def.unit
		local breakAt = fight.late and tuning.linkBreakLate or tuning.linkBreak
		local now = Boss.now()
		local list = {table.unpack(fight.links)}
		for i = 1, #list do
			local l = list[i]
			local heroes = linkedHeroes(l)
			local ax, ay = GetUnitX(l.a), GetUnitY(l.a)
			local bx, by
			if l.anchor then
				bx, by = l.b.x, l.b.y
			else
				bx, by = GetUnitX(l.b), GetUnitY(l.b)
			end
			if not UnitAlive(l.a) or (not l.anchor and not UnitAlive(l.b)) then
				endLink(fight, l)
			elseif BossGeo.dist(ax, ay, bx, by) > breakAt then
				endLink(fight, l)
				DestroyEffect(AddSpecialEffect(SNAP_ART, ax, ay))
				DestroyEffect(AddSpecialEffect(SNAP_ART, bx, by))
				Boss.hit(fight, heroes, tuning.snapShare)
				fight:emit("link_snap", {heroes = heroes})
			elseif now >= l.endsAt - 0.001 then
				endLink(fight, l)
				for j = 1, #heroes do
					DestroyEffect(AddSpecialEffectTarget(TORMENT_ART, heroes[j], "chest"))
				end
				Boss.hit(fight, heroes, tuning.tormentShare)
				local healed = Heal.apply(boss, boss, BossShares.of("askara", "tormentHeal") * #heroes)
				fight:emit("torment", {heroes = heroes, healed = healed})
			end
		end
	end

	-- A wail that would land within 1 s of a Torment is skipped, so the two never hit together.
	local function tormentNear(fight, at)
		for i = 1, #fight.links do
			if math.abs(fight.links[i].endsAt - at) < 1.00 then
				return true
			end
		end
		return false
	end

	function Askara.wail(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		if tormentNear(fight, Boss.now() + tuning.wailCast) then
			fight:emit("wail_skipped")
			return
		end
		local x, y = GetUnitX(boss), GetUnitY(boss)
		IssueImmediateOrder(boss, "holdposition")
		SetUnitAnimation(boss, "spell")
		BossFx.circle(fight, x, y, tuning.wailRadius, tuning.wailCast, "red")
		fight:castBar("Wail of Suffering", tuning.wailCast)
		fight:emit("wail")
		fight:after(tuning.wailCast, function()
			DestroyEffect(AddSpecialEffect(WAIL_ART, x, y))
			silence(fight, Boss.hit(fight, Boss.heroesIn(x, y, tuning.wailRadius), tuning.wailShare, "wail"))
			IssueImmediateOrder(boss, "stop")
			local target = fight.target
			if target and UnitAlive(target) then
				IssueTargetOrder(boss, "attack", target)
			end
		end)
	end

	function Askara.mirror(fight)
		if fight.mirrorBusy then
			return
		end
		fight.mirrorBusy = true
		fight:run(function(wait)
			local boss = fight.def.unit
			tint(boss, true)
			local warn = fight:effect(AddSpecialEffectTarget(WARN_ART, boss, "chest"))
			fight:castBar("Mirror of Pain", fight.def.tuning.mirrorWarn)
			fight:emit("mirror_warn")
			wait(fight.def.tuning.mirrorWarn)
			fight.mirror = {taken = {}}
			local shield = fight:effect(AddSpecialEffectTarget(MIRROR_ART, boss, "origin"))
			fight:emit("mirror")
			wait(fight.def.tuning.mirrorTime)
			fight.mirror = nil
			fight:destroy(warn)
			fight:destroy(shield)
			tint(boss, false)
			fight.mirrorBusy = false
			fight:emit("mirror_end")
		end)
	end

	function Askara.start(fight)
		local boss = fight.def.unit
		fight.links = {}
		fight:onEnd(function()
			tint(boss, false)
		end)
		fight:every(TICK, function()
			tickLinks(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.linkFirst)
			while true do
				Askara.link(fight)
				local tuning = fight.def.tuning
				wait(fight.late and tuning.linkEveryLate or tuning.linkEvery)
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.wailFirst)
			while true do
				Askara.wail(fight)
				wait(fight.def.tuning.wailEvery)
			end
		end)
	end

	-- A reflected hit comes from the boss, not a hero, so it never reflects again.
	Damage.onAfter(function(event)
		local fight = def.fight
		if fight == nil or fight.mirror == nil or event.target ~= def.unit then
			return
		end
		local source = event.source
		if source == nil or not Boss.isPlayerHero(source) then
			return
		end
		local tuning = def.tuning
		local maxHp = BlzGetUnitMaxHP(source)
		local taken = fight.mirror.taken[source] or 0.00
		local back = BossGeo.reflect(event.amount, tuning.mirrorReflect, tuning.mirrorCap * maxHp, tuning.mirrorHeroCap * maxHp - taken)
		if back <= 0 then
			return
		end
		fight.mirror.taken[source] = taken + back
		Boss.hitFlat(fight, {source}, back)
		fight:emit("mirror_reflect", {hero = source, amount = back})
	end)
end
Cronk = {}

do
	local WOLF = "nwwd"
	local WOLF_DAMAGE = 70
	local CHAIN = "LEAS"
	local HOWL = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl"
	local PREY_MARK = "Abilities\\Spells\\Other\\HowlOfTerror\\HowlTarget.mdl"
	local LAND_ART = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local SLOW_ART = "Abilities\\Spells\\Human\\Slow\\SlowTarget.mdl"
	local WINDED_ART = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local FROST_HIT = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
	local GLOW = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local REVIVE_ART = "Abilities\\Spells\\Orc\\FeralSpirit\\feralspirittarget.mdl"
	local TICK = 0.10
	local LEAP_STEP = 0.03
	local REACH_STEP = 25.00
	local MAX_REVIVES = 2
	local pathingOff = {}

	local def = Boss.define{
		id = "cronk",
		lineHeight = 200.00,
		type = "nsw3",
		level = 41,
		name = "|cFF705098Cronk|r",
		lines = {
			intro = "The pack smells your fear.",
			phases = {wolves66 = "Brothers, to my side!", wolves33 = "The pack never hunts alone!", frenzy = "Blood! I smell your blood!"},
			hunt = "You cannot outrun the hound!",
			breath = "Freeze where you stand!",
		},
		home = "gg_rct_CronkHome",
		facing = 23.25,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			huntFirst = 10.00,
			huntEvery = 20.00,
			huntRange = 1400.00,
			huntTrack = 2.00,
			huntLock = 0.80,
			leapTime = 0.40,
			pathWidth = 150.00,
			pathShare = 0.25,
			landRadius = 250.00,
			landShare = 0.50,
			slowFor = 3.00,
			slowBy = 0.40,
			windedTime = 3.00,
			windedTaken = 1.25,
			windedFor = 6.00,
			huntEveryLate = 12.00,
			breathFirst = 7.00,
			breathEvery = 14.00,
			breathWarn = 1.50,
			breathAngle = 90.00,
			breathLength = 450.00,
			breathShare = 0.45,
			breathTargetShare = 0.10,
			packRevive = 10.00,
			packReviveLife = 0.50,
			griefTaken = 1.20,
			griefFor = 10.00,
		},
		phases = {
			{id = "wolves66", atLife = 0.66, run = function(fight)
				Cronk.callWolves(fight)
			end},
			{id = "wolves33", atLife = 0.33, run = function(fight)
				Cronk.callWolves(fight)
			end},
			{id = "frenzy", atLife = 0.20, run = function(fight)
				fight.late = true
			end},
		},
		onStart = function(fight)
			Cronk.start(fight)
		end,
	}

	function Cronk.huntEvery(tuning, late)
		return late and tuning.huntEveryLate or tuning.huntEvery
	end

	-- heroes: {{unit, x, y}}; the landing takes precedence, and the path starts pathWidth past his center so a melee tank beside him is safe.
	function Cronk.leapVictims(heroes, sx, sy, lx, ly, tuning)
		local land, path = {}, {}
		local length = BossGeo.dist(sx, sy, lx, ly)
		local skip = tuning.pathWidth
		local px, py = nil, nil
		if length > skip then
			px, py = sx + (lx - sx) * skip / length, sy + (ly - sy) * skip / length
		end
		for i = 1, #heroes do
			local h = heroes[i]
			if BossGeo.dist(h.x, h.y, lx, ly) <= tuning.landRadius then
				land[#land + 1] = h.unit
			elseif px ~= nil and BossGeo.distToSegment(h.x, h.y, px, py, lx, ly) <= tuning.pathWidth then
				path[#path + 1] = h.unit
			end
		end
		return land, path
	end

	function Cronk.newPack()
		return {diedAt = {}, revives = 0}
	end

	-- "broken": both wolves died within the window; "revive": the partner lives and a revive is left; "alone" otherwise.
	function Cronk.packDeath(pack, slot, now, window)
		pack.diedAt[slot] = now
		local other = pack.diedAt[3 - slot]
		if other ~= nil then
			return now - other <= window + 0.001 and "broken" or "alone"
		end
		return pack.revives < MAX_REVIVES and "revive" or "alone"
	end

	function Cronk.packRevive(pack, slot)
		if pack.diedAt[slot] == nil or pack.diedAt[3 - slot] ~= nil or pack.revives >= MAX_REVIVES then
			return false
		end
		pack.diedAt[slot] = nil
		pack.revives = pack.revives + 1
		return true
	end

	local function setPathing(u, on)
		SetUnitPathing(u, on)
		pathingOff[u] = (not on) or nil
	end

	function Cronk.pathingOff(u)
		return pathingOff[u] == true
	end

	local function blocked(x, y)
		return IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY)
	end

	local function liveTarget(fight)
		local target = fight.target
		if target and UnitAlive(target) then
			return target
		end
		return nil
	end

	local function attackTarget(fight, u)
		local target = liveTarget(fight)
		if target then
			IssueTargetOrder(u, "attack", target)
		else
			IssuePointOrderById(u, 851983, GetUnitX(fight.def.unit), GetUnitY(fight.def.unit))
		end
	end

	-- Stock Dire Frost Wolves are level 6; their HP (a share of the boss's) and damage are raised to fit the 40+ zone.
	local function spawnWolf(fight, x, y, facing, lifeShare)
		local wolf = fight:spawn(WOLF, x, y, facing)
		local life = BossShares.of("cronk", "wolfLife")
		BlzSetUnitMaxHP(wolf, life)
		SetUnitState(wolf, UNIT_STATE_LIFE, life * lifeShare)
		BlzSetUnitBaseDamage(wolf, WOLF_DAMAGE, 0)
		attackTarget(fight, wolf)
		return wolf
	end

	local function bind(fight, pack)
		fight.packOf[pack.wolves[1]] = pack
		fight.packOf[pack.wolves[2]] = pack
		pack.beam = fight:lightning(CHAIN, pack.wolves[1], pack.wolves[2])
	end

	function Cronk.callWolves(fight)
		local boss = fight.def.unit
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		local pack = Cronk.newPack()
		pack.wolves = {}
		for i = 1, 2 do
			local wx, wy = BossGeo.polar(x, y, 150.00, facing + (i == 1 and 90.00 or -90.00))
			pack.wolves[i] = spawnWolf(fight, wx, wy, facing, 1.00)
		end
		bind(fight, pack)
	end

	local function unglow(fight, pack)
		if pack.glow then
			fight:destroy(pack.glow)
			pack.glow = nil
		end
	end

	local function revive(fight, pack, slot)
		pack.timer = nil
		unglow(fight, pack)
		local partner = pack.wolves[3 - slot]
		if not UnitAlive(partner) or not Cronk.packRevive(pack, slot) then
			return
		end
		local x, y = BossGeo.polar(GetUnitX(partner), GetUnitY(partner), 150.00, GetRandomReal(0.00, 360.00))
		DestroyEffect(AddSpecialEffect(REVIVE_ART, x, y))
		local wolf = spawnWolf(fight, x, y, GetUnitFacing(partner), fight.def.tuning.packReviveLife)
		pack.wolves[slot] = wolf
		bind(fight, pack)
		fight:emit("pack_revive", {wolf = wolf, revives = pack.revives})
	end

	-- One Grieving Howl at a time: a second broken pack refreshes it.
	local function grieve(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		if fight.grief then
			fight.grief:remove()
		end
		fight.grief = fight:modifier{unit = boss, taken = tuning.griefTaken, seconds = tuning.griefFor}
		DestroyEffect(AddSpecialEffectTarget(HOWL, boss, "origin"))
		fight:emit("pack_broken")
	end

	local function wolfDied(fight, pack, u)
		fight.packOf[u] = nil
		local slot = pack.wolves[1] == u and 1 or 2
		if pack.beam then
			pack.beam:remove()
			pack.beam = nil
		end
		local result = Cronk.packDeath(pack, slot, Boss.now(), fight.def.tuning.packRevive)
		if result == "broken" then
			fight:cancel(pack.timer)
			pack.timer = nil
			unglow(fight, pack)
			grieve(fight)
		elseif result == "revive" then
			pack.glow = fight:effect(AddSpecialEffectTarget(GLOW, pack.wolves[3 - slot], "chest"))
			pack.timer = fight:after(fight.def.tuning.packRevive, function()
				revive(fight, pack, slot)
			end)
		end
	end

	local function winded(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		fight:pause(boss, tuning.windedTime)
		if fight.winded then
			fight.winded:remove()
		end
		fight.winded = fight:modifier{unit = boss, taken = tuning.windedTaken, seconds = tuning.windedFor}
		local art = fight:effect(AddSpecialEffectTarget(WINDED_ART, boss, "overhead"))
		fight:after(tuning.windedFor, function()
			fight:destroy(art)
		end)
		fight:emit("hunt_miss")
	end

	local function land(fight, sx, sy, lx, ly)
		local tuning = fight.def.tuning
		DestroyEffect(AddSpecialEffect(LAND_ART, lx, ly))
		local reach = BossGeo.dist(sx, sy, lx, ly) / 2 + math.max(tuning.pathWidth, tuning.landRadius)
		local found = Boss.heroesIn((sx + lx) / 2, (sy + ly) / 2, reach)
		local heroes = {}
		for i = 1, #found do
			heroes[i] = {unit = found[i], x = GetUnitX(found[i]), y = GetUnitY(found[i])}
		end
		local landed, path = Cronk.leapVictims(heroes, sx, sy, lx, ly, tuning)
		if #landed + #path == 0 then
			winded(fight)
			return
		end
		Boss.hit(fight, landed, tuning.landShare)
		for i = 1, #landed do
			local h = landed[i]
			if UnitAlive(h) then
				fight:slow{unit = h, by = tuning.slowBy, seconds = tuning.slowFor}
				local art = fight:effect(AddSpecialEffectTarget(SLOW_ART, h, "origin"))
				fight:after(tuning.slowFor, function()
					fight:destroy(art)
				end)
			end
		end
		Boss.hit(fight, path, tuning.pathShare)
		fight:emit("hunt_hit", {count = #landed + #path, land = landed, path = path})
	end

	-- The landing is fixed at the lock, so a prey that sidesteps afterwards is safe.
	local function hunt(fight, wait)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local prey = Boss.pickHeroes(fight, {farthest = true, avoidTarget = true, range = tuning.huntRange})[1]
		if prey == nil then
			return
		end
		fight.hunting = true
		DestroyEffect(AddSpecialEffect(HOWL, GetUnitX(boss), GetUnitY(boss)))
		SetUnitAnimation(boss, "spell")
		local mark = fight:effect(AddSpecialEffectTarget(PREY_MARK, prey, "overhead"))
		local px, py = GetUnitX(prey), GetUnitY(prey)
		fight:say("hunt")
		fight:castBar("The Hunt", tuning.huntTrack + tuning.huntLock)
		fight:emit("hunt", {prey = prey})
		local tracked = 0.00
		while tracked < tuning.huntTrack - 0.001 do
			wait(TICK)
			tracked = tracked + TICK
			if UnitAlive(prey) then
				px, py = GetUnitX(prey), GetUnitY(prey)
			end
		end
		local sx, sy = GetUnitX(boss), GetUnitY(boss)
		local lx, ly = BossGeo.reach(sx, sy, px, py, REACH_STEP, blocked)
		if lx ~= sx or ly ~= sy then
			BlzSetUnitFacingEx(boss, BossGeo.angleTo(sx, sy, lx, ly))
		end
		local hold = fight:pause(boss)
		fight:emit("hunt_lock", {prey = prey, x1 = sx, y1 = sy, x2 = lx, y2 = ly})
		wait(tuning.huntLock)
		fight:destroy(mark)
		setPathing(boss, false)
		local steps = math.max(1, math.ceil(tuning.leapTime / LEAP_STEP - 0.001))
		for i = 1, steps do
			wait(tuning.leapTime / steps)
			SetUnitX(boss, sx + (lx - sx) * i / steps)
			SetUnitY(boss, sy + (ly - sy) * i / steps)
		end
		setPathing(boss, true)
		hold:remove()
		land(fight, sx, sy, lx, ly)
		fight.hunting = false
	end

	function Cronk.breath(fight)
		if fight.hunting then
			fight:emit("breath_skipped")
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		IssueImmediateOrder(boss, "holdposition")
		SetUnitAnimation(boss, "spell")
		fight:say("breath")
		fight:castBar("Frost Breath", tuning.breathWarn)
		fight:emit("breath", {x = x, y = y, facing = facing})
		fight:after(tuning.breathWarn, function()
			local target = liveTarget(fight)
			local front, aimed = {}, {}
			local heroes = Boss.heroesIn(x, y, tuning.breathLength)
			for i = 1, #heroes do
				local h = heroes[i]
				if BossGeo.inCone(GetUnitX(h), GetUnitY(h), x, y, facing, tuning.breathAngle, tuning.breathLength) then
					DestroyEffect(AddSpecialEffectTarget(FROST_HIT, h, "origin"))
					if h == target then
						aimed[#aimed + 1] = h
					else
						front[#front + 1] = h
					end
				end
			end
			Boss.hit(fight, front, tuning.breathShare, "breath")
			Boss.hit(fight, aimed, tuning.breathTargetShare)
			IssueImmediateOrder(boss, "stop")
			if target then
				IssueTargetOrder(boss, "attack", target)
			end
		end)
	end

	function Cronk.start(fight)
		local boss = fight.def.unit
		fight.packOf = {}
		fight:onEnd(function()
			if pathingOff[boss] then
				setPathing(boss, true)
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.huntFirst)
			while true do
				if not fight.hunting then
					fight:run(function(huntWait)
						hunt(fight, huntWait)
					end)
				end
				wait(Cronk.huntEvery(fight.def.tuning, fight.late))
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.breathFirst)
			while true do
				Cronk.breath(fight)
				wait(fight.def.tuning.breathEvery)
			end
		end)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		local fight = def.fight
		local pack = fight and fight.packOf[u]
		if pack then
			wolfDied(fight, pack, u)
		end
	end)
end
Balar = {}

do
	local NOVA = FourCC("ACfn")
	local ENRAGE_ART = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local ROAR = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl"
	local ICE_BLOCK = "Abilities\\Spells\\Undead\\FreezingBreath\\FreezingBreathTargetArt.mdl"
	local SHARDS = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
	local STUN_ART = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local SHATTERED_ART = "Abilities\\Spells\\Undead\\FrostArmor\\FrostArmorTarget.mdl"
	local GLACIAL_ART = "Abilities\\Spells\\Undead\\FrostNova\\FrostNovaTarget.mdl"
	local SNOW = "Abilities\\Spells\\Human\\Blizzard\\BlizzardTarget.mdl"
	local SHATTER_RANGE = 1500.00
	local TAG_EVERY = 0.20
	local RING_START, RING_GROW = 150.00, 60.00
	local novaTargets = {}
	local novaDummies = {}
	local def = nil

	function Balar.shellSize(heroes, tuning)
		if tuning.shellPerHero <= 0 then
			return 0
		end
		return tuning.shellPerHero * math.max(heroes, tuning.shellMinHeroes)
	end

	function Balar.shellText(left, total)
		return string.format("ICE %d %%", math.ceil(100 * math.max(left, 0) / total - 0.001))
	end

	function Balar.avalancheCount(heroes)
		if heroes >= 5 then
			return 2
		elseif heroes >= 1 then
			return 1
		end
		return 0
	end

	function Balar.avalancheEvery(tuning, late)
		return late and tuning.avalancheEveryLate or tuning.avalancheEvery
	end

	local function inRange(boss, u, range)
		return BossGeo.dist(GetUnitX(boss), GetUnitY(boss), GetUnitX(u), GetUnitY(u)) <= range
	end

	local function novaTarget(fight)
		local boss = fight.def.unit
		local range = fight.def.tuning.novaRange
		local target = fight.target
		if target and Boss.isPlayerHero(target) and inRange(boss, target, range) then
			return target
		end
		local best, bestDist = nil, nil
		local heroes = Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), range)
		for i = 1, #heroes do
			local u = heroes[i]
			local dist = BossGeo.dist(GetUnitX(boss), GetUnitY(boss), GetUnitX(u), GetUnitY(u))
			if bestDist == nil or dist < bestDist then
				best, bestDist = u, dist
			end
		end
		return best
	end

	local function frostNova(fight)
		if fight.shell then
			return
		end
		local target = novaTarget(fight)
		if target == nil then
			return
		end
		local dummy = fight:dummy("h01T", GetUnitX(target), GetUnitY(target), 3.00)
		UnitAddAbility(dummy, NOVA)
		BlzSetUnitAbilityManaCost(dummy, NOVA, 0, 0)
		BlzSetUnitAbilityCooldown(dummy, NOVA, 0, 0.00)
		novaTargets[dummy] = {fight = fight, target = target}
		novaDummies[dummy] = true
		local t = CreateTimer()
		TimerStart(t, 3.50, false, function()
			novaTargets[dummy] = nil
			novaDummies[dummy] = nil
			DestroyTimer(t)
		end)
		IssueTargetOrder(dummy, "frostnova", target)
	end

	local function restoreCooldown(u)
		if def.baseCooldown and u then
			BlzSetUnitAttackCooldown(u, def.baseCooldown, 0)
		end
	end

	local function enrage(fight)
		local boss = fight.def.unit
		fight.late = true
		BlzSetUnitAttackCooldown(boss, def.baseCooldown / fight.def.tuning.enrageSpeed, 0)
		fight:effect(AddSpecialEffectTarget(ENRAGE_ART, boss, "hand left"))
		fight:effect(AddSpecialEffectTarget(ENRAGE_ART, boss, "hand right"))
	end

	local function endShell(fight, s)
		fight.shell = nil
		fight:cancel(s.timer)
		fight:cancel(s.ring)
		s.bar:remove()
		s.tag:remove()
		s.pool:remove()
		fight:destroy(s.art)
	end

	local function shattered(fight, s)
		if fight.shell ~= s then
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		endShell(fight, s)
		fight:pause(boss, tuning.shatteredStun)
		s.hold:remove()
		DestroyEffect(AddSpecialEffectTarget(SHARDS, boss, "origin"))
		local stun = fight:effect(AddSpecialEffectTarget(STUN_ART, boss, "overhead"))
		fight:after(tuning.shatteredStun, function()
			fight:destroy(stun)
		end)
		if fight.exposed then
			fight.exposed:remove()
		end
		fight.exposed = fight:modifier{unit = boss, taken = tuning.shatteredTaken, seconds = tuning.shatteredFor}
		local glow = fight:effect(AddSpecialEffectTarget(SHATTERED_ART, boss, "chest"))
		fight:after(tuning.shatteredFor, function()
			fight:destroy(glow)
		end)
		fight:emit("shell_broken")
	end

	local function glacialShatter(fight, s)
		if fight.shell ~= s then
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		endShell(fight, s)
		s.hold:remove()
		local x, y = GetUnitX(boss), GetUnitY(boss)
		DestroyEffect(AddSpecialEffect(SHARDS, x, y))
		local hit = Boss.hit(fight, Boss.heroesIn(x, y, SHATTER_RANGE), tuning.shatterShare)
		for i = 1, #hit do
			local h = hit[i]
			if UnitAlive(h) then
				fight:pause(h, tuning.freezeTime)
				local art = fight:effect(AddSpecialEffectTarget(ICE_BLOCK, h, "origin"))
				fight:after(tuning.freezeTime, function()
					fight:destroy(art)
				end)
			end
		end
		fight:emit("glacial_shatter", {count = #hit, heroes = hit})
	end

	-- A shell phase that fires while a shell is up is spent, not queued.
	function Balar.shell(fight)
		if fight.shell then
			fight:emit("shell_skipped")
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local x, y = GetUnitX(boss), GetUnitY(boss)
		local heroes = #Boss.heroesIn(x, y, tuning.shellRange)
		local amount = Balar.shellSize(heroes, tuning)
		if amount <= 0 then
			return
		end
		local s = {amount = amount}
		fight.shell = s
		DestroyEffect(AddSpecialEffectTarget(ROAR, boss, "origin"))
		s.hold = fight:pause(boss)
		s.art = fight:effect(AddSpecialEffectTarget(ICE_BLOCK, boss, "origin"))
		s.pool = fight:shield{unit = boss, amount = amount, onBreak = function()
			shattered(fight, s)
		end}
		s.tag = fight:textTag(boss, function()
			return Balar.shellText(s.pool.left, amount)
		end, TAG_EVERY)
		local grown = 0
		s.ring = fight:every(1.00, function()
			grown = grown + 1
			BossFx.circle(fight, x, y, RING_START + RING_GROW * grown, 1.00, "white")
		end)
		s.bar = fight:castBar("Glacial Shatter", tuning.shellCast)
		s.timer = fight:after(tuning.shellCast, function()
			glacialShatter(fight, s)
		end)
		fight:emit("shell", {amount = amount, heroes = heroes})
	end

	local function avalancheLands(fight, x, y)
		local tuning = fight.def.tuning
		DestroyEffect(AddSpecialEffect(GLACIAL_ART, x, y))
		for i = 0, 2 do
			local sx, sy = BossGeo.polar(x, y, tuning.avalancheRadius * 0.5, 120 * i)
			DestroyEffect(AddSpecialEffect(SNOW, sx, sy))
		end
		local heroes = Boss.heroesIn(x, y, tuning.avalancheRadius)
		Boss.hitFlat(fight, heroes, BossGeo.split(tuning.avalancheTotal, #heroes), "avalanche")
	end

	-- Paused during a shell; circles already on the ground still land.
	function Balar.avalanche(fight)
		if fight.shell then
			return
		end
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local count = Balar.avalancheCount(#Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE))
		local picked = Boss.pickHeroes(fight, {count = count, avoidTarget = true})
		if #picked == 0 then
			return
		end
		fight:castBar("Avalanche", tuning.avalancheWarn)
		local spots = {}
		for i = 1, #picked do
			local x, y = GetUnitX(picked[i]), GetUnitY(picked[i])
			spots[i] = {x = x, y = y}
			BossFx.circle(fight, x, y, tuning.avalancheRadius, tuning.avalancheWarn, "red")
			DestroyEffect(AddSpecialEffect(SNOW, x, y))
			fight:after(tuning.avalancheWarn, function()
				avalancheLands(fight, x, y)
			end)
		end
		fight:emit("avalanche", {count = #spots, spots = spots})
	end

	function Balar.start(fight)
		def.baseCooldown = def.baseCooldown or BlzGetUnitAttackCooldown(def.unit, 0)
		fight:every(def.tuning.novaEvery, function()
			frostNova(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.avalancheFirst)
			while true do
				Balar.avalanche(fight)
				wait(Balar.avalancheEvery(fight.def.tuning, fight.late))
			end
		end)
	end

	def = Boss.define{
		id = "balar",
		lineHeight = 425.00,
		type = "nfov",
		level = 45,
		name = "|cFF982803Balar|r",
		lines = {
			intro = "The ice will keep your corpses.",
			phases = {shell75 = "The ice shields me!", shell50 = "Break the ice, if you can!", enrage = "Enough! I will crush you!", shell25 = "Freeze, and shatter!"},
		},
		home = "gg_rct_BalarHome",
		facing = 15.73,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {
			novaEvery = 15.00,
			novaRange = 800.00,
			novaDamage = 250.00,
			enrageSpeed = 1.50,
			shellPerHero = 400.00,
			shellMinHeroes = 2,
			shellRange = 1200.00,
			shellCast = 8.00,
			shatteredStun = 4.00,
			shatteredTaken = 1.30,
			shatteredFor = 8.00,
			shatterShare = 0.55,
			freezeTime = 2.00,
			avalancheFirst = 9.00,
			avalancheEvery = 18.00,
			avalancheWarn = 3.00,
			avalancheRadius = 280.00,
			avalancheTotal = 1000.00,
			avalancheEveryLate = 12.00,
		},
		phases = {
			{id = "shell75", atLife = 0.75, run = function(fight)
				Balar.shell(fight)
			end},
			{id = "shell50", atLife = 0.50, run = function(fight)
				Balar.shell(fight)
			end},
			{id = "enrage", atLife = 0.30, run = enrage},
			{id = "shell25", atLife = 0.25, run = function(fight)
				Balar.shell(fight)
			end},
		},
		onStart = function(fight)
			Balar.start(fight)
		end,
		-- A reset keeps runtime unit fields, so the enraged attack cooldown has to be put back by hand.
		onReset = function()
			restoreCooldown(def.unit)
		end,
		onDeath = function()
			restoreCooldown(def.unit)
		end,
		onRespawn = function(_, u)
			restoreCooldown(u)
		end,
	}

	-- The stock nova only carries the visual and slow; its own damage is zeroed and the boss deals novaDamage instead.
	Damage.onBefore(function(event)
		if novaDummies[event.source] then
			event.amount = 0
		end
	end)

	Spells.register(NOVA, function(caster)
		local cast = novaTargets[caster]
		if cast == nil then
			return
		end
		novaTargets[caster] = nil
		local fight = cast.fight
		if fight:alive() and UnitAlive(cast.target) and UnitAlive(fight.def.unit) then
			Damage.deal(fight.def.unit, cast.target, fight.def.tuning.novaDamage, Damage.ELEMENTAL)
			fight:emit("frostnova")
		end
	end)
end
GrifRules = {}

-- Rootbind targets for n heroes in range; the tank is never bound when another hero can be.
function GrifRules.binds(n, phase)
	if n <= 0 then
		return 0
	end
	local count = (n <= 3 and 1) or (n <= 5 and 2) or 3
	if phase >= 2 then
		count = count + 1
	end
	return math.min(count, n >= 2 and n - 1 or n)
end

function GrifRules.deadfallCircles(n, phase)
	if n <= 0 then
		return 0
	end
	return phase >= 3 and 2 * n or n
end

function GrifRules.bindEvery(tuning, phase)
	return phase >= 2 and tuning.bindEveryLate or tuning.bindEvery
end

function GrifRules.fallEvery(tuning, phase)
	return phase >= 3 and tuning.fallEveryLast or tuning.fallEvery
end

function GrifRules.newBind()
	return {elapsed = 0, drains = 0}
end

-- One tick of a bind: "snap" wins over everything; otherwise drains due this tick (one per full second), then "fail" at bindFail.
function GrifRules.tickBind(bind, dt, dist, tuning)
	if dist > tuning.snapRange then
		return "snap", 0
	end
	bind.elapsed = bind.elapsed + dt
	local due = math.floor(bind.elapsed / tuning.drainEvery + 0.0001) - bind.drains
	bind.drains = bind.drains + due
	if bind.elapsed >= tuning.bindFail - 0.0001 then
		return "fail", due
	end
	return nil, due
end

-- Adds a pool and returns the pools pushed out (oldest first) to keep at most max.
function GrifRules.addPool(pools, pool, max)
	pools[#pools + 1] = pool
	local removed = {}
	while #pools > max do
		removed[#removed + 1] = table.remove(pools, 1)
	end
	return removed
end
Grif = {}

do
	local DRAIN = "DRAL"
	local ROOT_ART = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl"
	local SNAP_ART = "Objects\\Spawnmodels\\NightElf\\NEDeathSmall\\NEDeathSmall.mdl"
	local TORN_ART = "Abilities\\Spells\\NightElf\\Barkskin\\BarkSkinTarget.mdl"
	local FALL_ART = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local STUN_ART = "Abilities\\Spells\\Human\\Thunderclap\\ThunderclapTarget.mdl"
	local POOL_ART = "Units\\Undead\\PlagueCloud\\PlagueCloud.mdl"
	local UPROOT_ART = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local TICK = 0.10
	local POOL_TICK = 1.00
	local WALK_STEP = 0.05
	local rooted = {}
	local pathingOff = {}

	BossFx.STYLES.green = {model = "Abilities\\Weapons\\ChimaeraAcidMissile\\ChimaeraAcidMissile.mdl", scale = 0.60, color = {90, 220, 60}}

	local def = nil
	def = Boss.define{
		id = "grif",
		lineHeight = 565.00,
		type = "n5G0",
		level = 55,
		name = "|cFF6B8E23Grif, the Fallen Tree|r",
		lines = {
			intro = "Who walks upon my rotting roots?",
			phases = {uproot = "My roots tear free!", lastroot = "Back to the earth. Back to rot."},
		},
		home = "gg_rct_GrifHome",
		facing = 135.00,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		optional = true,
		tuning = {
			bindFirst = 8.00,
			bindEvery = 20.00,
			bindEveryLate = 15.00,
			bindWarn = 1.50,
			bindFail = 8.00,
			snapRange = 1000.00,
			drainEvery = 1.00,
			drainShare = 0.03,
			failShare = 0.30,
			failRoot = 2.00,
			bindSlow = 0.30,
			tornTaken = 1.15,
			tornFor = 6.00,
			fallFirst = 5.00,
			fallEvery = 12.00,
			fallEveryLast = 8.00,
			fallWarn = 2.00,
			fallRadius = 200.00,
			fallShare = 0.25,
			fallStun = 1.00,
			poolRadius = 250.00,
			poolShare = 0.08,
			poolLife = 15.00,
			poolMax = 6,
			uprootTime = 2.00,
			walkBack = 3.00,
			rootedRange = 700.00,
			rootedCooldown = 1.60,
			uprootedRange = 150.00,
			uprootedCooldown = 1.40,
		},
		phases = {
			{id = "uproot", atLife = 0.60, run = function(fight)
				Grif.uprootPhase(fight)
			end},
			{id = "lastroot", atLife = 0.25, run = function(fight)
				Grif.lastRootPhase(fight)
			end},
		},
		onStart = function(fight)
			Grif.start(fight)
		end,
		onReset = function()
			Grif.rest(def.unit)
		end,
		onRespawn = function(_, u)
			Grif.rest(u)
		end,
	}

	-- Only the index-1 setter works, and it adds (value - object range) to the effective range read at index 0.
	local function setRange(u, range)
		local current = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 0)
		local base = BlzGetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1)
		BlzSetUnitWeaponRealField(u, UNIT_WEAPON_RF_ATTACK_RANGE, 1, base + range - current)
	end

	local function setPathing(u, on)
		SetUnitPathing(u, on)
		pathingOff[u] = (not on) or nil
	end

	-- A propulsion window of 0 keeps the unit in place while it still turns and attacks.
	function Grif.root(u, tuning)
		SetUnitPropWindow(u, 0.00)
		setRange(u, tuning.rootedRange)
		BlzSetUnitAttackCooldown(u, tuning.rootedCooldown, 0)
		rooted[u] = true
	end

	function Grif.unroot(u, tuning)
		SetUnitPropWindow(u, GetUnitDefaultPropWindow(u))
		setRange(u, tuning.uprootedRange)
		BlzSetUnitAttackCooldown(u, tuning.uprootedCooldown, 0)
		rooted[u] = nil
	end

	function Grif.rooted(u)
		return rooted[u] == true
	end

	function Grif.pathingOff(u)
		return pathingOff[u] == true
	end

	-- Reset and respawn keep runtime unit fields, so the rooted stance is put back by hand.
	function Grif.rest(u)
		if u == nil then
			return
		end
		if pathingOff[u] then
			setPathing(u, true)
		end
		Grif.root(u, def.tuning)
	end

	local function dist(a, b)
		return BossGeo.dist(GetUnitX(a), GetUnitY(a), GetUnitX(b), GetUnitY(b))
	end

	local function attackTarget(fight)
		local boss, target = fight.def.unit, fight.target
		if target and UnitAlive(target) then
			IssueTargetOrder(boss, "attack", target)
		end
	end

	local function removeFrom(list, item)
		for i = #list, 1, -1 do
			if list[i] == item then
				table.remove(list, i)
				return
			end
		end
	end

	local function dropPool(fight, p)
		fight:cancel(p.timer)
		p.timer = nil
		p.mark:remove()
		fight:destroy(p.art)
	end

	function Grif.pool(fight, x, y)
		local tuning = fight.def.tuning
		local p = {x = x, y = y}
		p.mark = BossFx.circle(fight, x, y, tuning.poolRadius, nil, "green")
		p.art = fight:effect(AddSpecialEffect(POOL_ART, x, y))
		if fight.phase < 3 then
			p.timer = fight:after(tuning.poolLife, function()
				p.timer = nil
				removeFrom(fight.pools, p)
				dropPool(fight, p)
			end)
		end
		local pushed = GrifRules.addPool(fight.pools, p, tuning.poolMax)
		for i = 1, #pushed do
			dropPool(fight, pushed[i])
		end
		fight:emit("pool", {x = x, y = y, count = #fight.pools})
		return p
	end

	local function tickPools(fight)
		local tuning = fight.def.tuning
		for i = 1, #fight.pools do
			local p = fight.pools[i]
			Boss.hit(fight, Boss.heroesIn(p.x, p.y, tuning.poolRadius), tuning.poolShare, "pool")
		end
	end

	local function endBind(fight, b)
		removeFrom(fight.binds, b)
		fight.bound[b.hero] = nil
		b.beam:remove()
		b.slow:remove()
	end

	-- Torn Root: every snap opens a damage window on the tree, refreshed rather than stacked.
	local function tear(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		if fight.torn then
			fight.torn:remove()
			fight:destroy(fight.tornArt)
		end
		local torn = fight:modifier{unit = boss, taken = tuning.tornTaken, seconds = tuning.tornFor}
		local art = fight:effect(AddSpecialEffectTarget(TORN_ART, boss, "chest"))
		fight.torn, fight.tornArt = torn, art
		fight:after(tuning.tornFor, function()
			fight:destroy(art)
		end)
	end

	local function snap(fight, b)
		local h = b.hero
		local x, y = GetUnitX(h), GetUnitY(h)
		endBind(fight, b)
		DestroyEffect(AddSpecialEffect(SNAP_ART, x, y))
		tear(fight)
		fight:emit("bind_snap", {hero = h, x = x, y = y})
		if fight.phase >= 2 then
			Grif.pool(fight, x, y)
		end
	end

	local function drain(fight, b, due)
		local boss = fight.def.unit
		local hit = Boss.hit(fight, {b.hero}, fight.def.tuning.drainShare * due)
		if #hit == 0 then
			return
		end
		local healed = Heal.apply(boss, boss, BossShares.of("grif", "bindHeal") * due)
		fight:emit("bind_drain", {hero = b.hero, healed = healed})
	end

	local function fail(fight, b)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local h = b.hero
		endBind(fight, b)
		Boss.hit(fight, {h}, tuning.failShare)
		local healed = Heal.apply(boss, boss, BossShares.of("grif", "failHeal"))
		if UnitAlive(h) then
			fight:pause(h, tuning.failRoot)
			local art = fight:effect(AddSpecialEffectTarget(ROOT_ART, h, "origin"))
			fight:after(tuning.failRoot, function()
				fight:destroy(art)
			end)
		end
		fight:emit("bind_fail", {hero = h, healed = healed})
	end

	local function tickBinds(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local list = {table.unpack(fight.binds)}
		for i = 1, #list do
			local b = list[i]
			if not UnitAlive(b.hero) then
				endBind(fight, b)
			else
				local outcome, due = GrifRules.tickBind(b, TICK, dist(boss, b.hero), tuning)
				if outcome == "snap" then
					snap(fight, b)
				else
					if due > 0 then
						drain(fight, b, due)
					end
					if outcome == "fail" and fight.bound[b.hero] == b then
						fail(fight, b)
					end
				end
			end
		end
	end

	local function bind(fight, h)
		local tuning = fight.def.tuning
		local b = GrifRules.newBind()
		b.hero = h
		b.beam = fight:lightning(DRAIN, fight.def.unit, h)
		b.slow = fight:slow{unit = h, by = tuning.bindSlow}
		fight.binds[#fight.binds + 1] = b
		fight.bound[h] = b
		fight:emit("bind", {hero = h})
	end

	function Grif.rootbind(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local n = #Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		local picked = Boss.pickHeroes(fight, {count = GrifRules.binds(n, fight.phase), avoidTarget = true})
		local marked = {}
		for i = 1, #picked do
			local h = picked[i]
			if not fight.bound[h] then
				marked[#marked + 1] = {hero = h, art = fight:effect(AddSpecialEffectTarget(ROOT_ART, h, "origin"))}
				DisplayTimedTextToForce(GetPlayersAll(), 3.00, "|cffff3030Grif's roots reach for " .. GetPlayerName(GetOwningPlayer(h)) .. "!|r")
			end
		end
		if #marked == 0 then
			return
		end
		local heroes = {}
		for i = 1, #marked do
			heroes[i] = marked[i].hero
		end
		SetUnitAnimation(boss, "spell")
		fight:castBar("Rootbind", tuning.bindWarn)
		fight:emit("bind_warn", {heroes = heroes, target = fight.target, n = n})
		fight:after(tuning.bindWarn, function()
			for i = 1, #marked do
				local h = marked[i].hero
				fight:destroy(marked[i].art)
				if UnitAlive(h) and not fight.bound[h] then
					bind(fight, h)
				end
			end
		end)
	end

	local function deadfallLands(fight, spots)
		local tuning = fight.def.tuning
		local hits, struck, heroes = 0, {}, {}
		for i = 1, #spots do
			local s = spots[i]
			DestroyEffect(AddSpecialEffect(FALL_ART, s.x, s.y))
			DestroyEffect(AddSpecialEffect(SNAP_ART, s.x, s.y))
			local hit = Boss.hit(fight, Boss.heroesIn(s.x, s.y, tuning.fallRadius), tuning.fallShare)
			hits = hits + #hit
			for j = 1, #hit do
				if not struck[hit[j]] then
					struck[hit[j]] = true
					heroes[#heroes + 1] = hit[j]
				end
			end
		end
		for i = 1, #heroes do
			local h = heroes[i]
			if UnitAlive(h) then
				fight:pause(h, tuning.fallStun)
				local art = fight:effect(AddSpecialEffectTarget(STUN_ART, h, "overhead"))
				fight:after(tuning.fallStun, function()
					fight:destroy(art)
				end)
			end
		end
		if hits > 0 then
			fight:emit("deadfall_hit", {count = hits, heroes = heroes})
		end
	end

	-- One circle under every hero; phase 3 drops one more next to each, so a crowd has nowhere to step.
	function Grif.deadfall(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		local heroes = Boss.heroesIn(GetUnitX(boss), GetUnitY(boss), Boss.RANGE)
		if #heroes == 0 then
			return
		end
		local spots = {}
		for i = 1, #heroes do
			spots[i] = {x = GetUnitX(heroes[i]), y = GetUnitY(heroes[i])}
		end
		local extra = GrifRules.deadfallCircles(#heroes, fight.phase) - #heroes
		for i = 1, extra do
			local h = heroes[(i - 1) % #heroes + 1]
			local x, y = BossGeo.polar(GetUnitX(h), GetUnitY(h), GetRandomReal(1.25, 2.25) * tuning.fallRadius, GetRandomReal(0.00, 360.00))
			spots[#spots + 1] = {x = x, y = y}
		end
		for i = 1, #spots do
			BossFx.circle(fight, spots[i].x, spots[i].y, tuning.fallRadius, tuning.fallWarn, "red")
		end
		fight:castBar("Deadfall", tuning.fallWarn)
		fight:emit("deadfall", {count = #spots, spots = spots})
		fight:after(tuning.fallWarn, function()
			deadfallLands(fight, spots)
		end)
	end

	function Grif.uprootPhase(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		fight.phase = 2
		DestroyEffect(AddSpecialEffect(UPROOT_ART, GetUnitX(boss), GetUnitY(boss)))
		SetUnitAnimation(boss, "morph")
		fight:pause(boss, tuning.uprootTime)
		fight:after(tuning.uprootTime, function()
			if fight.phase ~= 2 then
				return
			end
			Grif.unroot(boss, tuning)
			attackTarget(fight)
			fight:emit("uproot")
		end)
	end

	function Grif.lastRootPhase(fight)
		local boss = fight.def.unit
		local tuning = fight.def.tuning
		fight.phase = 3
		for i = 1, #fight.pools do
			fight:cancel(fight.pools[i].timer)
			fight.pools[i].timer = nil
		end
		fight:run(function(wait)
			local hold = fight:pause(boss)
			setPathing(boss, false)
			SetUnitAnimation(boss, "walk")
			local sx, sy = GetUnitX(boss), GetUnitY(boss)
			local hx, hy = fight.def.homeX, fight.def.homeY
			local steps = math.max(1, math.ceil(tuning.walkBack / WALK_STEP - 0.001))
			for i = 1, steps do
				wait(tuning.walkBack / steps)
				SetUnitX(boss, sx + (hx - sx) * i / steps)
				SetUnitY(boss, sy + (hy - sy) * i / steps)
			end
			setPathing(boss, true)
			Grif.root(boss, tuning)
			DestroyEffect(AddSpecialEffect(UPROOT_ART, hx, hy))
			hold:remove()
			attackTarget(fight)
			fight:emit("lastroot")
		end)
	end

	function Grif.start(fight)
		local boss = fight.def.unit
		fight.phase = 1
		fight.binds, fight.bound, fight.pools = {}, {}, {}
		Grif.root(boss, fight.def.tuning)
		fight:onEnd(function()
			if pathingOff[boss] then
				setPathing(boss, true)
			end
		end)
		fight:every(TICK, function()
			tickBinds(fight)
		end)
		fight:every(POOL_TICK, function()
			tickPools(fight)
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.bindFirst)
			while true do
				Grif.rootbind(fight)
				wait(GrifRules.bindEvery(fight.def.tuning, fight.phase))
			end
		end)
		fight:run(function(wait)
			wait(fight.def.tuning.fallFirst)
			while true do
				Grif.deadfall(fight)
				wait(GrifRules.fallEvery(fight.def.tuning, fight.phase))
			end
		end)
	end

	function Grif.init()
		CreepRespawn.exclude("n5G0")
		Grif.rest(def.unit)
	end
end
-- Save code codec; pure Lua so it can be tested outside the game.
SaveCodec = {}

do
	local ALPHABET = "abcdefghijkmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	local RADIX = #ALPHABET
	-- Digits in the lower half end a number, digits in the upper half continue it.
	local HALF = RADIX // 2
	local GROUP = 4
	local MAX_CODE_LENGTH = 400
	local MASK32 = 0xFFFFFFFF
	local CHECK_DIGITS = 6

	local digitOf = {}
	for i = 1, RADIX do
		digitOf[ALPHABET:sub(i, i)] = i - 1
	end

	local function fnv1a(text, seed)
		local hash = seed or 0x811C9DC5
		for i = 1, #text do
			hash = ((hash ~ text:byte(i)) * 0x01000193) & MASK32
		end
		return hash
	end

	local function keystream(seed, count)
		local stream = {}
		local state = seed
		for i = 1, count do
			state = (state * 1103515245 + 12345) & MASK32
			stream[i] = (state >> 16) % RADIX
		end
		return stream
	end

	local function pushNumber(digits, value)
		local chunk = {}
		repeat
			chunk[#chunk + 1] = value % HALF
			value = value // HALF
		until value == 0
		for i = #chunk, 2, -1 do
			digits[#digits + 1] = chunk[i] + HALF
		end
		digits[#digits + 1] = chunk[1]
	end

	local function digitsToText(digits)
		local chars = {}
		for i = 1, #digits do
			chars[i] = ALPHABET:sub(digits[i] + 1, digits[i] + 1)
		end
		return table.concat(chars)
	end

	local CHECK_RANGE = HALF ^ CHECK_DIGITS // 1 | 0
	local WRAP = 4294967296 % CHECK_RANGE | 0

	-- WC3 Lua integers are 32-bit, so a masked hash can come out negative: (hash + 2^32) mod range, in integers only
	-- (the float version failed in game for some hashes and left -save without a code).
	local function checksumOf(digits, owner)
		local hash = fnv1a(digitsToText(digits), fnv1a(owner))
		if hash < 0 then
			return (hash % CHECK_RANGE + WRAP) % CHECK_RANGE
		end
		return hash % CHECK_RANGE
	end

	function SaveCodec.encode(values, owner)
		local digits = {}
		for i = 1, #values do
			local v = values[i]
			assert(math.type(v) == "integer" and v >= 0, "save values must be non-negative integers")
			pushNumber(digits, v)
		end
		local check = math.tointeger(checksumOf(digits, owner))
		for _ = 1, CHECK_DIGITS do
			digits[#digits + 1] = check % HALF
			check = check // HALF
		end
		local stream = keystream(fnv1a(owner, 0x2545F491), #digits)
		for i = 1, #digits do
			digits[i] = (digits[i] + stream[i]) % RADIX
		end
		local text = digitsToText(digits)
		local grouped = {}
		for i = 1, #text, GROUP do
			grouped[#grouped + 1] = text:sub(i, i + GROUP - 1)
		end
		return table.concat(grouped, "-")
	end

	function SaveCodec.decode(code, owner)
		local text = code:gsub("[%s%-]", "")
		if #text == 0 then
			return nil, "empty code"
		end
		if #text > MAX_CODE_LENGTH then
			return nil, "code too long"
		end
		local digits = {}
		for i = 1, #text do
			local d = digitOf[text:sub(i, i)]
			if d == nil then
				return nil, "invalid character '" .. text:sub(i, i) .. "'"
			end
			digits[i] = d
		end
		if #digits <= CHECK_DIGITS then
			return nil, "code too short"
		end
		local stream = keystream(fnv1a(owner, 0x2545F491), #digits)
		for i = 1, #digits do
			digits[i] = (digits[i] - stream[i]) % RADIX
		end
		local check = 0
		for i = #digits, #digits - CHECK_DIGITS + 1, -1 do
			if digits[i] >= HALF then
				return nil, "invalid code"
			end
			check = check * HALF + digits[i]
			digits[i] = nil
		end
		if check ~= math.tointeger(checksumOf(digits, owner)) then
			return nil, "invalid code or wrong player name"
		end
		local values = {}
		local value = 0
		local limit = (math.maxinteger - HALF) // HALF
		for i = 1, #digits do
			local d = digits[i]
			if value > limit then
				return nil, "invalid code"
			end
			if d >= HALF then
				value = value * HALF + (d - HALF)
			else
				values[#values + 1] = value * HALF + d
				value = 0
			end
		end
		if digits[#digits] >= HALF then
			return nil, "invalid code"
		end
		return values
	end
end
SaveLoad = {}

do
	local FORMAT_VERSION = 2
	local V1 = 1
	local SAVE_DIRECTORY = "RestoriaORPG"
	local PROBE = "h01T"
	local ORDER_PATROL = 851990
	-- Gameplay constant: learned level n of a base skill needs hero level 1 + 2 (n - 1); no base skill overrides it.
	local SKILL_LEVEL_SKIP = 2
	local HERO_SLOTS = 6
	local BAGS = 3
	local BAG_SLOTS = 7
	local MAX_HERO_LEVEL = 125
	local MAX_GOLD = 1000000
	local MAX_CHARGES = 1000

	-- Append only: a value's position is its number inside save codes.
	local HERO_TYPES = {
		"H001", "H004", "H002", "H00K", "H00D", "H00C", "H00B", "H00A",
		"H00I", "H00L", "H00G", "H00E", "H00H", "H00F", "H00J", "H00N", "H00U", "H00V",
		"H00M",
		"H000",
		"H00P",
		"H003",
		"H2W0",
		"H00S",
		"H00X", "H00T", "H00Q", "H00W", "H023",
		"H02L",
	}
	local ITEM_TYPES = {
		"I00B", "I007", "I00J", "I01L", "I02H", "I008", "I015", "I00K", "I027", "I02M",
		"I02N", "I01E", "I02B", "I02C", "I01P", "I02G", "I02I", "I000", "I00G", "I00H",
		"I006", "I009", "I00I", "I028", "I01Q", "I024", "I01R", "I021", "I01O", "I02A",
		"I012", "I00L", "I00D", "I00F", "I02U", "I00A", "I00C", "I013", "I026", "I014",
		"I02O", "I02P", "I00U", "I00W", "I001", "I00X", "I00Y", "I00S", "I00Z", "I004",
		"I00V", "I002", "I003", "I01N", "I02R", "I02V", "I02T", "I02E", "I020", "I01S",
		"I01T", "I025", "I01M", "I02F", "I01F", "I01I", "I01Y", "I01W", "I01G", "I01J",
		"I01X", "I023", "I01K", "I016", "I01H", "I01V", "I01U", "I02Q", "I02W", "I02X",
		"I022", "I01A", "I02S", "I018", "I01B", "I01C", "I01D", "I01Z", "I029", "I02J",
		"I02K", "I02L", "I031", "I02Y", "I035", "I037", "I038", "I02Z", "I030", "I032",
		"I033", "I034", "I039", "I03A", "I03B", "I03C", "I03D", "I03E", "I03F", "I03G",
		"I03H", "I03I", "I03J", "I03K", "I03L", "I03M", "I03N", "I03O", "I03P", "I03Q",
		"I03R", "I03S", "I03T", "I03U", "I03V", "I03W", "I03X", "I03Y", "I03Z", "I040",
		"I041", "I042", "I043", "I2B1", "I2B2", "I500", "I501", "I502", "I503", "I504",
		"I505", "I506", "I510", "I511", "I512", "I513", "I514", "I515", "I516", "I517",
		"I518", "I520", "I521", "I522", "I530", "I531", "I532", "I540", "I541", "I542",
		"I543", "I544", "I550", "I551", "I552", "I2B3", "I2B4", "I2U1",
		"I044", "I045", "I553", "I554", "I555", "I046", "I047", "I048",
		"I017",
		"I560", "I561", "I562", "I563", "I564", "I565",
		"I566", "I567", "I568", "I569", "I56A", "I56B",
		"I588", "I589", "I58A", "I58B", "I58C", "I58D",
		"I590", "I591", "I592", "I593", "I594", "I595", "I596",
	}
	SaveLoad.ITEM_TYPES = ITEM_TYPES

	local heroIds, heroIndex, itemIds, itemIndex = {}, {}, {}, {}
	local heroSpot, petSpot = {}, {}
	local maxLevels = {}

	local function buildIndex(codes, ids, index)
		for i, code in ipairs(codes) do
			ids[i] = FourCC(code)
			index[ids[i]] = i
		end
	end

	local function pushItem(values, it)
		local index = it ~= nil and itemIndex[GetItemTypeId(it)] or nil
		if index == nil then
			values[#values + 1] = 0
		else
			values[#values + 1] = index
			values[#values + 1] = math.min(GetItemCharges(it), MAX_CHARGES)
		end
	end

	local function show(p, duration, text)
		DisplayTimedTextToPlayer(p, 0, 0, duration, text)
	end

	local function save(p)
		local pid = GetConvertedPlayerId(p)
		local hero = udg_HeroPlayer[pid]
		local pet = udg_Pet[pid]
		local heroNumber = hero ~= nil and heroIndex[GetUnitTypeId(hero)] or nil
		if heroNumber == nil then
			show(p, 10, "|cffff4040Nothing to save:|r pick a hero first.")
			return
		end
		local skills = Professions.savedSkills(GetUnitTypeId(hero))
		local values = {
			FORMAT_VERSION,
			heroNumber,
			GetHeroLevel(hero),
			GetHeroXP(hero),
			math.min(GetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD), MAX_GOLD),
			#skills,
		}
		for i = 1, #skills do
			values[#values + 1] = Professions.levelOf(hero, skills[i])
		end
		for slot = 0, HERO_SLOTS - 1 do
			local it = UnitItemInSlot(hero, slot)
			pushItem(values, it)
			if it ~= nil then
				Items.bind(it, p)
			end
		end
		if pet ~= nil then
			s__Bag_setCurrentBag(pet, 0)
		end
		for bag = 0, BAGS - 1 do
			for slot = 0, BAG_SLOTS - 1 do
				local it = pet ~= nil and s__Bag_getItem(pet, bag, slot) or nil
				pushItem(values, it)
				if it ~= nil then
					Items.bind(it, p)
				end
			end
		end
		local code = SaveCodec.encode(values, GetPlayerName(p))
		show(p, 60, "|cffffcc00Your save code:|r " .. code)
		if GetLocalPlayer() == p then
			PreloadGenClear()
			PreloadGenStart()
			Preload(code)
			PreloadGenEnd(SAVE_DIRECTORY .. "\\" .. GetPlayerName(p) .. "  " .. GetUnitName(hero) .. " (" .. I2S(GetHeroLevel(hero)) .. ").txt")
		end
	end

	local function skillsFit(data, maxLevelOf)
		local skills, learned = Professions.savedSkills(data.hero)
		local points = 0
		for i = 1, #data.skills do
			local level, skill = data.skills[i], skills[i]
			if level > maxLevelOf(skill.id) then
				return false
			end
			if learned then
				if level > 0 and data.level < 1 + SKILL_LEVEL_SKIP * (level - 1) then
					return false
				end
				points = points + level
			end
		end
		return points <= data.level
	end

	-- values: decoded code; maxLevelOf(abilityId): level count of an ability. Returns the load data or nil and why.
	function SaveLoad.parse(values, maxLevelOf)
		local pos = 0
		local function nextValue()
			pos = pos + 1
			return values[pos]
		end
		local function readItem()
			local index = nextValue()
			if index == nil or index > #itemIds then
				return nil, "unknown item"
			end
			if index == 0 then
				return false
			end
			local charges = nextValue()
			if charges == nil or charges > MAX_CHARGES then
				return nil, "bad item charges"
			end
			return {id = itemIds[index], charges = charges}
		end

		local version = nextValue()
		if version ~= FORMAT_VERSION and version ~= V1 then
			return nil, "code from another map version"
		end
		local data = {
			hero = heroIds[nextValue() or 0],
			level = nextValue(),
			xp = nextValue(),
			gold = nextValue(),
			skills = {},
			heroItems = {},
			bagItems = {},
		}
		if data.hero == nil or data.level == nil or data.level < 1 or data.level > MAX_HERO_LEVEL or data.xp == nil or data.gold == nil or data.gold > MAX_GOLD then
			return nil, "invalid code"
		end
		-- A v1 code has no skill list: skills load at their defaults.
		if version == FORMAT_VERSION then
			local count = nextValue()
			if count == nil or count > #Professions.savedSkills(data.hero) then
				return nil, "invalid code"
			end
			for i = 1, count do
				local level = nextValue()
				if level == nil then
					return nil, "invalid code"
				end
				data.skills[i] = level
			end
		end
		for slot = 1, HERO_SLOTS do
			local item, err = readItem()
			if item == nil then
				return nil, err
			end
			data.heroItems[slot] = item
		end
		for slot = 1, BAGS * BAG_SLOTS do
			local item, err = readItem()
			if item == nil then
				return nil, err
			end
			data.bagItems[slot] = item
		end
		if pos ~= #values then
			return nil, "invalid code"
		end
		if not skillsFit(data, maxLevelOf) then
			return nil, "invalid skill levels"
		end
		return data
	end

	local function maxLevelOf(abilityId)
		return maxLevels[abilityId] or 0
	end

	-- Base skills are learned with the hero's skill points; a profession skill saved at 0 stays unlearned.
	local function restoreSkills(hero, levels)
		Professions.grantSkills(hero)
		local skills, learned = Professions.savedSkills(GetUnitTypeId(hero))
		if not learned then
			Professions.applyLevels(hero, levels)
			return
		end
		for i = 1, #levels do
			for _ = 1, levels[i] do
				SelectHeroSkill(hero, skills[i].id)
			end
		end
	end

	-- Unlearned skills are not on any unit, so their level counts are read once from a dummy.
	local function measureMaxLevels()
		local probe = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(PROBE), 0, 0, bj_UNIT_FACING)
		local function measure(skills)
			for i = 1, #skills do
				local id = skills[i].id
				if maxLevels[id] == nil then
					UnitAddAbility(probe, id)
					maxLevels[id] = SkillBooks.maxLevel(probe, id)
					UnitRemoveAbility(probe, id)
				end
			end
		end
		for i = 1, #Professions.list do
			measure(Professions.list[i].saved)
		end
		for i = 1, #Professions.baseList do
			measure(Professions.baseList[i].skills)
		end
		RemoveUnit(probe)
	end

	local function spawnItems(items, rect, owner)
		local x, y = GetRectCenterX(rect), GetRectCenterY(rect)
		for _, item in ipairs(items) do
			if item then
				local it = CreateItem(item.id, x, y)
				-- A charged item kept at 0 charges must not come back with its default charges.
				if GetItemCharges(it) ~= item.charges then
					SetItemCharges(it, item.charges)
				end
				Items.bind(it, owner)
			end
		end
	end

	local function load(p, code)
		local values, err = SaveCodec.decode(code, GetPlayerName(p))
		local data
		if values ~= nil then
			data, err = SaveLoad.parse(values, maxLevelOf)
		end
		if data == nil then
			show(p, 10, "|cffff4040Load failed:|r " .. err)
			return
		end

		local pid = GetConvertedPlayerId(p)
		local owned = CreateGroup()
		GroupEnumUnitsOfPlayer(owned, p, nil)
		ForGroup(owned, function()
			RemoveUnit(GetEnumUnit())
		end)
		DestroyGroup(owned)
		-- Wherever the player's bound items are (ground, a closed bag, another unit), the code brings them back.
		local bound = Items.boundTo(p)
		for i = 1, #bound do
			local it = bound[i]
			if s__InventoryData_isItemOwned(it) then
				s__InventoryData_removeItem(s__InventoryData_getItemVector(it), it)
			end
			RemoveItem(it)
		end

		local spot = heroSpot[pid]
		local hero = CreateUnit(p, data.hero, GetRectCenterX(spot), GetRectCenterY(spot), bj_UNIT_FACING)
		udg_Hero = hero
		udg_HeroPlayer[pid] = hero
		udg_PetHero[pid] = hero
		SelectUnitForPlayerSingle(hero, p)
		if GetLocalPlayer() == p then
			PanCameraToTimed(GetUnitX(hero), GetUnitY(hero), 0.10)
		end
		-- One level at a time so level-up triggers (tech R000) fire for every level.
		while GetHeroLevel(hero) < data.level do
			SetHeroLevel(hero, GetHeroLevel(hero) + 1, false)
		end
		if data.xp > GetHeroXP(hero) then
			SetHeroXP(hero, data.xp, false)
		end
		restoreSkills(hero, data.skills)

		local pspot = petSpot[pid]
		local pet = CreateUnit(p, FourCC("U002"), GetRectCenterX(pspot), GetRectCenterY(pspot), bj_UNIT_FACING)
		SetHeroLevel(pet, GetHeroLevel(hero) + 5, false)
		SuspendHeroXP(pet, true)
		udg_Pet[pid] = pet
		udg_TempPet = pet
		udg_DPet = pet
		s__Bag_setBagAmount(pet, 2)
		udg_i = s__Bag_getCurrentBag(pet)
		udg_PetShow[pid] = 1
		IssueTargetOrderById(pet, ORDER_PATROL, hero)

		SetPlayerState(p, PLAYER_STATE_RESOURCE_GOLD, data.gold)
		spawnItems(data.heroItems, spot, p)
		spawnItems(data.bagItems, pspot, p)
		Items.refresh(hero)
	end

	function InitSaveLoad()
		buildIndex(HERO_TYPES, heroIds, heroIndex)
		buildIndex(ITEM_TYPES, itemIds, itemIndex)
		measureMaxLevels()
		heroSpot = {
			gg_rct_LoadingAreaRed, gg_rct_LoadingAreaRed_Copy, gg_rct_LoadingAreaRed_Copy_2, gg_rct_LoadingAreaRed_Copy_3,
			gg_rct_LoadingAreaRed_Copy_4, gg_rct_LoadingAreaRed_Copy_5, gg_rct_LoadingAreaRed_Copy_6,
		}
		petSpot = {
			gg_rct_LoadingAreaRedPet, gg_rct_LoadingAreaRedPet_Copy, gg_rct_LoadingAreaRedPet_Copy_2, gg_rct_LoadingAreaRedPet_Copy_3,
			gg_rct_LoadingAreaRedPet_Copy_4, gg_rct_LoadingAreaRedPet_Copy_5, gg_rct_LoadingAreaRedPet_Copy_6,
		}

		local saveTrigger = CreateTrigger()
		local loadTrigger = CreateTrigger()
		for i = 0, 6 do
			TriggerRegisterPlayerChatEvent(saveTrigger, Player(i), "-save", true)
			TriggerRegisterPlayerChatEvent(loadTrigger, Player(i), "-load ", false)
		end
		TriggerAddAction(saveTrigger, function()
			save(GetTriggerPlayer())
		end)
		TriggerAddAction(loadTrigger, function()
			local message = GetEventPlayerChatString()
			if StringCase(SubString(message, 0, 6), false) == "-load " then
				load(GetTriggerPlayer(), SubString(message, 6, StringLength(message)))
			end
		end)
	end
end
-- Trigger: Inventory
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory Bags
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory Full Inventory Order
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory StackConfig
--TESH.scrollpos=0
--TESH.alwaysfold=0
-- Trigger: Inventory SplitConfig
--TESH.scrollpos=0
Drops = {}

do
	local CREEP_EFFECT = "Abilities\\Spells\\Human\\FlakCannons\\FlakTarget.mdl"

	-- pick "one": entries roll in order and the first hit is the only drop; pick "each": every entry rolls on its own.
	-- An entry is {item, chance} or {make = name, chance = n}; `when` gates it at death time;
	-- `independent = true` rolls on its own and never ends a "one" cascade.
	-- Crafted items come finished only from bosses; creeps drop their recipe, the item itself at 0.1 % at most.
	local ZONES = {
		{zone = "Wolf Forest", creeps = {
			{unit = "n001", items = {{"I01F", 5}, {"I00F", 5}, {"I00I", 5}}},
			{unit = "n002", items = {{"I00C", 5}, {"I008", 5}, {"I00G", 5}}},
			{unit = "n005", items = {{"I01F", 4}, {"I00A", 5}, {"I015", 5}}},
		}},
		{zone = "Deep Forest", creeps = {
			{unit = "n009", items = {{"I01F", 5}, {"I00H", 5}, {"I00D", 6}}},
			{unit = "n007", items = {{"I01F", 10}, {"I00J", 5}, {"I02C", 5}, {"I01P", 5}}},
			{unit = "n00H", items = {{"I01H", 5}, {"I018", 10}, {"I00B", 5}, {"I000", 5}}},
		}},
		{zone = "Poisonous Lands", creeps = {
			{unit = "n00C", items = {{"I02H", 5}, {"I01M", 5}, {"I00B", 5}, {"I000", 5}, {"I01L", 0.1}}},
			{unit = "n00D", items = {{"I01N", 5}, {"I02G", 5}, {"I02E", 5}, {"I00L", 5}, {"I01O", 0.1}}},
		}},
		{zone = "Magic Grove", creeps = {
			{unit = "n006", items = {{"I02R", 5}, {"I025", 5}, {"I02W", 5}, {"I022", 5}, {"I02N", 0.1}, {"I024", 0.1}, {"I027", 0.1}, {"I01E", 0.1}}},
			{unit = "n003", items = {{"I02T", 5}, {"I01T", 5}, {"I01A", 5}, {"I02Q", 5}, {"I02O", 0.1}, {"I01Q", 0.1}, {"I021", 0.1}, {"I026", 0.1}}},
		}},
		{zone = "Frozen Valley", creeps = {
			{unit = "ngh2", items = {{"I03I", 10, independent = true}, {"I044", 1}, {"I03C", 1}, {"I045", 1}}},
			{unit = "ndmu", items = {{"I03I", 12, independent = true}, {"I039", 1}, {"I03A", 1}, {"I045", 0.5}}},
			{unit = "n019", items = {{"I03I", 14, independent = true}, {"I561", 0.75}, {"I562", 0.75}, {"I044", 0.5}, {"I03R", 0.1}, {"I03U", 0.1}}},
			{unit = "n01A", items = {{"I03I", 16, independent = true}, {"I560", 0.75}, {"I562", 0.75}, {"I039", 0.5}, {"I03N", 0.1}, {"I03U", 0.1}}},
		}},
		{zone = "The Deadly Way", creeps = {
			{unit = "n5C1", items = {{"I540", 12, independent = true}, {"I502", 1}, {"I500", 1}, {"I555", 0.5}}},
			{unit = "n5C4", items = {{"I540", 12, independent = true}, {"I541", 10, independent = true}, {"I565", 0.75}, {"I503", 1}, {"I555", 0.5}, {"I516", 0.1}}},
			{unit = "n5C5", items = {{"I540", 14, independent = true}, {"I554", 1}, {"I505", 1}, {"I553", 0.5}}},
			{unit = "n5C6", items = {{"I540", 14, independent = true}, {"I542", 10, independent = true}, {"I564", 0.75}, {"I554", 0.5}, {"I505", 0.5}, {"I513", 0.1}}},
			{unit = "n5C7", items = {{"I540", 20, independent = true}, {"I540", 20, independent = true}, {"I563", 1}, {"I553", 1}, {"I500", 0.5}, {"I510", 0.1}}},
		}},
	}

	local BOSSES = {
		{boss = "vulfern", items = {
			{"I02A", 15}, {"I00K", 55}, {"I02U", 45}, {"I020", 35}, {"I00Y", 2}, {"I01H", 85}, {"I01F", 85}, {"I01J", 35},
			{"I029", 70}, {"I029", 50}, {"I001", 100},
		}},
		{boss = "bernaoz", items = {
			{"I012", 25}, {"I00B", 45}, {"I00L", 45}, {"I01M", 65}, {"I020", 65}, {"I00S", 50}, {"I004", 50}, {"I00W", 50}, {"I01J", 85}, {"I01K", 35},
			{"I029", 100}, {"I029", 50}, {"I029", 50}, {"I029", 50},
		}},
		{boss = "taro", items = {
			{"I01M", 35}, {"I01N", 35}, {"I02C", 30}, {"I01P", 40}, {"I01J", 75}, {"I01I", 75}, {"I00U", 50}, {"I00V", 50}, {"I003", 50}, {"I020", 47},
			{"I029", 50}, {"I029", 75}, {"I029", 50}, {"I029", 50}, {"I029", 25}, {"I019", 100},
		}},
		{boss = "amatista", items = {
			{"I02G", 35}, {"I02H", 35}, {"I020", 45}, {"I025", 25}, {"I02Q", 25}, {"I022", 25}, {"I02P", 20}, {"I02I", 35}, {"I020", 25}, {"I02R", 25},
		}},
		{boss = "noaru", items = {
			{"I027", 25}, {"I02M", 25}, {"I01E", 25}, {"I01Q", 25}, {"I024", 25}, {"I02O", 25}, {"I026", 25}, {"I028", 25}, {"I007", 25}, {"I013", 20},
		}},
		{boss = "cospar", items = {
			{"I593", 15}, {"I594", 15}, {"I595", 15}, {"I596", 50},
		}},
		{boss = "askara", items = {
			{"I03J", 100}, {"I03I", 100}, {"I03I", 100}, {"I03I", 100}, {"I03Q", 25}, {"I03W", 12}, {"I029", 100}, {"I029", 50},
		}},
		{boss = "cronk", items = {
			{"I03K", 100}, {"I03K", 50}, {"I03I", 100}, {"I03I", 100}, {"I03I", 100}, {"I03T", 25}, {"I03X", 12}, {"I029", 100}, {"I029", 50},
		}},
		{boss = "balar", items = {
			{"I03L", 100}, {"I03I", 100}, {"I03I", 100}, {"I03I", 100}, {"I03P", 25}, {"I03Y", 10}, {"I029", 100}, {"I029", 50},
		}},
		{boss = "grif", items = {
			{"I543", 100}, {"I543", 100}, {"I540", 100}, {"I540", 100}, {"I540", 100}, {"I540", 100}, {"I540", 100},
			{"I512", 20}, {"I514", 20}, {"I518", 20}, {"I520", 10}, {"I521", 10}, {"I522", 8},
			{"I029", 100}, {"I029", 100}, {"I029", 50}, {"I2U1", 25},
		}},
	}

	-- Chain trophies: 100 % while the boss quest and the quest the trophy opens are both idle.
	for i = 1, #Chain.STEPS do
		local step = Chain.STEPS[i]
		local row = nil
		for j = 1, #BOSSES do
			if BOSSES[j].boss == step.boss then
				row = BOSSES[j]
			end
		end
		if row == nil then
			row = {boss = step.boss, items = {}}
			BOSSES[#BOSSES + 1] = row
		end
		row.items[#row.items + 1] = {step.trophy, 100, when = function()
			return Chain.trophyDrops(step.id)
		end}
	end

	local function isCode(code)
		return type(code) == "string" and code:match("^%w%w%w%w$") ~= nil
	end

	local ENTRY_KEYS = {[1] = true, [2] = true, make = true, chance = true, when = true, independent = true}

	function Drops.compileItems(items, name)
		if type(items) ~= "table" or #items == 0 then
			error(name .. ": no items", 2)
		end
		local list = {}
		for i = 1, #items do
			local entry = items[i]
			local label = name .. " item " .. i
			for key in pairs(entry) do
				if not ENTRY_KEYS[key] then
					error(label .. ": unknown field " .. tostring(key), 2)
				end
			end
			local compiled = {when = entry.when, independent = entry.independent}
			if entry.independent ~= nil and entry.independent ~= true then
				error(label .. ": independent must be true or absent", 2)
			end
			if entry.make ~= nil then
				if type(entry.make) ~= "string" or entry[1] ~= nil or entry[2] ~= nil then
					error(label .. ": a make entry is {make = name, chance = n}", 2)
				end
				compiled.make, compiled.chance = entry.make, entry.chance
			else
				if not isCode(entry[1]) or entry.chance ~= nil then
					error(label .. ": " .. tostring(entry[1]) .. " is not an item rawcode", 2)
				end
				compiled.code, compiled.typeId, compiled.chance = entry[1], FourCC(entry[1]), entry[2]
			end
			if type(compiled.chance) ~= "number" or compiled.chance <= 0 or compiled.chance > 100 then
				error(label .. ": chance must be above 0 and at most 100", 2)
			end
			if compiled.when ~= nil and type(compiled.when) ~= "function" then
				error(label .. ": when must be a function", 2)
			end
			list[i] = compiled
		end
		return list
	end

	local function pickOf(row, default, name)
		local pick = row.pick or default
		if pick ~= "one" and pick ~= "each" then
			error(name .. ": pick must be \"one\" or \"each\"", 3)
		end
		return pick
	end

	function Drops.compile(zones, bosses)
		local creeps, byUnit, zoneNames = {}, {}, {}
		for i = 1, #zones do
			local zone = zones[i]
			if type(zone.zone) ~= "string" or zoneNames[zone.zone] then
				error("Drops: zone " .. i .. " has no name or a duplicate name " .. tostring(zone.zone), 2)
			end
			zoneNames[zone.zone] = true
			for j = 1, #(zone.creeps or {}) do
				local row = zone.creeps[j]
				local name = "Drops: " .. zone.zone .. " " .. tostring(row.unit)
				if not isCode(row.unit) then
					error(name .. ": unit is not a rawcode", 2)
				end
				if byUnit[row.unit] then
					error(name .. ": unit listed twice", 2)
				end
				local compiled = {zone = zone.zone, unit = row.unit, typeId = FourCC(row.unit), pick = pickOf(row, "one", name), entries = Drops.compileItems(row.items, name)}
				byUnit[row.unit] = compiled
				creeps[#creeps + 1] = compiled
			end
		end
		local bossRows, byBoss = {}, {}
		for i = 1, #bosses do
			local row = bosses[i]
			local name = "Drops: boss " .. tostring(row.boss)
			if type(row.boss) ~= "string" or byBoss[row.boss] then
				error(name .. ": missing or duplicate boss id", 2)
			end
			local compiled = {boss = row.boss, pick = pickOf(row, "each", name), entries = Drops.compileItems(row.items, name)}
			byBoss[row.boss] = compiled
			bossRows[#bossRows + 1] = compiled
		end
		return creeps, bossRows
	end

	Drops.creeps, Drops.bosses = Drops.compile(ZONES, BOSSES)

	-- random() returns a number in [0, 100]; an entry hits when it is at most the chance.
	function Drops.roll(entries, pick, random)
		local hits = {}
		local picked = false
		for i = 1, #entries do
			local entry = entries[i]
			local cascades = pick == "one" and not entry.independent
			if not (cascades and picked) and (entry.when == nil or entry.when()) and random() <= entry.chance then
				hits[#hits + 1] = entry
				picked = picked or cascades
			end
		end
		return hits
	end

	Drops.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	local makers = {}

	-- A maker creates the item itself (e.g. a base item with rolled affixes) and returns it.
	function Drops.maker(name, fn)
		assert(type(name) == "string" and type(fn) == "function", "Drops.maker: name and function expected")
		assert(makers[name] == nil, "Drops.maker: " .. name .. " registered twice")
		makers[name] = fn
	end

	function Drops.spawn(hits, x, y, source)
		local items = {}
		for i = 1, #hits do
			local entry = hits[i]
			local item
			if entry.make then
				item = makers[entry.make](x, y, source)
			else
				item = CreateItem(entry.typeId, x, y)
			end
			if item ~= nil then
				items[#items + 1] = item
			end
		end
		return items
	end

	local function announce(name, items)
		local all = GetPlayersAll()
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00Congratulations! You killed: " .. name .. " |cffffcc00!|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00Your reward:|r")
		for i = 1, #items do
			DisplayTimedTextToForce(all, 30.00, GetItemName(items[i]))
		end
		DisplayTimedTextToForce(all, 30.00, "|cffffcc00--------------------------------------------|r")
	end

	local creepByType = {}

	local function onDeath(u)
		if IsUnitHidden(u) then
			return
		end
		local x, y = GetUnitX(u), GetUnitY(u)
		for i = 1, #Drops.bosses do
			local row = Drops.bosses[i]
			if row.def ~= nil and row.def.unit == u then
				local items = Drops.spawn(Drops.roll(row.entries, row.pick, Drops.random), x, y, u)
				announce(row.def.name or GetUnitName(u), items)
				return
			end
		end
		local row = creepByType[GetUnitTypeId(u)]
		if row ~= nil then
			local items = Drops.spawn(Drops.roll(row.entries, row.pick, Drops.random), x, y, u)
			if #items > 0 then
				DestroyEffect(AddSpecialEffect(CREEP_EFFECT, x, y))
			end
		end
	end

	-- Returns the problems and the set of rows that have one; the other rows stay usable.
	function Drops.verify(creeps, bosses, exists)
		local problems, broken = {}, {}
		local function report(row, text)
			problems[#problems + 1] = text
			broken[row] = true
		end
		local function entries(row, name)
			for i = 1, #row.entries do
				local entry = row.entries[i]
				if entry.make then
					if makers[entry.make] == nil then
						report(row, name .. ": no maker " .. entry.make)
					end
				elseif not exists.item(entry.code) then
					report(row, name .. ": " .. entry.code .. " is not an item type")
				end
			end
		end
		for i = 1, #creeps do
			local name = "Drops: " .. creeps[i].zone .. " " .. creeps[i].unit
			if not exists.unit(creeps[i].unit) then
				report(creeps[i], name .. ": not a unit type")
			end
			entries(creeps[i], name)
		end
		for i = 1, #bosses do
			local name = "Drops: boss " .. bosses[i].boss
			if not exists.boss(bosses[i].boss) then
				report(bosses[i], name .. ": no Boss.define with this id")
			end
			entries(bosses[i], name)
		end
		return problems, broken
	end

	local function memo(probe)
		local known = {}
		return function(code)
			if known[code] == nil then
				known[code] = probe(code)
			end
			return known[code]
		end
	end

	function Drops.init()
		local x, y = GetRectCenterX(gg_rct________________110), GetRectCenterY(gg_rct________________110)
		local problems, broken = Drops.verify(Drops.creeps, Drops.bosses, {
			item = memo(function(code)
				local item = CreateItem(FourCC(code), x, y)
				if item == nil then
					return false
				end
				RemoveItem(item)
				return true
			end),
			unit = memo(function(code)
				local unit = CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), FourCC(code), x, y, bj_UNIT_FACING)
				if unit == nil then
					return false
				end
				RemoveUnit(unit)
				return true
			end),
			boss = function(id)
				return Boss.get(id) ~= nil
			end,
		})
		for i = 1, #Drops.creeps do
			local row = Drops.creeps[i]
			row.live = not broken[row]
			creepByType[row.typeId] = row.live and row or nil
		end
		for i = 1, #Drops.bosses do
			local row = Drops.bosses[i]
			row.live = not broken[row]
			row.def = row.live and Boss.get(row.boss) or nil
		end
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
		if #problems > 0 then
			error("rows skipped: " .. table.concat(problems, "; "))
		end
	end
end

function GoldCoin_OnPickup(unit, item)
	if GetItemTypeId(item) == FourCC("I029") then
		local owner = GetOwningPlayer(unit)
		SetPlayerStateBJ(owner, PLAYER_STATE_RESOURCE_GOLD, GetPlayerState(owner, PLAYER_STATE_RESOURCE_GOLD) + (GetRandomInt(10, 15) + (GetUnitLevel(unit) * 2)))
	end
end
ItemSets = {}

do
	-- tiers[n] (one ability or a list) and stats[n] (spell/heal power) are granted from n distinct pieces up (cumulative);
	-- buffs[n] is the tooltip aura's buff at tooltip level n.
	local SETS = {
		{name = "Bandit", tooltip = "A04Z", buffs = {"B01I", "B01K", "B01J"}, items = {"I027", "I028", "I026"}, tiers = {[2] = "A03K", [3] = "A03L"}},
		{name = "Sage", tooltip = "A02G", buffs = {"B01L", "B01M", "B01N"}, items = {"I02M", "I02N", "I02O"},
			tiers = {[2] = "A045", [3] = "A044"}, stats = {[2] = {spellPower = 0.02}}},
		{name = "Warlord", tooltip = "A054", buffs = {"B01H", "B01P", "B01O"}, items = {"I01E", "I02B", "I021"}, tiers = {[2] = "A03T", [3] = "A03R"}},
		{name = "Huntress", tooltip = "A058", buffs = {"B01Q", "B01R", "B01S"}, items = {"I01Q", "I024", "I01R"}, tiers = {[2] = "A03J", [3] = "A05C"}},
		{name = "Frostbound", tooltip = "A06V", buffs = {"B01T", "B01U", "B01V"}, items = {"I03N", "I03O", "I03P"},
			tiers = {[2] = {"A06M", "A06N"}, [3] = {"A06O", "A06P"}}},
		{name = "Askara's", tooltip = "A06W", buffs = {"B01W", "B01X", "B01Y"}, items = {"I03Q", "I03R", "I03S"},
			tiers = {[2] = {"A06Q"}}, stats = {[2] = {spellPower = 0.05}, [3] = {spellPower = 0.04, healPower = 0.04}}},
		{name = "Packleader's", tooltip = "A06X", buffs = {"B01Z", "B020", "B021"}, items = {"I03T", "I03U", "I03V"},
			tiers = {[2] = {"A06R", "A06S"}, [3] = {"A06T", "A06U"}}},
		{name = "Gravewatch Bulwark", tooltip = "A5IR", buffs = {"B5I0", "B5I1", "B5I2"}, items = {"I510", "I511", "I512"},
			tiers = {[2] = {"A5IG", "A5IH"}, [3] = {"A5II", "A5IJ", "A5IK"}}},
		{name = "Mourning Weave", tooltip = "A5IS", buffs = {"B5I3", "B5I4", "B5I5"}, items = {"I513", "I514", "I515"},
			tiers = {[3] = {"A5IL", "A5IM"}}, stats = {[2] = {spellPower = 0.05, healPower = 0.05}}},
		{name = "Ghoulhide", tooltip = "A5IT", buffs = {"B5I6", "B5I7", "B5I8"}, items = {"I516", "I517", "I518"},
			tiers = {[2] = {"A5IN", "A5IO"}, [3] = {"A5IP", "A5IQ"}}},
		{name = "Roadwarden", tooltip = "A599", buffs = {"B590", "B591", "B592"}, items = {"I588", "I58D", "I590"},
			tiers = {[2] = {"A590", "A591"}, [3] = {"A592", "A593"}}},
		{name = "Exile's", tooltip = "A59A", buffs = {"B593", "B594", "B595"}, items = {"I58A", "I58B", "I591"},
			tiers = {[2] = {"A594"}}, stats = {[2] = {healPower = 0.04}, [3] = {spellPower = 0.03, healPower = 0.03}}},
		-- A598 is +8: item move speed bonuses take the highest, so it adds 3 over the Softsteps' 5.
		{name = "Highwayman's", tooltip = "A59B", buffs = {"B596", "B597", "B598"}, items = {"I589", "I58C", "I592"},
			tiers = {[2] = {"A595", "A596"}, [3] = {"A597", "A598"}}},
	}

	ItemSets.ROWS = SETS

	local sets = {}
	local bonuses = {}
	local granted = {}

	local function compile()
		local itemOwner, tooltipOwner, isBonus = {}, {}, {}
		for i = 1, #SETS do
			local row = SETS[i]
			if #row.buffs ~= #row.items then
				error("ItemSets: " .. row.name .. " needs one buff per piece count", 2)
			end
			if tooltipOwner[row.tooltip] ~= nil then
				error("ItemSets: tooltip " .. row.tooltip .. " used by " .. tooltipOwner[row.tooltip] .. " and " .. row.name, 2)
			end
			tooltipOwner[row.tooltip] = row.name
			local set = {name = row.name, tooltip = FourCC(row.tooltip), buffs = {}, items = {}, tiers = {}, stats = {}}
			for j = 1, #row.items do
				local code = row.items[j]
				if itemOwner[code] ~= nil then
					error("ItemSets: " .. code .. " is in " .. itemOwner[code] .. " and " .. row.name, 2)
				end
				itemOwner[code] = row.name
				set.items[j] = FourCC(code)
				set.buffs[j] = FourCC(row.buffs[j])
			end
			local tierCount = 0
			for pieces = 1, #row.items do
				local codes = row.tiers[pieces]
				if type(codes) == "string" then
					codes = {codes}
				end
				if codes ~= nil then
					tierCount = tierCount + 1
					for k = 1, #codes do
						local id = FourCC(codes[k])
						set.tiers[#set.tiers + 1] = {pieces = pieces, ability = id}
						if not isBonus[id] then
							isBonus[id] = true
							bonuses[#bonuses + 1] = id
						end
					end
				end
				local stats = (row.stats or {})[pieces]
				if stats ~= nil then
					tierCount = tierCount + 1
					for stat, value in pairs(stats) do
						if stat ~= "spellPower" and stat ~= "healPower" or type(value) ~= "number" then
							error("ItemSets: " .. row.name .. " has a bad stat " .. tostring(stat), 2)
						end
					end
					set.stats[#set.stats + 1] = {pieces = pieces, values = stats}
				end
			end
			for _ in pairs(row.tiers) do
				tierCount = tierCount - 1
			end
			for _ in pairs(row.stats or {}) do
				tierCount = tierCount - 1
			end
			if tierCount ~= 0 then
				error("ItemSets: " .. row.name .. " has a tier above its piece count", 2)
			end
			sets[i] = set
		end
	end
	compile()

	local function isHero(unit)
		return unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function heldTypes(unit, leaving)
		local held = {}
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and item ~= leaving then
				held[GetItemTypeId(item)] = true
			end
		end
		return held
	end

	local function setTooltip(unit, state, set, level)
		local current = state.tooltips[set.tooltip] or 0
		if level == current then
			return
		end
		-- The old level's aura buff lingers after a level change unless removed.
		if current > 0 then
			UnitRemoveAbility(unit, set.buffs[current])
		end
		if level == 0 then
			UnitRemoveAbility(unit, set.tooltip)
			state.tooltips[set.tooltip] = nil
			return
		end
		if current == 0 then
			UnitAddAbility(unit, set.tooltip)
		end
		SetUnitAbilityLevel(unit, set.tooltip, level)
		state.tooltips[set.tooltip] = level
	end

	function ItemSets.pieces(unit, leaving)
		local counts = {}
		local held = isHero(unit) and heldTypes(unit, leaving) or {}
		for i = 1, #sets do
			local set = sets[i]
			local pieces = 0
			for j = 1, #set.items do
				if held[set.items[j]] then
					pieces = pieces + 1
				end
			end
			counts[set.name] = pieces
		end
		return counts
	end

	-- Only the player's hero counts; any other unit loses what it was granted.
	function ItemSets.refresh(unit, leaving)
		local state = granted[unit]
		if state == nil then
			if not isHero(unit) then
				return
			end
			state = {abilities = {}, tooltips = {}}
			granted[unit] = state
		end
		local counts = ItemSets.pieces(unit, leaving)
		local wanted = {}
		for i = 1, #sets do
			local set = sets[i]
			local pieces = counts[set.name]
			setTooltip(unit, state, set, pieces)
			for j = 1, #set.tiers do
				if pieces >= set.tiers[j].pieces then
					wanted[set.tiers[j].ability] = true
				end
			end
		end
		local retry = false
		for i = 1, #bonuses do
			local id = bonuses[i]
			if wanted[id] and not state.abilities[id] then
				-- Fails while an item gives the same ability; a leaving item takes it away right after this event.
				if UnitAddAbility(unit, id) then
					state.abilities[id] = true
				elseif leaving ~= nil then
					retry = true
				end
			elseif not wanted[id] and state.abilities[id] then
				UnitRemoveAbility(unit, id)
				state.abilities[id] = nil
			end
		end
		if next(state.abilities) == nil and next(state.tooltips) == nil then
			granted[unit] = nil
		end
		if retry then
			local timer = CreateTimer()
			TimerStart(timer, 0.0, false, function()
				DestroyTimer(timer)
				ItemSets.refresh(unit)
			end)
		end
	end

	-- Spell and heal power of the set tiers, read by Stats on every recompute.
	function ItemSets.addStats(unit, totals, leaving)
		local counts = ItemSets.pieces(unit, leaving)
		for i = 1, #sets do
			local set = sets[i]
			for j = 1, #set.stats do
				if counts[set.name] >= set.stats[j].pieces then
					for stat, value in pairs(set.stats[j].values) do
						totals[stat] = totals[stat] + value
					end
				end
			end
		end
	end

	Stats.addSource(ItemSets.addStats)

	function ItemSets.init()
		for i = 1, #sets do
			for p = 0, bj_MAX_PLAYER_SLOTS - 1 do
				SetPlayerAbilityAvailable(Player(p), sets[i].tooltip, false)
			end
		end
		OnUnitDeindex(function()
			granted[GetIndexedUnit()] = nil
		end)
	end
end
ExpGold = {}

do
	-- Bounty gold of a creep of level L in (previous upTo, upTo]: rand(low, high) + L / divisor; none above the last bracket.
	ExpGold.BOUNTY = {
		{upTo = 10, low = 1.00, high = 2.00, divisor = 2.00},
		{upTo = 20, low = 4.00, high = 5.00, divisor = 1.80},
		{upTo = 30, low = 7.00, high = 9.00, divisor = 1.60},
		{upTo = 40, low = 12.00, high = 15.00, divisor = 1.40},
		{upTo = 60, low = 16.00, high = 20.00, divisor = 1.30},
	}

	-- Neutral Aggressive types that give no XP and no gold: wisps, boss adds, chests, creep chain helpers.
	local excluded = {}

	function ExpGold.exclude(code)
		excluded[FourCC(code)] = true
	end

	function ExpGold.excluded(typeId)
		return excluded[typeId] == true
	end

	for _, code in ipairs({"n00X", "n011", "n012", "n013", "n014", "n015", "e002", "h024", "h027", "h028", "h026", "h025", "uplg", "n00L"}) do
		ExpGold.exclude(code)
	end

	function ExpGold.bounty(level, random)
		if level <= 0 then
			return 0.00
		end
		for i = 1, #ExpGold.BOUNTY do
			local b = ExpGold.BOUNTY[i]
			if level <= b.upTo then
				return random(b.low, b.high) + level / b.divisor
			end
		end
		return 0.00
	end
end

-- Trigger: Exp Init
function Trig_Exp_InitActions()
	-- The rate of experience gain can depend on the number of players in the game
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (GetPlayerController(ConvertedPlayer(GetForLoopIndexA())) == MAP_CONTROL_USER) then
			udg_PlayerNumber = udg_PlayerNumber + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	udg_ExpGain = 0.93 + (0.07 * I2R(udg_PlayerNumber))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, " ")
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "|cffffcc00Experience Rate - " .. (R2S(udg_ExpGain * 100.00) .. "%"))
	DisplayTimedTextToForce(GetPlayersAll(), 60.00, "|cff999999for more info, use command: -gameinfo|r")
end

function InitTrig_Exp_Init()
	gg_trg_Exp_Init = CreateTrigger()
	TriggerAddAction(gg_trg_Exp_Init, Trig_Exp_InitActions)
end

-- Trigger: Exp onDie Lisener
function Trig_Exp_onDie_LisenerConditions()
	return IsUnitType(GetDyingUnit(), UNIT_TYPE_HERO) == false and GetOwningPlayer(GetDyingUnit()) == Player(PLAYER_NEUTRAL_AGGRESSIVE) and not ExpGold.excluded(GetUnitTypeId(GetDyingUnit()))
end

function Trig_Exp_onDie_LisenerFunc021002003()
	return (IsUnitEnemy(GetFilterUnit(), Player(PLAYER_NEUTRAL_AGGRESSIVE)) == true) and ((IsUnitType(GetFilterUnit(), UNIT_TYPE_HERO) == true) and ((IsUnitAliveBJ(GetFilterUnit()) == true) and (IsUnitIllusionBJ(GetFilterUnit()) == false)))
end

function Trig_Exp_onDie_LisenerFunc027A()
	if GetUnitLevel(udg_TempUnit1) == GetUnitLevel(GetEnumUnit()) then
		udg_ExpPointR = udg_ExpPointR * 1.00
	else
		if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 1)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 1)) then
			udg_ExpPointR = udg_ExpPointR * 0.95
		else
			if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 2)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 2)) then
				udg_ExpPointR = udg_ExpPointR * 0.90
			else
				if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 3)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 3)) then
					udg_ExpPointR = udg_ExpPointR * 0.85
				else
					if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 4)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 4)) then
						udg_ExpPointR = udg_ExpPointR * 0.80
					else
						if (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) + 5)) or (GetUnitLevel(udg_TempUnit1) == (GetUnitLevel(GetEnumUnit()) - 5)) then
							udg_ExpPointR = udg_ExpPointR * 0.75
						else
							udg_ExpPointR = 0.00
						end
					end
				end
			end
		end
	end
	udg_TempInt = GetConvertedPlayerId(GetOwningPlayer(GetEnumUnit()))
	if GetUnitTypeId(GetEnumUnit()) ~= FourCC("U002") then
		udg_ExpGainINT2 = R2I(udg_ExpPointR)
		AdjustPlayerStateBJ(R2I(udg_Bounty), ConvertedPlayer(udg_TempInt), PLAYER_STATE_RESOURCE_GOLD)
		AddHeroXPSwapped(udg_ExpGainINT2, GetEnumUnit(), true)
		if GetOwningPlayer(GetEnumUnit()) == GetLocalPlayer() then
			CreateTextTagLocBJ("|cFFFFC850+" .. (I2S(R2I(udg_Bounty)) .. " Gold"), udg_TempPoint[2], 0, 7.00, 100.00, 100.00, 100.00, 0)
			SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
			SetTextTagPermanent(GetLastCreatedTextTag(), false)
			SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
			SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
			CreateTextTagLocBJ("|cFF660C6A+" .. (I2S(udg_ExpGainINT2) .. " Exp"), udg_TempPoint[2], 50.00, 8.00, 100.00, 100.00, 100.00, 0)
			SetTextTagVelocityBJ(GetLastCreatedTextTag(), 80.00, 90)
			SetTextTagPermanent(GetLastCreatedTextTag(), false)
			SetTextTagLifespan(GetLastCreatedTextTag(), 3.00)
			SetTextTagFadepoint(GetLastCreatedTextTag(), 2.50)
		end
	end
end

function Trig_Exp_onDie_LisenerActions()
	udg_TempUnit1 = GetDyingUnit()
	udg_TempPoint[2] = GetUnitLoc(udg_TempUnit1)
	-- Setting the gold gained by the kill.
	udg_Bounty = ExpGold.bounty(GetUnitLevel(udg_TempUnit1), GetRandomReal)
	udg_BountyExpGroup = YDWEGetUnitsInRangeOfLocMatchingNull(900.00, udg_TempPoint[2], Condition(Trig_Exp_onDie_LisenerFunc021002003))
	-- Setting the exp gained by the kill.
	udg_ExpPoint = GetRandomInt(R2I(GetUnitLevel(udg_TempUnit1) / 2), GetUnitLevel(udg_TempUnit1)) + ((R2I((R2I(GetUnitStateSwap(UNIT_STATE_MAX_LIFE, udg_TempUnit1)) + R2I(GetUnitStateSwap(UNIT_STATE_MAX_MANA, udg_TempUnit1))) / 15)) + (GetUnitLevel(udg_TempUnit1) * 2))
	udg_ExpPointR = I2R(udg_ExpPoint) * udg_ExpGain
	udg_ExpGainINT1 = R2I(udg_ExpPointR)
	-- Checks the level difference. If it's too big the hero don't get any exp points.
	ForGroupBJ(udg_BountyExpGroup, Trig_Exp_onDie_LisenerFunc027A)
	DestroyGroup(udg_BountyExpGroup)
	RemoveLocation(udg_TempPoint[2])
end

function InitTrig_Exp_onDie_Lisener()
	gg_trg_Exp_onDie_Lisener = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Exp_onDie_Lisener, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Exp_onDie_Lisener, Condition(Trig_Exp_onDie_LisenerConditions))
	TriggerAddAction(gg_trg_Exp_onDie_Lisener, Trig_Exp_onDie_LisenerActions)
end
-- Trigger: Bound Setup
--
-- Default melee game initialization for all players
function Trig_Bound_SetupActions()
	-- IB_FloatingTextLifeTime sets the duration of the Floating Text
	-- IB_FloatingTextLifeTimeFade sets the fading duration of the Floating Text, it is suggested this value should be half the IB_FloatingTextLifeTime value
	-- IB_FloatingTextSpeed sets the speed of the Floating Text
	-- IB_WarningMessage sets the message that would appear for the Floating Text, you should leave a space at end of the message
	-- ----------
	-- DATA CONFIGURABLES
	udg_IB_FloatingTextLifeTime = 3.00
	udg_IB_FloatingTextLifeTimeFade = 1.50
	udg_IB_FloatingTextSpeed = 32.00
	-- END OF DATA CONFIGURABLES
	-- ----------
	-- MISC CONFIGURABLES
	udg_MessageColor = "|cffffcc00"
	udg_IB_WarningMessage = "This item *bound* to: "
	-- END OF MISC CONFIGURABLES
	-- ----------
	udg_PlayerColor[1] = "|CFFFF0303"
	udg_PlayerColor[2] = "|CFF0042FF"
	udg_PlayerColor[3] = "|CFF1CB619"
	udg_PlayerColor[4] = "|CFF540081"
	udg_PlayerColor[5] = "|CFFFFFF01"
	udg_PlayerColor[6] = "|CFFFE8A0E"
	udg_PlayerColor[7] = "|CFF20C000"
	udg_PlayerColor[8] = "|CFFE55BB0"
	udg_PlayerColor[9] = "|CFF959697"
	udg_PlayerColor[10] = "|CFF7EBFF1"
	udg_PlayerColor[11] = "|CFF106246"
	udg_PlayerColor[12] = "|CFF4E2A04"
end

function InitTrig_Bound_Setup()
	gg_trg_Bound_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Bound_Setup, Trig_Bound_SetupActions)
end

Stats.define("I00H", {spellPower = 0.05, healPower = 0.05})
Stats.define("I000", {spellPower = 0.10})
Stats.define("I031", {spellPower = 0.06})
Stats.define("I02M", {spellPower = 0.02})
Stats.define("I02G", {healPower = 0.10})
Stats.define("I00B", {healPower = 0.10})
Stats.define("I03B", {spellPower = 0.08})
Stats.define("I03C", {healPower = 0.08})
Stats.define("I03R", {spellPower = 0.10})
Stats.define("I03S", {spellPower = 0.06})
Stats.define("I03W", {spellPower = 0.08})
Stats.define("I504", {spellPower = 0.09})
Stats.define("I505", {healPower = 0.09})
Stats.define("I513", {spellPower = 0.05})
Stats.define("I514", {healPower = 0.09})
Stats.define("I515", {spellPower = 0.08, healPower = 0.05})
Stats.define("I520", {healPower = 0.10})
Stats.define("I58A", {spellPower = 0.03, healPower = 0.03})
Stats.define("I591", {spellPower = 0.05})
-- Unit custom value belongs to UnitDex; respawn slots are kept here, keyed by unit.
CreepRespawnSlot = {}
CreepRespawn = {}

do
	local noSlot = {}

	function CreepRespawn.exclude(code)
		noSlot[FourCC(code)] = true
	end

	function CreepRespawn.excluded(typeId)
		return noSlot[typeId] == true
	end

	-- Bosses, boss adds and chests never get a slot of their own.
	for _, code in ipairs({"n004", "n00G", "n00E", "n008", "n00I", "n00N", "n00Y", "n00W", "n00X", "e002", "n010", "n00Z", "n011", "n012", "n013", "n014", "n015", "n000", "ndqp", "nsw3", "nfov", "n5G0"}) do
		CreepRespawn.exclude(code)
	end

	-- A creep chain helper (spawned by a creep's death, e.g. a bone pile): no slot of its own, no XP, no gold, no drop row.
	function CreepRespawn.helper(code)
		CreepRespawn.exclude(code)
		ExpGold.exclude(code)
		for i = 1, #((Drops and Drops.creeps) or {}) do
			assert(Drops.creeps[i].unit ~= code, "CreepRespawn.helper: " .. code .. " has a Drops row")
		end
	end

	function CreepRespawn.slotOf(unit)
		return CreepRespawnSlot[unit]
	end

	function CreepRespawn.died(unit, now)
		local slot = CreepRespawnSlot[unit]
		if slot ~= nil then
			udg_Respmob_baza_timer_life[slot] = now + udg_Respmob_baza_timelife[slot]
		end
		return slot
	end

	-- The slot follows a scripted chain (creep -> helper -> risen unit); its timer runs only once the last link is dead.
	function CreepRespawn.handOff(from, to)
		local slot = CreepRespawnSlot[from]
		if slot == nil or to == nil or CreepRespawnSlot[to] ~= nil then
			return nil
		end
		CreepRespawnSlot[from] = nil
		CreepRespawnSlot[to] = slot
		udg_Respmob_baza_unit[slot] = to
		udg_Respmob_baza_timer_life[slot] = 0.00
		Difficulty.removeCreep(from)
		Difficulty.addCreep(to)
		return slot
	end
end

-- Trigger: Respmob start
function Trig_Respmob_startActions()
	-- Время (в секундах), в течении которого воскрешается моб 0 уровня
	udg_Respmob_time = 25.00
	-- Время (в секундах), прибавляемое ко времени воскрешения моба за каждый его уровень
	udg_Respmob_time_level = 0.10
	-- Список игроков, мобы которых будут возрождаться
	ConditionalTriggerExecute(gg_trg_Respmob_start_resp_pleer)
	-- Список игроков, на глазах которых мобы не могут возрождаться
	ConditionalTriggerExecute(gg_trg_Respmob_start_game_pleer)
	-- Способность, которая не даёт юниту возможность возрождаться
	udg_Respmob_dont_spell = FourCC("ANcl")
	-- Нижеуказанное значение отвечает за частоту перепроверок информации о юнитах
	-- Высокое значение приводит к редкой проверке того, готов ли юнит к возрождению
	-- Но низкое значение требует больше внимания и чаще заставляет обдумывать иногда ненужные периоды
	-- Мы рекомендуем значения от 1.5 до 6.0 -))
	-- Если размер вашей карты большой и точность воскрешения юнита не так важна то используйте более высокое значение
	udg_Respmob_chastota = 5.00
	-- И некоторый код, логику которого знать не так важно ;-)
	ConditionalTriggerExecute(gg_trg_Respmob_avtostart)
	TriggerRegisterTimerEventPeriodic(gg_trg_Respmob_gametime, udg_Respmob_chastota)
	EnableTrigger(gg_trg_Respmob_dead)
end

function InitTrig_Respmob_start()
	gg_trg_Respmob_start = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start, Trig_Respmob_startActions)
end

-- Trigger: Respmob start resp pleer
--
-- Respmob_pleer_resp_int - количество игроков, юниты которых будут возрождаться
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
function Trig_Respmob_start_resp_pleerActions()
	-- Добавляем в список нейтрально-враждебного
	if true then
		udg_Respmob_pleer_resp_int = udg_Respmob_pleer_resp_int + 1
		udg_Respmob_pleer_resp[udg_Respmob_pleer_resp_int] = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	end
end

function InitTrig_Respmob_start_resp_pleer()
	gg_trg_Respmob_start_resp_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_resp_pleer, Trig_Respmob_start_resp_pleerActions)
end

-- Trigger: Respmob start game pleer
--
-- Respmob_pleer_game_int - количество игроков, юниты которых не должны видеть воскрешение юнитов
-- Дабы добавить нового игрока скопируйте одну команду из IF и замените игрока на нужного
function Trig_Respmob_start_game_pleerActions()
	for i = 0, bj_MAX_PLAYER_SLOTS - 1 do
		if GetPlayerController(Player(i)) == MAP_CONTROL_USER then
			udg_Respmob_pleer_game_int = udg_Respmob_pleer_game_int + 1
			udg_Respmob_pleer_game[udg_Respmob_pleer_game_int] = Player(i)
		end
	end
end

function InitTrig_Respmob_start_game_pleer()
	gg_trg_Respmob_start_game_pleer = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_start_game_pleer, Trig_Respmob_start_game_pleerActions)
end

-- Trigger: Respmob avtostart
--
-- Выберается каждый юнит из юнитов игроков, юниты которых способны на возрождение.
-- Если юнит не является владельцем способности, не позволяющей ему возрождаться - создаётся новый тип возрождаемого юнита а целочисленное значение выбранного юнита принимает роль индексации на его ячейку в системе.
function Trig_Respmob_avtostartFunc002Func001A()
	if not CreepRespawn.excluded(GetUnitTypeId(GetEnumUnit())) then
		udg_Respmob_avto_unit_int = udg_Respmob_avto_unit_int + 1
		CreepRespawnSlot[GetEnumUnit()] = udg_Respmob_avto_unit_int
		udg_Respmob_baza_angle[udg_Respmob_avto_unit_int] = GetUnitFacing(GetEnumUnit())
		udg_Respmob_baza_location[udg_Respmob_avto_unit_int] = GetUnitLoc(GetEnumUnit())
		udg_Respmob_baza_pleer[udg_Respmob_avto_unit_int] = GetOwningPlayer(GetEnumUnit())
		udg_Respmob_baza_timelife[udg_Respmob_avto_unit_int] = udg_Respmob_time + (I2R(GetUnitLevel(GetEnumUnit())) * udg_Respmob_time_level)
		udg_Respmob_baza_timer_life[udg_Respmob_avto_unit_int] = 0.00
		udg_Respmob_baza_type[udg_Respmob_avto_unit_int] = GetUnitTypeId(GetEnumUnit())
		udg_Respmob_baza_unit[udg_Respmob_avto_unit_int] = GetEnumUnit()
		Difficulty.addCreep(GetEnumUnit())
	end
end

function Trig_Respmob_avtostartActions()
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_pleer_game_int then break end
		ForceAddPlayerSimple(udg_Respmob_pleer_game[udg_Respmob_A], udg_Respmob_pleer_game_group)
		udg_Respmob_A = udg_Respmob_A + 1
	end
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_pleer_resp_int then break end
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, udg_Respmob_pleer_resp[udg_Respmob_A], nil)
		ForGroup(g, Trig_Respmob_avtostartFunc002Func001A)
		DestroyGroup(g)
		udg_Respmob_A = udg_Respmob_A + 1
	end
end

function InitTrig_Respmob_avtostart()
	gg_trg_Respmob_avtostart = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_avtostart, Trig_Respmob_avtostartActions)
end

-- Trigger: Respmob units life
function Trig_Respmob_units_lifeFunc002Func001Func002A()
	if IsLocationVisibleToPlayer(udg_Respmob_baza_location[udg_Respmob_A], GetEnumPlayer()) == true then
		udg_Respmob_boolen_life = false
	end
end

function Trig_Respmob_units_lifeActions()
	udg_Respmob_trigger_boolean = true
	udg_Respmob_A = 1
	while true do
		if udg_Respmob_A > udg_Respmob_avto_unit_int then break end
		if (udg_Respmob_baza_timer_life[udg_Respmob_A] > 0.00) and (udg_Respmob_gametime >= udg_Respmob_baza_timer_life[udg_Respmob_A]) then
			udg_Respmob_boolen_life = true
			ForForce(udg_Respmob_pleer_game_group, Trig_Respmob_units_lifeFunc002Func001Func002A)
			if udg_Respmob_boolen_life == true then
				ConditionalTriggerExecute(gg_trg_Respmob_life)
			end
			TriggerSleepAction(0.10)
		end
		udg_Respmob_A = udg_Respmob_A + 1
	end
	udg_Respmob_trigger_boolean = false
end

function InitTrig_Respmob_units_life()
	gg_trg_Respmob_units_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_units_life, Trig_Respmob_units_lifeActions)
end

-- Trigger: Respmob dead
function Trig_Respmob_deadConditions()
	return CreepRespawnSlot[GetDyingUnit()] ~= nil
end

function Trig_Respmob_deadActions()
	CreepRespawn.died(GetDyingUnit(), udg_Respmob_gametime)
end

function InitTrig_Respmob_dead()
	gg_trg_Respmob_dead = CreateTrigger()
	DisableTrigger(gg_trg_Respmob_dead)
	TriggerRegisterAnyUnitEventBJ(gg_trg_Respmob_dead, EVENT_PLAYER_UNIT_DEATH)
	TriggerAddCondition(gg_trg_Respmob_dead, Condition(Trig_Respmob_deadConditions))
	TriggerAddAction(gg_trg_Respmob_dead, Trig_Respmob_deadActions)
end

-- Trigger: Respmob life
function Trig_Respmob_lifeActions()
	CreepRespawnSlot[udg_Respmob_baza_unit[udg_Respmob_A]] = nil
	Difficulty.removeCreep(udg_Respmob_baza_unit[udg_Respmob_A])
	RemoveUnit(udg_Respmob_baza_unit[udg_Respmob_A])
	CreateNUnitsAtLoc(1, udg_Respmob_baza_type[udg_Respmob_A], udg_Respmob_baza_pleer[udg_Respmob_A], udg_Respmob_baza_location[udg_Respmob_A], udg_Respmob_baza_angle[udg_Respmob_A])
	udg_Respmob_baza_unit[udg_Respmob_A] = GetLastCreatedUnit()
	CreepRespawnSlot[GetLastCreatedUnit()] = udg_Respmob_A
	Difficulty.addCreep(GetLastCreatedUnit())
	udg_Respmob_baza_timer_life[udg_Respmob_A] = 0.00
end

function InitTrig_Respmob_life()
	gg_trg_Respmob_life = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_life, Trig_Respmob_lifeActions)
end

-- Trigger: Respmob gametime
function Trig_Respmob_gametimeActions()
	udg_Respmob_gametime = udg_Respmob_gametime + udg_Respmob_chastota
	if udg_Respmob_trigger_boolean == false then
		ConditionalTriggerExecute(gg_trg_Respmob_units_life)
	end
end

function InitTrig_Respmob_gametime()
	gg_trg_Respmob_gametime = CreateTrigger()
	TriggerAddAction(gg_trg_Respmob_gametime, Trig_Respmob_gametimeActions)
end
Craft = {}

do
	local EFFECT = "Abilities\\Spells\\Human\\Polymorph\\PolyMorphDoneGround.mdl"

	-- The first recipe in this order whose needs are all held wins.
	local RECIPES = {
		{result = "I01J", needs = {{"I01F", 3}, {"I01B", 1}}},
		{result = "I01I", needs = {{"I01H", 2}, {"I01Z", 1}, {"I016", 1}}},
		{result = "I01K", needs = {{"I01G", 2}, {"I01C", 1}}},
		{result = "I01E", needs = {{"I01K", 2}, {"I01I", 1}, {"I01J", 1}, {"I00K", 1}, {"I022", 1}, {"I020", 1}}},
		{result = "I01L", needs = {{"I016", 1}, {"I01I", 1}, {"I01J", 3}, {"I008", 1}, {"I01M", 1}}},
		{result = "I01O", needs = {{"I018", 5}, {"I01I", 2}, {"I00F", 1}, {"I01N", 1}, {"I016", 1}}},
		{result = "I01Q", needs = {{"I01V", 5}, {"I020", 2}, {"I01T", 1}, {"I00I", 1}}},
		{result = "I01R", needs = {{"I01S", 1}, {"I01P", 2}, {"I020", 1}, {"I01U", 6}, {"I023", 1}}},
		{result = "I021", needs = {{"I01A", 1}, {"I01K", 3}, {"I01V", 3}, {"I020", 1}, {"I009", 1}}},
		{result = "I024", needs = {{"I025", 1}, {"I01J", 4}, {"I016", 3}, {"I020", 1}}},
		{result = "I01V", needs = {{"I01U", 3}, {"I01D", 1}}},
		{result = "I02B", needs = {{"I02S", 1}, {"I01K", 5}, {"I01I", 2}, {"I020", 2}, {"I023", 2}}},
		{result = "I02M", needs = {{"I02V", 1}, {"I016", 5}, {"I01I", 5}, {"I020", 2}, {"I00B", 1}}},
		{result = "I02O", needs = {{"I02T", 1}, {"I023", 2}, {"I01K", 3}, {"I020", 1}, {"I02U", 1}}},
		{result = "I02N", needs = {{"I02R", 1}, {"I016", 3}, {"I01I", 4}, {"I020", 1}, {"I008", 1}}},
		{result = "I027", needs = {{"I02W", 1}, {"I01J", 4}, {"I01I", 2}, {"I020", 2}, {"I00K", 1}, {"I01K", 2}}},
		{result = "I028", needs = {{"I02X", 1}, {"I023", 3}, {"I01V", 1}, {"I020", 1}, {"I006", 1}, {"I01K", 3}}},
		{result = "I026", needs = {{"I02Q", 1}, {"I01J", 3}, {"I016", 2}, {"I020", 1}, {"I00F", 1}}},
		{result = "I03E", needs = {{"I03M", 1}, {"I03I", 10}, {"I01Y", 2}, {"I020", 2}}},
		{result = "I03S", needs = {{"I03Z", 1}, {"I03J", 1}, {"I03I", 8}, {"I01I", 4}, {"I01Y", 2}}},
		{result = "I03V", needs = {{"I040", 1}, {"I03K", 2}, {"I03I", 8}, {"I01X", 3}}},
		{result = "I03O", needs = {{"I041", 1}, {"I03L", 1}, {"I03I", 10}, {"I01Y", 3}}},
		{result = "I511", needs = {{"I550", 1}, {"I543", 1}, {"I540", 14}, {"I01Y", 4}}},
		{result = "I515", needs = {{"I551", 1}, {"I542", 4}, {"I540", 12}, {"I01I", 5}, {"I01W", 2}}},
		{result = "I517", needs = {{"I552", 1}, {"I541", 4}, {"I540", 12}, {"I01X", 4}}},
		{result = "I03B", needs = {{"I044", 1}, {"I031", 1}, {"I03I", 8}, {"I01W", 2}, {"I020", 1}}},
		{result = "I03D", needs = {{"I045", 1}, {"I034", 1}, {"I03I", 8}, {"I01X", 2}, {"I020", 1}}},
		{result = "I501", needs = {{"I553", 1}, {"I043", 1}, {"I540", 14}, {"I01Y", 4}, {"I020", 1}}},
		{result = "I504", needs = {{"I554", 1}, {"I031", 1}, {"I540", 12}, {"I01W", 3}, {"I020", 1}}},
		{result = "I506", needs = {{"I555", 1}, {"I034", 1}, {"I540", 12}, {"I01X", 3}, {"I020", 1}}},
		{result = "I01Y", needs = {{"I046", 1}, {"I01K", 3}, {"I023", 1}}},
		{result = "I01X", needs = {{"I047", 1}, {"I01J", 3}, {"I016", 2}}},
		{result = "I01W", needs = {{"I048", 1}, {"I01V", 3}, {"I023", 1}}},
		{result = "I03N", needs = {{"I560", 1}, {"I03I", 10}, {"I01Y", 3}, {"I01W", 1}, {"I020", 1}}},
		{result = "I03R", needs = {{"I561", 1}, {"I03I", 10}, {"I01W", 2}, {"I01I", 3}, {"I020", 1}}},
		{result = "I03U", needs = {{"I562", 1}, {"I03I", 10}, {"I01W", 2}, {"I01X", 2}, {"I020", 1}}},
		{result = "I510", needs = {{"I563", 1}, {"I540", 14}, {"I01Y", 4}, {"I01W", 1}, {"I020", 1}}},
		{result = "I513", needs = {{"I564", 1}, {"I540", 12}, {"I01I", 4}, {"I01W", 2}, {"I020", 1}}},
		{result = "I516", needs = {{"I565", 1}, {"I540", 12}, {"I541", 2}, {"I01X", 4}, {"I020", 1}}},
		{result = "I590", needs = {{"I593", 1}, {"I596", 1}, {"I01K", 4}}},
		{result = "I591", needs = {{"I594", 1}, {"I596", 1}, {"I01I", 3}}},
		{result = "I592", needs = {{"I595", 1}, {"I596", 1}, {"I01J", 4}}},
	}

	local function isRawcode(code)
		return type(code) == "string" and code:match("^I%w%w%w$") ~= nil
	end

	local function needsKey(needs)
		local parts = {}
		for i = 1, #needs do
			parts[i] = needs[i][1] .. "x" .. needs[i][2]
		end
		table.sort(parts)
		return table.concat(parts, ",")
	end

	function Craft.compile(rows)
		local list, byResult, byNeeds = {}, {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Craft: recipe " .. i .. " (" .. tostring(row.result) .. ")"
			if not isRawcode(row.result) then
				error(name .. ": result is not an item rawcode", 2)
			end
			if byResult[row.result] ~= nil then
				error(name .. ": same result as recipe " .. byResult[row.result], 2)
			end
			byResult[row.result] = i
			if type(row.needs) ~= "table" or #row.needs == 0 then
				error(name .. ": no ingredients", 2)
			end
			local recipe = {index = i, code = row.result, result = FourCC(row.result), needs = {}, effect = row.effect or EFFECT}
			local seen = {}
			for j = 1, #row.needs do
				local code, count = row.needs[j][1], row.needs[j][2]
				if not isRawcode(code) then
					error(name .. ": ingredient " .. tostring(code) .. " is not an item rawcode", 2)
				end
				if math.type(count) ~= "integer" or count < 1 then
					error(name .. ": " .. code .. " count must be a positive integer", 2)
				end
				if seen[code] then
					error(name .. ": " .. code .. " listed twice", 2)
				end
				seen[code] = true
				recipe.needs[j] = {code = code, typeId = FourCC(code), count = count}
			end
			local key = needsKey(row.needs)
			if byNeeds[key] ~= nil then
				error(name .. ": same ingredients as recipe " .. byNeeds[key], 2)
			end
			byNeeds[key] = i
			list[i] = recipe
		end
		-- A result that is (indirectly) its own ingredient would craft forever.
		local state = {}
		local function visit(code, path)
			if state[code] == "done" then
				return
			end
			if state[code] == "open" then
				error("Craft: recipe cycle through " .. path, 3)
			end
			state[code] = "open"
			local index = byResult[code]
			if index ~= nil then
				local needs = rows[index].needs
				for j = 1, #needs do
					visit(needs[j][1], path .. " <- " .. needs[j][1])
				end
			end
			state[code] = "done"
		end
		for i = 1, #rows do
			visit(rows[i].result, rows[i].result)
		end
		return list
	end

	local recipes = Craft.compile(RECIPES)
	Craft.recipes = recipes

	-- Slots are consumed in list order; an item with 0 charges counts as one.
	function Craft.match(list, slots)
		local held = {}
		for i = 1, #slots do
			local entry = slots[i]
			held[entry.typeId] = (held[entry.typeId] or 0) + math.max(entry.charges, 1)
		end
		for i = 1, #list do
			local recipe = list[i]
			local complete = true
			for j = 1, #recipe.needs do
				local need = recipe.needs[j]
				if (held[need.typeId] or 0) < need.count then
					complete = false
					break
				end
			end
			if complete then
				local plan = {}
				for j = 1, #recipe.needs do
					local need = recipe.needs[j]
					local remaining = need.count
					for k = 1, #slots do
						if remaining == 0 then
							break
						end
						local entry = slots[k]
						if entry.typeId == need.typeId then
							local units = math.max(entry.charges, 1)
							local take = math.min(units, remaining)
							plan[#plan + 1] = {slot = entry, take = take, remove = take == units}
							remaining = remaining - take
						end
					end
				end
				return recipe, plan
			end
		end
		return nil
	end

	local function collect(slots, unit, owner)
		if unit == nil then
			return
		end
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil then
				slots[#slots + 1] = {typeId = GetItemTypeId(item), charges = GetItemCharges(item), owner = owner, slot = slot, item = item}
			end
		end
	end

	-- The hero and the pet craft together into the hero; any other unit crafts alone.
	local function crafterOf(unit)
		local pid = GetConvertedPlayerId(GetOwningPlayer(unit))
		local hero, pet = udg_HeroPlayer[pid], udg_Pet[pid]
		if hero ~= nil and (unit == hero or unit == pet) then
			return hero, pet
		end
		return unit, nil
	end

	local function consume(plan)
		for i = 1, #plan do
			local step = plan[i]
			local item = step.slot.item
			if step.remove then
				RemoveItem(item)
			else
				SetItemCharges(item, GetItemCharges(item) - step.take)
			end
		end
	end

	-- Each pass rescans the slots, so a craft nested in the result's pickup never leaves stale data behind.
	function Craft.run(unit)
		while true do
			local hero, pet = crafterOf(unit)
			local slots = {}
			collect(slots, hero, "hero")
			collect(slots, pet, "pet")
			local recipe, plan = Craft.match(recipes, slots)
			if recipe == nil then
				return
			end
			consume(plan)
			-- Created at the hero's feet, where it stays when the inventory is full.
			local result = CreateItem(recipe.result, GetUnitX(hero), GetUnitY(hero))
			Items.bind(result, GetOwningPlayer(hero))
			UnitAddItem(hero, result)
			DestroyEffect(AddSpecialEffectTarget(recipe.effect, hero, "origin"))
		end
	end

	function Craft.unknownItems(list)
		local unknown = {}
		local checked = {}
		local function probe(code, typeId)
			if checked[code] then
				return
			end
			checked[code] = true
			local item = CreateItem(typeId, 0, 0)
			if item == nil then
				unknown[#unknown + 1] = code
			else
				RemoveItem(item)
			end
		end
		for i = 1, #list do
			probe(list[i].code, list[i].result)
			for j = 1, #list[i].needs do
				probe(list[i].needs[j].code, list[i].needs[j].typeId)
			end
		end
		return unknown
	end

	function Craft.init()
		local unknown = Craft.unknownItems(recipes)
		if #unknown > 0 then
			error("Craft: unknown item types " .. table.concat(unknown, ", "))
		end
	end
end
Items = {}

do
	local PET = FourCC("U002")
	local GOLD = "|cffffcc00"
	local SWEEP_PERIOD = 30.0

	local EQUIPMENT_SLOTS = {
		{slot = "helmet", itemType = ITEM_TYPE_PERMANENT, level = 0},
		{slot = "chest", itemType = ITEM_TYPE_PERMANENT, level = 1},
		{slot = "boots", itemType = ITEM_TYPE_PERMANENT, level = 2},
		{slot = "cloak", itemType = ITEM_TYPE_CHARGED, level = 0},
		{slot = "oneHand", itemType = ITEM_TYPE_CHARGED, level = 1},
		{slot = "shield", itemType = ITEM_TYPE_CHARGED, level = 2},
		{slot = "twoHand", itemType = ITEM_TYPE_CHARGED, level = 3},
		{slot = "gloves", itemType = ITEM_TYPE_POWERUP, level = 0},
		{slot = "ring", itemType = ITEM_TYPE_POWERUP, level = 1},
		{slot = "amulet", itemType = ITEM_TYPE_POWERUP, level = 2},
		{slot = "belt", itemType = ITEM_TYPE_POWERUP, level = 3},
	}

	-- Counts include the picked item; the first rule whose counts are all reached rejects it.
	local EQUIPMENT_RULES = {
		helmet = {{need = {{"helmet", 2}}, message = "|cffffcc00You can only equip one type of this item. (Helmet)|r"}},
		chest = {{need = {{"chest", 2}}, message = "|cffffcc00Only one type of this item can be equipped. (Chest)|r"}},
		boots = {{need = {{"boots", 2}}, message = "|cffffcc00Only one type of this item can be equipped. (Boots)|r"}},
		cloak = {{need = {{"cloak", 2}}, message = "|cffffcc00You can only equip one type of this item. (Cloak)|r"}},
		oneHand = {
			{need = {{"oneHand", 3}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
			{need = {{"twoHand", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
			{need = {{"oneHand", 2}, {"shield", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right or left hand)|r"},
		},
		twoHand = {
			{need = {{"twoHand", 2}}, message = "|cffffcc00You can only equip one type of this item. (Right and left hand)|r"},
			{need = {{"oneHand", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right and left hand)|r"},
			{need = {{"shield", 1}}, message = "|cffffcc00You can only equip one type of this item. (Right and left hand)|r"},
		},
		shield = {
			{need = {{"shield", 2}}, message = "|cffffcc00You can only equip one type of this item. (Left hand)|r"},
			{need = {{"oneHand", 2}}, message = "|cffffcc00You can only equip one type of this item. (Left hand)|r"},
			{need = {{"twoHand", 1}}, message = "|cffffcc00You can only equip one type of this item. (Left hand)|r"},
		},
		gloves = {{need = {{"gloves", 2}}, message = "|cffffcc00You can only equip one type of this item. (Gloves)|r"}},
		ring = {{need = {{"ring", 3}}, message = "|cffffcc00Only two types of this item can be equipped. (Ring)|r"}},
		amulet = {{need = {{"amulet", 2}}, message = "|cffffcc00You can only equip one type of this item. (Amulet)|r"}},
		belt = {{need = {{"belt", 2}}, message = "|cffffcc00You can only equip one type of this item. (Belt)|r"}},
	}

	local HERO_ONLY_ITEMS = {
		{item = "I013", hero = "H00G", heroName = "Druid"},
	}

	-- A hero carries at most one of these in its slots.
	local UNIQUE_ITEMS = {"I03W", "I03X", "I03Y", "I520", "I521", "I522"}

	local heroOnly = nil
	local unique = nil
	local boundTo = {}
	local boundItems = {}
	local switching = {}
	local rejecting = {}
	local changedHandlers = {}

	local function heroOnlyItems()
		if heroOnly == nil then
			heroOnly = {}
			for i = 1, #HERO_ONLY_ITEMS do
				local entry = HERO_ONLY_ITEMS[i]
				heroOnly[FourCC(entry.item)] = {hero = FourCC(entry.hero), heroName = entry.heroName}
			end
		end
		return heroOnly
	end

	local function slotOf(item)
		local itemType, level = GetItemType(item), GetItemLevel(item)
		for i = 1, #EQUIPMENT_SLOTS do
			local entry = EQUIPMENT_SLOTS[i]
			if entry.level == level and entry.itemType == itemType then
				return entry.slot
			end
		end
		return nil
	end

	local function floatingText(unit, text)
		local tag = CreateTextTagUnitBJ(text, unit, 0, 10, 100.00, 100, 100.00, 0)
		SetTextTagVelocityBJ(tag, 32.00, GetRandomDirectionDeg())
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 3.00)
		SetTextTagFadepoint(tag, 1.50)
	end

	local function reject(unit, item, show)
		rejecting[item] = true
		UnitRemoveItem(unit, item)
		rejecting[item] = nil
		show()
	end

	-- A pet is held to its hero's level, or it would carry items up to its own higher level.
	local function levelFor(unit)
		if GetUnitTypeId(unit) == PET then
			local hero = udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
			if hero ~= nil then
				return GetHeroLevel(hero)
			end
		end
		return GetHeroLevel(unit)
	end

	local function requiredLevel(item)
		return R2I(GetWidgetLife(item))
	end

	local function showRequiredLevel(unit, item)
		floatingText(unit, GOLD .. "Required Level: |cFFD70000" .. I2S(requiredLevel(item)))
	end

	local function boundText(unit, item)
		local owner = boundTo[item]
		floatingText(unit, GOLD .. "This item *bound* to: " .. udg_PlayerColor[GetConvertedPlayerId(owner)] .. GetPlayerName(owner) .. "|r")
	end

	local function boundToOther(unit, item)
		local owner = boundTo[item]
		return owner ~= nil and owner ~= GetOwningPlayer(unit)
	end

	local function checkBound(unit, item)
		if not boundToOther(unit, item) then
			return true
		end
		reject(unit, item, function()
			boundText(unit, item)
		end)
		return false
	end

	local function checkLevel(unit, item)
		if levelFor(unit) >= requiredLevel(item) then
			return true
		end
		reject(unit, item, function()
			showRequiredLevel(unit, item)
		end)
		return false
	end

	local function checkEquipmentSlots(unit, item)
		local owner = GetOwningPlayer(unit)
		if unit ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] then
			return true
		end
		local rules = EQUIPMENT_RULES[slotOf(item) or ""]
		if rules == nil then
			return true
		end
		local counts = {}
		for i = 0, bj_MAX_INVENTORY - 1 do
			local held = UnitItemInSlot(unit, i)
			local slot = held ~= nil and slotOf(held) or nil
			if slot ~= nil then
				counts[slot] = (counts[slot] or 0) + 1
			end
		end
		for i = 1, #rules do
			local rule = rules[i]
			local reached = true
			for j = 1, #rule.need do
				if (counts[rule.need[j][1]] or 0) < rule.need[j][2] then
					reached = false
				end
			end
			if reached then
				reject(unit, item, function()
					DisplayTimedTextToPlayer(owner, 0, 0, 5.00, rule.message)
				end)
				return false
			end
		end
		return true
	end

	local function checkHeroClass(unit, item)
		local entry = heroOnlyItems()[GetItemTypeId(item)]
		if entry == nil or GetUnitTypeId(unit) == PET or GetUnitTypeId(unit) == entry.hero then
			return true
		end
		reject(unit, item, function()
			DisplayTextToPlayer(GetOwningPlayer(unit), 0, 0, "This item can only be equipped by " .. GOLD .. entry.heroName)
		end)
		return false
	end

	function Items.isUnique(typeId)
		if unique == nil then
			unique = {}
			for i = 1, #UNIQUE_ITEMS do
				unique[FourCC(UNIQUE_ITEMS[i])] = true
			end
		end
		return unique[typeId] == true
	end

	local function checkUnique(unit, item)
		local owner = GetOwningPlayer(unit)
		if unit ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] or not Items.isUnique(GetItemTypeId(item)) then
			return true
		end
		for i = 0, bj_MAX_INVENTORY - 1 do
			local held = UnitItemInSlot(unit, i)
			if held ~= nil and held ~= item and Items.isUnique(GetItemTypeId(held)) then
				reject(unit, item, function()
					DisplayTextToPlayer(owner, 0, 0, GOLD .. "You can equip only one |cffff8000Unique|r" .. GOLD .. " item.|r")
				end)
				return false
			end
		end
		return true
	end

	local VALIDATORS = {checkBound, checkLevel, checkEquipmentSlots, checkHeroClass, checkUnique}

	local function notify(unit, leaving)
		Stats.refresh(unit, leaving)
		ItemSets.refresh(unit, leaving)
		for i = 1, #changedHandlers do
			SafeCall(changedHandlers[i], unit)
		end
	end

	local function onPickup(unit)
		local item = GetManipulatedItem()
		if switching[unit] ~= nil then
			return
		end
		-- A charged item fully merged into a stack is already removed here; it still may complete a recipe.
		-- Item rules are for players; a respawned boss keeps the items Boss gives it.
		if UnitHasItem(unit, item) and GetPlayerController(GetOwningPlayer(unit)) == MAP_CONTROL_USER then
			for i = 1, #VALIDATORS do
				if not VALIDATORS[i](unit, item) then
					return
				end
			end
		end
		Craft.run(unit)
		GoldCoin_OnPickup(unit, item)
		notify(unit)
	end

	local function onDrop(unit)
		local item = GetManipulatedItem()
		if switching[unit] ~= nil or rejecting[item] then
			return
		end
		notify(unit, item)
	end

	-- FullInventory stores an item straight into a closed bag without a pickup event; it asks here first.
	function Items.admitsToBag(unit, item)
		if GetPlayerController(GetOwningPlayer(unit)) ~= MAP_CONTROL_USER then
			return true
		end
		if boundToOther(unit, item) then
			boundText(unit, item)
			return false
		end
		if levelFor(unit) < requiredLevel(item) then
			showRequiredLevel(unit, item)
			return false
		end
		return true
	end

	function Items.onChanged(handler)
		assert(type(handler) == "function", "Items.onChanged: handler must be a function")
		changedHandlers[#changedHandlers + 1] = handler
	end

	function Items.bind(item, owner)
		if item == nil or owner == nil then
			return
		end
		if boundTo[item] == nil then
			boundItems[#boundItems + 1] = item
		end
		boundTo[item] = owner
	end

	function Items.ownerOf(item)
		if item == nil then
			return nil
		end
		return boundTo[item]
	end

	-- Charges of a bound item never move into an item another player could keep: a load restores them from the code.
	function Items.mayStack(player, held, incoming)
		local owner = boundTo[incoming]
		if owner == nil then
			return true
		end
		return owner == player and (boundTo[held] == nil or boundTo[held] == owner)
	end

	function Items.stacked(held, incoming)
		if boundTo[held] == nil and boundTo[incoming] ~= nil then
			Items.bind(held, boundTo[incoming])
		end
	end

	function Items.boundTo(player)
		local list = {}
		for i = 1, #boundItems do
			local item = boundItems[i]
			if boundTo[item] == player and GetItemTypeId(item) ~= 0 then
				list[#list + 1] = item
			end
		end
		return list
	end

	-- A removed item reads as type 0; holding it in boundItems keeps its handle id from being recycled meanwhile.
	function Items.forgetRemoved()
		local kept = 0
		for i = 1, #boundItems do
			local item = boundItems[i]
			if GetItemTypeId(item) ~= 0 then
				kept = kept + 1
				boundItems[kept] = item
			else
				boundTo[item] = nil
			end
		end
		for i = #boundItems, kept + 1, -1 do
			boundItems[i] = nil
		end
		return kept
	end

	-- The Bag library drops and re-adds every item on a switch; only the derived item stats follow the open bag.
	function Items.whileSwitchingBags(unit, fn)
		switching[unit] = (switching[unit] or 0) + 1
		local ok, err = pcall(fn)
		switching[unit] = switching[unit] - 1
		if switching[unit] == 0 then
			switching[unit] = nil
		end
		if not ok then
			error(err, 0)
		end
		if switching[unit] == nil then
			notify(unit)
		end
	end

	-- Call after a unit becomes (or stops being) the player's hero, so its set bonuses follow.
	function Items.refresh(unit)
		notify(unit)
	end

	function Items.init()
		TimerStart(CreateTimer(), SWEEP_PERIOD, true, Items.forgetRemoved)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_PICKUP_ITEM, onPickup)
	Events.onUnit(EVENT_PLAYER_UNIT_DROP_ITEM, onDrop)
	Events.onUnit(EVENT_PLAYER_UNIT_SELL_ITEM, function()
		Items.bind(GetSoldItem(), GetOwningPlayer(GetBuyingUnit()))
	end)
end
UniqueItems = {
	SEAL = "I03W",
	COLLAR = "I03X",
	FROSTRAGE = "I03Y",
	HUSH = {chance = 10, seconds = 2.00, cooldown = 8.00, scrub = 500.00},
	PACK = {unit = "nwwg", life = 1000, damage = 45},
	HEARTWOOD = "I520",
	GROVE_RING = "I521",
	ROOTRENDER = "I522",
	SAP = {share = 0.25, seconds = 5, ticks = 5},
	BARKSKIN = {below = 0.35, armor = 8, seconds = 6, ticks = 6, healShare = 0.15, cooldown = 60.00},
	SPLINTER = {every = 5, base = 60, perStr = 1.00, radius = 250.00, root = 1.00},
}

do
	local SILENCE = FourCC("ANsi")
	local SILENCE_BUFF = FourCC("BNsi")
	local FROST_ORB = FourCC("AIob")
	local cooling = {}

	local function holds(unit, code)
		local id = FourCC(code)
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and GetItemTypeId(item) == id then
				return item
			end
		end
		return nil
	end

	local function isHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	-- roll is in [0, 100]; a hit puts the holder on cooldown until UniqueItems.hushReady(state, holder).
	function UniqueItems.hushRoll(state, holder, roll)
		if state[holder] or roll > UniqueItems.HUSH.chance then
			return false
		end
		state[holder] = true
		return true
	end

	function UniqueItems.hushReady(state, holder)
		state[holder] = nil
	end

	UniqueItems.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	local function silence(source, target)
		local hush = UniqueItems.HUSH
		local x, y = GetUnitX(target), GetUnitY(target)
		local dummy = CreateUnit(GetOwningPlayer(source), FourCC("h01T"), x, y, 0.00)
		UnitApplyTimedLife(dummy, FourCC("BTLF"), 2.00)
		UnitAddAbility(dummy, SILENCE)
		BlzSetUnitAbilityManaCost(dummy, SILENCE, 0, 0)
		BlzSetUnitAbilityCooldown(dummy, SILENCE, 0, 0.00)
		IssuePointOrder(dummy, "silence", x, y)
		-- Stock Silence ignores runtime duration and area, so the buff is trimmed to the target and to HUSH.seconds by script.
		local t = CreateTimer()
		TimerStart(t, 0.20, false, function()
			local g = CreateGroup()
			GroupEnumUnitsInRange(g, x, y, hush.scrub, nil)
			ForGroup(g, function()
				local u = GetEnumUnit()
				if u ~= target then
					UnitRemoveAbility(u, SILENCE_BUFF)
				end
			end)
			DestroyGroup(g)
			TimerStart(t, math.max(hush.seconds - 0.20, 0.00), false, function()
				UnitRemoveAbility(target, SILENCE_BUFF)
				DestroyTimer(t)
			end)
		end)
	end

	local function onDamage(event)
		local source, target = event.source, event.target
		if not event.isSpell or event.amount <= 0 or not isHero(source) or holds(source, UniqueItems.SEAL) == nil then
			return
		end
		if not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(source)) or IsUnitType(target, UNIT_TYPE_STRUCTURE) then
			return
		end
		if UniqueItems.hushRoll(cooling, source, UniqueItems.random()) then
			silence(source, target)
			local t = CreateTimer()
			TimerStart(t, UniqueItems.HUSH.cooldown, false, function()
				DestroyTimer(t)
				UniqueItems.hushReady(cooling, source)
			end)
		end
	end

	local function onSummon()
		local summoned, summoner = GetSummonedUnit(), GetSummoningUnit()
		local pack = UniqueItems.PACK
		if GetUnitTypeId(summoned) ~= FourCC(pack.unit) or holds(summoner, UniqueItems.COLLAR) == nil then
			return
		end
		BlzSetUnitMaxHP(summoned, pack.life)
		SetUnitState(summoned, UNIT_STATE_LIFE, pack.life)
		BlzSetUnitDiceNumber(summoned, 1, 0)
		BlzSetUnitDiceSides(summoned, 1, 0)
		BlzSetUnitBaseDamage(summoned, pack.damage - 1, 0)
	end

	-- The stock Orb of Frost carries bonus damage the item's stat budget does not include.
	local function onItemsChanged(unit)
		local item = holds(unit, UniqueItems.FROSTRAGE)
		if item ~= nil then
			local ability = BlzGetItemAbility(item, FROST_ORB)
			if ability ~= nil then
				BlzSetAbilityRealLevelField(ability, ABILITY_RLF_DAMAGE_BONUS_IDAM, 0, 0.00)
			end
		end
	end

	function UniqueItems.sapTick(healed)
		return healed * UniqueItems.SAP.share / UniqueItems.SAP.ticks
	end

	-- Fires when a hit leaves the holder alive below the threshold and the cooldown is over.
	function UniqueItems.barkskinReady(state, holder, lifeAfter, maxLife, now)
		local b = UniqueItems.BARKSKIN
		if lifeAfter <= 0.405 or lifeAfter >= maxLife * b.below then
			return false
		end
		if state[holder] ~= nil and now < state[holder] then
			return false
		end
		state[holder] = now + b.cooldown
		return true
	end

	function UniqueItems.splinterStep(state, holder)
		local count = (state[holder] or 0) + 1
		if count >= UniqueItems.SPLINTER.every then
			state[holder] = 0
			return true
		end
		state[holder] = count
		return false
	end

	function UniqueItems.splinterDamage(strength)
		return UniqueItems.SPLINTER.base + UniqueItems.SPLINTER.perStr * strength
	end

	local SAP_EFFECT = "Abilities\\Spells\\Items\\HealingSalve\\HealingSalveTarget.mdl"
	local BARK_EFFECT = "Abilities\\Spells\\NightElf\\Barkskin\\BarkSkinTarget.mdl"
	local ROOT_EFFECT = "Abilities\\Spells\\NightElf\\EntanglingRoots\\EntanglingRootsTarget.mdl"
	local SPLINTER_EFFECT = "Abilities\\Spells\\Orc\\WarStomp\\WarStompCaster.mdl"
	local barkskin = {}
	local splinters = {}
	local roots = {}

	local function repeatEvery(seconds, times, fn)
		local t = CreateTimer()
		local left = times
		TimerStart(t, seconds, true, function()
			left = left - 1
			fn()
			if left <= 0 then
				DestroyTimer(t)
			end
		end)
	end

	local function timedEffect(model, unit, point, seconds)
		local fx = AddSpecialEffectTarget(model, unit, point)
		local t = CreateTimer()
		TimerStart(t, seconds, false, function()
			DestroyTimer(t)
			DestroyEffect(fx)
		end)
	end

	-- The ticks heal with no source, so they get no heal power twice and never start another Living Sap.
	local function onHealed(source, target, healed)
		if source == nil or not isHero(source) or holds(source, UniqueItems.HEARTWOOD) == nil then
			return
		end
		local tick = UniqueItems.sapTick(healed)
		local sap = UniqueItems.SAP
		DestroyEffect(AddSpecialEffectTarget(SAP_EFFECT, target, "origin"))
		repeatEvery(sap.seconds / sap.ticks, sap.ticks, function()
			Heal.apply(nil, target, tick)
		end)
	end

	local function onBarkskin(event)
		local hero = event.target
		if event.amount <= 0 or not isHero(hero) or holds(hero, UniqueItems.GROVE_RING) == nil then
			return
		end
		local maxLife = BlzGetUnitMaxHP(hero)
		if not UniqueItems.barkskinReady(barkskin, hero, GetWidgetLife(hero) - event.amount, maxLife, Clock.now()) then
			return
		end
		local b = UniqueItems.BARKSKIN
		UnitDeltas.timed(hero, "armor", b.armor, b.seconds)
		timedEffect(BARK_EFFECT, hero, "chest", b.seconds)
		local tick = maxLife * b.healShare / b.ticks
		repeatEvery(b.seconds / b.ticks, b.ticks, function()
			Heal.apply(hero, hero, tick)
		end)
	end

	-- Prop window 0 keeps a unit from moving but not from attacking; holds are counted per unit.
	-- GetUnitPropWindow reads radians while the setter takes degrees, so the restore uses the default (degrees).
	local function root(unit, seconds)
		local held = roots[unit]
		if held == nil then
			roots[unit] = {count = 1}
			SetUnitPropWindow(unit, 0.00)
		else
			held.count = held.count + 1
		end
		timedEffect(ROOT_EFFECT, unit, "origin", seconds)
		local t = CreateTimer()
		TimerStart(t, seconds, false, function()
			DestroyTimer(t)
			local h = roots[unit]
			if h == nil then
				return
			end
			h.count = h.count - 1
			if h.count <= 0 then
				roots[unit] = nil
				if GetUnitTypeId(unit) ~= 0 then
					SetUnitPropWindow(unit, GetUnitDefaultPropWindow(unit))
				end
			end
		end)
	end

	function UniqueItems.rooted(unit)
		return roots[unit] ~= nil
	end

	local function onSplinter(event)
		local source, target = event.source, event.target
		if not event.isAttack or not isHero(source) or holds(source, UniqueItems.ROOTRENDER) == nil then
			return
		end
		if not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(source)) then
			return
		end
		if not UniqueItems.splinterStep(splinters, source) then
			return
		end
		local s = UniqueItems.SPLINTER
		local amount = UniqueItems.splinterDamage(GetHeroStr(source, true))
		DestroyEffect(AddSpecialEffectTarget(SPLINTER_EFFECT, target, "origin"))
		local list = Targets.near(GetUnitX(target), GetUnitY(target), s.radius, Targets.enemiesOf(source))
		for i = 1, #list do
			local u = list[i].unit
			Damage.deal(source, u, amount, Damage.PHYSICAL)
			if UnitAlive(u) and not Boss.isBoss(u) then
				root(u, s.root)
			end
		end
	end

	function UniqueItems.init()
		Damage.onAfter(onDamage)
		Damage.onAfter(onBarkskin)
		Damage.onAfter(onSplinter)
		Heal.onApplied(onHealed)
		Events.onUnit(EVENT_PLAYER_UNIT_SUMMON, onSummon)
		Items.onChanged(onItemsChanged)
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			cooling[u] = nil
			barkskin[u] = nil
			splinters[u] = nil
			roots[u] = nil
		end)
	end
end
--But you may use a few functions within the system to your pleasing >:D
function TeleportPlayerHeroes(p, r)
	local x, y = GetRectCenterX(r), GetRectCenterY(r)
	local g = CreateGroup()
	GroupEnumUnitsOfPlayer(g, p, nil)
	ForGroup(g, function()
		local u = GetEnumUnit()
		if IsUnitType(u, UNIT_TYPE_HERO) and GetUnitTypeId(u) ~= FourCC("U002") then
			SetUnitPosition(u, x, y)
			DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\MassTeleport\\MassTeleportCaster.mdl", u, "origin"))
			if GetLocalPlayer() == p then
				PanCameraToTimed(GetUnitX(u), GetUnitY(u), 0.10)
			end
		end
	end)
	DestroyGroup(g)
end

local function teleportByButton(dialog, destinations)
	local p = GetTriggerPlayer()
	DialogDisplay(p, dialog, false)
	local clicked = GetClickedButton()
	for i = 1, #destinations do
		if clicked == destinations[i][1] then
			TeleportPlayerHeroes(p, destinations[i][2])
			return true
		end
	end
	return false
end

-- Trigger: Teleport Init
DEADLY_WAY_BUTTON = WorldZones.townButton("Deadway Camp")
ICY_HILLS_BUTTON = WorldZones.townButton("Icy Hills")
udg_TeleportDbT5 = {}

function Trig_Teleport_InitActions()
	local middlestone = WorldZones.townButton("Middlestone")
	local greatForest = WorldZones.townButton("The Great Forest")
	DialogClear(udg_TeleportDT[1])
	DialogClear(udg_TeleportDT[2])
	DialogClear(udg_TeleportDT[3])
	DialogClear(udg_TeleportDT[4])
	DialogSetMessage(udg_TeleportDT[1], "Great Forest")
	DialogSetMessage(udg_TeleportDT[2], "Middlestone")
	DialogSetMessage(udg_TeleportDT[3], "Teleport to World")
	DialogSetMessage(udg_TeleportDT[4], "Icy Hills")
	-- The Great Forst
	DialogAddButtonBJ(udg_TeleportDT[1], "Wolf Forest (5th level)")
	udg_TeleportDbT1[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Deep Forest (10th level)")
	udg_TeleportDbT1[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Poisonous Lands (15th level)")
	udg_TeleportDbT1[3] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Magic Grove (20th level)")
	udg_TeleportDbT1[4] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], middlestone)
	udg_TeleportDbT1[5] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[1], "Cancel")
	udg_TeleportDbT1[9] = GetLastCreatedButtonBJ()
	-- A zone's buttons appear once its gate is open; the dialogs are rebuilt then.
	local bandits, valley = Chain.isOpen("bandit_camps"), Chain.isOpen("frozen_valley")
	local deadlyWay = Chain.isOpen("the_deadly_way") and gg_rct_TP_deadlyWay ~= nil
	local frozenFields = valley and gg_rct_TP_frozen_fields ~= nil
	udg_TeleportDbT2[1], udg_TeleportDbT2[3], udg_TeleportDbT2[4] = nil, nil, nil
	udg_TeleportDbT4[2], udg_TeleportDbT4[3], udg_TeleportDbT5[2] = nil, nil, nil
	-- Middlestone
	if bandits then
		udg_TeleportDbT2[1] = DialogAddButton(udg_TeleportDT[2], "Bandit Camps (30th level)", 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[2], greatForest)
	udg_TeleportDbT2[2] = GetLastCreatedButtonBJ()
	if valley then
		udg_TeleportDbT2[3] = DialogAddButton(udg_TeleportDT[2], ICY_HILLS_BUTTON, 0)
	end
	if deadlyWay then
		udg_TeleportDbT2[4] = DialogAddButton(udg_TeleportDT[2], DEADLY_WAY_BUTTON, 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[2], "Cancel")
	udg_TeleportDbT2[9] = GetLastCreatedButtonBJ()
	-- Load Zone
	DialogAddButtonBJ(udg_TeleportDT[3], greatForest)
	udg_TeleportDbT3[1] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], middlestone)
	udg_TeleportDbT3[2] = GetLastCreatedButtonBJ()
	DialogAddButtonBJ(udg_TeleportDT[3], "Cancel")
	udg_TeleportDbT3[9] = GetLastCreatedButtonBJ()
	-- Icy Hills
	if frozenFields then
		udg_TeleportDbT4[3] = DialogAddButton(udg_TeleportDT[4], "Frozen Fields (40th level)", 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[4], middlestone)
	udg_TeleportDbT4[1] = GetLastCreatedButtonBJ()
	if deadlyWay then
		udg_TeleportDbT4[2] = DialogAddButton(udg_TeleportDT[4], DEADLY_WAY_BUTTON, 0)
	end
	DialogAddButtonBJ(udg_TeleportDT[4], "Cancel")
	udg_TeleportDbT4[9] = GetLastCreatedButtonBJ()
	-- Deadway Camp
	DialogClear(udg_TeleportDT[5])
	DialogSetMessage(udg_TeleportDT[5], "Deadway Camp")
	udg_TeleportDbT5[1] = DialogAddButton(udg_TeleportDT[5], middlestone, 0)
	if valley then
		udg_TeleportDbT5[2] = DialogAddButton(udg_TeleportDT[5], ICY_HILLS_BUTTON, 0)
	end
	udg_TeleportDbT5[9] = DialogAddButton(udg_TeleportDT[5], "Cancel", 0)
end

function InitTrig_Teleport_Init()
	gg_trg_Teleport_Init = CreateTrigger()
	TriggerRegisterTimerEventSingle(gg_trg_Teleport_Init, 0.00)
	TriggerAddAction(gg_trg_Teleport_Init, Trig_Teleport_InitActions)
end

-- Trigger: Teleport Great Forest dialog
function Trig_Teleport_Great_Forest_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Great_Forest_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[1], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_Great_Forest_dialog()
	gg_trg_Teleport_Great_Forest_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Great_Forest_dialog, gg_rct_TeleportT1)
	TriggerAddCondition(gg_trg_Teleport_Great_Forest_dialog, Condition(Trig_Teleport_Great_Forest_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Great_Forest_dialog, Trig_Teleport_Great_Forest_dialogActions)
end

-- Trigger: Teleport Great Forest move
function Trig_Teleport_Great_Forest_moveActions()
	teleportByButton(udg_TeleportDT[1], {
		{udg_TeleportDbT1[1], gg_rct_TeleportT1t1},
		{udg_TeleportDbT1[2], gg_rct_TeleportT1t2},
		{udg_TeleportDbT1[3], gg_rct_TeleportT1t3},
		{udg_TeleportDbT1[4], gg_rct_TeleportT1t4},
		{udg_TeleportDbT1[5], gg_rct_TeleportT1T2},
	})
end

function InitTrig_Teleport_Great_Forest_move()
	gg_trg_Teleport_Great_Forest_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Great_Forest_move, udg_TeleportDT[1])
	TriggerAddAction(gg_trg_Teleport_Great_Forest_move, Trig_Teleport_Great_Forest_moveActions)
end

-- Trigger: Teleport Middlestone dialog
function Trig_Teleport_Middlestone_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Middlestone_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[2], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_Middlestone_dialog()
	gg_trg_Teleport_Middlestone_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Middlestone_dialog, gg_rct_TeleportT2)
	TriggerAddCondition(gg_trg_Teleport_Middlestone_dialog, Condition(Trig_Teleport_Middlestone_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Middlestone_dialog, Trig_Teleport_Middlestone_dialogActions)
end

-- Trigger: Teleport Middlestone move
function Trig_Teleport_Middlestone_moveActions()
	teleportByButton(udg_TeleportDT[2], {
		{udg_TeleportDbT2[1], gg_rct_TP_bandits},
		{udg_TeleportDbT2[2], gg_rct_TeleportT2T1},
		{udg_TeleportDbT2[3], gg_rct_TP_iceHills},
		{udg_TeleportDbT2[4], gg_rct_TP_deadlyWay},
	})
end

function InitTrig_Teleport_Middlestone_move()
	gg_trg_Teleport_Middlestone_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Middlestone_move, udg_TeleportDT[2])
	TriggerAddAction(gg_trg_Teleport_Middlestone_move, Trig_Teleport_Middlestone_moveActions)
end

-- Trigger: Teleport Loading dialog
function Trig_Teleport_Loading_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_Loading_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[3], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_Loading_dialog()
	gg_trg_Teleport_Loading_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_2)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_4)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_3)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_5)
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_Loading_dialog, gg_rct_Rect_010_Copy_6)
	TriggerAddCondition(gg_trg_Teleport_Loading_dialog, Condition(Trig_Teleport_Loading_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_Loading_dialog, Trig_Teleport_Loading_dialogActions)
end

-- Trigger: Teleport Loading move
function Trig_Teleport_Loading_moveActions()
	local moved = teleportByButton(udg_TeleportDT[3], {
		{udg_TeleportDbT3[1], gg_rct_TeleportT2T1},
		{udg_TeleportDbT3[2], gg_rct_TeleportT1T2},
	})
	if moved then
		SetCameraFieldForPlayer(GetTriggerPlayer(), CAMERA_FIELD_TARGET_DISTANCE, 2150.00, 1.00)
	end
end

function InitTrig_Teleport_Loading_move()
	gg_trg_Teleport_Loading_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_Loading_move, udg_TeleportDT[3])
	TriggerAddAction(gg_trg_Teleport_Loading_move, Trig_Teleport_Loading_moveActions)
end

-- Trigger: Teleport IceHills dialog
function Trig_Teleport_IceHills_dialogConditions()
	return GetEnteringUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))]
end

function Trig_Teleport_IceHills_dialogActions()
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplayBJ(true, udg_TeleportDT[4], GetOwningPlayer(GetEnteringUnit()))
end

function InitTrig_Teleport_IceHills_dialog()
	gg_trg_Teleport_IceHills_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_IceHills_dialog, gg_rct_Rect_083)
	TriggerAddCondition(gg_trg_Teleport_IceHills_dialog, Condition(Trig_Teleport_IceHills_dialogConditions))
	TriggerAddAction(gg_trg_Teleport_IceHills_dialog, Trig_Teleport_IceHills_dialogActions)
end

-- Trigger: Teleport IceHills move
function Trig_Teleport_IceHills_moveActions()
	teleportByButton(udg_TeleportDT[4], {
		{udg_TeleportDbT4[1], gg_rct_TeleportT1T2},
		{udg_TeleportDbT4[2], gg_rct_TP_deadlyWay},
		{udg_TeleportDbT4[3], gg_rct_TP_frozen_fields},
	})
end

function InitTrig_Teleport_IceHills_move()
	gg_trg_Teleport_IceHills_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_IceHills_move, udg_TeleportDT[4])
	TriggerAddAction(gg_trg_Teleport_IceHills_move, Trig_Teleport_IceHills_moveActions)
end

function Trig_Teleport_DeadlyWay_dialogActions()
	if GetEnteringUnit() ~= udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetEnteringUnit()))] then
		return
	end
	IssueImmediateOrder(GetEnteringUnit(), "stop")
	DialogDisplay(GetOwningPlayer(GetEnteringUnit()), udg_TeleportDT[5], true)
end

function Trig_Teleport_DeadlyWay_moveActions()
	teleportByButton(udg_TeleportDT[5], {
		{udg_TeleportDbT5[1], gg_rct_TeleportT1T2},
		{udg_TeleportDbT5[2], gg_rct_TP_iceHills},
	})
end

-- Without the zone's rects (provisional placement) the enter trigger is skipped, so boot never depends on them.
function InitTrig_Teleport_DeadlyWay()
	gg_trg_Teleport_DeadlyWay_move = CreateTrigger()
	TriggerRegisterDialogEvent(gg_trg_Teleport_DeadlyWay_move, udg_TeleportDT[5])
	TriggerAddAction(gg_trg_Teleport_DeadlyWay_move, Trig_Teleport_DeadlyWay_moveActions)
	if gg_rct_DeadlyWayTeleport == nil then
		return
	end
	gg_trg_Teleport_DeadlyWay_dialog = CreateTrigger()
	YDWETriggerRegisterEnterRectSimpleNull(gg_trg_Teleport_DeadlyWay_dialog, gg_rct_DeadlyWayTeleport)
	TriggerAddAction(gg_trg_Teleport_DeadlyWay_dialog, Trig_Teleport_DeadlyWay_dialogActions)
end
-- Trigger: Configuration
--
-- made by Freakazoid and adapted by Juliano
function Trig_ConfigurationActions()
	-- Configure the duration and size of the floating texts
	udg_Text_Duration = 2.00
	udg_TextSize_dmg = 7.50
	udg_TextSize_spells = 10.00
	-- -
	-- These are strings to make the floating texts use the matching players colors
	-- Neutral Hostile will be using white
	udg_PlayerColors[1] = "|c00FF0303"
	udg_PlayerColors[2] = "|c000042FF"
	udg_PlayerColors[3] = "|c001CE6B9"
	udg_PlayerColors[4] = "|c00540081"
	udg_PlayerColors[5] = "|c00FFFC01"
	udg_PlayerColors[6] = "|c00fEBA0E"
	udg_PlayerColors[7] = "|c0020C000"
	udg_PlayerColors[8] = "|c00E55BB0"
	udg_PlayerColors[9] = "|c00959697"
	udg_PlayerColors[10] = "|c007EBFF1"
	udg_PlayerColors[11] = "|c00106246"
	udg_PlayerColors[12] = "|c004E2A04"
end

function InitTrig_Configuration()
	gg_trg_Configuration = CreateTrigger()
	TriggerAddAction(gg_trg_Configuration, Trig_ConfigurationActions)
end

Damage.onAfter(function(event)
	if event.amount <= 0 then
		return
	end
	local target = event.target
	local text = I2S(R2I(event.amount))
	if event.kind == Damage.ELEMENTAL then
		local tag = CreateTextTagUnitBJ(text, target, 0.00, 11.00, 60.00, 60.00, 100.00, 0)
		SetTextTagPos(tag, GetUnitX(target) - 32.00, GetUnitY(target), GetRandomReal(-32.00, 10.00))
		SetTextTagVelocityBJ(tag, GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.70)
		SetTextTagFadepoint(tag, 1.10)
		return
	end
	local tag
	if GetOwningPlayer(target) == Player(PLAYER_NEUTRAL_AGGRESSIVE) then
		tag = CreateTextTagUnitBJ(text, target, 0.00, udg_TextSize_dmg, 100.00, 30.00, 30.00, 0.00)
	else
		tag = CreateTextTagUnitBJ(text, target, 0.00, udg_TextSize_dmg, 90.00, 90.00, 90.00, 0.00)
	end
	SetTextTagVelocityBJ(tag, 100.00, 90.00)
	SetTextTagPermanent(tag, false)
	SetTextTagLifespan(tag, udg_Text_Duration)
	SetTextTagFadepoint(tag, 0.65)
end)
SkillBooks = {}

do
	local PET = FourCC("U002")
	local LEVEL_UP_EFFECT = "Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl"
	local CANCEL = "Cancel"
	local MESSAGES = {profession = "Only profession heroes can use this Spellbook.", none = "|cff999999None of your skills can be upgraded with this Spellbook..."}
	-- The dialog lists every candidate plus Cancel; more than this would not fit, so such a profession fails at load.
	local MAX_CHOICES = 7

	-- A book of tier n raises one profession skill of skillTier from level n - 1 to n (tier 1 learns it).
	local BOOKS = {
		{item = "I02Y", tier = 2, skillTier = 1},
		{item = "I035", tier = 3, skillTier = 1},
		{item = "I037", tier = 4, skillTier = 1},
		{item = "I038", tier = 5, skillTier = 1},
		{item = "I2B1", tier = 2, skillTier = 2},
		{item = "I2B2", tier = 3, skillTier = 2},
		{item = "I2B3", tier = 4, skillTier = 2},
		{item = "I2B4", tier = 5, skillTier = 2},
	}

	function SkillBooks.compile(rows)
		local byItem = {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "SkillBooks: row " .. i .. " (" .. tostring(row.item) .. ")"
			if type(row.item) ~= "string" or #row.item ~= 4 or row.item:sub(1, 1) ~= "I" then
				error(name .. ": item is not an item rawcode", 2)
			end
			if math.type(row.tier) ~= "integer" or row.tier < 1 or row.tier > 5 then
				error(name .. ": tier must be 1 to 5", 2)
			end
			if math.type(row.skillTier) ~= "integer" or row.skillTier < 1 then
				error(name .. ": skillTier must be a positive integer", 2)
			end
			local id = FourCC(row.item)
			if byItem[id] ~= nil then
				error(name .. ": item listed twice", 2)
			end
			byItem[id] = {item = row.item, id = id, tier = row.tier, skillTier = row.skillTier}
		end
		return byItem
	end

	local books = {}

	function SkillBooks.install(rows)
		books = SkillBooks.compile(rows)
	end

	SkillBooks.ROWS = BOOKS
	SkillBooks.install(BOOKS)

	for i = 1, #Professions.list do
		local profession = Professions.list[i]
		if #profession.skills > MAX_CHOICES then
			error("SkillBooks: " .. profession.id .. " has " .. #profession.skills .. " skills, a book dialog fits " .. MAX_CHOICES)
		end
	end

	function SkillBooks.tierOf(itemTypeId)
		local book = books[itemTypeId]
		return book ~= nil and book.tier or nil
	end

	function SkillBooks.bookOf(itemTypeId)
		return books[itemTypeId]
	end

	-- A skill at level 0 is not on the unit, so its level count is unknown there; every ability has a level 1.
	function SkillBooks.candidates(profession, tier, levelOf, maxLevelOf, skillTier)
		skillTier = skillTier or 1
		local list = {}
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			if skill.tier == skillTier and levelOf(skill.id) == tier - 1 and (tier == 1 or tier <= maxLevelOf(skill.id)) then
				list[#list + 1] = skill
			end
		end
		return list
	end

	-- The candidates in profession order, or nil and why the book is refunded ("profession" or "none").
	function SkillBooks.plan(profession, tier, levelOf, maxLevelOf, skillTier)
		if profession == nil then
			return nil, "profession"
		end
		local list = SkillBooks.candidates(profession, tier, levelOf, maxLevelOf, skillTier)
		if #list == 0 then
			return nil, "none"
		end
		return list
	end

	-- "charge" puts the used charge back on the book; "copy" creates a new book (the used one is gone).
	function SkillBooks.refundKind(consumed, stillExists)
		if consumed or not stillExists then
			return "copy"
		end
		return "charge"
	end

	function SkillBooks.maxLevel(hero, abilityId)
		local ability = BlzGetUnitAbility(hero, abilityId)
		if ability == nil then
			return 0
		end
		return BlzGetAbilityIntegerField(ability, ABILITY_IF_LEVELS)
	end

	local dialogs = {}
	local pending = {}

	local function refund(player, book)
		if SkillBooks.refundKind(book.consumed, GetItemTypeId(book.item) == book.typeId) == "charge" then
			SetItemCharges(book.item, GetItemCharges(book.item) + 1)
			return book.item
		end
		local hero = book.hero
		if GetUnitTypeId(hero) == 0 then
			hero = udg_HeroPlayer[GetConvertedPlayerId(player)]
		end
		if hero == nil or GetUnitTypeId(hero) == 0 then
			return nil
		end
		local copy = CreateItem(book.typeId, GetUnitX(hero), GetUnitY(hero))
		SetItemCharges(copy, 1)
		Items.bind(copy, book.owner)
		UnitAddItem(hero, copy)
		return copy
	end

	-- Inside the use event the used book still occupies its slot; the engine removes it after the handlers.
	local function refundAfterEvent(player, book)
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			refund(player, book)
		end)
	end

	local function close(player)
		local state = pending[player]
		pending[player] = nil
		if state ~= nil then
			DialogDisplay(player, state.dialog, false)
		end
		return state
	end

	function SkillBooks.click(player, button)
		local state = close(player)
		if state == nil then
			return nil
		end
		local skill = nil
		for i = 1, #state.buttons do
			if state.buttons[i] == button then
				skill = state.skills[i]
			end
		end
		local hero = state.book.hero
		if skill == nil or GetUnitTypeId(hero) == 0 or GetUnitAbilityLevel(hero, skill.id) ~= state.tier - 1 then
			refund(player, state.book)
			return nil
		end
		if state.tier == 1 then
			UnitAddAbility(hero, skill.id)
		else
			SetUnitAbilityLevel(hero, skill.id, state.tier)
		end
		DestroyEffect(AddSpecialEffectTarget(LEVEL_UP_EFFECT, hero, "origin"))
		DisplayTimedTextToPlayer(player, 0, 0, 10.00, "|cffffcc00" .. GetAbilityName(skill.id) .. "|r is now level " .. state.tier .. ".")
		return skill
	end

	function SkillBooks.pending(player)
		return pending[player]
	end

	local function dialogOf(player)
		local dialog = dialogs[player]
		if dialog == nil then
			dialog = DialogCreate()
			dialogs[player] = dialog
			local trigger = CreateTrigger()
			TriggerRegisterDialogEvent(trigger, dialog)
			TriggerAddAction(trigger, function()
				SkillBooks.click(player, GetClickedButton())
			end)
		end
		return dialog
	end

	local function show(player, book, tier, skills)
		local dialog = dialogOf(player)
		DialogClear(dialog)
		DialogSetMessage(dialog, tier == 1 and "Select skill to learn" or "Select skill to upgrade - Level " .. tier)
		local state = {dialog = dialog, book = book, tier = tier, skills = skills, buttons = {}}
		for i = 1, #skills do
			state.buttons[i] = DialogAddButton(dialog, GetAbilityName(skills[i].id), 0)
		end
		state.cancel = DialogAddButton(dialog, CANCEL, 0)
		pending[player] = state
		DialogDisplay(player, dialog, true)
	end

	local function onUse(unit)
		local item = GetManipulatedItem()
		local row = books[GetItemTypeId(item)]
		if row == nil then
			return
		end
		local tier = row.tier
		local player = GetOwningPlayer(unit)
		local previous = close(player)
		if previous ~= nil then
			refund(player, previous.book)
		end
		-- Charges are already reduced here: 0 means the engine removes the book after this event.
		local book = {
			item = item, typeId = GetItemTypeId(item), consumed = GetItemCharges(item) == 0, owner = Items.ownerOf(item), hero = unit,
		}
		local skills, reason = SkillBooks.plan(Professions.of(GetUnitTypeId(unit)), tier, function(id)
			return GetUnitAbilityLevel(unit, id)
		end, function(id)
			return SkillBooks.maxLevel(unit, id)
		end, row.skillTier)
		if skills == nil then
			DisplayTimedTextToPlayer(player, 0, 0, 30.00, MESSAGES[reason])
			refundAfterEvent(player, book)
			return
		end
		show(player, book, tier, skills)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_USE_ITEM, onUse)

	-- Object data still gates A049 and A02D on tech R000 at the hero's level.
	Events.onUnit(EVENT_PLAYER_HERO_LEVEL, function(hero)
		if GetUnitTypeId(hero) ~= PET then
			SetPlayerTechResearchedSwap(FourCC("R000"), GetUnitLevel(hero), GetOwningPlayer(hero))
		end
	end)
end
-- Trigger: VKSetup
function Trig_VKSetupActions()
	-- PASTE PLUGINS ON ME!
	-- Set False to turn off the Votekick System
	udg_VKCheck = true
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick Session Time
	-- The duration allowing players to kick the "victim"
	-- Standard: 45
	udg_VKSetup[0] = 60
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick Text Time
	-- The time the text should display on the screen
	-- Standard: 15
	udg_VKSetup[1] = 15
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Votekick All / Allies / Enemies
	-- Allows you kick players depending on force
	-- 0 : You can kick everyone
	-- 1 : You can kick allies only
	-- 2 or greater : You can kick enemies only
	-- Standard: 0
	udg_VKSetup[2] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Show Timer Window
	-- Show the countdown of the "Votekick Session Time"
	-- 0 : Don't show Timer Window
	-- 1 or greater : Show Timer Window
	-- Standard: 1
	udg_VKSetup[3] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Show Messages
	-- This can enable / disable all text displayed by the system
	-- 0 : Disable Messages
	-- 1 or greater : Enable Messages
	-- Standard: 1
	udg_VKSetup[4] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Kick Requirements
	-- "Yes Votes" has to be higher then or equal to "No Votes" + "Kick Requirements" to preform the kick
	-- Example 1 : Kick Requirements = 1 | Yes = 2 | No = 1 | Kick = YES
	-- Example 2 : Kick Requirements = 2 | Yes = 2 | No = 1 | Kick = NO
	-- Example 3 : Kick Requirements = 1 | Yes = 2 | No = 2 | Kick = NO
	-- Example 4 : Kick Requirements = 5 | Yes = 4 | No = 0 | Kick = NO
	-- Standard: 1
	udg_VKSetup[5] = 6
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Secret Voting / Multiboard
	-- 0 : Multiboard will not be displayed; Amount of votes will not be revealed before the end of the votekick session
	-- 1 or greater : Multiboard will be displayed; Amount of votes will be revealed trough the votekick session
	-- Standard: 1
	udg_VKSetup[6] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Force Kick
	-- The Player #Number that can force / instant kick other players, without checking the conditions
	-- Example 1 : Force Kick = 1 | Player 1 can preform Force Kick
	-- Example 2 : Force Kick = 11 | Player 11 can preform Force Kick
	-- Example 3 : Force Kick = 0 | Nobody can preform Force Kick
	-- Standard: 0
	udg_VKSetup[7] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Abort / Stop / Cancel
	-- The Player #Number that can use the -stop / -abort / -cancel commands to abort the current votekick session
	-- Example 1 : Abort / Stop / Cancel = 1 | Player 1 can preform votekick Aborts
	-- Example 2 : Abort / Stop / Cancel = 11 | Player 11 can preform votekick Aborts
	-- Example 3 : Abort / Stop / Cancel = 0 | Nobody can preform votekick Aborts
	-- Standard: 1 (Player #1)
	udg_VKSetup[8] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Anonymous Voting
	-- 0 : The votes will only be revealed to players that can read your text message
	-- 1 or greater : The votes will be revealed to everyone
	-- Standard: 1
	udg_VKSetup[9] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Playing Players
	-- The number of players starting from 1 to chosen number that can be kicked
	-- Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
	-- Max Limit: 12
	-- Standard: 8 (8 Players)
	udg_VKSetup[10] = 7
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Unkickable Players
	-- Allow you to make player # 1-9 unkickable
	-- Example 1 : You got all 12 slots in use | Player 6 & 12 is computers | You don't want to kick those computers | Set Playing Players = 11 and Unkickable Players = 6
	-- Max Length: 9
	-- Standard: 1458 (Player #1, Player #4, Player #5 and Player #8)
	udg_VKSetup[11] = 89
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Kicked Players Units
	-- 0 : Keep all units owned by kicked players
	-- 1 or greater : Remove all units owned by kicked players
	-- Standard: 1
	udg_VKSetup[12] = 1
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Other Commands
	-- This displays a message that the entered command was invaild
	-- 0 : Does not display the error message
	-- 1 or greater : Display the error message
	-- NOTE: If you have other commands starting on "-" set this to "0"
	-- Standard: 1
	udg_VKSetup[13] = 0
	--  - - - 
	--  - - - - - - - - - - - - - - - - - - 
	--  - - - 
	-- Player Votes
	-- The amount of votes every player can use during each votekick session
	-- Standard: 1
	udg_VKSetup[14] = 1
	-- Colors
	-- Every player got 10 custom strings you can use to kick them
	-- From 10-19 is for player 1 (Red) | From 20-29 is for player 2 (Blue)...
	-- All strings are allowed for use, not just colors
	udg_VKColors[10] = "red"
	udg_VKColors[20] = "blue"
	udg_VKColors[21] = "aqua"
	udg_VKColors[30] = "teal"
	udg_VKColors[40] = "purple"
	udg_VKColors[41] = "violet"
	udg_VKColors[50] = "yellow"
	udg_VKColors[60] = "orange"
	udg_VKColors[70] = "green"
	udg_VKColors[71] = "lime"
	udg_VKColors[80] = "pink"
	udg_VKColors[90] = "gray"
	udg_VKColors[91] = "grey"
	udg_VKColors[100] = "light blue"
	udg_VKColors[101] = "lightblue"
	udg_VKColors[102] = "lb"
	udg_VKColors[110] = "dark green"
	udg_VKColors[111] = "darkgreen"
	udg_VKColors[112] = "dg"
	udg_VKColors[120] = "brown"
end

function InitTrig_VKSetup()
	gg_trg_VKSetup = CreateTrigger()
	TriggerAddAction(gg_trg_VKSetup, Trig_VKSetupActions)
end

-- Trigger: VKRefresh
function Trig_VKRefreshActions()
	udg_VKSetup[5] = 0
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 7
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		if GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING then
			udg_VKSetup[5] = udg_VKSetup[5] + 1
		end
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
end

function InitTrig_VKRefresh()
	gg_trg_VKRefresh = CreateTrigger()
	TriggerRegisterTimerEventPeriodic(gg_trg_VKRefresh, 60.00)
	TriggerAddAction(gg_trg_VKRefresh, Trig_VKRefreshActions)
end

-- Trigger: VKCommands
function Trig_VKCommandsActions()
	-- PASTE PLUGINS ON ME!
	if (udg_VKCheck == true) and (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick ") then
		bj_forLoopBIndex = GetConvertedPlayerId(GetTriggerPlayer()) * 10
		bj_forLoopBIndexEnd = (GetConvertedPlayerId(GetTriggerPlayer()) * 10) + 9
		while true do
			if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
			if ((SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetConvertedPlayerId(GetTriggerPlayer()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(GetTriggerPlayer()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()]) then
				if udg_VKSetup[4] >= 1 then
					udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
					DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00You can't kick yourself.|r")
					DestroyForce(udg_TempForce)
				end
				return
			else
				bj_forLoopAIndex = 1
				bj_forLoopAIndexEnd = udg_VKSetup[10]
				while true do
					if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
					if udg_VKSetup[7] == GetConvertedPlayerId(GetTriggerPlayer()) then
						bj_forLoopBIndex = GetForLoopIndexA() * 10
						bj_forLoopBIndexEnd = (GetForLoopIndexA() * 10) + 9
						while true do
							if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
							if (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING) and (((SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA()))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()])) then
								CustomDefeatBJ(ConvertedPlayer(GetForLoopIndexA()), "You got kicked!")
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(ConvertedPlayer(GetForLoopIndexA())) .. " |cffffff00has been kicked.|r"))
									DestroyForce(udg_TempForce)
								end
								return
							else
								if GetForLoopIndexA() == udg_VKSetup[10] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Requested kick could not be preformed.|r")
										DestroyForce(udg_TempForce)
									end
									return
								end
							end
							bj_forLoopBIndex = bj_forLoopBIndex + 1
						end
					else
						if udg_VKSetup[2] == 0 then
							udg_VKAble = true
						else
							if udg_VKSetup[2] == 1 then
								udg_VKAble = IsPlayerAlly(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
							else
								udg_VKAble = IsPlayerEnemy(GetTriggerPlayer(), ConvertedPlayer(GetForLoopIndexA()))
							end
						end
						bj_forLoopBIndex = GetForLoopIndexA() * 10
						bj_forLoopBIndexEnd = (GetForLoopIndexA() * 10) + 9
						while true do
							if bj_forLoopBIndex > bj_forLoopBIndexEnd then break end
							if (((((((((((udg_VKAble == true) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 1, 1)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 2, 2)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 3, 3)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 4, 4)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 5, 5)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 6, 6)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 7, 7)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 8, 8)))) and (GetForLoopIndexA() ~= S2I(SubStringBJ(I2S(udg_VKSetup[11]), 9, 9)))) and (GetPlayerSlotState(ConvertedPlayer(GetForLoopIndexA())) == PLAYER_SLOT_STATE_PLAYING)) and (((SubStringBJ(GetEventPlayerChatString(), 7, 9) == I2S(GetForLoopIndexA())) or (SubStringBJ(GetEventPlayerChatString(), 7, 22) == GetPlayerName(ConvertedPlayer(GetForLoopIndexA())))) or (SubStringBJ(GetEventPlayerChatString(), 7, 1023) == udg_VKColors[GetForLoopIndexB()])) then
								udg_VKCheck = false
								udg_VKPlayers[0] = GetTriggerPlayer()
								udg_VKPlayers[1] = ConvertedPlayer(GetForLoopIndexA())
								udg_VKVotes[0] = udg_VKSetup[14]
								udg_VKVotes[1] = 0
								udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKSetup[14]
								udg_VKVoted[GetForLoopIndexA()] = udg_VKSetup[14] + 1
								if udg_VKSetup[6] >= 1 then
									CreateMultiboardBJ(1, 2, "Kick player: " .. GetPlayerName(udg_VKPlayers[1]))
									udg_VKMultiboard = GetLastCreatedMultiboard()
									-- Row 1
									YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard, 1, 1, true, false)
									YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 1, "|cff00ff00Yes|r: 1")
									-- Row 2
									YDWEMultiboardSetItemStyleBJNull(udg_VKMultiboard, 1, 2, true, false)
									YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 2, "|cffff0000No|r: 0")
								end
								StartTimerBJ(udg_VKTime, false, I2R(udg_VKSetup[0]))
								udg_VKTime = GetLastCreatedTimerBJ()
								if udg_VKSetup[3] >= 1 then
									CreateTimerDialogBJ(udg_VKTime, "Kick " .. (GetPlayerName(udg_VKPlayers[1]) .. ":"))
									udg_VKTimeWindow = GetLastCreatedTimerDialogBJ()
								end
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. (" |cffffff00has started a kick session on player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. "."))))
									DestroyForce(udg_TempForce)
								end
								return
							else
								if GetForLoopIndexA() == udg_VKSetup[10] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Requested kick could not be preformed.|r")
										DestroyForce(udg_TempForce)
									end
									return
								end
							end
							bj_forLoopBIndex = bj_forLoopBIndex + 1
						end
					end
					bj_forLoopAIndex = bj_forLoopAIndex + 1
				end
			end
			bj_forLoopBIndex = bj_forLoopBIndex + 1
		end
	else
		if (GetPlayerName(GetTriggerPlayer()) == "ORPGamer") and (((SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop") or (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort")) or (SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel")) then
			PauseTimerBJ(true, udg_VKTime)
			if udg_VKSetup[3] >= 1 then
				DestroyTimerDialog(udg_VKTimeWindow)
			end
			if udg_VKSetup[6] >= 1 then
				DestroyMultiboard(udg_VKMultiboard)
			end
			udg_VKCheck = true
			if udg_VKSetup[4] >= 1 then
				udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
				DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The kick session has been aborted.|r")
				DestroyForce(udg_TempForce)
			end
			return
		else
			if ((SubStringBJ(GetEventPlayerChatString(), 2, 5) == "stop") or (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "abort")) or (SubStringBJ(GetEventPlayerChatString(), 2, 7) == "cancel") then
				if GetTriggerPlayer() == ConvertedPlayer(udg_VKSetup[8]) then
					if udg_VKSetup[4] >= 1 then
						udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
						DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00No kick session can be aborted.|r")
						DestroyForce(udg_TempForce)
					end
				else
					if udg_VKSetup[4] >= 1 then
						udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
						DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00You can't abort a kick session.|r")
						DestroyForce(udg_TempForce)
					end
				end
				return
			else
				if ((udg_VKCheck == false) and (GetEventPlayerChatString() == "-yes")) and (udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14]) then
					udg_VKVotes[0] = udg_VKVotes[0] + 1
					udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1
					if udg_VKSetup[6] >= 1 then
						YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 1, "|cff00ff00Yes|r: " .. I2S(udg_VKVotes[0]))
					end
					if udg_VKSetup[4] >= 1 then
						if udg_VKSetup[9] >= 1 then
							udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
							DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. " |cffffff00has voted:|r |cff00ff00Yes|r"))
							DestroyForce(udg_TempForce)
						else
							udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
							DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Your vote has been added.|r")
							DestroyForce(udg_TempForce)
						end
					end
					return
				else
					if ((udg_VKCheck == false) and (GetEventPlayerChatString() == "-no")) and (udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] < udg_VKSetup[14]) then
						udg_VKVotes[1] = udg_VKVotes[1] + 1
						udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] = udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] + 1
						if udg_VKSetup[6] >= 1 then
							YDWEMultiboardSetItemValueBJNull(udg_VKMultiboard, 1, 2, "|cffff0000No|r: " .. I2S(udg_VKVotes[1]))
						end
						if udg_VKSetup[4] >= 1 then
							if udg_VKSetup[9] >= 1 then
								udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
								DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Player|r " .. (GetPlayerName(GetTriggerPlayer()) .. " |cffffff00has voted:|r |cffff0000No|r"))
								DestroyForce(udg_TempForce)
							else
								udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
								DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Your vote has been added.|r")
								DestroyForce(udg_TempForce)
							end
						end
						return
					else
						if (GetEventPlayerChatString() == "-yes") or (GetEventPlayerChatString() == "-no") then
							if udg_VKCheck == false then
								if udg_VKVoted[GetConvertedPlayerId(GetTriggerPlayer())] == udg_VKSetup[14] then
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00You've used all your votes.|r")
										DestroyForce(udg_TempForce)
									end
								else
									if udg_VKSetup[4] >= 1 then
										udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
										DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00You can't vote on your own kick session.|r")
										DestroyForce(udg_TempForce)
									end
								end
							else
								if udg_VKSetup[4] >= 1 then
									udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
									DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00You can't vote now.|r")
									DestroyForce(udg_TempForce)
								end
							end
							return
						end
					end
				end
			end
		end
	end
	if ((udg_VKSetup[4] >= 1) and (SubStringBJ(GetEventPlayerChatString(), 2, 6) == "kick ")) and (udg_VKCheck == false) then
		udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
		DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00You can't start a new kick session at the moment.|r")
		DestroyForce(udg_TempForce)
	else
		if (udg_VKSetup[4] >= 1) and (udg_VKSetup[13] >= 1) then
			udg_TempForce = YDWEGetForceOfPlayerNull(GetTriggerPlayer())
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00Invalid command.|r")
			DestroyForce(udg_TempForce)
		end
	end
end

function InitTrig_VKCommands()
	gg_trg_VKCommands = CreateTrigger()
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(0), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(1), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(2), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(3), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(4), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(5), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(6), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(7), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(8), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(9), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(10), "-", false)
	TriggerRegisterPlayerChatEvent(gg_trg_VKCommands, Player(11), "-", false)
	TriggerAddAction(gg_trg_VKCommands, Trig_VKCommandsActions)
end

-- Trigger: VKEndKick
function Trig_VKEndKickFunc004Func004Func002002()
	RemoveUnit(GetEnumUnit())
end

function Trig_VKEndKickActions()
	bj_forLoopAIndex = 1
	bj_forLoopAIndexEnd = 12
	while true do
		if bj_forLoopAIndex > bj_forLoopAIndexEnd then break end
		udg_VKVoted[GetForLoopIndexA()] = 0
		bj_forLoopAIndex = bj_forLoopAIndex + 1
	end
	if udg_VKSetup[3] >= 1 then
		DestroyTimerDialog(udg_VKTimeWindow)
	end
	if udg_VKSetup[6] >= 1 then
		DestroyMultiboard(udg_VKMultiboard)
	end
	if udg_VKVotes[0] == (udg_VKSetup[5] - 1) then
		CustomDefeatBJ(udg_VKPlayers[1], "You got kicked!")
		if udg_VKSetup[12] >= 1 then
			udg_TempGroup = YDWEGetUnitsOfPlayerMatchingNull(udg_VKPlayers[1], nil)
			ForGroupBJ(udg_TempGroup, Trig_VKEndKickFunc004Func004Func002002)
			DestroyGroup(udg_TempGroup)
		end
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. " |cffffff00has been kicked.|r"))
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cff00ff00Yes|r: " .. ((I2S(udg_VKVotes[0]) .. " | ") .. ("|cffff0000No|r: " .. (I2S(udg_VKVotes[1]) .. (" + " .. I2S(udg_VKSetup[5]))))))
			DestroyForce(udg_TempForce)
		end
	else
		if udg_VKSetup[4] >= 1 then
			udg_TempForce = YDWEGetPlayersByMapControlNull(MAP_CONTROL_USER)
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cffffff00The player|r " .. (GetPlayerName(udg_VKPlayers[1]) .. " |cffffff00was not kicked.|r"))
			DisplayTimedTextToForce(udg_TempForce, I2R(udg_VKSetup[1]), "|cff00ff00Yes|r: " .. ((I2S(udg_VKVotes[0]) .. " | ") .. ("|cffff0000No|r: " .. (I2S(udg_VKVotes[1]) .. (" + " .. I2S(udg_VKSetup[5]))))))
			DestroyForce(udg_TempForce)
		end
	end
	udg_VKCheck = true
end

function InitTrig_VKEndKick()
	gg_trg_VKEndKick = CreateTrigger()
	TriggerRegisterTimerExpireEvent(gg_trg_VKEndKick, udg_VKTime)
	TriggerAddAction(gg_trg_VKEndKick, Trig_VKEndKickActions)
end
BossMeter = {
	tuning = {close = 30.00},
}

do
	local records = {}
	local order = {}
	local last = nil
	local open = {}
	local tokens = {}

	function BossMeter.new(bossId, gen, name, started)
		return {boss = bossId, gen = gen, name = name, started = started, rows = {}, ids = {}}
	end

	local function row(rec, playerId)
		local r = rec.rows[playerId]
		if r == nil then
			r = {id = playerId, damage = 0.0, heal = 0.0}
			rec.rows[playerId] = r
			rec.ids[#rec.ids + 1] = playerId
		end
		return r
	end

	-- Damage past the target's remaining life is overkill and does not count.
	function BossMeter.addDamage(rec, playerId, amount, life)
		local counted = math.min(amount, math.max(life, 0.0))
		if counted <= 0 then
			return 0.0
		end
		local r = row(rec, playerId)
		r.damage = r.damage + counted
		return counted
	end

	function BossMeter.addHeal(rec, playerId, amount)
		if amount <= 0 then
			return 0.0
		end
		local r = row(rec, playerId)
		r.heal = r.heal + amount
		return amount
	end

	function BossMeter.dps(damage, seconds)
		return damage / math.max(seconds, 1.0)
	end

	function BossMeter.finish(rec, ended, nameOf)
		local seconds = math.max(0.0, ended - rec.started)
		local total, totalHeal = 0.0, 0.0
		local rows = {}
		for i = 1, #rec.ids do
			local r = rec.rows[rec.ids[i]]
			total = total + r.damage
			totalHeal = totalHeal + r.heal
			rows[#rows + 1] = {id = r.id, damage = r.damage, heal = r.heal}
		end
		table.sort(rows, function(a, b)
			if a.damage ~= b.damage then
				return a.damage > b.damage
			end
			if a.heal ~= b.heal then
				return a.heal > b.heal
			end
			return a.id < b.id
		end)
		for i = 1, #rows do
			local r = rows[i]
			r.share = total > 0 and r.damage / total or 0.0
			r.dps = BossMeter.dps(r.damage, seconds)
			if nameOf ~= nil then
				r.name, r.color = nameOf(r.id)
			end
		end
		return {boss = rec.boss, name = rec.name, seconds = seconds, total = total, heal = totalHeal, rows = rows}
	end

	function BossMeter.short(n)
		if n < 999.5 then
			return string.format("%d", math.floor(n + 0.5))
		elseif n < 999950 then
			return string.format("%.1fk", n / 1000)
		end
		return string.format("%.1fM", n / 1000000)
	end

	function BossMeter.clock(seconds)
		local s = math.floor(math.max(seconds, 0))
		return string.format("%d:%02d", s // 60, s % 60)
	end

	function BossMeter.percent(share)
		return string.format("%d%%", math.floor(share * 100 + 0.5))
	end

	function BossMeter.plain(text)
		return (text:gsub("|[cC]%x%x%x%x%x%x%x%x", ""):gsub("|[rR]", ""))
	end

	function BossMeter.clip(name, chars)
		name = name:gsub("#%d+$", "")
		local count, cut = 0, nil
		for pos in name:gmatch("()[^\128-\191]") do
			count = count + 1
			if count > chars then
				cut = pos
				break
			end
		end
		return cut and name:sub(1, cut - 1) or name
	end

	function BossMeter.rgb(code)
		local r, g, b = tostring(code or ""):match("^|[cC]%x%x(%x%x)(%x%x)(%x%x)")
		if r == nil then
			return 255, 255, 255
		end
		return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
	end

	local function playerInfo(id)
		local code = udg_PlayerColor and udg_PlayerColor[id + 1]
		if code == nil or code == "" then
			code = "|cffffffff"
		end
		return BossMeter.clip(GetPlayerName(Player(id)), 12), code
	end

	local function userId(u)
		if u == nil then
			return nil
		end
		local p = GetOwningPlayer(u)
		if GetPlayerController(p) ~= MAP_CONTROL_USER then
			return nil
		end
		local id = GetPlayerId(p)
		if id >= bj_MAX_PLAYERS then
			return nil
		end
		return id
	end

	local function recordOf(fight)
		local rec = fight and records[fight.def.id]
		if rec ~= nil and rec.gen == fight.gen then
			return rec
		end
		return nil
	end

	local function drop(id)
		records[id] = nil
		for i = #order, 1, -1 do
			if order[i] == id then
				table.remove(order, i)
			end
		end
	end

	function BossMeter.onDamage(event)
		if event.amount <= 0 then
			return
		end
		local rec = recordOf(Boss.fightOf(event.target))
		local id = rec and userId(event.source)
		if id == nil then
			return
		end
		local life = GetWidgetLife(event.target)
		if life > 0.405 then
			BossMeter.addDamage(rec, id, event.amount, life)
		end
	end

	local function covers(def, x, y)
		if def.arenaRect ~= nil then
			return RectContainsCoords(def.arenaRect, x, y)
		end
		local u = def.unit
		local radius = def.leash and def.leash.radius or 1500.00
		local dx, dy = GetUnitX(u) - x, GetUnitY(u) - y
		return dx * dx + dy * dy <= radius * radius
	end

	-- A heal belongs to the earliest running fight whose area holds the healed unit.
	function BossMeter.onHeal(source, target, healed)
		local id = userId(source)
		if id == nil or #order == 0 or target == nil then
			return
		end
		local x, y = GetUnitX(target), GetUnitY(target)
		for i = 1, #order do
			local rec = records[order[i]]
			local def = Boss.get(order[i])
			if def ~= nil and covers(def, x, y) then
				BossMeter.addHeal(rec, id, healed)
				return
			end
		end
	end

	local function eachUser(fn)
		for i = 0, bj_MAX_PLAYERS - 1 do
			local p = Player(i)
			if GetPlayerController(p) == MAP_CONTROL_USER and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
				fn(p)
			end
		end
	end

	function BossMeter.hide(p)
		local id = GetPlayerId(p)
		tokens[id] = (tokens[id] or 0) + 1
		open[id] = false
		BossMeterPanel.hide(p)
	end

	function BossMeter.show(p)
		if last == nil then
			return false
		end
		local id = GetPlayerId(p)
		local token = (tokens[id] or 0) + 1
		tokens[id] = token
		open[id] = true
		BossMeterPanel.render(p, last)
		local t = CreateTimer()
		TimerStart(t, BossMeter.tuning.close, false, function()
			DestroyTimer(t)
			if tokens[id] == token then
				BossMeter.hide(p)
			end
		end)
		return true
	end

	function BossMeter.toggle(p)
		if open[GetPlayerId(p)] then
			BossMeter.hide(p)
		elseif not BossMeter.show(p) then
			DisplayTimedTextToPlayer(p, 0, 0, 5.00, "No boss kill recorded yet.")
		end
	end

	function BossMeter.isOpen(p)
		return open[GetPlayerId(p)] == true
	end

	function BossMeter.publish(summary)
		last = summary
		eachUser(BossMeter.show)
	end

	function BossMeter.last()
		return last
	end

	function BossMeter.active(bossId)
		return records[bossId]
	end

	function BossMeter.onBossEvent(e)
		if e.what == "start" then
			drop(e.id)
			local def = Boss.get(e.id)
			records[e.id] = BossMeter.new(e.id, e.gen, BossMeter.plain(def and def.name or e.id), e.t)
			order[#order + 1] = e.id
		elseif e.what == "reset" then
			drop(e.id)
		elseif e.what == "death" then
			local rec = records[e.id]
			drop(e.id)
			if rec ~= nil and rec.gen == e.gen then
				local summary = BossMeter.finish(rec, e.t, playerInfo)
				if #summary.rows > 0 then
					BossMeter.publish(summary)
				end
			end
		end
	end

	function BossMeter.init()
		Boss.onEvent(BossMeter.onBossEvent)
		Damage.onAfter(BossMeter.onDamage)
		Heal.onApplied(BossMeter.onHeal)
		Events.onPlayerChat("-dps", true, BossMeter.toggle)
		BossMeterPanel.init()
	end
end
BossMeterPanel = {
	MAX_ROWS = 8,
}

do
	local PLATE = "replaceabletextures\\teamcolor\\teamcolor00"
	local FILL = "ui\\feedback\\xpbar\\human-bigbar-fill.blp"
	local RIGHT, TOP = 0.79, 0.40
	local W = 0.22
	local L = RIGHT - W
	local ROW = 0.0135
	local HEAD = TOP - 0.021
	local COLUMNS = {
		{key = "name", x = 0.006, w = 0.074, label = "Player", left = true},
		{key = "damage", x = 0.080, w = 0.042, label = "Damage"},
		{key = "share", x = 0.122, w = 0.030, label = "%"},
		{key = "dps", x = 0.152, w = 0.032, label = "DPS"},
		{key = "heal", x = 0.184, w = 0.030, label = "Heal"},
	}
	local root, plate, line, title, close = nil, nil, nil, nil, nil
	local heads = {}
	local rows = {}

	local function place(f, x, y, w, h)
		BlzFrameClearAllPoints(f)
		BlzFrameSetAbsPoint(f, FRAMEPOINT_TOPLEFT, x, y)
		BlzFrameSetSize(f, w, h)
	end

	local function text(name, x, y, w, left)
		local f = BlzCreateFrameByType("TEXT", name, root, "", 0)
		place(f, x, y, w, ROW)
		BlzFrameSetTextAlignment(f, TEXT_JUSTIFY_MIDDLE, left and TEXT_JUSTIFY_LEFT or TEXT_JUSTIFY_RIGHT)
		BlzFrameSetEnable(f, false)
		return f
	end

	local function bar(name, parent, texture, color, x, y, w, h)
		local f = BlzCreateFrameByType("SIMPLESTATUSBAR", name, parent, "", 0)
		BlzFrameSetTexture(f, texture, 0, false)
		BlzFrameSetVertexColor(f, color)
		place(f, x, y, w, h)
		BlzFrameSetMinMaxValue(f, 0, 100)
		BlzFrameSetValue(f, 100)
		return f
	end

	local function height(n)
		return TOP - HEAD + ROW * (n + 1) + 0.006
	end

	local function rowY(i)
		return HEAD - ROW * i - 0.002
	end

	local function onClose()
		local p = GetTriggerPlayer()
		if GetLocalPlayer() == p then
			BlzFrameSetEnable(close, false)
			BlzFrameSetEnable(close, true)
		end
		BossMeter.hide(p)
	end

	local function create()
		local ui = BlzGetOriginFrame(ORIGIN_FRAME_GAME_UI, 0)
		root = BlzCreateFrameByType("FRAME", "RestoriaBossMeter", ui, "", 0)
		if root == nil then
			return
		end
		place(root, L, TOP, W, height(BossMeterPanel.MAX_ROWS))
		plate = BlzCreateFrameByType("SIMPLESTATUSBAR", "RestoriaBossMeterPlate", BlzGetFrameByName("ConsoleUI", 0), "", 0)
		BlzFrameSetTexture(plate, PLATE, 0, false)
		BlzFrameSetVertexColor(plate, BlzConvertColor(255, 0, 0, 0))
		BlzFrameClearAllPoints(plate)
		BlzFrameSetAbsPoint(plate, FRAMEPOINT_TOPRIGHT, RIGHT, TOP)
		BlzFrameSetSize(plate, W, height(1))
		BlzFrameSetMinMaxValue(plate, 0, 100)
		BlzFrameSetValue(plate, 100)
		BlzFrameSetAlpha(plate, 210)
		line = bar("RestoriaBossMeterLine", plate, FILL, BlzConvertColor(255, 150, 120, 40), L + 0.004, HEAD - ROW, W - 0.008, 0.0012)
		title = text("RestoriaBossMeterTitle", L + 0.006, TOP - 0.005, W - 0.026, true)
		for i, c in ipairs(COLUMNS) do
			heads[i] = text("RestoriaBossMeterHead" .. i, L + c.x, HEAD, c.w, c.left)
			BlzFrameSetText(heads[i], "|cff999999" .. c.label .. "|r")
		end
		for i = 1, BossMeterPanel.MAX_ROWS do
			local r = {}
			r.bar = bar("RestoriaBossMeterShare" .. i, plate, FILL, BlzConvertColor(255, 80, 80, 80), L + 0.004, rowY(i) - 0.001, W - 0.008, ROW - 0.002)
			for _, c in ipairs(COLUMNS) do
				r[c.key] = text("RestoriaBossMeter" .. c.key .. i, L + c.x, rowY(i), c.w, c.left)
			end
			rows[i] = r
		end
		close = BlzCreateFrameByType("BUTTON", "RestoriaBossMeterClose", root, "", 0)
		place(close, RIGHT - 0.017, TOP - 0.004, 0.013, 0.013)
		local icon = BlzCreateFrameByType("BACKDROP", "RestoriaBossMeterCloseIcon", close, "", 0)
		BlzFrameSetAllPoints(icon, close)
		BlzFrameSetTexture(icon, "ReplaceableTextures\\CommandButtons\\BTNCancel.blp", 0, true)
		local t = CreateTrigger()
		BlzTriggerRegisterFrameEvent(t, close, FRAMEEVENT_CONTROL_CLICK)
		TriggerAddAction(t, onClose)
		BlzFrameSetVisible(root, false)
		BlzFrameSetVisible(plate, false)
	end

	local function ready()
		if root == nil then
			create()
		end
		return root ~= nil
	end

	local function showRow(r, visible)
		BlzFrameSetVisible(r.bar, visible)
		for _, c in ipairs(COLUMNS) do
			BlzFrameSetVisible(r[c.key], visible)
		end
	end

	function BossMeterPanel.render(p, summary)
		if not ready() or GetLocalPlayer() ~= p then
			return
		end
		local n = math.min(#summary.rows, BossMeterPanel.MAX_ROWS)
		BlzFrameSetText(title, "|cffffcc00" .. summary.name .. "|r  |cffbbbbbb" .. BossMeter.clock(summary.seconds) .. "|r")
		for i = 1, BossMeterPanel.MAX_ROWS do
			local r, s = rows[i], summary.rows[i]
			if i <= n then
				BlzFrameSetText(r.name, (s.color or "|cffffffff") .. (s.name or ("Player " .. (s.id + 1))) .. "|r")
				BlzFrameSetText(r.damage, BossMeter.short(s.damage))
				BlzFrameSetText(r.share, BossMeter.percent(s.share))
				BlzFrameSetText(r.dps, BossMeter.short(s.dps))
				BlzFrameSetText(r.heal, s.heal > 0 and BossMeter.short(s.heal) or "|cff777777-|r")
				local cr, cg, cb = BossMeter.rgb(s.color)
				BlzFrameSetVertexColor(r.bar, BlzConvertColor(255, cr // 2, cg // 2, cb // 2))
				BlzFrameSetValue(r.bar, s.share * 100)
			end
			showRow(r, i <= n)
		end
		BlzFrameSetSize(plate, W, height(n))
		BlzFrameSetVisible(plate, true)
		BlzFrameSetVisible(root, true)
	end

	function BossMeterPanel.hide(p)
		if root ~= nil and GetLocalPlayer() == p then
			BlzFrameSetVisible(root, false)
			BlzFrameSetVisible(plate, false)
		end
	end

	function BossMeterPanel.isShown()
		return root ~= nil and BlzFrameIsVisible(root) and BlzFrameIsVisible(plate)
	end

	function BossMeterPanel.rowsShown()
		local n = 0
		for i = 1, #rows do
			if BlzFrameIsVisible(rows[i].name) then
				n = n + 1
			end
		end
		return n
	end

	function BossMeterPanel.frames()
		return root, plate, title, close, rows
	end

	function BossMeterPanel.init()
		local timer = CreateTimer()
		TimerStart(timer, 0.00, false, function()
			DestroyTimer(timer)
			ready()
		end)
	end
end
function InitCustomTriggers()
	InitTrig_RainInForest()
	InitTrig_PustoshWater()
	InitTrig_NecromsSpell()
	InitTrig_TeleporterAnimation()
	InitTrig_PetsStayNear()
	InitTrig_SaveLoad_Horse()
	InitTrig_DundeonCircles()
	InitTrig_Introduction_Info()
	InitTrig_Info_board_content()
	udg_Hash = InitHashtableBJ()
	InitTrig_Players_multiboard_init()
	InitTrig_Players_multiboard_update()
	InitTrig_ORPGamer()
	InitTrig_Gold()
	InitTrig_Heal()
	InitTrig_ms()
	InitTrig_fog()
	InitTrig_foggy()
	InitTrig_roll()
	InitTrig_delete_item()
	InitTrig_clear()
	InitTrig_zoom()
	InitTrig_time_loop()
	InitTrig_time()
	InitTrig_gameinfo()
	InitTrig_siucide()
	SafeCall(Difficulty.init)
	InitTrig_Party()
	InitTrig_Friendly_fire()
	InitTrig_Leave()
	InitTrig_Spawn_Souls()
	InitTrig_Pick_Human()
	InitTrig_Pick_Orc()
	InitTrig_Pick_MageElf()
	InitTrig_Pick_Elf()
	SafeCall(Professions.init)
	SafeCall(Ultimates.init)
	InitTrig_Respawn()
	InitTrig_PetToggleShow()
	InitTrig_PetTPNear()
	InitTrig_PetFollow()
	InitTrig_PetAfraidAttack()
	InitTrig_PetAfraidAttaced()
	InitTrig_PetAfraidCast()
	InitTrig_PetSyncHP()
	InitTrig_PetPotions()
	InitTrig_PetTPTown()
	InitTrig_PetLevel()
	InitTrig_PetHeroDead()
	InitTrig_Setup_System()
	InitTrig_Setup_Quests_QMarks()
	InitTrig_Setup_Quests_1_to_10()
	InitTrig_Quest_1_wolf()
	InitTrig_Quest_2_wolf()
	InitTrig_Quest_3_wolf()
	InitTrig_Quest_4_beorn()
	InitTrig_Quest_4_beorn_add()
	InitTrig_Quest_5_beorn()
	InitTrig_Quest_5_beorn_action()
	InitTrig_Quest_6_beorn()
	InitTrig_Quest_7_Amatista()
	InitTrig_Quest_9_Noaru_prt_1()
	InitTrig_Quest_9_Noaru_prt_2()
	InitTrig_Quest_9_Noaru_prt_3()
	InitTrig_Quest_onKill()
	SafeCall(Chain.init)
	SafeCall(QuestKit.init)
	SafeCall(Tier2Quests.init)
	InitTrig_OpenGates()
	InitTrig_SecretAdd()
	InitTrig_Azus()
	InitTrig_AzusBuff()
	SafeCall(Boss.init)
	SafeCall(Grif.init)
	SafeCall(BossMeter.init)
	InitTrig_EnterOvo()
	InitTrig_ovo7run1()
	InitTrig_ovo7run2()
	InitTrig_ovo7run3()
	InitTrig_ovo7run4()
	InitTrig_ovo7run5()
	InitTrig_ovo7run6()
	InitTrig_ovo7run7()
	InitTrig_ovo7runSkills()
	InitTrig_OvoSkills()
	--Function not found: call InitTrig_Inventory()
	--Function not found: call InitTrig_Inventory_Bags()
	--Function not found: call InitTrig_Inventory_Full_Inventory_Order()
	--Function not found: call InitTrig_Inventory_StackConfig()
	--Function not found: call InitTrig_Inventory_SplitConfig()
	SafeCall(Drops.init)
	ItemSets.init()
	InitSaveLoad()
	InitTrig_Exp_Init()
	InitTrig_Exp_onDie_Lisener()
	InitTrig_Bound_Setup()
	Stats.init()
	Items.init()
	UniqueItems.init()
	SafeCall(Cast.init)
	SafeCall(HeroPassives.init)
	SafeCall(Rider.init)
	SafeCall(Sorcerer.init)
	SafeCall(Prophet.init)
	SafeCall(Defender.init)
	SafeCall(Fallen.init)
	SafeCall(Paladin.init)
	SafeCall(Overlord.init)
	SafeCall(Warcrafter.init)
	SafeCall(Seer.init)
	SafeCall(SoulWarden.init)
	SafeCall(Keeper.init)
	SafeCall(Herald.init)
	SafeCall(Sniper.init)
	SafeCall(Damned.init)
	SafeCall(Craft.init)
	InitTrig_Respmob_start()
	InitTrig_Respmob_start_resp_pleer()
	InitTrig_Respmob_start_game_pleer()
	InitTrig_Respmob_avtostart()
	InitTrig_Respmob_units_life()
	InitTrig_Respmob_dead()
	InitTrig_Respmob_life()
	InitTrig_Respmob_gametime()
	SafeCall(DeadlyWayCreeps.init)
	InitTrig_Teleport_Init()
	InitTrig_Teleport_Great_Forest_dialog()
	InitTrig_Teleport_Great_Forest_move()
	InitTrig_Teleport_Middlestone_dialog()
	InitTrig_Teleport_Middlestone_move()
	InitTrig_Teleport_Loading_dialog()
	InitTrig_Teleport_Loading_move()
	InitTrig_Teleport_IceHills_dialog()
	InitTrig_Teleport_IceHills_move()
	InitTrig_Teleport_DeadlyWay()
	ZoneTitles.init()
	InitTrig_Configuration()
	--Function not found: call InitTrig_OrderType()
	--Function not found: call InitTrig_OrderIds()
	--Function not found: call InitTrig_VectorT()
	--Function not found: call InitTrig_UnitDex()
	--Function not found: call InitTrig_Alloc()
	--Function not found: call InitTrig_RegisterNativeEvent()
	--Function not found: call InitTrig_RegisterPlayerUnitEvent()
	--Function not found: call InitTrig_TimerUtils()
	--Function not found: call InitTrig_Table()
	--Function not found: call InitTrig_PlayerUtils()
	InitTrig_VKSetup()
	InitTrig_VKRefresh()
	InitTrig_VKCommands()
	InitTrig_VKEndKick()
end

function RunInitializationTriggers()
	ConditionalTriggerExecute(gg_trg_PustoshWater)
	ConditionalTriggerExecute(gg_trg_SaveLoad_Horse)
	ConditionalTriggerExecute(gg_trg_DundeonCircles)
	ConditionalTriggerExecute(gg_trg_Introduction_Info)
	ConditionalTriggerExecute(gg_trg_Info_board_content)
	ConditionalTriggerExecute(gg_trg_Spawn_Souls)
	ConditionalTriggerExecute(gg_trg_SecretAdd)
	ConditionalTriggerExecute(gg_trg_Exp_Init)
	ConditionalTriggerExecute(gg_trg_Bound_Setup)
	ConditionalTriggerExecute(gg_trg_Respmob_start)
	ConditionalTriggerExecute(gg_trg_Configuration)
	ConditionalTriggerExecute(gg_trg_VKSetup)
end
function InitCustomPlayerSlots()
	-- Player 0
	SetPlayerStartLocation(Player(0), 0)
	ForcePlayerStartLocation(Player(0), 0)
	SetPlayerColor(Player(0), ConvertPlayerColor(0))
	SetPlayerRacePreference(Player(0), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(0), false)
	SetPlayerController(Player(0), MAP_CONTROL_USER)
	-- Player 1
	SetPlayerStartLocation(Player(1), 1)
	ForcePlayerStartLocation(Player(1), 1)
	SetPlayerColor(Player(1), ConvertPlayerColor(1))
	SetPlayerRacePreference(Player(1), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(1), false)
	SetPlayerController(Player(1), MAP_CONTROL_USER)
	-- Player 2
	SetPlayerStartLocation(Player(2), 2)
	ForcePlayerStartLocation(Player(2), 2)
	SetPlayerColor(Player(2), ConvertPlayerColor(2))
	SetPlayerRacePreference(Player(2), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(2), false)
	SetPlayerController(Player(2), MAP_CONTROL_USER)
	-- Player 3
	SetPlayerStartLocation(Player(3), 3)
	ForcePlayerStartLocation(Player(3), 3)
	SetPlayerColor(Player(3), ConvertPlayerColor(3))
	SetPlayerRacePreference(Player(3), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(3), false)
	SetPlayerController(Player(3), MAP_CONTROL_USER)
	-- Player 4
	SetPlayerStartLocation(Player(4), 4)
	ForcePlayerStartLocation(Player(4), 4)
	SetPlayerColor(Player(4), ConvertPlayerColor(4))
	SetPlayerRacePreference(Player(4), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(4), false)
	SetPlayerController(Player(4), MAP_CONTROL_USER)
	-- Player 5
	SetPlayerStartLocation(Player(5), 5)
	ForcePlayerStartLocation(Player(5), 5)
	SetPlayerColor(Player(5), ConvertPlayerColor(5))
	SetPlayerRacePreference(Player(5), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(5), false)
	SetPlayerController(Player(5), MAP_CONTROL_USER)
	-- Player 6
	SetPlayerStartLocation(Player(6), 6)
	ForcePlayerStartLocation(Player(6), 6)
	SetPlayerColor(Player(6), ConvertPlayerColor(6))
	SetPlayerRacePreference(Player(6), RACE_PREF_HUMAN)
	SetPlayerRaceSelectable(Player(6), false)
	SetPlayerController(Player(6), MAP_CONTROL_USER)
	-- Player 8
	SetPlayerStartLocation(Player(8), 7)
	ForcePlayerStartLocation(Player(8), 7)
	SetPlayerColor(Player(8), ConvertPlayerColor(8))
	SetPlayerRacePreference(Player(8), RACE_PREF_NIGHTELF)
	SetPlayerRaceSelectable(Player(8), false)
	SetPlayerController(Player(8), MAP_CONTROL_NEUTRAL)
	-- Player 9
	SetPlayerStartLocation(Player(9), 8)
	ForcePlayerStartLocation(Player(9), 8)
	SetPlayerColor(Player(9), ConvertPlayerColor(9))
	SetPlayerRacePreference(Player(9), RACE_PREF_UNDEAD)
	SetPlayerRaceSelectable(Player(9), false)
	SetPlayerController(Player(9), MAP_CONTROL_COMPUTER)
end

function InitCustomTeams()
	-- Force: TRIGSTR_047
	SetPlayerTeam(Player(0), 0)
	SetPlayerState(Player(0), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(1), 0)
	SetPlayerState(Player(1), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(2), 0)
	SetPlayerState(Player(2), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(3), 0)
	SetPlayerState(Player(3), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(4), 0)
	SetPlayerState(Player(4), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(5), 0)
	SetPlayerState(Player(5), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(6), 0)
	SetPlayerState(Player(6), PLAYER_STATE_ALLIED_VICTORY, 1)
	SetPlayerTeam(Player(8), 0)
	SetPlayerState(Player(8), PLAYER_STATE_ALLIED_VICTORY, 1)
	--   Allied
	SetPlayerAllianceStateAllyBJ(Player(0), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(0), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(1), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(2), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(3), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(4), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(6), true)
	SetPlayerAllianceStateAllyBJ(Player(5), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(6), Player(8), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(0), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(1), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(2), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(3), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(4), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(5), true)
	SetPlayerAllianceStateAllyBJ(Player(8), Player(6), true)
	--   Shared Vision
	SetPlayerAllianceStateVisionBJ(Player(0), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(0), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(1), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(2), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(3), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(4), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(6), true)
	SetPlayerAllianceStateVisionBJ(Player(5), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(6), Player(8), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(0), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(1), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(2), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(3), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(4), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(5), true)
	SetPlayerAllianceStateVisionBJ(Player(8), Player(6), true)
	-- Force: TRIGSTR_1665
	SetPlayerTeam(Player(9), 1)
end

function InitAllyPriorities()
	SetStartLocPrioCount(0, 6)
	SetStartLocPrio(0, 0, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 1, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 2, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(0, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(1, 6)
	SetStartLocPrio(1, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 1, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 2, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(1, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(2, 6)
	SetStartLocPrio(2, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 2, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(2, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(3, 6)
	SetStartLocPrio(3, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 3, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(3, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(4, 6)
	SetStartLocPrio(4, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 3, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 4, 5, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(4, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(5, 6)
	SetStartLocPrio(5, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 3, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 4, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(5, 5, 6, MAP_LOC_PRIO_HIGH)
	SetStartLocPrioCount(6, 6)
	SetStartLocPrio(6, 0, 0, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 1, 1, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 2, 2, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 3, 3, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 4, 4, MAP_LOC_PRIO_HIGH)
	SetStartLocPrio(6, 5, 5, MAP_LOC_PRIO_HIGH)
end
function main()
	CreateLibraryHandles()
	SetCameraBounds(-29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), -30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), -29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), -30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM))
	SetDayNightModels("Environment\\DNC\\DNCLordaeron\\DNCLordaeronTerrain\\DNCLordaeronTerrain.mdl", "Environment\\DNC\\DNCLordaeron\\DNCLordaeronUnit\\DNCLordaeronUnit.mdl")
	SetTerrainFogEx(0, 1550.0, 4250.0, 0.600, 0.824, 0.882, 0.824)
	SetWaterBaseColor(255, 255, 255, 255)
	NewSoundEnvironment("Default")
	SetAmbientDaySound("VillageDay")
	SetAmbientNightSound("VillageNight")
	SetMapMusic("Music", true, 0)
	CreateRegions()
	CreateAllDestructables()
	CreateAllItems()
	CreateAllUnits()
	InitBlizzard()
	ExecuteFunc("jasshelper__initstructs2429794140")
	ExecuteFunc("Ascii__onInit")
	ExecuteFunc("TimerUtils__init")
	ExecuteFunc("YDTriggerSaveLoadSystem___Init")
	ExecuteFunc("PK_MapInit")
	InitGlobals()
	Events.init()
	Damage.init()
	InitAtkDebugCommand()
	InitCustomTriggers()
	RunInitializationTriggers()
end
function config()
	SetMapName("TRIGSTR_000")
	SetMapDescription("TRIGSTR_4980")
	SetPlayers(9)
	SetTeams(9)
	SetGamePlacement(MAP_PLACEMENT_TEAMS_TOGETHER)
	DefineStartLocation(0, 28352.0, 28288.0)
	DefineStartLocation(1, 28352.0, 28288.0)
	DefineStartLocation(2, 28352.0, 28288.0)
	DefineStartLocation(3, 28352.0, 28288.0)
	DefineStartLocation(4, 28352.0, 28288.0)
	DefineStartLocation(5, 28352.0, 28288.0)
	DefineStartLocation(6, 28352.0, 28288.0)
	DefineStartLocation(7, 28352.0, 28288.0)
	DefineStartLocation(8, 28352.0, 28288.0)
	-- Player setup
	InitCustomPlayerSlots()
	InitCustomTeams()
	InitAllyPriorities()
end
-- Rect
-- Constants
-- Abilities
-- Buffs
-- Максимальный множитель бонуса (увеличение на 1, умножит текущий макс бонус на 2)
-- Короч 24 это предел чтобы ничего не багнулось, при этом для некоторых статов лимиты еще ниже
--
--
--Struct method generated initializers/callers:
--Functions for BigArrays:
function sa__Bag_getCurrentBag()
	f__result_integer = s__Bag_getCurrentBag(f__arg_unit1)
	return true
end

function sa__Bag_setCurrentBag()
	f__result_boolean = s__Bag_setCurrentBag(f__arg_unit1, f__arg_integer1)
	return true
end

function sa__UnitInventory_getFreeSlot()
	f__result_integer = s__UnitInventory_getFreeSlot(f__arg_unit1)
	return true
end

function sa__UnitInventory_getItemSlot()
	f__result_integer = s__UnitInventory_getItemSlot(f__arg_unit1, f__arg_item1)
	return true
end

function sa__UnitInventory_stackItem()
	f__result_boolean = s__UnitInventory_stackItem(f__arg_unit1, f__arg_item1)
	return true
end

function sa__UnitInventory__set_drop_enabled()
	local flag = f__arg_boolean1
	Inventory__drop_enabled_p = flag
	return true
end

function sa__InventoryData_isItemOwned()
	f__result_boolean = HaveSavedInteger(Table__ht, s__InventoryData_table, GetHandleId(f__arg_item1))
	return true
end

function sa__InventoryData_getItemVector()
	f__result_integer = LoadInteger(Table__ht, s__InventoryData_table, GetHandleId(f__arg_item1))
	return true
end

function sa__InventoryData_removeItem()
	f__result_boolean = s__InventoryData_removeItem(f__arg_this, f__arg_item1)
	return true
end

function sa__UnitDex_Remove()
	f__result_boolean = s__UnitDex_Remove(f__arg_unit1, f__arg_boolean1)
	return true
end

function sa___prototype22_TimerUtils__init()
	local i = 0
	local o = -1
	local oops = false
	if TimerUtils__didinit then
		return true
	else
		TimerUtils__didinit = true
	end
	TimerUtils__ht = InitHashtable()
	while true do
		if i == TimerUtils__QUANTITY then break end
		s__TimerUtils__tT[i] = CreateTimer()
		SaveInteger(TimerUtils__ht, 0, GetHandleId(s__TimerUtils__tT[i]), TimerUtils__HELD)
		i = i + 1
	end
	TimerUtils__tN = TimerUtils__QUANTITY
	return true
end

function jasshelper__initstructs2429794140()
	st__Bag_getCurrentBag = CreateTrigger()
	TriggerAddCondition(st__Bag_getCurrentBag, Condition(sa__Bag_getCurrentBag))
	st__Bag_setCurrentBag = CreateTrigger()
	TriggerAddCondition(st__Bag_setCurrentBag, Condition(sa__Bag_setCurrentBag))
	st__UnitInventory_getFreeSlot = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_getFreeSlot, Condition(sa__UnitInventory_getFreeSlot))
	st__UnitInventory_getItemSlot = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_getItemSlot, Condition(sa__UnitInventory_getItemSlot))
	st__UnitInventory_stackItem = CreateTrigger()
	TriggerAddCondition(st__UnitInventory_stackItem, Condition(sa__UnitInventory_stackItem))
	st__UnitInventory__set_drop_enabled = CreateTrigger()
	TriggerAddCondition(st__UnitInventory__set_drop_enabled, Condition(sa__UnitInventory__set_drop_enabled))
	st__InventoryData_isItemOwned = CreateTrigger()
	TriggerAddCondition(st__InventoryData_isItemOwned, Condition(sa__InventoryData_isItemOwned))
	st__InventoryData_getItemVector = CreateTrigger()
	TriggerAddCondition(st__InventoryData_getItemVector, Condition(sa__InventoryData_getItemVector))
	st__InventoryData_removeItem = CreateTrigger()
	TriggerAddCondition(st__InventoryData_removeItem, Condition(sa__InventoryData_removeItem))
	st__UnitDex_Remove = CreateTrigger()
	TriggerAddCondition(st__UnitDex_Remove, Condition(sa__UnitDex_Remove))
	st___prototype22[1] = CreateTrigger()
	TriggerAddAction(st___prototype22[1], sa___prototype22_TimerUtils__init)
	TriggerAddCondition(st___prototype22[1], Condition(sa___prototype22_TimerUtils__init))
	ExecuteFunc("s__User_PlayerUtils__PlayerUtilsInit___onInit")
	ExecuteFunc("s__UnitDex_UnitDex__UnitDexCore___onInit")
	ExecuteFunc("s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit")
	ExecuteFunc("s__IntegerVector_Alloc___onInit")
	ExecuteFunc("s__ItemSplit_Inventory__Init_T___onInit")
	ExecuteFunc("s__ItemSplit_ItemSplitConfig___onInit")
	ExecuteFunc("s__ItemStack_Inventory__Init_T___onInit")
	ExecuteFunc("s__ItemStack_ItemStackConfig___onInit")
	ExecuteFunc("s__ItemVector_Alloc___onInit")
	ExecuteFunc("s__InventoryData_Inventory__Init_T___onInit")
	ExecuteFunc("s__OrderType_onInit")
	ExecuteFunc("s__Inventory_onInit")
	ExecuteFunc("s__UnitInventory_onInit")
	ExecuteFunc("s__Bag_onInit")
	ExecuteFunc("s__FullInventory_onInit")
end

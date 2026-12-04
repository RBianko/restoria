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

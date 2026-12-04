BuffBar = {
	TICK = 0.05,
}

do
	local R = BuffBarRules
	local registry = {}
	local linkOf = {}
	local casts = R.newCasts()
	local scripted = R.newScripted()
	local views = {}
	local rows = {}
	local enabled = {}
	local players = {}
	local ticks = 0
	local EMPTY = {buffs = {}, debuffs = {}}

	local function heroOf(pid)
		return udg_HeroPlayer ~= nil and udg_HeroPlayer[pid] or nil
	end

	local function isPlayerHero(unit)
		return unit ~= nil and heroOf(GetConvertedPlayerId(GetOwningPlayer(unit))) == unit
	end

	-- info: name, icon, tip, duration (nil or 0: until hidden), stacks, harmful. Units other than a player's hero are ignored.
	function BuffBar.show(unit, key, info)
		if not isPlayerHero(unit) then
			return
		end
		R.show(scripted, unit, key, info, Clock.now())
	end

	function BuffBar.refresh(unit, key, changes)
		R.refresh(scripted, unit, key, changes, Clock.now())
	end

	function BuffBar.hide(unit, key)
		R.hide(scripted, unit, key)
	end

	function BuffBar.entry(unit, key)
		local u = scripted.units[unit]
		return u and u.byKey[key]
	end

	local function onCast(caster, abilityId, target, level)
		local link = linkOf[abilityId]
		if link == nil then
			return
		end
		local duration = 0.00
		local ability = level ~= nil and level > 0 and BlzGetUnitAbility(caster, abilityId) or nil
		if ability ~= nil then
			duration = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_DURATION_HERO, level - 1)
		end
		R.addCast(casts, {time = Clock.now(), buffs = link.buffs, duration = duration, caster = caster, target = target, area = link.area})
	end

	local function poll(now)
		R.pruneCasts(casts, now)
		for i = 1, #players do
			local pid = players[i]
			local hero = heroOf(pid)
			local present = {}
			if hero ~= nil and UnitAlive(hero) then
				for j = 1, #registry do
					if GetUnitAbilityLevel(hero, registry[j].code) > 0 then
						present[#present + 1] = registry[j]
					end
				end
			end
			R.poll(views[pid], hero, now, present, casts)
		end
	end

	local function build(now)
		for i = 1, #players do
			local pid = players[i]
			local view, hero = views[pid], heroOf(pid)
			local alive = hero ~= nil and UnitAlive(hero)
			local natives = (alive and view.hero == hero) and view.list or {}
			rows[pid] = R.rows(natives, alive and R.live(scripted, hero, now) or {})
		end
	end

	function BuffBar.update()
		local now = Clock.now()
		poll(now)
		build(now)
		return now
	end

	local function tick()
		ticks = ticks + 1
		local now = Clock.now()
		if ticks >= math.floor(R.TUNING.POLL / BuffBar.TICK + 0.5) then
			ticks = 0
			poll(now)
		end
		build(now)
		local pid = GetConvertedPlayerId(GetLocalPlayer())
		BuffBarPanel.render(rows[pid] or EMPTY, now, enabled[pid] == true and heroOf(pid) ~= nil)
	end

	function BuffBar.rows(p)
		return rows[GetConvertedPlayerId(p)] or EMPTY
	end

	function BuffBar.view(p)
		return views[GetConvertedPlayerId(p)]
	end

	function BuffBar.isEnabled(p)
		return enabled[GetConvertedPlayerId(p)] == true
	end

	function BuffBar.toggle(p)
		local pid = GetConvertedPlayerId(p)
		enabled[pid] = not enabled[pid]
		DisplayTimedTextToPlayer(p, 0, 0, 5.00, "Buff bar: " .. (enabled[pid] and "on" or "off"))
	end

	function BuffBar.registrySize()
		return #registry
	end

	function BuffBar.linkOf(abilityCode)
		return linkOf[FourCC(abilityCode)]
	end

	function BuffBar.init()
		for i = 1, #BuffRegistry.buffs do
			local row = BuffRegistry.buffs[i]
			registry[i] = {id = row[1], code = FourCC(row[1]), harmful = row.harmful, name = row.name, tip = row.tip, icon = row.icon}
		end
		for i = 1, #BuffRegistry.links do
			local row = BuffRegistry.links[i]
			linkOf[FourCC(row[1])] = {buffs = row.buffs, area = row.area}
		end
		for i = 0, bj_MAX_PLAYERS - 1 do
			local p = Player(i)
			if GetPlayerController(p) == MAP_CONTROL_USER and GetPlayerSlotState(p) == PLAYER_SLOT_STATE_PLAYING then
				local pid = i + 1
				players[#players + 1] = pid
				views[pid] = R.newView()
				enabled[pid] = true
			end
		end
		Spells.onCast(onCast)
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
			R.clear(scripted, u)
		end)
		OnUnitDeindex(function()
			R.clear(scripted, GetIndexedUnit())
		end)
		Events.onPlayerChat("-buffs", true, BuffBar.toggle)
		BuffBarPanel.init()
		local t = CreateTimer()
		TimerStart(t, BuffBar.TICK, true, tick)
	end
end

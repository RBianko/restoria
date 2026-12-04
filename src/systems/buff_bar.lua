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
	local built = {}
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

	local function onCast(caster, abilityId, target, level, x, y)
		local link = linkOf[abilityId]
		if link == nil then
			return
		end
		local duration, radius = 0.00, 0.00
		local ability = level ~= nil and level > 0 and BlzGetUnitAbility(caster, abilityId) or nil
		if ability ~= nil then
			duration = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_DURATION_HERO, level - 1)
			radius = BlzGetAbilityRealLevelField(ability, ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		end
		if target ~= nil then
			x, y = GetUnitX(target), GetUnitY(target)
		elseif x == nil or y == nil or (x == 0 and y == 0) then
			x, y = GetUnitX(caster), GetUnitY(caster)
		end
		R.addCast(casts, {time = Clock.now(), buffs = link.buffs, duration = duration, caster = caster, target = target,
			area = link.area, x = x, y = y, radius = radius})
	end

	local function poll(now)
		R.pruneCasts(casts, now)
		for i = 1, #players do
			local pid = players[i]
			local hero = heroOf(pid)
			local present = {}
			local hx, hy = nil, nil
			if hero ~= nil and UnitAlive(hero) then
				hx, hy = GetUnitX(hero), GetUnitY(hero)
				for j = 1, #registry do
					if GetUnitAbilityLevel(hero, registry[j].code) > 0 then
						present[#present + 1] = registry[j]
					end
				end
			end
			if hero ~= nil then
				R.expire(scripted, hero, now)
			end
			R.poll(views[pid], hero, now, present, casts, hx, hy)
		end
	end

	-- Rows are rebuilt only when the hero, his life, his buffs or a scripted entry changed.
	local function build(now)
		for i = 1, #players do
			local pid = players[i]
			local view, hero = views[pid], heroOf(pid)
			local alive = hero ~= nil and UnitAlive(hero)
			local b = built[pid]
			if b.hero ~= hero or b.alive ~= alive or b.view ~= view.version or b.store ~= scripted.version or rows[pid] == nil then
				b.hero, b.alive, b.view, b.store = hero, alive, view.version, scripted.version
				rows[pid] = R.heroRows(view, scripted, hero, alive, now)
			end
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
				built[pid] = {}
				enabled[pid] = true
			end
		end
		Spells.onCast(onCast)
		OnUnitDeindex(function()
			R.clear(scripted, GetIndexedUnit())
		end)
		Events.onPlayerChat("-buffs", true, BuffBar.toggle)
		BuffBarPanel.init()
		local t = CreateTimer()
		TimerStart(t, BuffBar.TICK, true, tick)
	end
end

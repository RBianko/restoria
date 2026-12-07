BossMeter = {
	tuning = {close = 30.00},
}

do
	local records = {}
	local order = {}
	local last = nil
	local open = {}
	local tokens = {}
	local kills = {}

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

	function BossMeter.tint(code)
		local r, g, b = tostring(code or ""):match("^|[cC]%x%x(%x%x)(%x%x)(%x%x)")
		if r == nil then
			return 110, 110, 110
		end
		r, g, b = tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
		local top = math.max(r, g, b)
		if top == 0 then
			return 110, 110, 110
		end
		local k = 150 / top
		return math.floor(r * k + 0.5), math.floor(g * k + 0.5), math.floor(b * k + 0.5)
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

	-- Players with a row in the fight `gen` of the boss: the running record, or the one its death finished; 0 for none.
	function BossMeter.participants(bossId, gen)
		local rec = records[bossId]
		if rec ~= nil and rec.gen == gen then
			return #rec.ids
		end
		local kill = kills[bossId]
		if kill ~= nil and kill.gen == gen then
			return kill.count
		end
		return 0
	end

	function BossMeter.onBossEvent(e)
		if e.what == "start" then
			drop(e.id)
			kills[e.id] = nil
			local def = Boss.get(e.id)
			records[e.id] = BossMeter.new(e.id, e.gen, BossMeter.plain(def and def.name or e.id), e.t)
			order[#order + 1] = e.id
		elseif e.what == "reset" then
			drop(e.id)
		elseif e.what == "respawn" then
			kills[e.id] = nil
		elseif e.what == "death" then
			local rec = records[e.id]
			drop(e.id)
			kills[e.id] = nil
			if rec ~= nil and rec.gen == e.gen then
				kills[e.id] = {gen = e.gen, count = #rec.ids}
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

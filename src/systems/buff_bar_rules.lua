BuffBarRules = {
	TUNING = {POLL = 0.25, WINDOW = 2.00, MAX = 12, FLICKER = 3.00, CYCLE = 0.80, MIN_ALPHA = 90},
}

do
	local T = BuffBarRules.TUNING

	function BuffBarRules.newCasts()
		return {list = {}, seq = 0}
	end

	-- cast: {time, buffs, duration, caster, target, area}
	function BuffBarRules.addCast(casts, cast)
		casts.seq = casts.seq + 1
		cast.seq = casts.seq
		casts.list[#casts.list + 1] = cast
		return cast
	end

	function BuffBarRules.pruneCasts(casts, now)
		local kept = {}
		for i = 1, #casts.list do
			if casts.list[i].time >= now - T.WINDOW then
				kept[#kept + 1] = casts.list[i]
			end
		end
		casts.list = kept
	end

	local function links(cast, buff)
		for i = 1, #cast.buffs do
			if cast.buffs[i] == buff then
				return true
			end
		end
		return false
	end

	-- Unit target: that unit; area spells: anyone; no target and no area: the caster himself.
	function BuffBarRules.plausible(cast, hero)
		return cast.target == hero or cast.area or (cast.target == nil and cast.caster == hero)
	end

	function BuffBarRules.matchCast(casts, buff, hero, now, after)
		for i = #casts.list, 1, -1 do
			local cast = casts.list[i]
			if cast.seq <= after or cast.time < now - T.WINDOW then
				return nil
			end
			if links(cast, buff) and BuffBarRules.plausible(cast, hero) then
				return cast
			end
		end
		return nil
	end

	function BuffBarRules.newView()
		return {hero = nil, list = {}, byId = {}}
	end

	-- present: registry rows {id, harmful} on the hero now, in registry order.
	function BuffBarRules.poll(view, hero, now, present, casts)
		if view.hero ~= hero then
			view.hero = hero
			view.byId = {}
		end
		local list, byId = {}, {}
		for i = 1, #present do
			local row = present[i]
			local e = view.byId[row.id]
			if e == nil then
				e = {key = row.id, row = row, since = now, harmful = row.harmful, seq = 0}
			end
			local cast = casts and BuffBarRules.matchCast(casts, row.id, hero, now, e.seq)
			if cast ~= nil then
				e.seq = cast.seq
				e.expires = cast.duration ~= nil and cast.duration > 0 and now + cast.duration or nil
			end
			if e.expires ~= nil and e.expires <= now then
				e.expires = nil
			end
			list[#list + 1] = e
			byId[row.id] = e
		end
		view.list, view.byId = list, byId
		return list
	end

	function BuffBarRules.newScripted()
		return {units = {}}
	end

	local function apply(e, info, now)
		if info.name ~= nil then e.name = info.name end
		if info.icon ~= nil then e.icon = info.icon end
		if info.tip ~= nil then e.tip = info.tip end
		if info.harmful ~= nil then e.harmful = info.harmful end
		if info.stacks ~= nil then e.stacks = info.stacks end
		if info.duration ~= nil then
			e.expires = info.duration > 0 and now + info.duration or nil
		end
	end

	-- show creates or replaces an entry (the first show's time keeps its place); refresh changes only the given fields.
	function BuffBarRules.show(store, unit, key, info, now)
		local u = store.units[unit]
		if u == nil then
			u = {list = {}, byKey = {}}
			store.units[unit] = u
		end
		local e = u.byKey[key]
		if e == nil then
			e = {key = key, since = now}
			u.byKey[key] = e
			u.list[#u.list + 1] = e
		end
		e.name, e.icon, e.tip, e.harmful, e.stacks, e.expires = nil, nil, nil, false, nil, nil
		apply(e, info, now)
		return e
	end

	function BuffBarRules.refresh(store, unit, key, changes, now)
		local u = store.units[unit]
		local e = u and u.byKey[key]
		if e == nil then
			return nil
		end
		apply(e, changes, now)
		return e
	end

	function BuffBarRules.hide(store, unit, key)
		local u = store.units[unit]
		if u == nil or u.byKey[key] == nil then
			return
		end
		u.byKey[key] = nil
		for i = #u.list, 1, -1 do
			if u.list[i].key == key then
				table.remove(u.list, i)
			end
		end
		if #u.list == 0 then
			store.units[unit] = nil
		end
	end

	function BuffBarRules.clear(store, unit)
		store.units[unit] = nil
	end

	function BuffBarRules.live(store, unit, now)
		local u = store.units[unit]
		if u == nil then
			return {}
		end
		local out = {}
		for i = 1, #u.list do
			local e = u.list[i]
			if e.expires == nil or e.expires > now then
				out[#out + 1] = e
			end
		end
		for i = #u.list, 1, -1 do
			local e = u.list[i]
			if e.expires ~= nil and e.expires <= now then
				BuffBarRules.hide(store, unit, e.key)
			end
		end
		return out
	end

	local function before(a, b)
		if a.since ~= b.since then
			return a.since < b.since
		end
		return a.key < b.key
	end

	local function newest(list, max)
		local out = {}
		for i = math.max(1, #list - max + 1), #list do
			out[#out + 1] = list[i]
		end
		return out
	end

	function BuffBarRules.rows(natives, scripted, max)
		max = max or T.MAX
		local all = {}
		for i = 1, #natives do
			all[#all + 1] = natives[i]
		end
		for i = 1, #scripted do
			all[#all + 1] = scripted[i]
		end
		table.sort(all, before)
		local buffs, debuffs = {}, {}
		for i = 1, #all do
			local e = all[i]
			if e.harmful then
				debuffs[#debuffs + 1] = e
			else
				buffs[#buffs + 1] = e
			end
		end
		return {buffs = newest(buffs, max), debuffs = newest(debuffs, max)}
	end

	function BuffBarRules.remaining(e, now)
		if e.expires == nil then
			return nil
		end
		return e.expires - now
	end

	function BuffBarRules.shortTime(remaining)
		if remaining == nil or remaining <= 0 then
			return ""
		end
		if remaining < 59 then
			return tostring(math.ceil(remaining))
		end
		if remaining < 3600 then
			return tostring(math.max(1, math.floor(remaining / 60))) .. "m"
		end
		return tostring(math.floor(remaining / 3600)) .. "h"
	end

	function BuffBarRules.longTime(remaining)
		if remaining == nil or remaining <= 0 then
			return nil
		end
		local s = math.ceil(remaining)
		if s < 60 then
			return s .. " s"
		end
		if s < 3600 then
			return (s // 60) .. " min " .. (s % 60) .. " s"
		end
		return (s // 3600) .. " h " .. ((s % 3600) // 60) .. " min"
	end

	function BuffBarRules.alpha(remaining, now)
		if remaining == nil or remaining <= 0 or remaining > T.FLICKER then
			return 255
		end
		local phase = (now % T.CYCLE) / T.CYCLE
		return math.floor(T.MIN_ALPHA + (255 - T.MIN_ALPHA) * (1 + math.cos(2 * math.pi * phase)) / 2 + 0.5)
	end
end

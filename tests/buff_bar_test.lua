local root = arg[1] or "."
dofile(root .. "/src/systems/buff_bar_rules.lua")

local R = BuffBarRules

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end
local function near(a, b, eps) return a ~= nil and b ~= nil and math.abs(a - b) <= (eps or 1e-6) end
local function keys(list)
	local out = {}
	for i = 1, #list do
		out[#out + 1] = list[i].key
	end
	return table.concat(out, ",")
end

local hero, other, caster = {name = "hero"}, {name = "other"}, {name = "caster"}
local SLOW = {id = "Bslo", harmful = true}
local RAGE = {id = "B00W", harmful = false}
local AURA = {id = "B2W1", harmful = false}

do
	check(R.shortTime(nil) == "", "unknown time shows nothing")
	check(R.shortTime(0) == "" and R.shortTime(-1) == "", "ended time shows nothing")
	check(R.shortTime(0.2) == "1", "under a second rounds up: " .. R.shortTime(0.2))
	check(R.shortTime(12) == "12" and R.shortTime(11.01) == "12", "seconds")
	check(R.shortTime(58.9) == "59", "last seconds: " .. R.shortTime(58.9))
	check(R.shortTime(59.5) == "1m" and R.shortTime(119.0) == "1m" and R.shortTime(119.5) == "2m", "one minute")
	check(R.shortTime(600) == "10m" and R.shortTime(3599) == "59m", "minutes")
	check(R.shortTime(3600) == "1h" and R.shortTime(7300) == "2h", "hours")
	check(R.longTime(nil) == nil and R.longTime(0) == nil, "no long time")
	check(R.longTime(4.2) == "5 s", "long seconds: " .. R.longTime(4.2))
	check(R.longTime(65) == "1 min 5 s", "long minutes: " .. R.longTime(65))
	check(R.longTime(3725) == "1 h 2 min", "long hours: " .. R.longTime(3725))
end

do
	check(R.alpha(nil, 1.0) == 255, "no flicker without time")
	check(R.alpha(3.5, 1.0) == 255, "no flicker before the last 3 s")
	check(R.alpha(2.0, 0.0) == 255, "flicker starts bright")
	local low = R.alpha(2.0, R.TUNING.CYCLE / 2)
	check(low == R.TUNING.MIN_ALPHA, "flicker dims to the minimum: " .. low)
	local mid = R.alpha(1.0, R.TUNING.CYCLE / 4)
	check(mid > R.TUNING.MIN_ALPHA and mid < 255, "flicker passes between: " .. mid)
end

do
	local casts = R.newCasts()
	local view = R.newView()
	R.addCast(casts, {time = 10.0, buffs = {"B00W"}, duration = 5, caster = hero, target = nil, area = false})
	local list = R.poll(view, hero, 10.25, {RAGE}, casts)
	check(#list == 1 and near(list[1].expires, 15.25), "self cast gives the timer from the moment the buff shows")
	check(R.poll(view, hero, 12.0, {RAGE}, casts)[1].expires == list[1].expires, "the same cast is not applied twice")
	R.addCast(casts, {time = 12.1, buffs = {"B00W"}, duration = 5, caster = hero, area = false})
	list = R.poll(view, hero, 12.25, {RAGE}, casts)
	check(near(list[1].expires, 17.25), "recast refreshes the timer: " .. tostring(list[1].expires))
	check(list[1].since == 10.25, "refresh keeps the place")
	list = R.poll(view, hero, 12.5, {}, casts)
	check(#list == 0 and view.byId.B00W == nil, "a buff gone from the hero leaves the list")
	list = R.poll(view, hero, 12.75, {RAGE}, casts)
	check(#list == 1 and near(list[1].expires, 17.75), "back within the window: the latest cast matches again")
end

do
	local casts = R.newCasts()
	local view = R.newView()
	R.addCast(casts, {time = 1.0, buffs = {"B00W"}, duration = 5, caster = caster, area = false})
	check(R.poll(view, hero, 1.25, {RAGE}, casts)[1].expires == nil, "another unit's self cast does not time this hero")
	R.addCast(casts, {time = 2.0, buffs = {"Bslo"}, duration = 2, caster = caster, target = other, area = false})
	check(R.poll(view, hero, 2.25, {RAGE, SLOW}, casts)[2].expires == nil, "a cast on another unit does not time this hero")
	R.addCast(casts, {time = 3.0, buffs = {"Bslo"}, duration = 2, caster = caster, target = other, area = true, x = 0, y = 0, radius = 300})
	check(R.poll(view, hero, 3.1, {RAGE, SLOW}, casts, 600, 0)[2].expires == nil, "an area cast does not reach a hero outside its radius and margin")
	check(near(R.poll(view, hero, 3.25, {RAGE, SLOW}, casts, 450, 0)[2].expires, 5.25), "an area cast times a hero inside its radius and margin")
	local view2 = R.newView()
	R.addCast(casts, {time = 4.0, buffs = {"Bslo"}, duration = 2, caster = caster, target = hero, area = false})
	check(near(R.poll(view2, hero, 4.2, {SLOW}, casts)[1].expires, 6.2), "a cast on the hero times him")
	local view3 = R.newView()
	check(R.poll(view3, hero, 6.5, {SLOW}, casts)[1].expires == nil, "a cast older than the window is ignored")
	R.pruneCasts(casts, 5.5)
	check(#casts.list == 1 and casts.list[1].time == 4.0, "prune keeps the casts inside the window: " .. #casts.list)
	R.pruneCasts(casts, 6.5)
	check(#casts.list == 0, "prune drops the rest")
end

do
	local casts = R.newCasts()
	local view = R.newView()
	R.addCast(casts, {time = 0.0, buffs = {"B2W1"}, duration = 0, caster = hero, area = true})
	check(R.poll(view, hero, 0.25, {AURA}, casts)[1].expires == nil, "a zero duration means no timer")
	local held = R.newCasts()
	R.addCast(held, {time = 0.0, buffs = {"B2W1"}, duration = 9999, caster = hero, area = true})
	check(R.poll(R.newView(), hero, 0.25, {AURA}, held)[1].expires == nil, "a channel held until removed (9999 s) means no timer")
	local view2 = R.newView()
	check(R.poll(view2, hero, 9.0, {AURA}, R.newCasts())[1].expires == nil, "no matching cast: no timer")
	R.addCast(casts, {time = 9.0, buffs = {"B00W"}, duration = 1, caster = hero, area = false})
	local list = R.poll(view2, hero, 9.25, {AURA, RAGE}, casts)
	check(near(list[2].expires, 10.25), "timed")
	list = R.poll(view2, hero, 10.5, {AURA, RAGE}, casts)
	check(list[2].expires == nil, "a buff that outlives its timer shows without a time")
end

do
	local casts = R.newCasts()
	local view = R.newView()
	R.poll(view, hero, 1.0, {RAGE, AURA}, casts)
	check(view.hero == hero and #view.list == 2, "first hero")
	local swapped = {name = "tier2"}
	local list = R.poll(view, swapped, 1.25, {RAGE}, casts)
	check(view.hero == swapped and #list == 1 and list[1].since == 1.25, "a new hero unit starts a new list")
	list = R.poll(view, nil, 1.5, {}, casts)
	check(#list == 0, "no hero, no buffs")
end

do
	local store = R.newScripted()
	R.show(store, hero, "shield", {name = "Shield", icon = "a.blp", duration = 4, stacks = 2}, 1.0)
	R.show(store, hero, "mark", {name = "Mark", harmful = true}, 1.0)
	R.show(store, other, "x", {name = "X"}, 1.0)
	local live = R.live(store, hero, 2.0)
	check(#live == 2 and live[1].key == "shield" and near(live[1].expires, 5.0) and live[1].stacks == 2, "scripted entries")
	check(live[2].harmful and live[2].expires == nil, "permanent harmful entry")
	R.refresh(store, hero, "shield", {stacks = 3}, 3.0)
	check(live[1].stacks == 3 and near(live[1].expires, 5.0), "refresh changes only the given fields")
	R.refresh(store, hero, "shield", {duration = 4}, 3.0)
	check(near(live[1].expires, 7.0) and live[1].since == 1.0, "refresh with a duration restarts the time, keeps the place")
	R.show(store, hero, "shield", {name = "Shield", duration = 1}, 3.5)
	check(live[1].stacks == nil and near(live[1].expires, 4.5) and live[1].since == 1.0, "show again replaces the fields")
	check(R.refresh(store, hero, "none", {stacks = 1}, 3.5) == nil, "refresh of an unknown key does nothing")
	live = R.live(store, hero, 4.6)
	check(#live == 1 and live[1].key == "mark", "an expired entry goes")
	R.expire(store, hero, 4.6)
	R.hide(store, hero, "mark")
	check(#R.live(store, hero, 4.6) == 0 and store.units[hero] == nil, "hide removes the last entry")
	R.clear(store, other)
	check(store.units[other] == nil, "clear drops the unit")
end

do
	local function e(key, since, harmful)
		return {key = key, since = since, harmful = harmful}
	end
	local natives = {e("B003", 2.0), e("Bslo", 2.0, true), e("B001", 2.0), e("BPSE", 5.0, true)}
	local scripted = {e("boss_slow", 1.0, true), e("a_shield", 2.0), e("z_late", 9.0)}
	local rows = R.rows(natives, scripted)
	check(keys(rows.buffs) == "B001,B003,a_shield,z_late", "buffs by time, ties by key: " .. keys(rows.buffs))
	check(keys(rows.debuffs) == "boss_slow,Bslo,BPSE", "debuffs by time: " .. keys(rows.debuffs))
	local many = {}
	for i = 1, 14 do
		many[#many + 1] = e(string.format("B%03d", i), i)
	end
	rows = R.rows(many, {}, 12)
	check(#rows.buffs == 12 and rows.buffs[1].key == "B003" and rows.buffs[12].key == "B014", "row capped to the newest 12: " .. keys(rows.buffs))
	check(#rows.debuffs == 0, "no debuffs")
end

do
	local cast = {target = nil, area = true, caster = caster, x = 100, y = 100, radius = 0}
	check(R.plausible(cast, hero, 100 + R.TUNING.AREA + R.TUNING.MARGIN - 1, 100), "zero area reads as the default radius")
	check(not R.plausible(cast, hero, 100 + R.TUNING.AREA + R.TUNING.MARGIN + 1, 100), "the default radius has an end")
	cast.radius = nil
	check(R.plausible(cast, hero, 100, 100 + R.TUNING.AREA), "missing area reads as the default radius")
	check(not R.plausible(cast, hero, 5000, 5000), "an area cast across the map is not plausible")
	check(not R.plausible(cast, hero, nil, nil), "no hero position, no area match")
	check(R.plausible({target = hero, area = true, x = 0, y = 0, radius = 100}, hero, 9000, 9000), "the unit target always counts")
	check(R.plausible({target = nil, area = false, caster = hero}, hero), "own no-target cast")
	check(not R.plausible({target = nil, area = false, caster = caster}, hero), "another unit's no-target cast")
end

do
	local view = R.newView()
	local v0 = view.version
	R.poll(view, hero, 1.0, {RAGE}, nil)
	check(view.version == v0 + 1, "a new buff changes the version")
	R.poll(view, hero, 1.25, {RAGE}, nil)
	check(view.version == v0 + 1, "the same buffs keep the version")
	R.poll(view, hero, 1.5, {}, nil)
	check(view.version == v0 + 2, "a buff gone changes the version")
	R.poll(view, other, 1.75, {}, nil)
	check(view.version == v0 + 3, "a new hero changes the version")
	local store = R.newScripted()
	local s0 = store.version
	R.show(store, hero, "a", {name = "A", duration = 1}, 0.0)
	R.refresh(store, hero, "a", {stacks = 2}, 0.1)
	R.hide(store, hero, "none")
	check(store.version == s0 + 2, "show and refresh change the store version, hiding nothing does not")
	R.expire(store, hero, 0.5)
	check(store.version == s0 + 2 and #R.live(store, hero, 0.5) == 1, "nothing expired yet")
	check(#R.live(store, hero, 1.5) == 0 and store.version == s0 + 2, "live hides an expired entry without changing the store")
	R.expire(store, hero, 1.5)
	check(store.version == s0 + 3 and store.units[hero] == nil, "expire removes the entry and changes the version")
	R.show(store, hero, "b", {name = "B"}, 2.0)
	R.clear(store, hero)
	R.clear(store, hero)
	check(store.version == s0 + 5, "clear changes the version once")
end

do
	local view, store = R.newView(), R.newScripted()
	R.poll(view, hero, 1.0, {RAGE}, nil)
	R.show(store, hero, "mark", {name = "Mark", harmful = true}, 1.0)
	local rows = R.heroRows(view, store, hero, false, 2.0)
	check(#rows.buffs == 0 and #rows.debuffs == 0, "a dead hero draws empty rows")
	check(store.units[hero] ~= nil, "death keeps the scripted entries")
	R.poll(view, hero, 3.0, {}, nil)
	rows = R.heroRows(view, store, hero, true, 3.0)
	check(#rows.buffs == 0 and #rows.debuffs == 1 and rows.debuffs[1].key == "mark", "after the revive the scripted entry is back")
	check(#R.heroRows(view, store, nil, true, 3.0).debuffs == 0, "no hero, empty rows")
	check(#R.heroRows(view, store, other, true, 3.0).buffs == 0, "another unit than the polled hero shows no natives")
end

do
	check(R.shortSeconds(0) == "" and R.shortSeconds(1) == "1" and R.shortSeconds(58) == "58", "short seconds")
	check(R.shortSeconds(59) == "59" and R.shortSeconds(60) == "1m" and R.shortSeconds(3600) == "1h", "short minutes and hours")
end

print("BUFF_BAR_OK")

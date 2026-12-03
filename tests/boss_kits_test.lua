function FourCC(s) return s end
EVENT_PLAYER_UNIT_DEATH = "death"
Boss = {define = function(def) return def end}
Damage = {onBefore = function() end, onAfter = function() end}
Events = {onUnit = function() end}
Spells = {register = function() end}

dofile(arg[1] .. "/src/core/boss_geo.lua")
dofile(arg[1] .. "/src/bosses/cronk.lua")
dofile(arg[1] .. "/src/bosses/balar.lua")
dofile(arg[1] .. "/src/bosses/cospar.lua")

local function check(condition, message)
	if not condition then
		error(message, 2)
	end
end

local function has(list, u)
	for _, v in ipairs(list) do
		if v == u then
			return true
		end
	end
	return false
end

local cronk = {huntEvery = 20, huntEveryLate = 12, pathWidth = 150, landRadius = 250}
check(Cronk.huntEvery(cronk, false) == 20 and Cronk.huntEvery(cronk, nil) == 20 and Cronk.huntEvery(cronk, true) == 12, "hunt cadence switches at 20 %")

local function hero(name, x, y)
	return {unit = name, x = x, y = y}
end
local land, path = Cronk.leapVictims({
	hero("prey", 900, 0),
	hero("near prey", 900, 200),
	hero("on path", 500, 100),
	hero("beside path", 500, 200),
	hero("tank beside", 0, 100),
	hero("tank in the way", 100, 0),
	hero("behind", -200, 0),
}, 0, 0, 900, 0, cronk)
check(#land == 2 and has(land, "prey") and has(land, "near prey"), "landing hits the prey and anyone within 250 of it")
check(not has(path, "prey"), "a landed hero is not hit twice")
check(has(path, "on path") and not has(path, "beside path"), "path width 150")
check(not has(path, "tank beside") and not has(land, "tank beside"), "a tank beside him is off the path")
check(has(path, "tank in the way"), "a hero right in front of the leap is on the path")
check(not has(path, "behind"), "behind him is off the path")
land, path = Cronk.leapVictims({hero("prey", 100, 0)}, 0, 0, 100, 0, cronk)
check(#land == 1 and #path == 0, "a short leap has no path, only a landing")
land, path = Cronk.leapVictims({hero("moved", 900, 400)}, 0, 0, 900, 0, cronk)
check(#land == 0 and #path == 0, "a prey 400 to the side is missed")

local pack = Cronk.newPack()
check(Cronk.packDeath(pack, 1, 10, 10) == "revive", "first death with the partner alive waits for a revive")
check(Cronk.packRevive(pack, 1) and pack.revives == 1, "revive when the partner still lives")
check(not Cronk.packRevive(pack, 1), "no revive of a living wolf")
check(Cronk.packDeath(pack, 2, 30, 10) == "revive", "the other wolf dies alone")
check(Cronk.packRevive(pack, 2) and pack.revives == 2, "second revive")
check(Cronk.packDeath(pack, 1, 50, 10) == "alone", "no third revive in a wave")
check(not Cronk.packRevive(pack, 1) and pack.revives == 2, "revives capped at 2")
check(Cronk.packDeath(pack, 2, 55, 10) == "broken", "both dead within the window break the pack even with no revive left")
pack = Cronk.newPack()
Cronk.packDeath(pack, 2, 0, 10)
check(Cronk.packDeath(pack, 1, 10, 10) == "broken", "the second death at the window edge breaks the pack")
check(not Cronk.packRevive(pack, 2), "a broken pack does not revive")
pack = Cronk.newPack()
pack.revives = 2
Cronk.packDeath(pack, 1, 0, 10)
check(Cronk.packDeath(pack, 2, 10.5, 10) == "alone", "a second death after the window does not break the pack")

local balar = {shellPerHero = 400, shellMinHeroes = 2, avalancheEvery = 18, avalancheEveryLate = 12}
check(Balar.shellSize(3, balar) == 1200, "shell 400 per hero")
check(Balar.shellSize(1, balar) == 800 and Balar.shellSize(0, balar) == 800, "shell sized for at least 2 heroes")
check(Balar.shellSize(7, balar) == 2800, "shell for seven")
check(Balar.shellSize(3, {shellPerHero = 0, shellMinHeroes = 2}) == 0, "shellPerHero 0 turns the shell off")
check(Balar.shellText(768, 1200) == "ICE 64 %", "shell text: " .. Balar.shellText(768, 1200))
check(Balar.shellText(1200, 1200) == "ICE 100 %" and Balar.shellText(0, 1200) == "ICE 0 %" and Balar.shellText(1, 1200) == "ICE 1 %", "shell text bounds")
check(Balar.avalancheCount(0) == 0 and Balar.avalancheCount(1) == 1 and Balar.avalancheCount(4) == 1 and Balar.avalancheCount(5) == 2 and Balar.avalancheCount(7) == 2, "two circles from 5 heroes")
check(Balar.avalancheEvery(balar, false) == 18 and Balar.avalancheEvery(balar, true) == 12, "avalanche cadence switches at 30 %")
check(BossGeo.split(1000, 3) * 3 == 1000, "avalanche split")

check(Cospar.inBand(400, 100, 0, 0, 800, 0, 125), "a hero 100 beside the line is on it")
check(not Cospar.inBand(400, 150, 0, 0, 800, 0, 125), "a hero 150 beside the line is off it")
check(not Cospar.inBand(-50, 0, 0, 0, 800, 0, 125), "behind Cospar is off the line")
check(not Cospar.inBand(850, 0, 0, 0, 800, 0, 125), "past the end is off the line")
check(Cospar.inBand(0, -125, 0, 0, 0, -800, 125) and not Cospar.inBand(0, 0, 0, 0, 0, 0, 125), "any direction; an empty segment hits nobody")

local cospar = {chargeFirst = 8, chargeEvery = 22, waveFirst = 14, waveEvery = 13, waveWarn = 2, waveLength = 800, waveSpeed = 1050, waveGap = 1.5}
local busy = cospar.waveWarn + cospar.waveLength / cospar.waveSpeed
check(Cospar.waveDelay(14, 8, 30, cospar) == 0, "a wave between volleys starts at once")
check(math.abs(Cospar.waveDelay(27, 8, 30, cospar) - 4.5) < 1e-9, "a wave due just before a volley waits until 1.5 s after it")
check(math.abs(Cospar.waveDelay(30.5, 30, 52, cospar) - 1.0) < 1e-9, "a wave right after a volley waits out the gap")
check(Cospar.waveDelay(1, nil, 8, cospar) == 0 and Cospar.waveDelay(1, nil, nil, cospar) == 0, "no volley known")

local volleys = {}
for t = cospar.chargeFirst, 300, cospar.chargeEvery do
	volleys[#volleys + 1] = t
end
local function around(t)
	local last, next = nil, nil
	for _, v in ipairs(volleys) do
		if v <= t then
			last = v
		elseif next == nil then
			next = v
		end
	end
	return last, next
end
local waves, t = {}, cospar.waveFirst
while t < 250 do
	while true do
		local last, next = around(t)
		local delay = Cospar.waveDelay(t, last, next, cospar)
		if delay <= 0 then
			break
		end
		t = t + math.max(delay, 0.1)
	end
	waves[#waves + 1] = t
	t = t + cospar.waveEvery
end
for i, w in ipairs(waves) do
	for _, v in ipairs(volleys) do
		check(v < w - cospar.waveGap + 1e-9 or v >= w + busy + cospar.waveGap - 1e-9, "production wave at " .. w .. " overlaps the volley at " .. v)
	end
	if i > 1 then
		local gap = w - waves[i - 1]
		check(gap >= cospar.waveEvery - 1e-9 and gap <= cospar.waveEvery + busy + 2 * cospar.waveGap, "production waves " .. gap .. " s apart")
	end
end
check(#waves >= 16, "production cadence: " .. #waves .. " waves in 250 s")

print("BOSS_KITS_OK")

local root = arg[1]

function FourCC(s) return s end
dofile(root .. "/src/systems/unique_items.lua")

local state = {}
local hero, other = {}, {}
assert(not UniqueItems.hushRoll(state, hero, 10.01), "a roll above 10 misses")
assert(state[hero] == nil, "a miss starts no cooldown")
assert(UniqueItems.hushRoll(state, hero, 10), "a roll of 10 hits")
assert(not UniqueItems.hushRoll(state, hero, 0), "on cooldown: no second silence")
assert(UniqueItems.hushRoll(state, other, 0), "another holder has its own cooldown")
UniqueItems.hushReady(state, hero)
assert(UniqueItems.hushRoll(state, hero, 5), "ready again after the cooldown")

local hush = UniqueItems.HUSH
assert(hush.chance == 10 and hush.seconds == 2 and hush.cooldown == 8, "Hush numbers from the item list")
assert(UniqueItems.PACK.life == 1000 and UniqueItems.PACK.damage == 45, "Call of the Pack wolf stats")

assert(math.abs(UniqueItems.sapTick(400) - 20) < 1e-9, "Living Sap: 25 % of 400 over 5 ticks is 20 per tick")
local sap = UniqueItems.SAP
assert(sap.share == 0.25 and sap.seconds == 5 and sap.ticks == 5, "Living Sap numbers from the item list")

local bark, holder = {}, {}
assert(not UniqueItems.barkskinReady(bark, holder, 400, 1000, 0), "40 % life: no Barkskin")
assert(not UniqueItems.barkskinReady(bark, holder, 350, 1000, 0), "exactly 35 %: no Barkskin")
assert(not UniqueItems.barkskinReady(bark, holder, 0, 1000, 0), "a lethal hit: no Barkskin")
assert(UniqueItems.barkskinReady(bark, holder, 349, 1000, 10), "below 35 %: Barkskin")
assert(not UniqueItems.barkskinReady(bark, holder, 100, 1000, 69.9), "inside the 60 s cooldown")
assert(UniqueItems.barkskinReady(bark, holder, 100, 1000, 70), "ready after 60 s")
assert(UniqueItems.barkskinReady(bark, other, 100, 1000, 70), "each holder has its own cooldown")
local b = UniqueItems.BARKSKIN
assert(b.armor == 8 and b.seconds == 6 and b.healShare == 0.15 and b.below == 0.35, "Barkskin numbers from the item list")

local swings = {}
for i = 1, 4 do
	assert(not UniqueItems.splinterStep(swings, hero), "attack " .. i .. " is no Splinter")
end
assert(UniqueItems.splinterStep(swings, hero), "the 5th attack splinters")
assert(not UniqueItems.splinterStep(swings, hero), "the count starts over")
assert(not UniqueItems.splinterStep(swings, other), "another holder counts on its own")
assert(UniqueItems.splinterDamage(150) == 210, "Splinter: 60 + 1.0 x STR")
assert(UniqueItems.SPLINTER.radius == 250 and UniqueItems.SPLINTER.root == 1, "Splinter area and root")

local ready = {}
assert(UniqueItems.useActive(ready, hero, 0, 30), "an item active is ready at first")
assert(not UniqueItems.useActive(ready, hero, 29.9, 30), "the script cooldown holds")
assert(UniqueItems.useActive(ready, other, 10, 30), "each holder has its own cooldown")
assert(UniqueItems.useActive(ready, hero, 30, 30), "ready again when the cooldown ends")

local duel = UniqueItems.DUEL
assert(duel.ability == "A3U0" and duel.range == 600 and duel.seconds == 8 and duel.dealt == 0.20 and duel.taken == 0.20
	and duel.cooldown == 30, "Duel numbers from the design")
local duels, foe, third = {}, {}, {}
assert(UniqueItems.duelStart(duels, hero, foe, 100), "a duel starts")
assert(duels[hero].opponent == foe and duels[hero].untilT == 108 and duels[hero].readyAt == 130, "duel window and cooldown")
assert(not UniqueItems.duelStart(duels, hero, third, 129.9), "no second duel inside the 30 s cooldown")
assert(duels[hero].opponent == foe, "a refused duel keeps the opponent")
assert(math.abs(UniqueItems.duelFactor(duels, hero, foe, 101) - 1.2) < 1e-9, "the holder deals 20 % more to the opponent")
assert(math.abs(UniqueItems.duelFactor(duels, foe, hero, 101) - 0.8) < 1e-9, "the holder takes 20 % less from the opponent")
assert(UniqueItems.duelFactor(duels, hero, third, 101) == 1, "a third unit takes normal damage")
assert(UniqueItems.duelFactor(duels, third, hero, 101) == 1, "a third unit deals normal damage")
assert(UniqueItems.duelFactor(duels, other, foe, 101) == 1, "another hero gets nothing from the duel")
assert(UniqueItems.duelFactor(duels, hero, foe, 108) == 1, "the duel ends after 8 s")
assert(UniqueItems.duelBroken(duels, hero, third, 101), "attacking another enemy breaks the duel")
assert(not UniqueItems.duelBroken(duels, hero, foe, 101), "attacking the opponent keeps it")
assert(not UniqueItems.duelBroken(duels, hero, third, 108), "nothing to break after the window")
assert(not UniqueItems.duelBroken(duels, other, third, 101), "no duel, nothing to break")
assert(UniqueItems.duelStart(duels, hero, third, 130), "ready again after 30 s")

assert(UniqueItems.FANG == "I598" and UniqueItems.THROAT.below == 0.25, "Go for the Throat numbers")
assert(UniqueItems.throatCrit(249, 1000), "below 25 % life: a sure crit")
assert(not UniqueItems.throatCrit(250, 1000), "exactly 25 %: no forced crit")
assert(not UniqueItems.throatCrit(300, 1000), "above 25 %: no forced crit")
assert(not UniqueItems.throatCrit(0, 0), "no max life, no crit")

local roar = UniqueItems.ROAR
assert(UniqueItems.HIDE == "I599" and roar.ability == "A3U4" and roar.radius == 450 and roar.seconds == 8 and roar.share == 0.02
	and roar.cap == 10 and roar.cooldown == 30, "Ancient Roar numbers from the design")
local roars = {}
assert(UniqueItems.roarHeal(roars, hero, 0, 1000) == 0, "no roar, no heal")
assert(UniqueItems.roarStart(roars, hero, 100), "the roar starts")
assert(not UniqueItems.roarStart(roars, hero, 129.9), "no second roar inside the 30 s cooldown")
for i = 1, 10 do
	assert(UniqueItems.roarHeal(roars, hero, 101, 1000) == 20, "hit " .. i .. " heals 2 % of 1000")
end
assert(UniqueItems.roarHeal(roars, hero, 101, 1000) == 0, "the 11th hit heals nothing")
assert(UniqueItems.roarStart(roars, other, 100), "another holder roars on his own")
assert(UniqueItems.roarHeal(roars, other, 108, 1000) == 0, "the roar ends after 8 s")
assert(UniqueItems.roarHeal(roars, other, 107.9, 500) == 10, "inside 8 s the share follows max life")
assert(UniqueItems.roarStart(roars, hero, 130), "ready again after 30 s")
assert(roars[hero].heals == 0, "a new roar counts its heals from zero")

local lust = UniqueItems.BLOODLUST
assert(UniqueItems.FETISH == "I59A" and lust.speed == 0.10 and lust.seconds == 5, "Bloodlust numbers from the design")
assert(math.abs(UniqueItems.bloodlustDelta(2.2) - (2.2 / 1.1 - 2.2)) < 1e-9, "Bloodlust: 2.2 s becomes 2.0 s")
assert(math.abs(UniqueItems.bloodlustDelta(2.2) + 0.2) < 1e-9, "the delta is -0.2 s")
local moved, tank, archer = {}, {}, {}
assert(UniqueItems.bloodlustMove(moved, hero, tank) == nil, "a first heal moves nothing")
assert(UniqueItems.bloodlustMove(moved, hero, tank) == nil, "healing the same ally again moves nothing")
assert(UniqueItems.bloodlustMove(moved, hero, archer) == tank, "healing another ally moves it off the first")
assert(moved[hero] == archer, "the holder's Bloodlust is on the second ally")
assert(UniqueItems.bloodlustMove(moved, other, tank) == nil, "a second holder keeps his own record")

local web = UniqueItems.WEB
assert(UniqueItems.STING == "I02P" and web.ability == "A3U5" and web.range == 600 and web.seconds == 3 and web.bonus == 0.20
	and web.cooldown == 20, "Queen's Web numbers from the design")
local webbed = {}
assert(UniqueItems.webFactor(webbed, hero, foe, 0) == 1, "no web, no bonus")
UniqueItems.webOn(webbed, hero, foe, 50)
assert(math.abs(UniqueItems.webFactor(webbed, hero, foe, 52.9) - 1.2) < 1e-9, "the owner's attacks deal 20 % more")
assert(UniqueItems.webFactor(webbed, other, foe, 51) == 1, "another hero gets no bonus")
assert(UniqueItems.webFactor(webbed, hero, third, 51) == 1, "an unwebbed target takes normal damage")
assert(UniqueItems.webFactor(webbed, hero, foe, 53) == 1, "the web ends after 3 s")
UniqueItems.webOn(webbed, other, foe, 53)
assert(UniqueItems.webFactor(webbed, hero, foe, 54) == 1, "a newer web belongs to its new owner")

local step = UniqueItems.STEP
assert(UniqueItems.ORB == "I59B" and step.ability == "A3U6" and step.range == 500 and step.dash == 0.25 and step.window == 2.5
	and step.cooldown == 25, "Arcane Step numbers from the design")
local sx, sy = UniqueItems.stepPoint(0, 0, 300, 400, 500)
assert(sx == 300 and sy == 400, "a point at 500 is kept")
sx, sy = UniqueItems.stepPoint(100, 100, 100, 1100, 500)
assert(math.abs(sx - 100) < 1e-9 and math.abs(sy - 600) < 1e-9, "a point at 1000 is clamped to 500")
sx, sy = UniqueItems.stepPoint(0, 0, 60, 80, 500)
assert(sx == 60 and sy == 80, "a point inside the range is kept")
local stepped = {}
assert(not UniqueItems.stepCrit(stepped, hero, 0), "no step, no crit")
stepped[hero] = 10 + step.window
assert(UniqueItems.stepCrit(stepped, hero, 10), "a skill right after landing crits")
assert(UniqueItems.stepCrit(stepped, hero, 12.49), "inside 2.5 s it crits")
assert(not UniqueItems.stepCrit(stepped, hero, 12.5), "after 2.5 s it does not")
assert(not UniqueItems.stepCrit(stepped, other, 11), "another hero does not")

print("UNIQUE_ITEMS_OK")

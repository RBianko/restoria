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

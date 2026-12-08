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
	SABRE = "I597",
	DUEL = {ability = "A3U0", range = 600.00, seconds = 8.00, dealt = 0.20, taken = 0.20, cooldown = 30.00, step = 1.00},
}

do
	local SILENCE = FourCC("ANsi")
	local SILENCE_BUFF = FourCC("BNsi")
	local FROST_ORB = FourCC("AIob")
	local cooling = {}

	local ORDER_ATTACK = 851983

	local function holds(unit, code, leaving)
		local id = FourCC(code)
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and item ~= leaving and GetItemTypeId(item) == id then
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
			Heal.apply(nil, target, tick, Heal.NO_CRIT)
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
			Heal.apply(hero, hero, tick, Heal.NO_CRIT)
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
			Damage.deal(source, u, amount, Damage.PHYSICAL, Damage.NO_CRIT)
			if UnitAlive(u) and not Boss.isBoss(u) then
				root(u, s.root)
			end
		end
	end


	-- Taunts and roots never touch bosses, heroes or units of human players.
	local function tauntable(u)
		return UnitAlive(u) and not IsUnitType(u, UNIT_TYPE_HERO) and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
			and not Boss.isBoss(u) and GetPlayerController(GetOwningPlayer(u)) ~= MAP_CONTROL_USER
	end

	-- Item actives keep their cooldown in the script: drop, pet and pickup never skip it.
	function UniqueItems.useActive(ready, hero, now, cooldown)
		if ready[hero] ~= nil and now < ready[hero] then
			return false
		end
		ready[hero] = now + cooldown
		return true
	end

	local function showCooldown(unit, abilityId, readyAt, now)
		local left = (readyAt or 0) - now
		if left > 0 then
			BlzStartUnitAbilityCooldown(unit, abilityId, left)
		else
			BlzEndUnitAbilityCooldown(unit, abilityId)
		end
	end

	function UniqueItems.duelStart(duels, hero, target, now)
		local d = duels[hero]
		if d ~= nil and now < d.readyAt then
			return false
		end
		duels[hero] = {opponent = target, untilT = now + UniqueItems.DUEL.seconds, readyAt = now + UniqueItems.DUEL.cooldown}
		return true
	end

	function UniqueItems.duelFactor(duels, source, target, now)
		local d = duels[source]
		if d ~= nil and d.opponent == target and now < d.untilT then
			return 1 + UniqueItems.DUEL.dealt
		end
		d = duels[target]
		if d ~= nil and d.opponent == source and now < d.untilT then
			return 1 - UniqueItems.DUEL.taken
		end
		return 1
	end

	function UniqueItems.duelBroken(duels, hero, attacked, now)
		local d = duels[hero]
		return d ~= nil and now < d.untilT and attacked ~= d.opponent
	end

	local DUEL_HERO_EFFECT = "Abilities\\Spells\\Human\\InnerFire\\InnerFireTarget.mdl"
	local DUEL_TARGET_EFFECT = "Abilities\\Spells\\Undead\\Cripple\\CrippleTarget.mdl"
	local DUEL_KEY = "cospar_duel"
	local duels = {}
	local duelRuns = {}

	local duelHeroes = {}

	local function stopDuelRun(hero)
		local run = duelRuns[hero]
		if run == nil then
			return
		end
		duelRuns[hero] = nil
		for i = #duelHeroes, 1, -1 do
			if duelHeroes[i] == hero then
				table.remove(duelHeroes, i)
			end
		end
		PauseTimer(run.timer)
		DestroyTimer(run.timer)
		DestroyEffect(run.heroFx)
		DestroyEffect(run.targetFx)
		BuffBar.hide(hero, DUEL_KEY)
	end

	local function endDuel(hero)
		local d = duels[hero]
		if d ~= nil then
			d.untilT = math.min(d.untilT, Clock.now())
		end
		stopDuelRun(hero)
	end

	function UniqueItems.inDuel(hero, opponent)
		local d = duels[hero]
		return duelRuns[hero] ~= nil and d ~= nil and d.opponent == opponent and Clock.now() < d.untilT
	end

	local function onDuel(caster, target)
		local duel = UniqueItems.DUEL
		local id = FourCC(duel.ability)
		if not isHero(caster) or holds(caster, UniqueItems.SABRE) == nil then
			BlzEndUnitAbilityCooldown(caster, id)
			return
		end
		local now = Clock.now()
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster))
				or not UniqueItems.duelStart(duels, caster, target, now) then
			showCooldown(caster, id, duels[caster] and duels[caster].readyAt, now)
			return
		end
		showCooldown(caster, id, duels[caster].readyAt, now)
		stopDuelRun(caster)
		local run = {
			timer = CreateTimer(),
			heroFx = AddSpecialEffectTarget(DUEL_HERO_EFFECT, caster, "overhead"),
			targetFx = AddSpecialEffectTarget(DUEL_TARGET_EFFECT, target, "chest"),
		}
		duelRuns[caster] = run
		duelHeroes[#duelHeroes + 1] = caster
		BuffBar.show(caster, DUEL_KEY, {name = "Duel", icon = "ReplaceableTextures\\CommandButtons\\BTNBladeoftheCrimsonHeart.blp",
			tip = "You deal 20% more damage to your opponent and take 20% less from it.", duration = duel.seconds})
		local function taunt()
			if tauntable(target) then
				IssueTargetOrderById(target, ORDER_ATTACK, caster)
			end
		end
		taunt()
		TimerStart(run.timer, duel.step, true, function()
			if Clock.now() >= duels[caster].untilT or not UnitAlive(caster) or not UnitAlive(target) then
				endDuel(caster)
				return
			end
			taunt()
		end)
	end

	local function onDuelDamage(event)
		local factor = UniqueItems.duelFactor(duels, event.source, event.target, Clock.now())
		if factor ~= 1 then
			event.amount = event.amount * factor
		end
	end

	local function onDuelAttack(event)
		local source = event.source
		if event.isAttack and duelRuns[source] ~= nil and IsUnitEnemy(event.target, GetOwningPlayer(source))
				and UniqueItems.duelBroken(duels, source, event.target, Clock.now()) then
			endDuel(source)
		end
	end

	local function onDuelDeath()
		local dead = GetTriggerUnit()
		for i = #duelHeroes, 1, -1 do
			local hero = duelHeroes[i]
			if hero == dead or duels[hero].opponent == dead then
				endDuel(hero)
			end
		end
	end

	-- What a hero's item actives need on every inventory change: effects end with the item, cooldowns show the script's.
	local ACTIVES = {
		{code = UniqueItems.SABRE, ability = UniqueItems.DUEL.ability,
			readyAt = function(hero) return duels[hero] and duels[hero].readyAt end, stop = endDuel},
	}

	local function onActivesChanged(unit, leaving)
		if not isHero(unit) then
			return
		end
		local now = Clock.now()
		for i = 1, #ACTIVES do
			local a = ACTIVES[i]
			if holds(unit, a.code, leaving) == nil then
				a.stop(unit)
			else
				showCooldown(unit, FourCC(a.ability), a.readyAt(unit), now)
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
		Items.onChanged(onActivesChanged)
		Spells.register(UniqueItems.DUEL.ability, onDuel)
		Damage.onBefore(onDuelDamage)
		Damage.onAfter(onDuelAttack)
		Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDuelDeath)
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			endDuel(u)
			duels[u] = nil
			cooling[u] = nil
			barkskin[u] = nil
			splinters[u] = nil
			roots[u] = nil
		end)
	end
end

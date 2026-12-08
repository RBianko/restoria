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
	FANG = "I598",
	THROAT = {below = 0.25},
	HIDE = "I599",
	ROAR = {ability = "A3U4", radius = 450.00, seconds = 8.00, share = 0.02, cap = 10, cooldown = 30.00, step = 1.00},
	FETISH = "I59A",
	BLOODLUST = {speed = 0.10, seconds = 5.00},
	STING = "I02P",
	WEB = {ability = "A3U5", range = 600.00, seconds = 3.00, bonus = 0.20, cooldown = 20.00},
	ORB = "I59B",
	STEP = {ability = "A3U6", range = 500.00, dash = 0.25, window = 2.50, cooldown = 25.00},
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
	local function root(unit, seconds, model)
		local held = roots[unit]
		if held == nil then
			roots[unit] = {count = 1}
			SetUnitPropWindow(unit, 0.00)
		else
			held.count = held.count + 1
		end
		timedEffect(model or ROOT_EFFECT, unit, "origin", seconds)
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

	function UniqueItems.throatCrit(life, maxLife)
		return maxLife > 0 and life < maxLife * UniqueItems.THROAT.below
	end

	local function throat(event)
		local source, target = event.source, event.target
		if not event.isAttack or not isHero(source) or holds(source, UniqueItems.FANG) == nil then
			return false
		end
		if not IsUnitEnemy(target, GetOwningPlayer(source)) or IsUnitType(target, UNIT_TYPE_STRUCTURE) then
			return false
		end
		return UniqueItems.throatCrit(GetWidgetLife(target), BlzGetUnitMaxHP(target))
	end

	function UniqueItems.roarStart(state, hero, now)
		local r = state[hero]
		if r ~= nil and now < r.readyAt then
			return false
		end
		state[hero] = {untilT = now + UniqueItems.ROAR.seconds, heals = 0, readyAt = now + UniqueItems.ROAR.cooldown}
		return true
	end

	function UniqueItems.roarHeal(state, hero, now, maxLife)
		local r = state[hero]
		if r == nil or now >= r.untilT or r.heals >= UniqueItems.ROAR.cap then
			return 0
		end
		r.heals = r.heals + 1
		return UniqueItems.ROAR.share * maxLife
	end

	local ROAR_EFFECT = "Abilities\\Spells\\NightElf\\BattleRoar\\RoarCaster.mdl"
	local ROAR_HEAL_EFFECT = "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl"
	local ROAR_KEY = "bernaoz_roar"
	local roars = {}
	local roarTimers = {}
	local roarHealed = {}

	-- A pack lands many hits a second: one summed heal number per step instead of one per hit.
	local function flushRoarNumber(hero)
		local healed = roarHealed[hero]
		roarHealed[hero] = nil
		if healed ~= nil then
			Heal.showNumber(hero, healed)
		end
	end

	local function endRoar(hero)
		local r = roars[hero]
		if r ~= nil then
			r.untilT = math.min(r.untilT, Clock.now())
		end
		local t = roarTimers[hero]
		if t ~= nil then
			roarTimers[hero] = nil
			PauseTimer(t)
			DestroyTimer(t)
			BuffBar.hide(hero, ROAR_KEY)
		end
		flushRoarNumber(hero)
	end

	function UniqueItems.roaring(hero)
		return roarTimers[hero] ~= nil and Clock.now() < roars[hero].untilT
	end

	local function onRoar(caster)
		local roar = UniqueItems.ROAR
		local id = FourCC(roar.ability)
		if not isHero(caster) or holds(caster, UniqueItems.HIDE) == nil then
			BlzEndUnitAbilityCooldown(caster, id)
			return
		end
		local now = Clock.now()
		if not UniqueItems.roarStart(roars, caster, now) then
			showCooldown(caster, id, roars[caster].readyAt, now)
			return
		end
		showCooldown(caster, id, roars[caster].readyAt, now)
		local t = roarTimers[caster]
		if t ~= nil then
			PauseTimer(t)
			DestroyTimer(t)
		end
		DestroyEffect(AddSpecialEffectTarget(ROAR_EFFECT, caster, "origin"))
		BuffBar.show(caster, ROAR_KEY, {name = "Ancient Roar", icon = "ReplaceableTextures\\CommandButtons\\BTNBattleRoar.blp",
			tip = "Enemy attacks that hit you heal you.", duration = roar.seconds})
		local function taunt()
			local list = Targets.near(GetUnitX(caster), GetUnitY(caster), roar.radius, Targets.enemiesOf(caster))
			for i = 1, #list do
				if tauntable(list[i].unit) then
					IssueTargetOrderById(list[i].unit, ORDER_ATTACK, caster)
				end
			end
		end
		taunt()
		t = CreateTimer()
		roarTimers[caster] = t
		TimerStart(t, roar.step, true, function()
			flushRoarNumber(caster)
			if Clock.now() >= roars[caster].untilT or not UnitAlive(caster) then
				endRoar(caster)
				return
			end
			taunt()
		end)
	end

	-- The heal waits for the hit to land, so a hero at full life still gets it.
	local function onRoarHit(event)
		local hero = event.target
		if not event.isAttack or event.amount <= 0 or roarTimers[hero] == nil or not IsUnitEnemy(event.source, GetOwningPlayer(hero)) then
			return
		end
		local amount = UniqueItems.roarHeal(roars, hero, Clock.now(), BlzGetUnitMaxHP(hero))
		if amount <= 0 then
			return
		end
		local t = CreateTimer()
		TimerStart(t, 0.00, false, function()
			DestroyTimer(t)
			if UnitAlive(hero) then
				DestroyEffect(AddSpecialEffectTarget(ROAR_HEAL_EFFECT, hero, "origin"))
				local healed = Heal.apply(hero, hero, amount, Heal.QUIET)
				if healed > 0 then
					roarHealed[hero] = (roarHealed[hero] or 0) + healed
				end
				if roarTimers[hero] == nil then
					flushRoarNumber(hero)
				end
			end
		end)
	end

	function UniqueItems.bloodlustDelta(baseCooldown)
		return baseCooldown / (1 + UniqueItems.BLOODLUST.speed) - baseCooldown
	end

	function UniqueItems.bloodlustMove(state, holder, target)
		local previous = state[holder]
		state[holder] = target
		if previous ~= nil and previous ~= target then
			return previous
		end
		return nil
	end

	local LUST_EFFECT = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local LUST_KEY = "taro_bloodlust"
	local lustTarget = {}
	local lusts = {}

	local function endLust(target)
		local l = lusts[target]
		if l == nil then
			return
		end
		lusts[target] = nil
		PauseTimer(l.timer)
		DestroyTimer(l.timer)
		DestroyEffect(l.left)
		DestroyEffect(l.right)
		if GetUnitTypeId(target) ~= 0 then
			UnitDeltas.set(target, LUST_KEY, "attackCooldown", 0)
		end
		BuffBar.hide(target, LUST_KEY)
		for i = 1, #l.holders do
			if lustTarget[l.holders[i]] == target then
				lustTarget[l.holders[i]] = nil
			end
		end
	end

	local function releaseLust(holder, target)
		local l = lusts[target]
		if l == nil then
			return
		end
		for i = #l.holders, 1, -1 do
			if l.holders[i] == holder then
				table.remove(l.holders, i)
			end
		end
		if #l.holders == 0 then
			endLust(target)
		end
	end

	local function endHolderLust(holder)
		local target = lustTarget[holder]
		if target ~= nil then
			lustTarget[holder] = nil
			releaseLust(holder, target)
		end
	end

	-- One Bloodlust per target whoever casts it; a holder who heals another ally moves his.
	function UniqueItems.bloodlustApply(holder, target)
		local lust = UniqueItems.BLOODLUST
		local previous = UniqueItems.bloodlustMove(lustTarget, holder, target)
		if previous ~= nil then
			releaseLust(holder, previous)
		end
		local l = lusts[target]
		if l == nil then
			l = {holders = {}, timer = CreateTimer(),
				left = AddSpecialEffectTarget(LUST_EFFECT, target, "hand left"),
				right = AddSpecialEffectTarget(LUST_EFFECT, target, "hand right")}
			lusts[target] = l
			BuffBar.show(target, LUST_KEY, {name = "Bloodlust", icon = "ReplaceableTextures\\CommandButtons\\BTNBloodLust.blp",
				tip = "Attack speed increased by 10%.", duration = lust.seconds})
		else
			BuffBar.refresh(target, LUST_KEY, {duration = lust.seconds})
		end
		local known = false
		for i = 1, #l.holders do
			known = known or l.holders[i] == holder
		end
		if not known then
			l.holders[#l.holders + 1] = holder
		end
		UnitDeltas.set(target, LUST_KEY, "attackCooldown", UniqueItems.bloodlustDelta(UnitDeltas.base(target, "attackCooldown")))
		TimerStart(l.timer, lust.seconds, false, function()
			endLust(target)
		end)
	end

	function UniqueItems.bloodlusting(target)
		return lusts[target] ~= nil
	end

	local function onLustHeal(source, target, healed)
		if source == nil or healed <= 0 or target == source or not isHero(source) or not isHero(target) or not UnitAlive(target) then
			return
		end
		if holds(source, UniqueItems.FETISH) ~= nil then
			UniqueItems.bloodlustApply(source, target)
		end
	end

	function UniqueItems.webOn(webs, source, target, now)
		webs[target] = {owner = source, untilT = now + UniqueItems.WEB.seconds}
	end

	function UniqueItems.webFactor(webs, source, target, now)
		local w = webs[target]
		if w ~= nil and w.owner == source and now < w.untilT then
			return 1 + UniqueItems.WEB.bonus
		end
		return 1
	end

	local WEB_EFFECT = "Abilities\\Spells\\Undead\\Web\\WebTarget.mdl"
	local webs = {}
	local webReady = {}

	local function onWeb(caster, target)
		local web = UniqueItems.WEB
		local id = FourCC(web.ability)
		if not isHero(caster) or holds(caster, UniqueItems.STING) == nil then
			BlzEndUnitAbilityCooldown(caster, id)
			return
		end
		local now = Clock.now()
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster))
				or not UniqueItems.useActive(webReady, caster, now, web.cooldown) then
			showCooldown(caster, id, webReady[caster], now)
			return
		end
		showCooldown(caster, id, webReady[caster], now)
		UniqueItems.webOn(webs, caster, target, now)
		if tauntable(target) then
			root(target, web.seconds, WEB_EFFECT)
		else
			timedEffect(WEB_EFFECT, target, "origin", web.seconds)
		end
	end

	local function onWebHit(event)
		local source = event.source
		if not event.isAttack or webs[event.target] == nil or not isHero(source) or holds(source, UniqueItems.STING) == nil then
			return
		end
		local factor = UniqueItems.webFactor(webs, source, event.target, Clock.now())
		if factor ~= 1 then
			event.amount = event.amount * factor
		end
	end

	function UniqueItems.stepPoint(x0, y0, x, y, range)
		local dx, dy = x - x0, y - y0
		local d = math.sqrt(dx * dx + dy * dy)
		if d <= range then
			return x, y
		end
		return x0 + dx * range / d, y0 + dy * range / d
	end

	function UniqueItems.stepCrit(state, hero, now)
		return state[hero] ~= nil and now < state[hero]
	end

	local BLINK_OUT = "Abilities\\Spells\\NightElf\\Blink\\BlinkCaster.mdl"
	local BLINK_IN = "Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl"
	local STEP_KEY = "noaru_step"
	local steps = {}
	local stepReady = {}

	local function endStep(hero)
		if steps[hero] ~= nil then
			steps[hero] = nil
			BuffBar.hide(hero, STEP_KEY)
		end
	end

	function UniqueItems.stepping(hero)
		return UniqueItems.stepCrit(steps, hero, Clock.now())
	end

	local function onStep(caster, _, _, x, y)
		local step = UniqueItems.STEP
		local id = FourCC(step.ability)
		if not isHero(caster) or holds(caster, UniqueItems.ORB) == nil then
			BlzEndUnitAbilityCooldown(caster, id)
			return
		end
		local now = Clock.now()
		if not UniqueItems.useActive(stepReady, caster, now, step.cooldown) then
			showCooldown(caster, id, stepReady[caster], now)
			return
		end
		showCooldown(caster, id, stepReady[caster], now)
		local px, py = UniqueItems.stepPoint(GetUnitX(caster), GetUnitY(caster), x, y, step.range)
		DestroyEffect(AddSpecialEffect(BLINK_OUT, GetUnitX(caster), GetUnitY(caster)))
		Dash.move(caster, px, py, {duration = step.dash, onLand = function(unit, ex, ey)
			DestroyEffect(AddSpecialEffect(BLINK_IN, ex, ey))
			if holds(unit, UniqueItems.ORB) == nil then
				return
			end
			steps[unit] = Clock.now() + step.window
			BuffBar.show(unit, STEP_KEY, {name = "Arcane Step", icon = "ReplaceableTextures\\CommandButtons\\BTNBlink.blp",
				tip = "Your skills always crit.", duration = step.window})
		end})
	end

	-- Skill hits are Damage.deal hits: engine spell damage never reaches a crit forcer.
	local function stepCritical(event)
		local source = event.source
		if event.isAttack or steps[source] == nil or not isHero(source) or holds(source, UniqueItems.ORB) == nil then
			return false
		end
		return UniqueItems.stepCrit(steps, source, Clock.now())
	end

	-- What a hero's item actives need on every inventory change: effects end with the item, cooldowns show the script's.
	local ACTIVES = {
		{code = UniqueItems.SABRE, ability = UniqueItems.DUEL.ability,
			readyAt = function(hero) return duels[hero] and duels[hero].readyAt end, stop = endDuel},
		{code = UniqueItems.HIDE, ability = UniqueItems.ROAR.ability,
			readyAt = function(hero) return roars[hero] and roars[hero].readyAt end, stop = endRoar},
		{code = UniqueItems.STING, ability = UniqueItems.WEB.ability,
			readyAt = function(hero) return webReady[hero] end, stop = function() end},
		{code = UniqueItems.ORB, ability = UniqueItems.STEP.ability,
			readyAt = function(hero) return stepReady[hero] end, stop = endStep},
		{code = UniqueItems.FETISH, stop = endHolderLust},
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
			elseif a.ability ~= nil then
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
		Damage.critIf(throat)
		Spells.register(UniqueItems.ROAR.ability, onRoar)
		Damage.onAfter(onRoarHit)
		Heal.onApplied(onLustHeal)
		Spells.register(UniqueItems.WEB.ability, onWeb)
		Damage.onBefore(onWebHit)
		Spells.register(UniqueItems.STEP.ability, onStep)
		Damage.critIf(stepCritical)
		OnUnitDeindex(function()
			local u = GetIndexedUnit()
			endDuel(u)
			duels[u] = nil
			endRoar(u)
			roars[u] = nil
			endHolderLust(u)
			endLust(u)
			webs[u] = nil
			webReady[u] = nil
			endStep(u)
			stepReady[u] = nil
			cooling[u] = nil
			barkskin[u] = nil
			splinters[u] = nil
			roots[u] = nil
		end)
	end
end

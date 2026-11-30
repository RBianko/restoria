Defender = {
	WALL_RANGE = 400.00,
	WALL_ATTACK = 0.75,
	CHARGE_GAP = 90.00,
	CHARGE_TIME = 0.30,
	TAUNT_STEP = 1.00,
	RETRIBUTION_RANGE = 250.00,
	RETRIBUTION_COOLDOWN = 0.50,
	BULWARK_STR = 0.05,
}

do
	local SHIELD_WALL = FourCC("A2D2")
	local STANCE = FourCC("B2D1")
	local RETRIBUTION = FourCC("A2D4")
	local ORDER_ATTACK = 851983
	local CHARGE_EFFECT = "Abilities\\Spells\\Human\\Thunderclap\\ThunderClapCaster.mdl"
	local REDUCTION = {0.20, 0.25, 0.30, 0.35, 0.40}
	local SHARE = {0.15, 0.20, 0.25, 0.30, 0.35}
	local TAUNT = {3.0, 3.5, 4.0, 4.5, 5.0}
	local BULWARK_HP = {0.06, 0.08, 0.10, 0.12, 0.14}
	local redirecting = false
	local lastProc = {}

	function Defender.wallSplit(amount, share)
		local moved = amount * share
		return amount - moved, moved
	end

	function Defender.retributionReady(last, now)
		return last == nil or now - last >= Defender.RETRIBUTION_COOLDOWN
	end

	function Defender.bulwarkLife(maxLife, ownDelta, level)
		return math.floor((maxLife - ownDelta) * BULWARK_HP[level] + 0.5)
	end

	local function inStance(unit)
		return unit ~= nil and GetUnitAbilityLevel(unit, STANCE) > 0 and UnitAlive(unit)
	end

	local function isPlayerHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function guardOf(target)
		local owner = GetOwningPlayer(target)
		for i = 1, 7 do
			local hero = udg_HeroPlayer[i]
			if hero ~= nil and hero ~= target and inStance(hero) and not IsUnitEnemy(hero, owner) then
				local dx, dy = GetUnitX(hero) - GetUnitX(target), GetUnitY(hero) - GetUnitY(target)
				if dx * dx + dy * dy <= Defender.WALL_RANGE * Defender.WALL_RANGE then
					return hero
				end
			end
		end
		return nil
	end

	-- Runs before Difficulty scales hostile damage, so both parts of a shared hit are scaled once.
	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if target == nil then
			return
		end
		if inStance(target) then
			event.amount = event.amount * (1.00 - REDUCTION[GetUnitAbilityLevel(target, SHIELD_WALL)])
		end
		if event.isAttack and inStance(source) then
			event.amount = event.amount * Defender.WALL_ATTACK
		end
		-- A shared hit is never shared again.
		if redirecting or source == nil or event.amount <= 0 or not isPlayerHero(target) or not IsUnitEnemy(source, GetOwningPlayer(target)) then
			return
		end
		local guard = guardOf(target)
		if guard == nil then
			return
		end
		local kept, moved = Defender.wallSplit(event.amount, SHARE[GetUnitAbilityLevel(guard, SHIELD_WALL)])
		event.amount = kept
		redirecting = true
		SafeCall(Damage.deal, source, guard, moved, Damage.PHYSICAL)
		redirecting = false
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if not event.isAttack or source == nil or target == nil then
			return
		end
		local level = GetUnitAbilityLevel(target, RETRIBUTION)
		if level == 0 or not UnitAlive(source) or not IsUnitEnemy(source, GetOwningPlayer(target)) then
			return
		end
		local dx, dy = GetUnitX(source) - GetUnitX(target), GetUnitY(source) - GetUnitY(target)
		if dx * dx + dy * dy > Defender.RETRIBUTION_RANGE * Defender.RETRIBUTION_RANGE then
			return
		end
		local procs = lastProc[target]
		if procs == nil then
			procs = {}
			lastProc[target] = procs
		end
		local now = Clock.now()
		if not Defender.retributionReady(procs[source], now) then
			return
		end
		procs[source] = now
		Damage.deal(target, source, SkillScaling.amount(target, SkillScaling.row("A2D4"), level), Damage.ELEMENTAL)
	end

	local function taunt(defender, units, duration)
		local steps = math.max(1, math.floor(duration / Defender.TAUNT_STEP + 0.5))
		local done = 0
		local function order()
			for i = 1, #units do
				local u = units[i]
				if UnitAlive(u) and not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
					IssueTargetOrderById(u, ORDER_ATTACK, defender)
				end
			end
		end
		order()
		local t = CreateTimer()
		TimerStart(t, Defender.TAUNT_STEP, true, function()
			done = done + 1
			if done >= steps or not UnitAlive(defender) then
				PauseTimer(t)
				DestroyTimer(t)
				return
			end
			order()
		end)
	end

	local function shieldCharge(caster, target, level)
		if target == nil or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2D3")
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		local x, y = Targets.pointBefore(GetUnitX(caster), GetUnitY(caster), GetUnitX(target), GetUnitY(target), Defender.CHARGE_GAP)
		Dash.move(caster, x, y, {duration = Defender.CHARGE_TIME, onLand = function(unit)
			if not UnitAlive(target) then
				return
			end
			local amount = SkillScaling.amount(unit, row, level)
			DestroyEffect(AddSpecialEffect(CHARGE_EFFECT, GetUnitX(target), GetUnitY(target)))
			local list = Targets.near(GetUnitX(target), GetUnitY(target), radius, Targets.enemiesOf(unit))
			local hit, taunted = false, {}
			for i = 1, #list do
				Damage.deal(unit, list[i].unit, amount, Damage.PHYSICAL)
				taunted[#taunted + 1] = list[i].unit
				hit = hit or list[i].unit == target
			end
			if not hit then
				Damage.deal(unit, target, amount, Damage.PHYSICAL)
				taunted[#taunted + 1] = target
			end
			taunt(unit, taunted, TAUNT[level])
		end})
	end

	-- Bulwark: Had1 holds the flat armor; the STR part and the max HP share are tracked deltas.
	function Defender.refreshBulwark(hero)
		local level = GetUnitAbilityLevel(hero, FourCC("A2D1"))
		if level == 0 then
			UnitDeltas.set(hero, "A2D1", "armor", 0)
			UnitDeltas.set(hero, "A2D1", "maxLife", 0)
			return
		end
		UnitDeltas.set(hero, "A2D1", "armor", Defender.BULWARK_STR * GetHeroStr(hero, true))
		UnitDeltas.set(hero, "A2D1", "maxLife", Defender.bulwarkLife(BlzGetUnitMaxHP(hero), UnitDeltas.get(hero, "A2D1", "maxLife"), level))
	end

	Spells.register("A2D3", shieldCharge)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Defender.init()
		OnUnitDeindex(function()
			lastProc[GetIndexedUnit()] = nil
		end)
	end
end

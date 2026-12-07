Damned = {
	BRAND_TIME = 10.00,
	DRAIN_TICKS = 5,
	DRAIN_STEP = 0.10,
	DRAIN_BREAK = 750.00,
	DRAIN_HEAL_RANGE = 600.00,
	WAIL_RANGE = 400.00,
	WAIL_TIME = 5.00,
	FEAR_STEP = 0.20,
	FEAR_RUN = 300.00,
	REQUIEM_RANGE = 600.00,
	REQUIEM_TIME = 8.00,
	REQUIEM_FEAR = 2.00,
}

do
	local BRAND = "doom_brand"
	local WAILED = "wailed"
	local BRAND_HEROES = {4, 5, 6, 7, 7}
	local FEAR = {1.50, 1.75, 2.00, 2.25, 2.50}
	local WAIL_BONUS = {0.12, 0.15, 0.18, 0.21, 0.24}
	local REQUIEM = "requiem"
	local REQUIEM_SLOW = "A2M5"
	local REQUIEM_BONUS = {0.20, 0.25, 0.30}
	local REQUIEM_EFFECT = "Abilities\\Spells\\Undead\\DeathandDecay\\DeathandDecayTarget.mdl"
	local BRAND_EFFECT = "Abilities\\Spells\\Other\\HowlOfTerror\\HowlTarget.mdl"
	local BRAND_HIT_EFFECT = "Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl"
	local WAIL_EFFECT = "Abilities\\Spells\\Undead\\HowlOfTerror\\HowlCaster.mdl"
	local drains = {}
	local feared = {}
	local branding = false

	-- One bonus per distinct allied hero until the cap; returns true when this hit earns it.
	function Damned.brandHit(data, hero)
		if data.seen[hero] or data.count >= data.max then
			return false
		end
		data.seen[hero] = true
		data.count = data.count + 1
		return true
	end

	function Damned.wail(level)
		return FEAR[level], WAIL_BONUS[level]
	end

	function Damned.brandHeroes(level)
		return BRAND_HEROES[level]
	end

	function Damned.fleePoint(fromX, fromY, x, y, run)
		local dx, dy = x - fromX, y - fromY
		local length = math.sqrt(dx * dx + dy * dy)
		if length < 1.00 then
			dx, dy, length = 1.00, 0.00, 1.00
		end
		return x + dx / length * run, y + dy / length * run
	end

	function Damned.feared(unit)
		local ends = feared[unit]
		return ends ~= nil and ends > Clock.now()
	end

	function Damned.drainOf(caster)
		return drains[caster]
	end

	local function playerHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	local function doomBrand(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local mark = SkillMarks.add(target, BRAND, {owner = caster, max = 1, duration = Damned.BRAND_TIME})
		mark.data.bonus = SkillScaling.amount(caster, SkillScaling.row("A2M1"), level)
		mark.data.max = BRAND_HEROES[level]
		mark.data.seen = {}
		mark.data.count = 0
		DestroyEffect(AddSpecialEffectTarget(BRAND_EFFECT, target, "overhead"))
	end

	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if branding or source == nil or target == nil or event.amount <= 0 then
			return
		end
		local mark = SkillMarks.get(target, BRAND)
		if mark == nil or not playerHero(source) or IsUnitEnemy(source, GetOwningPlayer(mark.owner)) then
			return
		end
		if not Damned.brandHit(mark.data, source) then
			return
		end
		DestroyEffect(AddSpecialEffectTarget(BRAND_HIT_EFFECT, target, "origin"))
		branding = true
		SafeCall(Damage.deal, mark.owner, target, mark.data.bonus, Damage.ELEMENTAL)
		branding = false
	end

	local function stopDrain(caster)
		local drain = drains[caster]
		if drain == nil then
			return
		end
		drains[caster] = nil
		PauseTimer(drain.timer)
		DestroyTimer(drain.timer)
		DestroyLightning(drain.bolt)
	end

	local function stepDrain(caster, drain)
		local target = drain.target
		if not UnitAlive(caster) or not UnitAlive(target) then
			stopDrain(caster)
			return
		end
		local cx, cy, tx, ty = GetUnitX(caster), GetUnitY(caster), GetUnitX(target), GetUnitY(target)
		local dx, dy = tx - cx, ty - cy
		if dx * dx + dy * dy > Damned.DRAIN_BREAK * Damned.DRAIN_BREAK then
			stopDrain(caster)
			return
		end
		MoveLightningEx(drain.bolt, true, cx, cy, BlzGetUnitZ(caster) + 60.00, tx, ty, BlzGetUnitZ(target) + 60.00)
		drain.steps = drain.steps + 1
		if drain.steps < drain.stepsPerTick then
			return
		end
		drain.steps = 0
		drain.ticks = drain.ticks + 1
		local _, landed = Damage.deal(caster, target, drain.perTick, Damage.ELEMENTAL, Damage.NO_CRIT)
		local ally = Targets.mostInjuredHero(caster, Damned.DRAIN_HEAL_RANGE)
		if ally ~= nil and landed ~= nil and landed > 0 then
			Heal.apply(caster, ally, landed, Heal.NO_CRIT)
		end
		if drain.ticks >= Damned.DRAIN_TICKS then
			stopDrain(caster)
		end
	end

	local function drainSpirit(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		stopDrain(caster)
		local total = SkillScaling.amount(caster, SkillScaling.row("A2M2"), level)
		local drain = {
			target = target, perTick = total / Damned.DRAIN_TICKS, ticks = 0, steps = 0,
			stepsPerTick = math.floor(1.00 / Damned.DRAIN_STEP + 0.5), timer = CreateTimer(),
			bolt = AddLightningEx("DRAL", true, GetUnitX(caster), GetUnitY(caster), BlzGetUnitZ(caster) + 60.00,
				GetUnitX(target), GetUnitY(target), BlzGetUnitZ(target) + 60.00),
		}
		drains[caster] = drain
		TimerStart(drain.timer, Damned.DRAIN_STEP, true, function()
			stepDrain(caster, drain)
		end)
	end

	local function fear(unit, fromX, fromY, duration)
		local ends = Clock.now() + duration
		if feared[unit] ~= nil and feared[unit] >= ends then
			return
		end
		local fresh = feared[unit] == nil
		feared[unit] = ends
		if not fresh then
			return
		end
		local t = CreateTimer()
		local function run()
			if not UnitAlive(unit) or feared[unit] == nil or feared[unit] <= Clock.now() then
				feared[unit] = nil
				PauseTimer(t)
				DestroyTimer(t)
				if UnitAlive(unit) then
					IssueImmediateOrder(unit, "stop")
				end
				return
			end
			IssuePointOrder(unit, "move", Damned.fleePoint(fromX, fromY, GetUnitX(unit), GetUnitY(unit), Damned.FEAR_RUN))
		end
		run()
		TimerStart(t, Damned.FEAR_STEP, true, run)
	end

	local function wail(caster, _, level)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(WAIL_EFFECT, x, y))
		local list = Targets.near(x, y, Damned.WAIL_RANGE, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			local mark = SkillMarks.add(u, WAILED, {owner = caster, max = 1, duration = Damned.WAIL_TIME})
			mark.data.bonus = math.max(mark.data.bonus or 0.00, WAIL_BONUS[level])
			if not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
				fear(u, x, y, FEAR[level])
			end
		end
	end

	function Damned.requiem(level)
		return REQUIEM_BONUS[level]
	end

	local function requiem(caster, _, level)
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(REQUIEM_EFFECT, x, y))
		local list = Targets.near(x, y, Damned.REQUIEM_RANGE, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			local mark = SkillMarks.add(u, REQUIEM, {owner = caster, max = 1, duration = Damned.REQUIEM_TIME})
			mark.data.bonus = math.max(mark.data.bonus or 0.00, REQUIEM_BONUS[level])
			DummyCast.target(caster, REQUIEM_SLOW, 1, "slow", u)
			if not IsUnitType(u, UNIT_TYPE_HERO) and not Boss.isBoss(u) then
				fear(u, x, y, Damned.REQUIEM_FEAR)
			end
		end
	end

	local function onBeforeDamage(event)
		local source, target = event.source, event.target
		if source ~= nil and event.isAttack and Damned.feared(source) then
			event.amount = 0.00
			return
		end
		if target == nil then
			return
		end
		local mark = SkillMarks.get(target, WAILED)
		if mark ~= nil then
			event.amount = event.amount * (1.00 + mark.data.bonus)
		end
		local doomed = SkillMarks.get(target, REQUIEM)
		if doomed ~= nil then
			event.amount = event.amount * (1.00 + doomed.data.bonus)
		end
	end

	Spells.register("A2M1", doomBrand)
	Spells.register("A2M2", drainSpirit)
	Spells.register("A2M3", wail)
	Spells.register("A2M4", requiem)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Damned.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			stopDrain(unit)
			feared[unit] = nil
		end)
	end
end

do
	local BACKSTAB_WINDOW = 3.00
	local LIGHTNING_TIME = 0.50
	local backstabs = {}

	-- Looks the stock base gave before the skill moved onto Channel: a dummy copy of the old ability, or art and lightning.
	local LOOKS = {
		A00T = {lightning = "CLPB", art = "Abilities\\Weapons\\Bolt\\BoltImpact.mdl"},
		A01J = {dummy = "A3E2", order = "thunderbolt", control = true},
		A01H = {dummy = "A3E3", order = "thunderbolt", control = true},
		A01G = {dummy = "A3E4", order = "acidbomb"},
		A01M = {dummy = "A3E5", order = "shadowstrike"},
		A016 = {art = "Abilities\\Spells\\Human\\HolyBolt\\HolyBoltSpecialArt.mdl"},
		A01O = {lightning = "HWPB", bounce = "HWSB", art = "Abilities\\Spells\\Undead\\VampiricAura\\VampiricAuraTarget.mdl"},
	}

	local function kindOf(row)
		return row.damage == "physical" and Damage.PHYSICAL or Damage.ELEMENTAL
	end

	local function isEnemy(caster, target)
		return target ~= nil and UnitAlive(target) and IsUnitEnemy(target, GetOwningPlayer(caster))
	end

	local function overTime(row, fn)
		local t = CreateTimer()
		local tick = 0
		TimerStart(t, row.duration / row.ticks, true, function()
			tick = tick + 1
			if not fn() or tick >= row.ticks then
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	local function areaOf(caster, row, level, fallback)
		local radius = BlzGetAbilityRealLevelField(BlzGetUnitAbility(caster, row.id), ABILITY_RLF_AREA_OF_EFFECT, level - 1)
		return radius > 0 and radius or fallback
	end

	local function flash(kind, from, to)
		local bolt = AddLightningEx(kind, true, GetUnitX(from), GetUnitY(from), BlzGetUnitZ(from) + 60.00,
			GetUnitX(to), GetUnitY(to), BlzGetUnitZ(to) + 60.00)
		local t = CreateTimer()
		TimerStart(t, LIGHTNING_TIME, false, function()
			DestroyTimer(t)
			DestroyLightning(bolt)
		end)
	end

	local function show(look, caster, target, level)
		if look == nil or target == nil or not UnitAlive(target) then
			return
		end
		if look.lightning ~= nil then
			flash(look.lightning, caster, target)
		end
		if look.art ~= nil then
			DestroyEffect(AddSpecialEffectTarget(look.art, target, "origin"))
		end
		if look.dummy ~= nil and (not look.control or Cast.takeControl(caster, target)) then
			DummyCast.target(caster, look.dummy, level, look.order, target)
		end
	end

	local SHAPES = {}

	function SHAPES.nuke(row, caster, target, level)
		if isEnemy(caster, target) then
			Damage.deal(caster, target, SkillScaling.amount(caster, row, level), kindOf(row))
		end
	end

	function SHAPES.dot(row, caster, target, level)
		if not isEnemy(caster, target) then
			return
		end
		local perTick = SkillScaling.amount(caster, row, level) / row.ticks
		local kind = kindOf(row)
		overTime(row, function()
			if not UnitAlive(target) then
				return false
			end
			Damage.deal(caster, target, perTick, kind, Damage.NO_CRIT)
			return true
		end)
	end

	function SHAPES.aoe(row, caster, target, level)
		local amount = SkillScaling.amount(caster, row, level)
		local kind = kindOf(row)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), areaOf(caster, row, level, 250.00), Targets.enemiesOf(caster))
		local count = row.maxTargets and math.min(#list, row.maxTargets[level]) or #list
		for i = 1, count do
			Damage.deal(caster, list[i].unit, amount, kind)
		end
	end

	-- Death Coil also lets the Warlock target himself; the self-heal comes either way, without spell power.
	function SHAPES.drain(row, caster, target, level)
		if target ~= caster and isEnemy(caster, target) then
			Damage.deal(caster, target, SkillScaling.amount(caster, row, level), kindOf(row))
		end
		local base = SkillScaling.compute(row, level, SkillScaling.statOf(caster, row.stat), 0.00)
		Heal.apply(caster, caster, base * row.selfHeal)
	end

	-- Holy Light base: the engine also lets enemy undead be targeted; the spell only heals, so they are left alone.
	function SHAPES.heal(row, caster, target, level)
		if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		Heal.apply(caster, target, SkillScaling.amount(caster, row, level))
	end

	function SHAPES.hot(row, caster, target, level)
		if target == nil or not UnitAlive(target) then
			return
		end
		local perTick = SkillScaling.amount(caster, row, level) / row.ticks
		overTime(row, function()
			if not UnitAlive(target) then
				return false
			end
			Heal.apply(caster, target, perTick, Heal.NO_CRIT)
			return true
		end)
	end

	function SHAPES.chain(row, caster, target, level)
		if target == nil or IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local shares = SkillScaling.chainShares(SkillScaling.amount(caster, row, level), row.targets, row.growth)
		local radius = areaOf(caster, row, level, 500.00)
		local owner = GetOwningPlayer(caster)
		local healed = {}
		local look = LOOKS[row.code]
		local from, current = caster, target
		for i = 1, row.targets do
			if look ~= nil then
				flash(i == 1 and look.lightning or look.bounce, from, current)
				DestroyEffect(AddSpecialEffectTarget(look.art, current, "origin"))
			end
			Heal.apply(caster, current, shares[i])
			healed[current] = true
			local bounce = Targets.near(GetUnitX(current), GetUnitY(current), radius, function(u)
				return not healed[u] and UnitAlive(u) and not IsUnitEnemy(u, owner) and not IsUnitHidden(u)
					and not IsUnitType(u, UNIT_TYPE_STRUCTURE)
					and GetUnitState(u, UNIT_STATE_LIFE) < GetUnitState(u, UNIT_STATE_MAX_LIFE)
			end)[1]
			if bounce == nil then
				return
			end
			from, current = current, bounce.unit
		end
	end

	-- Wind Walk breaks when the attack lands, so the buff is checked when the attack starts and the bonus follows the hit.
	local function onAttacked(target)
		local attacker = GetAttacker()
		local row = SkillScaling.row("A05T")
		local level = GetUnitAbilityLevel(attacker, row.id)
		if level > 0 and GetUnitAbilityLevel(attacker, FourCC("BOwk")) > 0 then
			backstabs[attacker] = {target = target, level = level, at = Clock.now()}
		end
	end

	local function onDamage(event)
		local pending = backstabs[event.source]
		if pending == nil or not event.isAttack or pending.target ~= event.target then
			return
		end
		backstabs[event.source] = nil
		if Clock.now() - pending.at <= BACKSTAB_WINDOW then
			local row = SkillScaling.row("A05T")
			Damage.deal(event.source, event.target, SkillScaling.amount(event.source, row, pending.level), kindOf(row))
		end
	end

	for i = 1, #SkillScaling.ROWS do
		local row = SkillScaling.ROWS[i]
		row.id = FourCC(row.code)
		local shape = SHAPES[row.shape]
		if shape then
			local look = LOOKS[row.code]
			local opts = row.castTime ~= nil and {castTime = row.castTime, label = row.label, filler = row.filler} or nil
			Spells.register(row.code, function(caster, target, level)
				shape(row, caster, target, level)
				if row.shape ~= "chain" then
					show(look, caster, target, level)
				end
			end, opts)
		end
	end
	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
	Damage.onAfter(onDamage)
end

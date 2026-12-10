Overlord = {
	SIPHON_STEP = 0.50,
	SIPHON_STEP_MIN = 0.05,
	SIPHON_TICKS = 8,
	SIPHON_RANGE = 800.00,
	SIPHON_HEAL = 0.40,
	HEX_STEP = 1.00,
	HEX_JUMP = 450.00,
	RADIANCE_STEP = 1.00,
	PLAGUE_TIME = 10.00,
	PLAGUE_TICKS = 10,
	PLAGUE_RANGE = 500.00,
	PLAGUE_HEAL = 0.05,
}

do
	local RADIANCE = FourCC("A2O3")
	local RADIANCE_RANGE = {300, 325, 350, 375, 400}
	local JUMP_EFFECT = "Abilities\\Spells\\Undead\\AnimateDead\\AnimateDeadTarget.mdl"
	local RADIANCE_EFFECT = "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl"
	local PLAGUE_EFFECT = "Abilities\\Spells\\Undead\\DeathandDecay\\DeathandDecayTarget.mdl"
	local PLAGUE_TARGET_EFFECT = "Abilities\\Spells\\Undead\\PlagueCloud\\PlagueCloudtarget.mdl"
	local PLAGUE = "plague"
	local hexes = {}

	function Overlord.radianceRange(level)
		return RADIANCE_RANGE[level]
	end

	function Overlord.siphonTick(total)
		return total / Overlord.SIPHON_TICKS
	end

	function Overlord.siphonStep(castingSpeed)
		return math.max(Overlord.SIPHON_STEP_MIN, Overlord.SIPHON_STEP / (1.00 + math.max(0.00, castingSpeed or 0.00)))
	end

	local function soulSiphon(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2O1")
		local perTick = Overlord.siphonTick(SkillScaling.amount(caster, row, level))
		local drain = OrderId("drain")
		-- The channel is the filler: Casting Speed shortens it, its cooldown is its length and it ends at the 8th pulse.
		local step = Overlord.siphonStep(Stats.get(caster, "castingSpeed"))
		BlzStartUnitAbilityCooldown(caster, row.id, step * Overlord.SIPHON_TICKS)
		Channel.track(caster, {
			interval = step, ticks = Overlord.SIPHON_TICKS, order = drain, target = target,
			breakRange = Overlord.SIPHON_RANGE,
			onTick = function()
				Damage.deal(caster, target, perTick, Damage.ELEMENTAL, Damage.NO_CRIT)
				Heal.apply(caster, caster, perTick * Overlord.SIPHON_HEAL, Heal.NO_CRIT)
			end,
			onEnd = function(_, reason)
				if reason == "done" then
					BlzEndUnitAbilityCooldown(caster, row.id)
				end
				if (reason == "range" or reason == "done") and GetUnitCurrentOrder(caster) == drain then
					IssueImmediateOrder(caster, "stop")
				end
			end,
		})
	end

	function Overlord.hexOf(unit, caster)
		for i = 1, #hexes do
			local hex = hexes[i]
			if hex.target == unit and (caster == nil or hex.caster == caster) then
				return hex
			end
		end
		return nil
	end

	local function endHex(hex)
		if hex.ended then
			return
		end
		hex.ended = true
		PauseTimer(hex.timer)
		DestroyTimer(hex.timer)
		for i = #hexes, 1, -1 do
			if hexes[i] == hex then
				table.remove(hexes, i)
			end
		end
	end

	local function hexOfDecay(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local row = SkillScaling.row("A2O2")
		local old = Overlord.hexOf(target, caster)
		if old ~= nil then
			endHex(old)
		end
		local hex = {caster = caster, target = target, left = row.ticks, perTick = SkillScaling.amount(caster, row, level) / row.ticks, timer = CreateTimer()}
		hexes[#hexes + 1] = hex
		TimerStart(hex.timer, row.duration / row.ticks, true, function()
			if GetUnitTypeId(hex.caster) == 0 or not UnitAlive(hex.target) then
				endHex(hex)
				return
			end
			hex.left = hex.left - 1
			Damage.deal(hex.caster, hex.target, hex.perTick, Damage.ELEMENTAL, Damage.NO_CRIT)
			if hex.left <= 0 then
				endHex(hex)
			end
		end)
	end

	-- The mark outlives the last tick, so a kill by the last tick still heals.
	local function plagueNova(caster, _, level)
		local perTick = SkillScaling.amount(caster, SkillScaling.row("A2O4"), level) / Overlord.PLAGUE_TICKS
		local x, y = GetUnitX(caster), GetUnitY(caster)
		DestroyEffect(AddSpecialEffect(PLAGUE_EFFECT, x, y))
		local list = Targets.near(x, y, Overlord.PLAGUE_RANGE, Targets.enemiesOf(caster))
		if #list == 0 then
			return
		end
		local victims = {}
		for i = 1, #list do
			local u = list[i].unit
			SkillMarks.add(u, PLAGUE, {owner = caster, max = 1, duration = Overlord.PLAGUE_TIME + 0.50})
			victims[i] = {unit = u, effect = AddSpecialEffectTarget(PLAGUE_TARGET_EFFECT, u, "overhead")}
		end
		local t = CreateTimer()
		local tick = 0
		TimerStart(t, Overlord.PLAGUE_TIME / Overlord.PLAGUE_TICKS, true, function()
			tick = tick + 1
			local gone = GetUnitTypeId(caster) == 0
			for i = 1, #victims do
				if not gone and UnitAlive(victims[i].unit) then
					Damage.deal(caster, victims[i].unit, perTick, Damage.ELEMENTAL, Damage.NO_CRIT)
				end
			end
			if gone or tick >= Overlord.PLAGUE_TICKS then
				for i = 1, #victims do
					DestroyEffect(victims[i].effect)
				end
				PauseTimer(t)
				DestroyTimer(t)
			end
		end)
	end

	-- The hex moves with its remaining ticks to the nearest enemy that does not carry this Overlord's hex yet.
	local function onDeath(dying)
		local plague = SkillMarks.get(dying, PLAGUE)
		if plague ~= nil then
			SkillMarks.remove(dying, PLAGUE, plague.owner)
			if UnitAlive(plague.owner) then
				Heal.apply(plague.owner, plague.owner, BlzGetUnitMaxHP(plague.owner) * Overlord.PLAGUE_HEAL)
			end
		end
		local moving = {}
		for i = 1, #hexes do
			if hexes[i].target == dying then
				moving[#moving + 1] = hexes[i]
			end
		end
		for i = 1, #moving do
			local hex = moving[i]
			local enemy = Targets.enemiesOf(hex.caster)
			local next = Targets.near(GetUnitX(dying), GetUnitY(dying), Overlord.HEX_JUMP, function(u)
				return u ~= dying and enemy(u) and Overlord.hexOf(u, hex.caster) == nil
			end)[1]
			if next == nil or hex.left <= 0 or GetUnitTypeId(hex.caster) == 0 then
				endHex(hex)
			else
				hex.target = next.unit
				DestroyEffect(AddSpecialEffectTarget(JUMP_EFFECT, next.unit, "origin"))
			end
		end
	end

	local function radiate(hero, level)
		local amount = SkillScaling.amount(hero, SkillScaling.row("A2O3"), level)
		local list = Targets.near(GetUnitX(hero), GetUnitY(hero), RADIANCE_RANGE[level], Targets.enemiesOf(hero))
		for i = 1, #list do
			DestroyEffect(AddSpecialEffectTarget(RADIANCE_EFFECT, list[i].unit, "chest"))
			Damage.deal(hero, list[i].unit, amount, Damage.ELEMENTAL, Damage.NO_CRIT)
		end
	end

	Spells.register("A2O1", soulSiphon)
	Spells.register("A2O2", hexOfDecay)
	Spells.register("A2O4", plagueNova, {castTime = SkillScaling.row("A2O4").castTime})
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)

	function Overlord.init()
		TimerStart(CreateTimer(), Overlord.RADIANCE_STEP, true, function()
			for i = 1, 7 do
				local hero = udg_HeroPlayer[i]
				if hero ~= nil and UnitAlive(hero) then
					local level = GetUnitAbilityLevel(hero, RADIANCE)
					if level > 0 then
						radiate(hero, level)
					end
				end
			end
		end)
	end
end

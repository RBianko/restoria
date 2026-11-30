Overlord = {
	SIPHON_STEP = 0.50,
	SIPHON_TICKS = 8,
	SIPHON_RANGE = 800.00,
	SIPHON_HEAL = 0.40,
	HEX_STEP = 1.00,
	HEX_JUMP = 450.00,
	RADIANCE_STEP = 1.00,
}

do
	local RADIANCE = FourCC("A2O3")
	local RADIANCE_RANGE = {300, 325, 350, 375, 400}
	local JUMP_EFFECT = "Abilities\\Spells\\Undead\\AnimateDead\\AnimateDeadTarget.mdl"
	local RADIANCE_EFFECT = "Abilities\\Weapons\\AvengerMissile\\AvengerMissile.mdl"
	local hexes = {}

	function Overlord.radianceRange(level)
		return RADIANCE_RANGE[level]
	end

	function Overlord.siphonTick(total)
		return total / Overlord.SIPHON_TICKS
	end

	local function soulSiphon(caster, target, level)
		if target == nil or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		local perTick = Overlord.siphonTick(SkillScaling.amount(caster, SkillScaling.row("A2O1"), level))
		local drain = OrderId("drain")
		Channel.track(caster, {
			interval = Overlord.SIPHON_STEP, ticks = Overlord.SIPHON_TICKS, order = drain, target = target,
			breakRange = Overlord.SIPHON_RANGE,
			onTick = function()
				Damage.deal(caster, target, perTick, Damage.ELEMENTAL)
				Heal.apply(caster, caster, perTick * Overlord.SIPHON_HEAL)
			end,
			onEnd = function(_, reason)
				if reason == "range" and GetUnitCurrentOrder(caster) == drain then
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
			Damage.deal(hex.caster, hex.target, hex.perTick, Damage.ELEMENTAL)
			if hex.left <= 0 then
				endHex(hex)
			end
		end)
	end

	-- The hex moves with its remaining ticks to the nearest enemy that does not carry this Overlord's hex yet.
	local function onDeath(dying)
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
			Damage.deal(hero, list[i].unit, amount, Damage.ELEMENTAL)
		end
	end

	Spells.register("A2O1", soulSiphon)
	Spells.register("A2O2", hexOfDecay)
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

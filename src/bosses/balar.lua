do
	local NOVA = FourCC("ACfn")
	local ENRAGE_ART = "Abilities\\Spells\\Orc\\Bloodlust\\BloodlustTarget.mdl"
	local novaTargets = {}
	local novaDummies = {}
	local def = nil

	local function isTargetHero(u)
		return IsUnitType(u, UNIT_TYPE_HERO)
			and UnitAlive(u)
			and GetUnitTypeId(u) ~= FourCC("U002")
			and GetPlayerController(GetOwningPlayer(u)) == MAP_CONTROL_USER
	end

	local function inRange(boss, u, range)
		local dx, dy = GetUnitX(u) - GetUnitX(boss), GetUnitY(u) - GetUnitY(boss)
		return dx * dx + dy * dy <= range * range
	end

	local function novaTarget(fight)
		local boss = fight.def.unit
		local range = fight.def.tuning.novaRange
		local target = fight.target
		if target and isTargetHero(target) and inRange(boss, target, range) then
			return target
		end
		local best, bestDist = nil, nil
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, GetUnitX(boss), GetUnitY(boss), range, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if isTargetHero(u) then
				local dx, dy = GetUnitX(u) - GetUnitX(boss), GetUnitY(u) - GetUnitY(boss)
				local dist = dx * dx + dy * dy
				if bestDist == nil or dist < bestDist then
					best, bestDist = u, dist
				end
			end
		end)
		DestroyGroup(g)
		return best
	end

	local function frostNova(fight)
		local target = novaTarget(fight)
		if target == nil then
			return
		end
		local dummy = fight:dummy("h01T", GetUnitX(target), GetUnitY(target), 3.00)
		UnitAddAbility(dummy, NOVA)
		BlzSetUnitAbilityManaCost(dummy, NOVA, 0, 0)
		BlzSetUnitAbilityCooldown(dummy, NOVA, 0, 0.00)
		novaTargets[dummy] = {fight = fight, target = target}
		novaDummies[dummy] = true
		local t = CreateTimer()
		TimerStart(t, 3.50, false, function()
			novaTargets[dummy] = nil
			novaDummies[dummy] = nil
			DestroyTimer(t)
		end)
		IssueTargetOrder(dummy, "frostnova", target)
	end

	local function restoreCooldown(u)
		if def.baseCooldown and u then
			BlzSetUnitAttackCooldown(u, def.baseCooldown, 0)
		end
	end

	local function enrage(fight)
		local boss = fight.def.unit
		BlzSetUnitAttackCooldown(boss, def.baseCooldown / fight.def.tuning.enrageSpeed, 0)
		fight:effect(AddSpecialEffectTarget(ENRAGE_ART, boss, "hand left"))
		fight:effect(AddSpecialEffectTarget(ENRAGE_ART, boss, "hand right"))
	end

	def = Boss.define{
		id = "balar",
		type = "nfov",
		level = 45,
		name = "|cFF982803Balar|r",
		home = "gg_rct_BalarHome",
		facing = 15.73,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {novaEvery = 15.00, novaRange = 800.00, novaDamage = 250.00, enrageSpeed = 1.50},
		phases = {
			{id = "enrage", atLife = 0.30, run = enrage},
		},
		onStart = function(fight)
			def.baseCooldown = def.baseCooldown or BlzGetUnitAttackCooldown(def.unit, 0)
			fight:every(def.tuning.novaEvery, function()
				frostNova(fight)
			end)
		end,
		-- A reset keeps runtime unit fields, so the enraged attack cooldown has to be put back by hand.
		onReset = function()
			restoreCooldown(def.unit)
		end,
		onDeath = function()
			restoreCooldown(def.unit)
		end,
		onRespawn = function(_, u)
			restoreCooldown(u)
		end,
	}

	-- The stock nova only carries the visual and slow; its own damage is zeroed and the boss deals novaDamage instead.
	Damage.onBefore(function(event)
		if novaDummies[event.source] then
			event.amount = 0
		end
	end)

	Spells.register(NOVA, function(caster)
		local cast = novaTargets[caster]
		if cast == nil then
			return
		end
		novaTargets[caster] = nil
		local fight = cast.fight
		if fight:alive() and UnitAlive(cast.target) and UnitAlive(fight.def.unit) then
			Damage.deal(fight.def.unit, cast.target, fight.def.tuning.novaDamage, Damage.ELEMENTAL)
			fight:emit("frostnova")
		end
	end)

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(target)
		local fight = def.fight
		if fight and GetAttacker() == def.unit then
			fight.target = target
		end
	end)
end

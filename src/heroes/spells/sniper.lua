Sniper = {
	SHOT_LENGTH = 1000.00,
	SHOT_HALF_WIDTH = 100.00,
	SHOT_FALLOFF = 0.80,
	LEAP_TIME = 0.25,
	SLOW_RADIUS = 250.00,
	EMPOWER_TIME = 4.00,
	HAWK_TIME = 45.00,
	HAWK_STEP = 0.50,
	HAWK_LEASH = 500.00,
	SHRED_TIME = 6.00,
	AIM_TIME = 1.50,
}

do
	local SLOW = "A2N4"
	local HAWK = "n2N1"
	local SHRED = "hawk_shred"
	local SHRED_MAX = {3, 4, 5, 6, 7}
	local EMPOWER_EFFECT = "Abilities\\Spells\\Other\\Stampede\\StampedeMissileDeath.mdl"
	local SHOT_EFFECT = "Abilities\\Weapons\\MoonPriestessMissile\\MoonPriestessMissile.mdl"
	local DEADEYE = FourCC("A2N5")
	local AIM_LINE = "SPLK"
	local DEADEYE_EFFECT = "Abilities\\Weapons\\Mortar\\MortarMissile.mdl"
	local aims = {}
	local empowered = {}
	local hawks = {}
	local hawkList = {}
	local hawkOf = {}
	local lastTarget = {}
	local hawkTimer = nil

	-- The n-th enemy along the line (1-based) takes 20 % less than the one before.
	function Sniper.falloff(n)
		return Sniper.SHOT_FALLOFF ^ (n - 1)
	end

	function Sniper.shredMax(level)
		return SHRED_MAX[level]
	end

	function Sniper.shotEnd(x, y, tx, ty, facing)
		local dx, dy = tx - x, ty - y
		local length = math.sqrt(dx * dx + dy * dy)
		if length < 1.00 then
			dx, dy, length = math.cos(facing), math.sin(facing), 1.00
		end
		return x + dx / length * Sniper.SHOT_LENGTH, y + dy / length * Sniper.SHOT_LENGTH
	end

	function Sniper.empowered(unit)
		local e = empowered[unit]
		return e ~= nil and e.ends > Clock.now()
	end

	function Sniper.hawkOf(sniper)
		return hawkOf[sniper]
	end

	local function piercingShot(caster, target, level, x, y)
		if target ~= nil then
			x, y = GetUnitX(target), GetUnitY(target)
		end
		local cx, cy = GetUnitX(caster), GetUnitY(caster)
		local ex, ey = Sniper.shotEnd(cx, cy, x, y, GetUnitFacing(caster) * bj_DEGTORAD)
		local amount = SkillScaling.amount(caster, SkillScaling.row("A2N1"), level)
		local list = Targets.line(cx, cy, ex, ey, Sniper.SHOT_HALF_WIDTH, Targets.enemiesOf(caster))
		for i = 1, #list do
			local u = list[i].unit
			DestroyEffect(AddSpecialEffectTarget(SHOT_EFFECT, u, "chest"))
			Damage.deal(caster, u, amount * Sniper.falloff(i), Damage.PHYSICAL)
		end
	end

	local function fallBack(caster, _, level, x, y)
		local list = Targets.near(GetUnitX(caster), GetUnitY(caster), Sniper.SLOW_RADIUS, Targets.enemiesOf(caster))
		for i = 1, #list do
			DummyCast.target(caster, SLOW, 1, "slow", list[i].unit)
		end
		empowered[caster] = {ends = Clock.now() + Sniper.EMPOWER_TIME, level = level}
		Dash.move(caster, x, y, {duration = Sniper.LEAP_TIME})
	end

	local function shred(sniper, target, level)
		local key = "hawk " .. GetHandleId(sniper)
		local mark = SkillMarks.add(target, SHRED, {owner = sniper, max = SHRED_MAX[level], duration = Sniper.SHRED_TIME, onExpire = function()
			if GetUnitTypeId(target) ~= 0 then
				UnitDeltas.set(target, key, "armor", 0)
			end
		end})
		UnitDeltas.set(target, key, "armor", -mark.stacks)
	end

	local function onBeforeDamage(event)
		if event.isAttack and hawks[event.source] ~= nil then
			event.amount = 0.00
		end
	end

	-- The hawk's own hit is zeroed; the Sniper deals the scripted hit so kill credit and spell power are his.
	local function onAfterDamage(event)
		local source, target = event.source, event.target
		if not event.isAttack or source == nil or target == nil then
			return
		end
		local hawk = hawks[source]
		if hawk ~= nil then
			if UnitAlive(hawk.sniper) and UnitAlive(target) then
				Damage.deal(hawk.sniper, target, SkillScaling.amount(hawk.sniper, SkillScaling.row("A2N3"), hawk.level), Damage.PHYSICAL, Damage.NO_CRIT)
				if UnitAlive(target) then
					shred(hawk.sniper, target, hawk.level)
				end
			end
			return
		end
		local e = empowered[source]
		if e == nil or not IsUnitEnemy(target, GetOwningPlayer(source)) then
			return
		end
		empowered[source] = nil
		if e.ends > Clock.now() then
			DestroyEffect(AddSpecialEffectTarget(EMPOWER_EFFECT, target, "origin"))
			Damage.deal(source, target, SkillScaling.amount(source, SkillScaling.row("A2N2"), e.level), Damage.PHYSICAL)
		end
	end

	local function onAttacked(target)
		local attacker = GetAttacker()
		if hawkOf[attacker] ~= nil then
			lastTarget[attacker] = target
		end
	end

	local function dismiss(hawk)
		local h = hawks[hawk]
		if h == nil then
			return
		end
		hawks[hawk] = nil
		for i = #hawkList, 1, -1 do
			if hawkList[i] == hawk then
				table.remove(hawkList, i)
			end
		end
		if hawkOf[h.sniper] == hawk then
			hawkOf[h.sniper] = nil
			lastTarget[h.sniper] = nil
		end
		if UnitAlive(hawk) then
			KillUnit(hawk)
		end
	end

	-- An array, not pairs(): orders must go out in the same order on every client.
	local function steer()
		for i = #hawkList, 1, -1 do
			local hawk = hawkList[i]
			local h = hawks[hawk]
			local sniper = h.sniper
			if not UnitAlive(hawk) or not UnitAlive(sniper) then
				dismiss(hawk)
			else
				local target = lastTarget[sniper]
				if target ~= nil and UnitAlive(target) and IsUnitEnemy(target, GetOwningPlayer(sniper)) then
					if h.target ~= target or GetUnitCurrentOrder(hawk) ~= OrderId("attack") then
						h.target = target
						IssueTargetOrder(hawk, "attack", target)
					end
				else
					lastTarget[sniper] = nil
					h.target = nil
					local dx, dy = GetUnitX(hawk) - GetUnitX(sniper), GetUnitY(hawk) - GetUnitY(sniper)
					if dx * dx + dy * dy > Sniper.HAWK_LEASH * Sniper.HAWK_LEASH then
						IssueTargetOrder(hawk, "move", sniper)
					end
				end
			end
		end
	end

	local function hawkCompanion(caster, _, level)
		local old = hawkOf[caster]
		local target = lastTarget[caster]
		if old ~= nil then
			dismiss(old)
			lastTarget[caster] = target
		end
		local hawk = Zones.summon(GetOwningPlayer(caster), HAWK, GetUnitX(caster), GetUnitY(caster), Sniper.HAWK_TIME)
		hawks[hawk] = {sniper = caster, level = level}
		hawkList[#hawkList + 1] = hawk
		hawkOf[caster] = hawk
		if hawkTimer == nil then
			hawkTimer = CreateTimer()
			TimerStart(hawkTimer, Sniper.HAWK_STEP, true, steer)
		end
		steer()
	end

	function Sniper.aimOf(caster)
		return aims[caster]
	end

	local function stopAim(caster)
		local aim = aims[caster]
		if aim == nil then
			return
		end
		aims[caster] = nil
		PauseTimer(aim.timer)
		DestroyTimer(aim.timer)
		DestroyLightning(aim.line)
	end

	local function startAim(caster, target, level)
		stopAim(caster)
		if target == nil then
			return
		end
		local line = AddLightningEx(AIM_LINE, true, GetUnitX(caster), GetUnitY(caster), BlzGetUnitZ(caster) + 60.00,
			GetUnitX(target), GetUnitY(target), BlzGetUnitZ(target) + 60.00)
		SetLightningColor(line, 1.00, 0.10, 0.10, 1.00)
		local aim = {target = target, level = level, line = line, timer = CreateTimer()}
		aims[caster] = aim
		TimerStart(aim.timer, 0.05, true, function()
			MoveLightningEx(line, true, GetUnitX(caster), GetUnitY(caster), BlzGetUnitZ(caster) + 60.00,
				GetUnitX(target), GetUnitY(target), BlzGetUnitZ(target) + 60.00)
		end)
	end

	local function onAim(event, state)
		if state.id ~= DEADEYE then
			return
		end
		if event == "start" then
			startAim(state.caster, state.target, state.level)
		else
			stopAim(state.caster)
		end
	end

	local function deadeye(caster, target, level)
		if target == nil or not UnitAlive(caster) or not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(caster)) then
			return
		end
		DestroyEffect(AddSpecialEffectTarget(DEADEYE_EFFECT, target, "chest"))
		Damage.deal(caster, target, SkillScaling.amount(caster, SkillScaling.row("A2N5"), level), Damage.ELEMENTAL)
	end

	local function onDeath(dying)
		empowered[dying] = nil
		stopAim(dying)
		local hawk = hawkOf[dying]
		if hawk ~= nil then
			dismiss(hawk)
		end
		lastTarget[dying] = nil
	end

	Spells.register("A2N1", piercingShot)
	Spells.register("A2N5", deadeye, {castTime = Sniper.AIM_TIME})
	Cast.on(onAim)
	Spells.register("A2N2", fallBack)
	Spells.register("A2N3", hawkCompanion)
	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, onAttacked)
	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, onDeath)
	Damage.onBefore(onBeforeDamage)
	Damage.onAfter(onAfterDamage)

	function Sniper.init()
		OnUnitDeindex(function()
			local unit = GetIndexedUnit()
			empowered[unit] = nil
			lastTarget[unit] = nil
			stopAim(unit)
			if hawks[unit] ~= nil then
				dismiss(unit)
			end
		end)
	end
end

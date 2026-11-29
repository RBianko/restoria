do
	local SILENCE = FourCC("ANsi")
	local SILENCE_BUFF = FourCC("BNsi")
	local SILENCE_RANGE = 900.00
	local SILENCE_SCRUB = 500.00

	local function liveHero(fight)
		local target = fight.target
		if target and UnitAlive(target) and IsUnitType(target, UNIT_TYPE_HERO) then
			return target
		end
		return nil
	end

	local function silenceTarget(fight)
		local target = liveHero(fight)
		if target == nil then
			return
		end
		local boss = fight.def.unit
		local x, y = GetUnitX(target), GetUnitY(target)
		local dx, dy = x - GetUnitX(boss), y - GetUnitY(boss)
		if dx * dx + dy * dy > SILENCE_RANGE * SILENCE_RANGE then
			return
		end
		local seconds = fight.def.tuning.silenceFor
		local dummy = fight:dummy("h01T", x, y, 2.00)
		UnitAddAbility(dummy, SILENCE)
		BlzSetUnitAbilityManaCost(dummy, SILENCE, 0, 0)
		BlzSetUnitAbilityCooldown(dummy, SILENCE, 0, 0.00)
		IssuePointOrder(dummy, "silence", x, y)
		-- Runtime duration/area fields of a stock Silence are ignored, so the buff is trimmed by script: target only, for silenceFor.
		local t = CreateTimer()
		TimerStart(t, 0.20, false, function()
			local g = CreateGroup()
			GroupEnumUnitsInRange(g, x, y, SILENCE_SCRUB, nil)
			ForGroup(g, function()
				local u = GetEnumUnit()
				if u ~= target then
					UnitRemoveAbility(u, SILENCE_BUFF)
				end
			end)
			DestroyGroup(g)
			TimerStart(t, math.max(seconds - 0.20, 0.00), false, function()
				UnitRemoveAbility(target, SILENCE_BUFF)
				DestroyTimer(t)
			end)
		end)
		fight:emit("silence")
	end

	local function summonShade(fight)
		local boss = fight.def.unit
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		local angle = math.rad(facing)
		local add = fight:spawn("nerw", x + 150.00 * math.cos(angle), y + 150.00 * math.sin(angle), facing)
		local target = liveHero(fight)
		if target then
			IssueTargetOrder(add, "attack", target)
		else
			IssuePointOrderById(add, 851983, x, y)
		end
	end

	local def = Boss.define{
		id = "askara",
		type = "ndqp",
		level = 37,
		name = "|cFF5A788CAskara|r",
		home = "gg_rct_AskaraHome",
		facing = 1.09,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		tuning = {silenceEvery = 12.00, silenceFor = 3.00},
		phases = {
			{id = "shade", atLife = 0.50, run = summonShade},
		},
		onStart = function(fight)
			fight:every(fight.def.tuning.silenceEvery, function()
				silenceTarget(fight)
			end)
		end,
	}

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(target)
		local fight = def.fight
		if fight and GetAttacker() == def.unit then
			fight.target = target
		end
	end)
end

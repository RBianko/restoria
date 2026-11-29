do
	local WOLF = "nwwd"
	local WOLF_DAMAGE = 70

	local function liveTarget(fight)
		local target = fight.target
		if target and UnitAlive(target) then
			return target
		end
		return nil
	end

	-- Stock Dire Frost Wolves are level 6; their HP (a share of the boss's) and damage are raised to fit the 40+ zone.
	local function callWolves(fight)
		local boss = fight.def.unit
		local x, y, facing = GetUnitX(boss), GetUnitY(boss), GetUnitFacing(boss)
		local target = liveTarget(fight)
		local life = BossShares.of("cronk", "wolfLife")
		for i = 1, 2 do
			local side = i == 1 and 90.00 or -90.00
			local angle = math.rad(facing + side)
			local wolf = fight:spawn(WOLF, x + 150.00 * math.cos(angle), y + 150.00 * math.sin(angle), facing)
			BlzSetUnitMaxHP(wolf, life)
			SetUnitState(wolf, UNIT_STATE_LIFE, life)
			BlzSetUnitBaseDamage(wolf, WOLF_DAMAGE, 0)
			if target then
				IssueTargetOrder(wolf, "attack", target)
			else
				IssuePointOrderById(wolf, 851983, x, y)
			end
		end
	end

	local def = Boss.define{
		id = "cronk",
		type = "nsw3",
		level = 41,
		name = "|cFF705098Cronk|r",
		home = "gg_rct_CronkHome",
		facing = 23.25,
		respawn = 240.00,
		leash = {radius = 1500.00, after = 10.00},
		phases = {
			{id = "wolves66", atLife = 0.66, run = callWolves},
			{id = "wolves33", atLife = 0.33, run = callWolves},
		},
	}

	Events.onUnit(EVENT_PLAYER_UNIT_ATTACKED, function(target)
		local fight = def.fight
		if fight and GetAttacker() == def.unit then
			fight.target = target
		end
	end)
end

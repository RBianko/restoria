Noaru = {}

do
	local SOLO_WAVES = {"n006", "n003", "n006", "n00W", "n00Y"}
	local GROUP_WAVES = {"n003", "n006", "n003", "n00Y", "n00W"}
	local POLL = 0.10

	Boss.define{
		id = "noaru",
		lineHeight = 345.00,
		type = "n008",
		level = 27,
		name = "|cffff9040Noaru|r",
		lines = {
			intro = "Listen... the song of your end.",
			phases = {ultimate = "Hear my final song!"},
		},
		home = "gg_rct_SovuhResp",
		facing = 293.32,
		respawn = 240.00,
		arena = {rect = "gg_rct_SovuhArea", portals = {
			{from = "gg_rct_SovuhEnter", to = "gg_rct_SovuhIn"},
			{from = "gg_rct_Sovuh1", to = "gg_rct________________097", pan = 0.20},
			{from = "gg_rct_SovuhLeave", to = "gg_rct_HeroSpawn1stVillage", always = true},
		}},
		tempAbilities = {"A02T"},
		carry = {"I013", "I007"},
		tuning = {
			tpEvery = 22.00,
			birdEvery = 35.00,
			waveStep = 5.00,
			banishWait = 1.00,
		},
		phases = {
			{id = "ultimate", atLife = 1000 / BossShares.OLD_MAX_HP.noaru, run = function(fight)
				Noaru.ultimate(fight)
			end},
		},
		onStart = function(fight)
			Noaru.start(fight)
		end,
		onDeath = function()
			SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_RED)
		end,
		onRespawn = function()
			SetUnitColor(gg_unit_ncp3_0325, PLAYER_COLOR_GREEN)
		end,
	}

	local function corners()
		return {gg_rct________________091, gg_rct________________092, gg_rct________________093, gg_rct________________094, gg_rct________________095}
	end

	local function center(r)
		return GetRectCenterX(r), GetRectCenterY(r)
	end

	local function blink(x, y)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\NightElf\\Blink\\BlinkTarget.mdl", x, y))
	end

	function Noaru.teleport(fight)
		if fight.ultimate then
			fight:emit("tp_skip")
			return
		end
		local boss = fight.def.unit
		local x, y = GetUnitX(boss), GetUnitY(boss)
		SetUnitPosition(boss, center(gg_rct________________110))
		blink(x, y)
		fight:emit("tp")
		fight:run(function(wait)
			wait(0.50)
			fight:spawn("n00X", x, y)
			fight:emit("sphere")
			wait(1.00)
			-- The ultimate already placed the boss in the center.
			if fight.ultimate then
				return
			end
			local cx, cy = center(corners()[GetRandomInt(1, 5)])
			SetUnitPosition(boss, cx, cy)
			blink(cx, cy)
			fight:emit("tp_land")
		end)
	end

	local function birdArrived(fight, bird)
		local boss = fight.def.unit
		fight.bird = nil
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Orc\\Purge\\PurgeBuffTarget.mdl", GetUnitX(bird), GetUnitY(bird)))
		RemoveUnit(bird)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Human\\Avatar\\AvatarCaster.mdl", boss, "chest"))
		Heal.apply(boss, boss, BossShares.of("noaru", "birdHeal"))
		local x, y = center(gg_rct________________096)
		if GetRandomInt(1, 2) == 1 then
			DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Demon\\DemonBoltImpact\\DemonBoltImpact.mdl", fight:spawn("n00W", x, y), "chest"))
		else
			DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Items\\AIlb\\AIlbSpecialArt.mdl", fight:spawn("n00Y", x, y), "chest"))
		end
		fight:emit("bird_end")
	end

	local function birdKilled(fight)
		local boss = fight.def.unit
		fight.bird = nil
		SetUnitState(boss, UNIT_STATE_LIFE, math.max(0.00, GetWidgetLife(boss) - BossShares.of("noaru", "birdKill")))
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\Undead\\DeathCoil\\DeathCoilSpecialArt.mdl", boss, "chest"))
		fight:emit("bird_killed")
		Boss.check("noaru")
	end

	local function flyRoute(fight, bird)
		return function(wait)
			local route = corners()
			route[#route + 1] = gg_rct________________096
			for i = 1, #route do
				IssuePointOrderById(bird, ORDER_move, center(route[i]))
				while not RectContainsUnit(route[i], bird) do
					wait(POLL)
					if fight.bird ~= bird then
						return
					end
				end
			end
			birdArrived(fight, bird)
		end
	end

	function Noaru.bird(fight)
		if fight.bird then
			return nil
		end
		local r = gg_rct________________096
		local bird = fight:spawn("n00L", GetRandomReal(GetRectMinX(r), GetRectMaxX(r)), GetRandomReal(GetRectMinY(r), GetRectMaxY(r)))
		local life = BossShares.of("noaru", "birdLife")
		BlzSetUnitMaxHP(bird, life)
		SetUnitState(bird, UNIT_STATE_LIFE, life)
		DestroyEffect(AddSpecialEffectTarget("Abilities\\Spells\\NightElf\\Taunt\\TauntCaster.mdl", bird, "origin"))
		fight.bird = bird
		fight:emit("bird")
		fight:run(flyRoute(fight, bird))
		return bird
	end

	local function waves(fight)
		return function(wait)
			local boss = fight.def.unit
			local waited = 0.00
			while GetUnitAbilityLevel(boss, FourCC("BHbn")) == 0 and waited < fight.def.tuning.banishWait do
				wait(0.05)
				waited = waited + 0.05
			end
			fight:emit(GetUnitAbilityLevel(boss, FourCC("BHbn")) > 0 and "banish" or "banish_missed")
			SetUnitInvulnerable(boss, true)
			UnitAddAbility(boss, FourCC("A02T"))
			IssueImmediateOrder(boss, "starfall")
			local adds = udg_PlayerNumber == 1 and SOLO_WAVES or GROUP_WAVES
			local spots = corners()
			for i = 1, #adds do
				if i > 1 then
					wait(fight.def.tuning.waveStep)
				end
				local x, y = center(spots[i])
				fight.waveAdds[fight:spawn(adds[i], x, y)] = true
				fight:emit("wave:" .. adds[i])
			end
		end
	end

	-- Banish cannot target an invulnerable unit, so the boss turns invulnerable only after it lands.
	function Noaru.ultimate(fight)
		local boss = fight.def.unit
		local x, y = center(gg_rct________________096)
		fight.ultimate = true
		SetUnitPosition(boss, x, y)
		SetUnitFacing(boss, bj_UNIT_FACING)
		DestroyEffect(AddSpecialEffect("Abilities\\Spells\\Human\\ThunderClap\\ThunderClapCaster.mdl", x, y))
		local dummy = fight:dummy("h01T", x, y, 3.00)
		UnitAddAbility(dummy, FourCC("AHbn"))
		IssueTargetOrderById(dummy, ORDER_banish, boss)
		fight:run(waves(fight))
	end

	local function waveAddDied(fight)
		fight.waveDead = fight.waveDead + 1
		if fight.waveDead < #SOLO_WAVES then
			return
		end
		local boss = fight.def.unit
		fight.ultimate = false
		UnitRemoveBuffs(boss, true, true)
		SetUnitInvulnerable(boss, false)
		IssueImmediateOrder(boss, "stop")
		UnitRemoveAbility(boss, FourCC("A02T"))
		fight:emit("ultimate_end")
	end

	function Noaru.start(fight)
		local tuning = fight.def.tuning
		fight.waveAdds, fight.waveDead = {}, 0
		IssuePointOrderById(fight.def.unit, ORDER_patrol, center(gg_rct________________097))
		fight:every(tuning.tpEvery, function()
			Noaru.teleport(fight)
		end)
		fight:every(tuning.birdEvery, function()
			Noaru.bird(fight)
		end)
	end

	Events.onUnit(EVENT_PLAYER_UNIT_DEATH, function(u)
		if GetUnitTypeId(u) == FourCC("n00X") then
			DestroyEffect(AddSpecialEffect("Units\\NightElf\\Wisp\\WispExplode.mdl", GetUnitX(u), GetUnitY(u)))
		end
		local fight = Boss.get("noaru").fight
		if fight == nil then
			return
		end
		if u == fight.bird then
			birdKilled(fight)
		elseif fight.waveAdds[u] then
			fight.waveAdds[u] = nil
			waveAddDied(fight)
		end
	end)
end

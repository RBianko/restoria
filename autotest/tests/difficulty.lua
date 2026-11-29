do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local hits = {}
	Damage.onAfter(function(e)
		if e.isAttack then
			hits[#hits + 1] = {source = e.source, target = e.target, amount = e.amount}
		end
	end)

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function nextHit(source, target)
		local since = #hits
		local found = nil
		AT_WaitUntil(function()
			for i = since + 1, #hits do
				if hits[i].source == source and hits[i].target == target then
					found = hits[i].amount
					return true
				end
			end
			return false
		end, 8, 0.05)
		return found
	end

	local function attackerTest(code, label)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y, 0)
		BlzSetUnitMaxHP(hero, 100000)
		SetWidgetLife(hero, 100000)
		BlzSetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		PauseUnit(hero, true)
		local source = CreateUnit(AGGRO, FourCC(code), x + 200, y, 180)
		BlzSetUnitBaseDamage(source, 100, 0)
		BlzSetUnitDiceNumber(source, 1, 0)
		BlzSetUnitDiceSides(source, 1, 0)
		local ok, err = pcall(function()
			AT_Equal(IsUnitType(source, UNIT_TYPE_RANGED_ATTACKER), code ~= "hfoo", label .. " attacker type")
			IssueTargetOrder(source, "attack", hero)
			Difficulty.update(3)
			local full = nextHit(source, hero)
			Difficulty.update(1)
			local reduced = nextHit(source, hero)
			AT_Log("INFO difficulty " .. label .. ": n=3 " .. tostring(full) .. ", n=1 " .. tostring(reduced))
			AT_Check(full ~= nil and reduced ~= nil and full > 0, label .. ": no attack hits")
			AT_Check(math.abs(reduced / full - 0.70) < 0.01, label .. ": n=1 / n=3 = " .. (reduced / full))
		end)
		Difficulty.update()
		RemoveUnit(source)
		RemoveUnit(hero)
		AT_Check(ok, err)
	end

	AT_Test("difficulty_hostile_melee_damage", function()
		AT_Equal(Difficulty.current(), 1, "playing users")
		attackerTest("hfoo", "melee")
	end)

	AT_Test("difficulty_hostile_ranged_damage", function()
		attackerTest("hrif", "ranged")
	end)

	AT_Test("difficulty_old_auras_gone", function()
		AT_Equal(GetUnitAbilityLevel(gg_unit_nina_0795, FourCC("A04F")), 0, "A04F on the dummy")
		AT_Equal(GetUnitAbilityLevel(gg_unit_nina_0795, FourCC("A04V")), 0, "A04V on the dummy")
	end)

	AT_Test("difficulty_boss_hp_factor", function()
		AT_Equal(Boss.maxHp(20, 1), Boss.baseHp(20), "one player")
		AT_Equal(Boss.maxHp(20, 3), Boss.baseHp(20) * 2, "three players")
		local saved = Difficulty.TABLE.bossHp[1]
		Difficulty.TABLE.bossHp[1] = 1.25
		local patched = Boss.maxHp(20, 1)
		Difficulty.TABLE.bossHp[1] = saved
		AT_Equal(patched, 11500, "Boss.maxHp reads the Difficulty table")
	end)

	AT_Test("difficulty_creep_hp_factor", function()
		local spider = nil
		for u, _ in pairs(CreepRespawnSlot) do
			if spider == nil and GetUnitTypeId(u) == FourCC("n00C") and UnitAlive(u) then
				spider = u
			end
		end
		AT_Check(spider ~= nil, "no registered Spider")
		AT_Equal(Difficulty.creepBase(spider), 360, "registered base")
		AT_Equal(BlzGetUnitMaxHP(spider), 360, "max HP at n=1 (x1)")
		Difficulty.update(3)
		local scaled = BlzGetUnitMaxHP(spider)
		Difficulty.update()
		AT_Equal(scaled, 396, "max HP at n=3 (x1.1)")
		AT_Equal(BlzGetUnitMaxHP(spider), 360, "max HP back at n=1")
	end)
end

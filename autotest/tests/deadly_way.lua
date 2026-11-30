do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local WALKER, PILE, RISEN = "n019", "nsog", "nsoc"
	local CHAIN = {bonewalker = WALKER, bonePile = PILE, risen = RISEN}
	local T = DeadlyWayCreeps.TUNING
	local spawned = {}
	local hits = {}

	Damage.onAfter(function(e)
		if e.kind == Damage.ELEMENTAL then
			hits[#hits + 1] = {source = e.source, target = e.target, amount = e.amount}
		end
	end)

	local function spot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function make(owner, code, x, y)
		local u = CreateUnit(owner, FourCC(code), x, y, 0)
		AT_Check(u ~= nil, "CreateUnit(" .. code .. ") returned nil: wrong stock unit id")
		spawned[#spawned + 1] = u
		return u
	end

	local function tough(u, life)
		BlzSetUnitMaxHP(u, life)
		SetWidgetLife(u, life)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		return u
	end

	local function hero(x, y)
		local h = tough(make(P, "H001", x, y), 10000)
		PauseUnit(h, true)
		return h
	end

	local function strip(u, codes)
		for i = 1, #codes do
			UnitRemoveAbility(u, FourCC(codes[i]))
		end
	end

	local function living(code, x, y, radius)
		local found = {}
		local g = CreateGroup()
		GroupEnumUnitsInRange(g, x, y, radius, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(code) and UnitAlive(u) then
				found[#found + 1] = u
			end
		end)
		DestroyGroup(g)
		return found
	end

	local function sweep(x, y, codes)
		for i = 1, #codes do
			local list = living(codes[i], x, y, 400)
			for j = 1, #list do
				RemoveUnit(list[j])
			end
		end
	end

	local function hitsOn(target, since)
		local list = {}
		for i = since + 1, #hits do
			if hits[i].target == target then
				list[#list + 1] = hits[i]
			end
		end
		return list
	end

	-- The production table is installed again even when the test fails.
	local function withTypes(name, types, fn)
		AT_Test(name, function()
			local ok, err = pcall(function()
				DeadlyWayCreeps.install(types)
				fn()
			end)
			local restored, restoreErr = pcall(DeadlyWayCreeps.install, DeadlyWayCreeps.TYPES)
			for i = #spawned, 1, -1 do
				RemoveUnit(spawned[i])
				spawned[i] = nil
			end
			local x, y = spot()
			sweep(x, y, {PILE, RISEN})
			if not ok then
				error(err, 0)
			end
			AT_Check(restored, "production table not restored: " .. tostring(restoreErr))
			AT_Check(next(DeadlyWayCreeps.active()) == nil, "production table is not empty")
		end)
	end

	withTypes("dw_bonewalker_reassembles", CHAIN, function()
		local x, y = spot()
		local walker = make(AGGRO, WALKER, x, y)
		KillUnit(walker)
		local pile = nil
		AT_Check(AT_WaitUntil(function()
			pile = living(PILE, x, y, 200)[1]
			return pile ~= nil
		end, 1, 0.05), "no bone pile after the bonewalker died")
		AT_Wait(T.riseDelay - 1.00)
		AT_Check(UnitAlive(pile) and #living(RISEN, x, y, 200) == 0, "rose too early")
		local risen = nil
		AT_Check(AT_WaitUntil(function()
			risen = living(RISEN, x, y, 200)[1]
			return risen ~= nil
		end, 2, 0.1), "no risen bonewalker after " .. T.riseDelay .. " s")
		AT_Wait(0.5)
		AT_Equal(#living(PILE, x, y, 200), 0, "pile left after the rise")
		local share = GetWidgetLife(risen) / BlzGetUnitMaxHP(risen)
		AT_Check(math.abs(share - T.riseLife) < 0.02, "risen at " .. share .. " of max life")
		KillUnit(risen)
		AT_Wait(T.riseDelay + 0.5)
		AT_Equal(#living(PILE, x, y, 200) + #living(RISEN, x, y, 200), 0, "a risen bonewalker must die for good")
	end)

	withTypes("dw_bonepile_killed_no_rise", CHAIN, function()
		local x, y = spot()
		local walker = make(AGGRO, WALKER, x, y)
		KillUnit(walker)
		local pile = nil
		AT_Check(AT_WaitUntil(function()
			pile = living(PILE, x, y, 200)[1]
			return pile ~= nil
		end, 1, 0.05), "no bone pile after the bonewalker died")
		AT_Wait(1)
		KillUnit(pile)
		AT_Wait(T.riseDelay + 0.5)
		AT_Equal(#living(RISEN, x, y, 200), 0, "a destroyed pile must not rise")
	end)

	withTypes("dw_bonewalker_respawn_once", CHAIN, function()
		local creeps = {}
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, AGGRO, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(WALKER) and UnitAlive(u) and CreepRespawn.slotOf(u) ~= nil then
				creeps[#creeps + 1] = u
			end
		end)
		DestroyGroup(g)
		local before = #creeps
		local u = creeps[1]
		AT_Check(u ~= nil, WALKER .. " with a creep respawn slot not found")
		local slot = CreepRespawn.slotOf(u)
		local x, y = GetUnitX(u), GetUnitY(u)
		local fog = PK_TestCommandsFog and PK_TestCommandsFog[0]
		if fog then
			FogModifierStop(fog)
		end
		local ok, err = pcall(function()
			KillUnit(u)
			local pile = nil
			AT_Check(AT_WaitUntil(function()
				pile = living(PILE, x, y, 200)[1]
				return pile ~= nil
			end, 1, 0.05), "no bone pile")
			AT_Equal(CreepRespawn.slotOf(pile), slot, "the pile holds the slot")
			AT_Equal(udg_Respmob_baza_timer_life[slot], 0.00, "no respawn timer while the pile lives")
			local risen = nil
			AT_Check(AT_WaitUntil(function()
				risen = living(RISEN, x, y, 200)[1]
				return risen ~= nil
			end, T.riseDelay + 2, 0.1), "no risen bonewalker")
			AT_Equal(CreepRespawn.slotOf(risen), slot, "the risen bonewalker holds the slot")
			AT_Equal(udg_Respmob_baza_timer_life[slot], 0.00, "no respawn timer while the risen one lives")
			KillUnit(risen)
			AT_Check(udg_Respmob_baza_timer_life[slot] > 0, "the last link's death starts the timer")
			AT_Wait(0.5)
			AT_Equal(#living(PILE, x, y, 200), 0, "no pile from a risen bonewalker")
			udg_Respmob_baza_timer_life[slot] = math.max(udg_Respmob_gametime, 0.01)
			AT_Check(AT_WaitUntil(function()
				local n = udg_Respmob_baza_unit[slot]
				return n ~= risen and UnitAlive(n) and GetUnitTypeId(n) == FourCC(WALKER)
			end, 15), WALKER .. " not respawned")
			AT_Wait(0.5)
			local back = 0
			g = CreateGroup()
			GroupEnumUnitsOfPlayer(g, AGGRO, nil)
			ForGroup(g, function()
				local w = GetEnumUnit()
				if GetUnitTypeId(w) == FourCC(WALKER) and UnitAlive(w) and CreepRespawn.slotOf(w) ~= nil then
					back = back + 1
				end
			end)
			DestroyGroup(g)
			AT_Equal(back, before, WALKER .. " count after the chain (one respawn)")
			AT_Equal(#living(PILE, x, y, 300) + #living(RISEN, x, y, 300), 0, "chain units left")
		end)
		if fog then
			FogModifierStart(fog)
		end
		if not ok then
			error(err, 0)
		end
	end)

	withTypes("dw_ghoul_frenzy_stacks", {ghoul = "ugho"}, function()
		local x, y = spot()
		local ghouls = {}
		local function ghoul(dx, dy)
			local u = make(AGGRO, "ugho", x + dx, y + dy)
			PauseUnit(u, true)
			return u
		end
		for i = 1, 4 do
			ghouls[i] = ghoul(60 * i, 0)
		end
		local far = ghoul(0, 900)
		local g1 = ghouls[1]
		local cd0, dmg0 = BlzGetUnitAttackCooldown(g1, 0), BlzGetUnitBaseDamage(g1, 0)
		local farCd = BlzGetUnitAttackCooldown(far, 0)
		local function expect(stacks, label)
			local cd, dmg = BlzGetUnitAttackCooldown(g1, 0), BlzGetUnitBaseDamage(g1, 0)
			local wantCd = cd0 / (1 + T.frenzyAttackSpeed * stacks)
			local wantDmg = dmg0 + math.floor(dmg0 * T.frenzyDamage * stacks + 0.5)
			AT_Log("INFO frenzy " .. label .. ": cooldown " .. cd .. " (want " .. wantCd .. "), damage " .. dmg .. " (want " .. wantDmg .. ")")
			AT_Check(math.abs(cd - wantCd) < 0.002, label .. ": cooldown " .. cd .. ", want " .. wantCd)
			AT_Equal(dmg, wantDmg, label .. ": base damage")
		end
		KillUnit(ghouls[4])
		AT_Wait(0.1)
		expect(1, "one death")
		AT_Check(math.abs(BlzGetUnitAttackCooldown(far, 0) - farCd) < 0.0001, "a ghoul 900 away gained a stack")
		KillUnit(ghouls[3])
		AT_Wait(0.1)
		expect(2, "two deaths")
		KillUnit(ghouls[2])
		AT_Wait(0.1)
		expect(3, "three deaths")
		KillUnit(ghoul(0, 60))
		AT_Wait(0.1)
		expect(3, "fourth death, capped")
		AT_Wait(T.frenzyDuration + 0.5)
		expect(0, "expired")
		AT_Equal(SkillMarks.stacks(g1, "dw_frenzy"), 0, "stacks after expiry")
		KillUnit(ghoul(0, 60))
		AT_Wait(0.1)
		expect(1, "new stack")
		KillUnit(g1)
		AT_Wait(0.1)
		expect(0, "restored on death")
	end)

	local function acolyteSetup()
		local x, y = spot()
		local h = hero(x - 450, y)
		SetUnitInvulnerable(h, true)
		local acolyte = tough(make(AGGRO, "unec", x, y), 3000)
		strip(acolyte, {"Arai", "Auhf", "Acri"})
		local ally = tough(make(AGGRO, "hfoo", x + 150, y), 1000)
		SetWidgetLife(ally, 400)
		PauseUnit(ally, true)
		UnitDamageTarget(h, acolyte, 1, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(AT_WaitUntil(function() return DeadlyWayCreeps.channeling(acolyte) ~= nil end, T.mendFirst + 2, 0.05),
			"acolyte did not start Unholy Mending (channel order rejected?)")
		AT_Equal(DeadlyWayCreeps.channeling(acolyte), ally, "mend target")
		return h, acolyte, ally
	end

	withTypes("dw_acolyte_heal_completes", {acolyte = "unec"}, function()
		local _, acolyte, ally = acolyteSetup()
		AT_Check(AT_WaitUntil(function() return DeadlyWayCreeps.channeling(acolyte) == nil end, T.mendChannel + 1.5, 0.05), "channel never ended")
		AT_Wait(0.1)
		local life = GetWidgetLife(ally)
		AT_Log("INFO acolyte heal: ally life 400 -> " .. life)
		AT_Check(math.abs(life - (400 + T.mendHeal * 1000)) < 5, "ally life " .. life .. ", want " .. (400 + T.mendHeal * 1000))
	end)

	withTypes("dw_acolyte_interrupted_by_damage", {acolyte = "unec"}, function()
		local h, acolyte, ally = acolyteSetup()
		UnitDamageTarget(h, acolyte, 60, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Wait(0.2)
		AT_Check(DeadlyWayCreeps.channeling(acolyte) ~= nil, "2 % of max life already broke the channel")
		UnitDamageTarget(h, acolyte, 600, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
		AT_Check(AT_WaitUntil(function() return DeadlyWayCreeps.channeling(acolyte) == nil end, 1, 0.05), "channel not interrupted")
		AT_Wait(0.3)
		AT_Log("INFO acolyte order after the break: " .. tostring(OrderId2String(GetUnitCurrentOrder(acolyte))))
		AT_Check(GetUnitCurrentOrder(acolyte) ~= OrderId("channel"), "acolyte still channeling after the break")
		AT_Wait(T.mendChannel + 0.5)
		AT_Check(math.abs(GetWidgetLife(ally) - 400) < 1, "interrupted mend healed: ally life " .. GetWidgetLife(ally))
	end)

	withTypes("dw_banshee_wail_scales", {banshee = "uban"}, function()
		local x, y = spot()
		local a = hero(x, y)
		local b = hero(x + 100, y)
		local banshee = make(AGGRO, "uban", x + 450, y)
		strip(banshee, {"Acrs", "Apos", "Aams"})
		local factor = Difficulty.factor("hostileDamage", Difficulty.current())
		local since = #hits
		IssueTargetOrder(banshee, "attack", a)
		AT_Check(AT_WaitUntil(function() return #hitsOn(a, since) > 0 and #hitsOn(b, since) > 0 end, T.wailFirst + T.wailCast + 3, 0.05),
			"no wail on two heroes")
		local want2 = DeadlyWayCreeps.wailDamage(10000, 2) * factor
		local ha, hb = hitsOn(a, since)[1].amount, hitsOn(b, since)[1].amount
		AT_Log("INFO wail two heroes: " .. ha .. ", " .. hb .. " (want " .. want2 .. ")")
		AT_Check(math.abs(ha - want2) < want2 * 0.01 and math.abs(hb - want2) < want2 * 0.01, "two heroes: " .. ha .. ", " .. hb .. ", want " .. want2)
		SetUnitPosition(b, x + 2000, y)
		since = #hits
		AT_Check(AT_WaitUntil(function() return #hitsOn(a, since) > 0 end, T.wailEvery + 3, 0.1), "no second wail")
		local want1 = DeadlyWayCreeps.wailDamage(10000, 1) * factor
		local one = hitsOn(a, since)[1].amount
		AT_Log("INFO wail one hero: " .. one .. " (want " .. want1 .. ")")
		AT_Check(math.abs(one - want1) < want1 * 0.01, "one hero: " .. one .. ", want " .. want1)
		AT_Equal(#hitsOn(b, since), 0, "a hero outside the circle was hit")
	end)

	withTypes("dw_abomination_burst", {abomination = "uabo"}, function()
		local x, y = spot()
		local inside = hero(x + 150, y)
		local outside = hero(x + 600, y)
		local speed = GetUnitMoveSpeed(inside)
		local abomination = make(AGGRO, "uabo", x, y)
		strip(abomination, {"Aap1", "Acn2"})
		PauseUnit(abomination, true)
		local factor = Difficulty.factor("hostileDamage", Difficulty.current())
		local since = #hits
		KillUnit(abomination)
		AT_Wait(T.burstDelay - 0.5)
		AT_Equal(#hitsOn(inside, since), 0, "burst before the delay")
		AT_Check(AT_WaitUntil(function() return #hitsOn(inside, since) > 0 end, 1.5, 0.05), "no bile burst")
		local want = DeadlyWayCreeps.burstDamage(10000) * factor
		local got = hitsOn(inside, since)[1].amount
		AT_Log("INFO bile burst: " .. got .. " (want " .. want .. "), speed " .. speed .. " -> " .. GetUnitMoveSpeed(inside))
		AT_Check(math.abs(got - want) < want * 0.01, "burst " .. got .. ", want " .. want)
		AT_Equal(#hitsOn(outside, since), 0, "a hero 600 away was hit")
		AT_Check(math.abs(GetUnitMoveSpeed(inside) - speed * (1 - T.burstSlow)) < 1, "slowed to " .. GetUnitMoveSpeed(inside))
		AT_Check(math.abs(GetUnitMoveSpeed(outside) - speed) < 1, "the hero outside was slowed")
		AT_Wait(T.burstSlowTime + 0.3)
		AT_Check(math.abs(GetUnitMoveSpeed(inside) - speed) < 0.01, "slow not restored: " .. GetUnitMoveSpeed(inside))
	end)
end

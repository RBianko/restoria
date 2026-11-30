do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local events = {}
	Damage.onAfter(function(e)
		events[#events + 1] = {source = e.source, target = e.target, amount = e.amount, kind = e.kind, isAttack = e.isAttack}
	end)
	local heals = {}
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount)
		local healed = originalApply(source, target, amount)
		heals[#heals + 1] = {source = source, target = target, amount = amount, healed = healed}
		return healed
	end

	local function remoteSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local spawned = {}

	local function cleanup()
		for i = #spawned, 1, -1 do
			local u = spawned[i]
			for slot = 0, 5 do
				local it = UnitItemInSlot(u, slot)
				if it ~= nil then
					RemoveItem(it)
				end
			end
			RemoveUnit(u)
			spawned[i] = nil
		end
	end

	local function withHero(code, level, fn)
		local x, y = remoteSpot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		spawned[#spawned + 1] = hero
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		local previous, previousPet = udg_HeroPlayer[1], udg_PetHero[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1], udg_PetHero[1] = previous, previousPet
		local state = SkillBooks.pending(P)
		if state ~= nil then
			DialogDisplay(P, state.dialog, false)
		end
		cleanup()
		if not ok then
			error(err, 0)
		end
	end

	local function dummy(owner, dx, dy, opts)
		opts = opts or {}
		local x, y = remoteSpot()
		local u = CreateUnit(owner, FourCC(opts.code or "hfoo"), x + dx, y + (dy or 0), 180)
		BlzSetUnitMaxHP(u, opts.maxLife or 100000)
		SetWidgetLife(u, opts.life or opts.maxLife or 100000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		BlzSetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE, 4)
		BlzSetUnitArmor(u, 0)
		if not opts.awake then
			PauseUnit(u, true)
		end
		spawned[#spawned + 1] = u
		return u
	end

	local function learn(hero, code, level)
		local id = FourCC(code)
		if GetUnitAbilityLevel(hero, id) == 0 then
			UnitAddAbility(hero, id)
		end
		SetUnitAbilityLevel(hero, id, level)
		AT_Equal(GetUnitAbilityLevel(hero, id), level, code .. " level")
		return id
	end

	local function ready(hero, code)
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(hero, FourCC(code))
	end

	local function hits(since, source, target, attacks)
		local list = {}
		for i = since + 1, #events do
			local e = events[i]
			if e.source == source and (target == nil or e.target == target) and e.isAttack == (attacks == true) and e.amount > 0.001 then
				list[#list + 1] = e
			end
		end
		return list
	end

	local function sum(list)
		local total = 0
		for i = 1, #list do
			total = total + list[i].amount
		end
		return total
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.5)
	end

	local function healsOn(since, source, target)
		local total, count = 0, 0
		for i = since + 1, #heals do
			local h = heals[i]
			if (source == nil or h.source == source) and h.target == target then
				total, count = total + h.healed, count + 1
			end
		end
		return total, count
	end

	Tier2Test = {
		P = P, AGGRO = AGGRO, events = events, heals = heals, withHero = withHero, dummy = dummy, learn = learn, ready = ready,
		hits = hits, sum = sum, near = near, healsOn = healsOn, remoteSpot = remoteSpot, spawned = spawned,
	}

	local function tier2Rows()
		local out = {}
		for i = 1, #Professions.list do
			if Professions.list[i].tier == 2 then
				out[#out + 1] = Professions.list[i]
			end
		end
		return out
	end

	AT_Test("tier2_mentors_placed_and_sell_books", function()
		for _, profession in ipairs(tier2Rows()) do
			local mentor = Professions.mentorOf(profession)
			AT_Check(mentor ~= nil, profession.id .. ": no mentor unit")
			local mx, my = GetUnitX(mentor), GetUnitY(mentor)
			AT_Log("INFO " .. profession.id .. " mentor " .. GetUnitName(mentor) .. " at " .. string.format("%.0f, %.0f", mx, my))
			for a = 0, 315, 45 do
				local x, y = mx + 200 * Cos(a * bj_DEGTORAD), my + 200 * Sin(a * bj_DEGTORAD)
				AT_Check(not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY), profession.id .. " mentor: ground at " .. a .. " deg not walkable")
			end
			withHero(profession.code, 45, function(hero)
				SetUnitPosition(hero, mx + 150, my)
				AT_Wait(0.3)
				local dx, dy = GetUnitX(hero) - mx, GetUnitY(hero) - my
				AT_Check(dx * dx + dy * dy < 300 * 300, profession.id .. ": hero pushed away from the mentor")
				SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, 20000)
				for _, book in ipairs({"I2B1", "I2B2"}) do
					IssueNeutralTargetOrder(P, mentor, "neutralinteract", hero)
					local ordered = IssueNeutralImmediateOrderById(P, mentor, FourCC(book))
					AT_Check(AT_WaitUntil(function() return UnitHasItemOfTypeBJ(hero, FourCC(book)) end, 2), profession.id .. " mentor did not sell " .. book .. " (order " .. tostring(ordered) .. ")")
				end
			end)
		end
	end)

	AT_Test("tier2_books_on_real_rows", function()
		for _, profession in ipairs(tier2Rows()) do
			withHero(profession.code, 45, function(hero)
				Professions.grantSkills(hero)
				local function use(code)
					local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
					Items.bind(it, P)
					UnitAddItem(hero, it)
					AT_Check(UnitHasItem(hero, it), "refused " .. code)
					AT_Check(UnitUseItem(hero, it), "could not use " .. code)
					return SkillBooks.pending(P)
				end
				local unlearned, firstNew = {}, nil
				for _, skill in ipairs(profession.skills) do
					if not skill.granted then
						unlearned[#unlearned + 1] = skill.code
					elseif not skill.kept and firstNew == nil then
						firstNew = skill
					end
				end
				local state = use("I2B1")
				AT_Check(state ~= nil and state.tier == 1, profession.id .. ": no Book I dialog")
				local offered = {}
				for i = 1, #state.skills do
					offered[i] = state.skills[i].code
				end
				AT_Equal(table.concat(offered, ","), table.concat(unlearned, ","), profession.id .. ": Book I offers the unlearned tier-2 skills")
				local learned = SkillBooks.click(P, state.buttons[1])
				AT_Equal(GetUnitAbilityLevel(hero, learned.id), 1, profession.id .. ": " .. learned.code .. " learned")
				state = use("I2B2")
				AT_Check(state ~= nil and state.tier == 2, profession.id .. ": no Book II dialog")
				local raised = SkillBooks.click(P, state.buttons[1])
				AT_Equal(raised.code, firstNew.code, profession.id .. ": Book II first choice")
				AT_Equal(GetUnitAbilityLevel(hero, raised.id), 2, profession.id .. ": " .. raised.code .. " raised to 2")
				AT_Wait(0.2)
			end)
		end
	end)

	-- Rider
	-- Between the scripted attacks the dummy is invulnerable, or the idle hero would auto-attack it and add stacks.
	local function attackUntil(hero, enemy, since, count, timeout)
		SetUnitInvulnerable(enemy, false)
		IssueTargetOrder(hero, "attack", enemy)
		local ok = AT_WaitUntil(function() return #hits(since, hero, enemy, true) >= count end, timeout or 15, 0.05)
		IssueImmediateOrder(hero, "stop")
		SetUnitInvulnerable(enemy, true)
		return ok
	end

	AT_Test("balance_skill_A2R1_momentum", function()
		local row = SkillScaling.row("A2R1")
		for level = 1, 2 do
			withHero("H00N", 45, function(hero)
				learn(hero, "A2R1", level)
				learn(hero, "A2R3", level)
				BlzSetUnitAttackCooldown(hero, 0.6, 0)
				local enemy = dummy(AGGRO, 120)
				local side = dummy(AGGRO, 160, 90)
				local since = #events
				AT_Check(attackUntil(hero, enemy, since, 6), "six attacks did not land")
				SetUnitInvulnerable(side, true)
				AT_Wait(0.3)
				local expected = SkillScaling.amount(hero, row, level)
				local bonus = hits(since, hero, enemy, false)
				AT_Log("INFO A2R1 level " .. level .. ": bonus " .. string.format("%.1f", sum(bonus)) .. " in " .. #bonus .. ", formula " .. string.format("%.1f", expected))
				AT_Equal(#bonus, 1, "one Crushing Blow in six attacks")
				AT_Check(near(sum(bonus), expected), "Crushing Blow " .. sum(bonus) .. ", formula " .. expected)
				AT_Equal(bonus[1].kind, Damage.PHYSICAL, "Crushing Blow is physical")
				local attacksBefore = 0
				for i = since + 1, #events do
					local e = events[i]
					if e == bonus[1] then
						break
					end
					if e.source == hero and e.target == enemy and e.isAttack then
						attacksBefore = attacksBefore + 1
					end
				end
				AT_Equal(attacksBefore, 5, "the Crushing Blow lands inside the sixth attack (recorded before it)")
				local factor = ({0.25, 0.30})[level]
				local splash = 0
				for _, e in ipairs(hits(since, hero, side, false)) do
					if near(e.amount, expected * factor) then
						splash = splash + 1
					end
				end
				AT_Equal(splash, 1, "cleave target gets the bonus x " .. factor)
				AT_Equal(Rider.stacks(hero), 0, "stacks reset after the Crushing Blow")
				local before = #events
				attackUntil(hero, enemy, before, 2)
				AT_Equal(Rider.stacks(hero), 2, "two new stacks")
				AT_Wait(3.5)
				AT_Equal(Rider.stacks(hero), 0, "stacks lost 3 s after the last attack")
			end)
		end
	end)

	AT_Test("balance_skill_A2R2_trample", function()
		local row = SkillScaling.row("A2R2")
		for level = 1, 2 do
			withHero("H00N", 45, function(hero)
				learn(hero, "A2R2", level)
				learn(hero, "A2R1", 1)
				BlzSetUnitAttackCooldown(hero, 0.6, 0)
				local enemy = dummy(AGGRO, 150)
				local far = dummy(AGGRO, 450)
				local armor = BlzGetUnitArmor(enemy)
				local expected = SkillScaling.amount(hero, row, level)
				AT_Equal(Rider.stacks(hero), 0, "no stacks before the first Trample")
				ready(hero, "A2R2")
				local since = #events
				AT_Check(IssueImmediateOrder(hero, "stomp"), "stomp order rejected")
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "Trample did not hit")
				AT_Wait(0.3)
				local got = hits(since, hero, enemy)
				AT_Log("INFO A2R2 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", formula " .. string.format("%.1f", expected))
				AT_Equal(#got, 1, "one Trample hit (a stock hit would add one)")
				AT_Check(near(sum(got), expected), "Trample " .. sum(got) .. ", formula " .. expected)
				AT_Equal(got[1].kind, Damage.PHYSICAL, "Trample is physical")
				AT_Equal(#hits(since, hero, far), 0, "enemy at 450 hit")
				AT_Check(near(BlzGetUnitArmor(enemy), armor + row.armor[level], 0.01), "armor " .. BlzGetUnitArmor(enemy) .. ", expected " .. (armor + row.armor[level]))
				SetUnitInvulnerable(enemy, true)
				AT_Wait(6.2)
				AT_Check(near(BlzGetUnitArmor(enemy), armor, 0.01), "armor back after 6 s: " .. BlzGetUnitArmor(enemy))
				local before = #events
				attackUntil(hero, enemy, before, 3)
				local stacks = Rider.stacks(hero)
				AT_Check(stacks >= 3 and stacks < Rider.MAX_STACKS, "Momentum stacks before the second Trample: " .. stacks)
				SetUnitInvulnerable(enemy, false)
				ready(hero, "A2R2")
				before = #events
				AT_Check(IssueImmediateOrder(hero, "stomp"), "second stomp rejected")
				AT_Check(AT_WaitUntil(function() return #hits(before, hero, enemy) >= 1 end, 3), "second Trample did not hit")
				AT_Wait(0.2)
				local stacked = sum(hits(before, hero, enemy))
				local multiplier = 1 + row.perStack * stacks
				AT_Log("INFO A2R2 level " .. level .. " with " .. stacks .. " stacks: " .. string.format("%.1f", stacked) .. ", x " .. multiplier)
				AT_Check(near(stacked, SkillScaling.amount(hero, row, level) * multiplier), "Trample with " .. stacks .. " stacks " .. stacked .. ", expected x " .. multiplier .. " of " .. SkillScaling.amount(hero, row, level))
				AT_Equal(Rider.stacks(hero), 0, "Trample spent the stacks")
			end)
		end
	end)

	AT_Test("tier2_rider_object_data", function()
		withHero("H00N", 45, function(hero)
			local function real(code, field, level)
				local id = FourCC(code)
				if GetUnitAbilityLevel(hero, id) == 0 then
					UnitAddAbility(hero, id)
				end
				return BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, id), ConvertAbilityRealLevelField(FourCC(field)), level - 1)
			end
			for level = 1, 5 do
				AT_Check(near(real("A2R1", "Eev1", level), 0, 0.001), "Momentum evasion 0 at " .. level)
				AT_Check(near(real("A2R2", "Wrs1", level), 0, 0.001), "Trample stock damage 0 at " .. level)
				AT_Check(near(real("A2R2", "aare", level), 300, 0.01), "Trample radius at " .. level)
				AT_Check(near(real("A2R3", "nca1", level), 0.20 + 0.05 * level, 0.001), "Cleave factor at " .. level)
			end
		end)
	end)
end

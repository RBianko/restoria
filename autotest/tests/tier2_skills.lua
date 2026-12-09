do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local events = {}
	Damage.onAfter(function(e)
		events[#events + 1] = {source = e.source, target = e.target, amount = e.amount, kind = e.kind, isAttack = e.isAttack, crit = e.crit}
	end)
	local heals = {}
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount, opts)
		local healed, crit = originalApply(source, target, amount, opts)
		heals[#heals + 1] = {source = source, target = target, amount = amount, healed = healed, crit = crit, noCrit = opts ~= nil and opts.noCrit}
		return healed, crit
	end

	local spellEffects = {}
	Events.onUnit(EVENT_PLAYER_UNIT_SPELL_EFFECT, function(caster)
		spellEffects[caster] = (spellEffects[caster] or 0) + 1
	end)
	local endCasts = {}
	Events.onUnit(EVENT_PLAYER_UNIT_SPELL_ENDCAST, function(caster)
		endCasts[#endCasts + 1] = string.format("%s@%.2f", GetObjectName(GetSpellAbilityId()), Clock.now())
	end)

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

	local function holdsAnyBook(hero)
		for _, book in ipairs({"I2B1", "I2B2", "I2B3", "I2B4"}) do
			if UnitHasItemOfTypeBJ(hero, FourCC(book)) then
				return true
			end
		end
		return false
	end

	-- A shop refused the buy order right after the hero was moved next to it and took it about 1 s later.
	local function buy(shop, hero, book, patience)
		local interact = IssueNeutralTargetOrder(P, shop, "neutralinteract", hero)
		local ordered = IssueNeutralImmediateOrderById(P, shop, FourCC(book))
		if not ordered then
			AT_WaitUntil(function()
				IssueNeutralTargetOrder(P, shop, "neutralinteract", hero)
				ordered = IssueNeutralImmediateOrderById(P, shop, FourCC(book))
				return ordered
			end, patience, 1.0)
		end
		AT_Log("INFO buy " .. book .. " from " .. GetUnitName(shop) .. ": interact " .. tostring(interact) .. ", order " .. tostring(ordered)
			.. ", Apit " .. GetUnitAbilityLevel(shop, FourCC("Apit")) .. ", Aneu " .. GetUnitAbilityLevel(shop, FourCC("Aneu"))
			.. ", game time " .. string.format("%.0f", Clock.now()))
		return ordered
	end

	local function standBy(hero, x, y)
		local pet = udg_Pet[1]
		if pet ~= nil then
			SetUnitPosition(pet, remoteSpot())
		end
		SetUnitPosition(hero, x, y)
		AT_Wait(0.3)
	end

	AT_Test("tier2_mentors_placed_without_books", function()
		for _, profession in ipairs(tier2Rows()) do
			local mentor = Professions.mentorOf(profession)
			AT_Check(mentor ~= nil, profession.id .. ": no mentor unit")
			local mx, my = GetUnitX(mentor), GetUnitY(mentor)
			AT_Log("INFO " .. profession.id .. " mentor " .. GetUnitName(mentor) .. " at " .. string.format("%.0f, %.0f", mx, my))
			local open = 0
			for a = 0, 315, 45 do
				local x, y = mx + 200 * Cos(a * bj_DEGTORAD), my + 200 * Sin(a * bj_DEGTORAD)
				if not IsTerrainPathable(x, y, PATHING_TYPE_WALKABILITY) then
					open = open + 1
				end
			end
			AT_Log("INFO " .. profession.id .. " mentor: " .. open .. "/8 sides walkable")
			AT_Check(open >= 4, profession.id .. " mentor: only " .. open .. "/8 sides walkable")
			AT_Equal(GetUnitAbilityLevel(mentor, FourCC("Apit")) + GetUnitAbilityLevel(mentor, FourCC("Aneu")), 0, profession.id .. " mentor shop abilities")
			withHero(profession.code, 60, function(hero)
				standBy(hero, mx + 150, my)
				local dx, dy = GetUnitX(hero) - mx, GetUnitY(hero) - my
				AT_Check(dx * dx + dy * dy < 300 * 300, profession.id .. ": hero pushed away from the mentor")
				SelectUnitForPlayerSingle(mentor, P)
				local selected = AT_WaitUntil(function() return IsUnitSelected(mentor, P) end, 1.0, 0.05)
				AT_Log("INFO " .. profession.id .. " mentor selected " .. tostring(selected) .. ", visible " .. tostring(IsUnitVisible(mentor, P)) .. ", fogged " .. tostring(IsUnitFogged(mentor, P)) .. ", hero selected " .. tostring(IsUnitSelected(hero, P)))
				AT_Check(selected, profession.id .. " mentor cannot be selected")
				SelectUnitForPlayerSingle(hero, P)
				SetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD, 20000)
				AT_Check(not buy(mentor, hero, "I2B1", 2), profession.id .. " mentor took a buy order")
				AT_Wait(1.0)
				AT_Check(not holdsAnyBook(hero), profession.id .. " mentor sold a book")
				AT_Equal(GetPlayerState(P, PLAYER_STATE_RESOURCE_GOLD), 20000, profession.id .. " gold spent at the mentor")
			end)
		end
	end)

	AT_Test("tier2_books_on_real_rows", function()
		for _, profession in ipairs(tier2Rows()) do
			withHero(profession.code, 60, function(hero)
				Professions.grantSkills(hero)
				local function use(code)
					local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
					Items.bind(it, P)
					UnitAddItem(hero, it)
					AT_Check(UnitHasItem(hero, it), "refused " .. code)
					AT_Check(UnitUseItem(hero, it), "could not use " .. code)
					return SkillBooks.pending(P)
				end
				local tier2 = {}
				for _, skill in ipairs(profession.skills) do
					AT_Equal(GetUnitAbilityLevel(hero, skill.id), 1, profession.id .. ": " .. skill.code .. " granted at 1")
					if not skill.kept then
						tier2[#tier2 + 1] = skill.code
					end
				end
				local state = use("I2B1")
				AT_Check(state ~= nil and state.tier == 2, profession.id .. ": no Book I dialog")
				local offered = {}
				for i = 1, #state.skills do
					offered[i] = state.skills[i].code
				end
				AT_Equal(table.concat(offered, ","), table.concat(tier2, ","), profession.id .. ": Book I offers the level 1 tier-2 skills")
				local raised = SkillBooks.click(P, state.buttons[1])
				AT_Equal(GetUnitAbilityLevel(hero, raised.id), 2, profession.id .. ": " .. raised.code .. " raised to 2")
				state = use("I2B2")
				AT_Check(state ~= nil and state.tier == 3 and #state.skills == 1, profession.id .. ": Book II offers the level 2 skill")
				AT_Equal(SkillBooks.click(P, state.buttons[1]).code, raised.code, profession.id .. ": Book II choice")
				AT_Equal(GetUnitAbilityLevel(hero, raised.id), 3, profession.id .. ": " .. raised.code .. " raised to 3")
				for _, step in ipairs({{book = "I2B3", tier = 4}, {book = "I2B4", tier = 5}}) do
					state = use(step.book)
					AT_Check(state ~= nil and state.tier == step.tier and #state.skills == 1, profession.id .. ": " .. step.book .. " offers the level " .. (step.tier - 1) .. " skill")
					AT_Equal(SkillBooks.click(P, state.buttons[1]).code, raised.code, profession.id .. ": " .. step.book .. " choice")
					AT_Equal(GetUnitAbilityLevel(hero, raised.id), step.tier, profession.id .. ": " .. raised.code .. " raised to " .. step.tier)
				end
				for _, skill in ipairs(profession.skills) do
					if not skill.kept then
						AT_Equal(SkillBooks.maxLevel(hero, skill.id), 5, profession.id .. ": " .. skill.code .. " has 5 data levels")
					end
				end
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
				SetUnitInvulnerable(far, true)
				AT_Wait(6.2)
				AT_Check(near(BlzGetUnitArmor(enemy), armor, 0.01), "armor back after 6 s: " .. BlzGetUnitArmor(enemy))
				AT_Equal(Rider.stacks(hero), 0, "Momentum stacks left before the second Trample's attacks")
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

	-- Sorcerer
	local function castPoint(hero, code, order, x, y)
		ready(hero, code)
		AT_Check(IssuePointOrder(hero, order, x, y), code .. ": '" .. order .. "' rejected")
	end

	local function castTarget(hero, code, order, target)
		ready(hero, code)
		AT_Check(IssueTargetOrder(hero, order, target), code .. ": '" .. order .. "' rejected")
	end

	local function castNow(hero, code, order)
		IssueImmediateOrder(hero, "stop")
		ready(hero, code)
		local id = FourCC(code)
		AT_Check(IssueImmediateOrder(hero, order), code .. ": '" .. order .. "' rejected; mana " .. GetUnitState(hero, UNIT_STATE_MANA)
			.. ", cost " .. BlzGetUnitAbilityManaCost(hero, id, GetUnitAbilityLevel(hero, id) - 1) .. ", cooldown "
			.. BlzGetUnitAbilityCooldownRemaining(hero, id) .. ", order " .. GetUnitCurrentOrder(hero) .. ", paused " .. tostring(IsUnitPaused(hero))
			.. ", stunned " .. GetUnitAbilityLevel(hero, FourCC("BSTN")))
	end

	AT_Test("balance_skill_A2S1_flamestrike", function()
		local row = SkillScaling.row("A2S1")
		for level = 1, 2 do
			withHero("H00U", 45, function(hero)
				learn(hero, "A2S1", level)
				local enemy = dummy(AGGRO, 400)
				local runner = dummy(AGGRO, 450, 60)
				local impact = SkillScaling.amount(hero, row, level)
				local burn = SkillScaling.amount(hero, row, level, "second")
				local since = #events
				castPoint(hero, "A2S1", "flamestrike", GetUnitX(enemy), GetUnitY(enemy))
				AT_Check(AT_WaitUntil(function() return Sorcerer.attunement(hero) == Sorcerer.FIRE end, row.castTime + 2), "attunement not Fire")
				AT_Wait(0.4)
				SetUnitPosition(runner, GetUnitX(runner) + 600, GetUnitY(runner))
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 4 end, 6), "impact + 3 burn ticks: " .. #hits(since, hero, enemy))
				AT_Wait(1.2)
				local got = hits(since, hero, enemy)
				AT_Log("INFO A2S1 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. " in " .. #got .. ", formula " .. string.format("%.1f + %.1f", impact, burn))
				AT_Equal(#got, 4, "impact and three burn ticks (a stock hit would add one)")
				AT_Check(near(got[1].amount, impact), "impact " .. got[1].amount .. ", formula " .. impact)
				AT_Check(near(sum(got) - got[1].amount, burn), "burn " .. (sum(got) - got[1].amount) .. ", formula " .. burn)
				AT_Equal(got[1].kind, Damage.ELEMENTAL, "Flamestrike is elemental")
				AT_Equal(#hits(since, hero, runner), 0, "an enemy that walked out was hit")
			end)
		end
	end)

	AT_Test("balance_skill_A2S3_frost_nova", function()
		local row = SkillScaling.row("A2S3")
		for level = 1, 2 do
			withHero("H00U", 45, function(hero)
				learn(hero, "A2S3", level)
				local enemy = dummy(AGGRO, 400)
				local side = dummy(AGGRO, 400, 150)
				local far = dummy(AGGRO, 400, 400)
				local amount = SkillScaling.amount(hero, row, level)
				local since = #events
				castTarget(hero, "A2S3", "frostnova", enemy)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, side) >= 1 end, 3), "side target not hit")
				AT_Wait(0.5)
				local main, other = hits(since, hero, enemy), hits(since, hero, side)
				AT_Log("INFO A2S3 level " .. level .. ": main " .. string.format("%.1f", sum(main)) .. ", side " .. string.format("%.1f", sum(other)) .. ", formula " .. string.format("%.1f", amount))
				AT_Equal(#main, 1, "one hit on the target")
				AT_Check(near(sum(main), amount * 1.5), "main " .. sum(main) .. ", formula x 1.5 " .. amount * 1.5)
				AT_Equal(#other, 1, "one hit on the side target")
				AT_Check(near(sum(other), amount * Sorcerer.NOVA_SPLASH), "side " .. sum(other) .. ", formula x 0.7 " .. amount * Sorcerer.NOVA_SPLASH)
				AT_Equal(#hits(since, hero, far), 0, "enemy at 400 from the target hit")
				AT_Equal(main[1].kind, Damage.ELEMENTAL, "Frost Nova is elemental")
				AT_Equal(Sorcerer.attunement(hero), Sorcerer.FROST, "attunement Frost")
			end)
		end
	end)

	AT_Test("tier2_sorcerer_thermal_shock", function()
		withHero("H00U", 45, function(hero)
			learn(hero, "A2S1", 1)
			learn(hero, "A2S3", 1)
			local enemy = dummy(AGGRO, 400)
			local nova = SkillScaling.amount(hero, SkillScaling.row("A2S3"), 1)
			local impact = SkillScaling.amount(hero, SkillScaling.row("A2S1"), 1)
			castTarget(hero, "A2S3", "frostnova", enemy)
			AT_Check(AT_WaitUntil(function() return SkillMarks.get(enemy, "sorcerer_chill") ~= nil end, 3, 0.05), "Frost Nova did not land")
			local since = #events
			castPoint(hero, "A2S1", "flamestrike", GetUnitX(enemy), GetUnitY(enemy))
			AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, SkillScaling.row("A2S1").castTime + 3), "Flamestrike did not hit")
			local shocked = hits(since, hero, enemy)[1].amount
			AT_Log("INFO thermal shock: Flamestrike on a chilled enemy " .. string.format("%.1f", shocked) .. ", plain " .. string.format("%.1f", impact))
			AT_Check(near(shocked, impact * 1.3), "Flamestrike on a slowed enemy x 1.3: " .. shocked)
			AT_Wait(0.5)
			since = #events
			castTarget(hero, "A2S3", "frostnova", enemy)
			local novaHit = 0
			-- The Flamestrike burn keeps ticking during Frost Nova's cast, so only the nova's own hit ends the wait.
			AT_WaitUntil(function()
				novaHit = 0
				for _, e in ipairs(hits(since, hero, enemy)) do
					if near(e.amount, nova * 1.5 * 1.3) then
						novaHit = novaHit + 1
					end
				end
				return novaHit > 0
			end, 3, 0.05)
			AT_Equal(novaHit, 1, "Frost Nova on a burning target x 1.3 (main x 1.5)")
		end)
	end)

	AT_Test("balance_skill_A2S2_elemental_burst", function()
		local row = SkillScaling.row("A2S2")
		for level = 1, 2 do
			withHero("H00U", 45, function(hero)
				learn(hero, "A2S2", level)
				learn(hero, "A2S1", 1)
				learn(hero, "A2S3", 1)
				local enemy = dummy(AGGRO, 150)
				local far = dummy(AGGRO, 650)
				local amount = SkillScaling.amount(hero, row, level)
				local since = #events
				castNow(hero, "A2S2", "thunderclap")
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "plain burst did not hit")
				AT_Wait(0.3)
				local plain = hits(since, hero, enemy)
				AT_Log("INFO A2S2 level " .. level .. " plain: " .. string.format("%.1f", sum(plain)) .. ", formula x 1.25 " .. string.format("%.1f", amount * 1.25))
				AT_Equal(#plain, 1, "one plain hit")
				AT_Check(near(sum(plain), amount * 1.25), "no attunement: x 1.25")
				AT_Equal(#hits(since, hero, far), 0, "enemy at 650 hit")
				AT_Wait(1.0)
				Sorcerer.attune(hero, Sorcerer.FIRE)
				since = #events
				castNow(hero, "A2S2", "thunderclap")
				local okFire = AT_WaitUntil(function() return #hits(since, hero, enemy) >= 4 end, 5)
				local dx, dy = GetUnitX(enemy) - GetUnitX(hero), GetUnitY(enemy) - GetUnitY(hero)
				AT_Check(okFire, "fire burst: hit + 3 burn ticks, got " .. #hits(since, hero, enemy) .. ", effects " .. (spellEffects[hero] or 0)
					.. ", distance " .. math.sqrt(dx * dx + dy * dy) .. ", enemy alive " .. tostring(UnitAlive(enemy)) .. ", order " .. GetUnitCurrentOrder(hero))
				AT_Wait(0.5)
				local fire = hits(since, hero, enemy)
				AT_Check(near(fire[1].amount, amount) and near(sum(fire) - fire[1].amount, amount * 0.3), "fire burst " .. fire[1].amount .. " + burn " .. (sum(fire) - fire[1].amount))
				AT_Equal(Sorcerer.attunement(hero), nil, "attunement spent")
				AT_Wait(1.0)
				Sorcerer.attune(hero, Sorcerer.FROST)
				since = #events
				PauseUnit(enemy, false)
				castNow(hero, "A2S2", "thunderclap")
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "frost burst did not hit")
				AT_Check(AT_WaitUntil(function() return IsUnitType(enemy, UNIT_TYPE_STUNNED) or GetUnitAbilityLevel(enemy, FourCC("BPSE")) > 0 end, 1.5),
					"frost burst: no stun (dummy stomp " .. tostring(Sorcerer.lastStun) .. ")")
				AT_Check(near(sum(hits(since, hero, enemy)), amount), "frost burst plain damage")
				AT_Wait(1.3)
				AT_Check(not IsUnitType(enemy, UNIT_TYPE_STUNNED) and GetUnitAbilityLevel(enemy, FourCC("BPSE")) == 0, "stun over after 1 s")
			end)
		end
	end)

	AT_Test("tier2_sorcerer_arcane_aura", function()
		withHero("H00U", 45, function(hero)
			learn(hero, "A2S4", 2)
			local x, y = remoteSpot()
			local ally = CreateUnit(P, FourCC("H001"), x + 300, y, 0)
			spawned[#spawned + 1] = ally
			local previous = udg_HeroPlayer[2]
			udg_HeroPlayer[2] = ally
			local ok, err = pcall(function()
				Stats.refresh(hero)
				AT_Check(near(Stats.get(hero, "spellCritChance"), 0.04, 0.0001), "one allied hero at 300: +4 % Spell Critical Chance, got " .. Stats.get(hero, "spellCritChance"))
				AT_Check(near(Stats.get(hero, "spellPower"), 0, 0.0001), "Arcane Aura gives no spell power, got " .. Stats.get(hero, "spellPower"))
				SetUnitPosition(ally, x + 1500, y)
				AT_Wait(1.2)
				AT_Check(near(Stats.get(hero, "spellCritChance"), 0, 0.0001), "ally out of range: 0, got " .. Stats.get(hero, "spellCritChance"))
				local regen = BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, FourCC("A2S4")), ConvertAbilityRealLevelField(FourCC("Hab1")), 1)
				AT_Check(near(regen, 1.0, 0.001), "Hab1 level 2: " .. regen)
			end)
			udg_HeroPlayer[2] = previous
			if not ok then
				error(err, 0)
			end
		end)
	end)

	-- Prophet
	local function ally(code, dx, dy)
		local u = dummy(P, dx, dy, {code = code, life = 1000, awake = true})
		BlzSetUnitRealField(u, UNIT_RF_MANA_REGENERATION, 0)
		return u
	end

	AT_Test("balance_skill_A2P1_sanctuary", function()
		local row = SkillScaling.row("A2P1")
		for level = 1, 2 do
			withHero("H00V", 45, function(hero)
				learn(hero, "A2P1", level)
				BlzSetUnitMaxMana(hero, 1000)
				local inside = ally("hfoo", 300, 0)
				local outside = ally("hfoo", 300, 450)
				local per = SkillScaling.amount(hero, row, level)
				local since = #heals
				castPoint(hero, "A2P1", "blizzard", GetUnitX(inside), GetUnitY(inside))
				AT_Wait(1.5)
				local before = #events
				Damage.deal(hero, inside, 100, Damage.ELEMENTAL)
				Damage.deal(hero, outside, 100, Damage.ELEMENTAL)
				local hitIn, hitOut = nil, nil
				for i = before + 1, #events do
					if events[i].target == inside then hitIn = events[i].amount end
					if events[i].target == outside then hitOut = events[i].amount end
				end
				AT_Log("INFO A2P1 level " .. level .. ": hit inside " .. tostring(hitIn) .. ", outside " .. tostring(hitOut))
				AT_Check(hitIn ~= nil and hitOut ~= nil and near(hitIn, hitOut * (1 - Prophet.reduction(level)), 0.01), "Sanctuary reduction " .. tostring(hitIn) .. " vs " .. tostring(hitOut))
				AT_Wait(5.5)
				local total, count = healsOn(since, hero, inside)
				AT_Log("INFO A2P1 level " .. level .. ": healed " .. string.format("%.1f", total) .. " in " .. count .. ", formula 6 x " .. string.format("%.1f", per))
				AT_Equal(count, 6, "six ticks inside")
				AT_Check(near(total, 6 * per), "Sanctuary healed " .. total .. ", formula " .. 6 * per)
				AT_Equal(select(2, healsOn(since, hero, outside)), 0, "ally outside healed")
			end)
		end
	end)

	AT_Test("balance_skill_A2P2_wellspring", function()
		local regen = {3, 4}
		for level = 1, 2 do
			withHero("H00V", 45, function(hero)
				learn(hero, "A2P2", level)
				BlzSetUnitMaxMana(hero, 1000)
				local friend = ally("H00U", 200, 0)
				SetHeroLevel(friend, 45, false)
				learn(friend, "A2S2", 1)
				BlzSetUnitMaxMana(friend, 1000)
				BlzSetUnitRealField(friend, UNIT_RF_MANA_REGENERATION, 0)
				SetUnitState(friend, UNIT_STATE_MANA, 100)
				AT_Wait(4.0)
				local natural = GetUnitState(friend, UNIT_STATE_MANA) - 100
				castTarget(hero, "A2P2", "innerfire", friend)
				AT_Check(AT_WaitUntil(function() return Prophet.springOf(friend) ~= nil end, 2), "no Wellspring on the ally")
				local start = GetUnitState(friend, UNIT_STATE_MANA)
				AT_Wait(4.0)
				local gained = GetUnitState(friend, UNIT_STATE_MANA) - start - natural
				AT_Log("INFO A2P2 level " .. level .. ": mana +" .. string.format("%.1f", gained) .. " in 4 s above the natural " .. string.format("%.1f", natural))
				AT_Check(near(gained, 4 * regen[level], regen[level] * 0.6), "Wellspring regen " .. gained .. " in 4 s, expected about " .. 4 * regen[level])
				local enemy = dummy(AGGRO, 350)
				BlzEndUnitAbilityCooldown(friend, FourCC("A2S2"))
				local manaBefore = GetUnitState(friend, UNIT_STATE_MANA)
				AT_Check(IssueImmediateOrder(friend, "thunderclap"), "ally burst rejected")
				AT_Check(AT_WaitUntil(function() return Prophet.springOf(friend).left < Prophet.springOf(friend).cap end, 3), "no refund")
				AT_Wait(0.2)
				local net = GetUnitState(friend, UNIT_STATE_MANA) - manaBefore
				AT_Log("INFO A2P2 refund: mana change over the 90-mana cast " .. string.format("%.1f", net))
				AT_Check(net > -1, "the 90-mana spell was not refunded: " .. net)
				RemoveUnit(enemy)
			end)
		end
	end)

	AT_Test("balance_skill_A2P3_resurrection", function()
		local P2 = Player(1)
		SetPlayerAllianceStateBJ(P, P2, bj_ALLIANCE_ALLIED)
		SetPlayerAllianceStateBJ(P2, P, bj_ALLIANCE_ALLIED)
		withHero("H00V", 50, function(hero)
			Ultimates.set(hero, 1)
			BlzSetUnitMaxMana(hero, 1000)
			local x, y = remoteSpot()
			local friend = CreateUnit(P2, FourCC("H001"), x + 300, y, 0)
			spawned[#spawned + 1] = friend
			SetHeroLevel(friend, 30, false)
			local previous = udg_HeroPlayer[2]
			udg_HeroPlayer[2] = friend
			local ok, err = pcall(function()
				local fx, fy = GetUnitX(friend), GetUnitY(friend)
				KillUnit(friend)
				AT_Wait(0.5)
				AT_Check(Respawn.pending(friend), "respawn not pending after the death")
				castPoint(hero, "A2P3", "resurrection", fx, fy)
				AT_Check(AT_WaitUntil(function() return UnitAlive(friend) end, 4.5), "not revived")
				local share = GetWidgetLife(friend) / GetUnitState(friend, UNIT_STATE_MAX_LIFE)
				AT_Log("INFO A2P3: revived at " .. string.format("%.0f, %.0f", GetUnitX(friend), GetUnitY(friend)) .. " with " .. string.format("%.2f", share) .. " HP")
				AT_Check(near(share, 0.30, 0.02), "HP share " .. share)
				AT_Check(not Respawn.pending(friend), "the village respawn is still pending")
				AT_Wait(8.0)
				local dx, dy = GetUnitX(friend) - fx, GetUnitY(friend) - fy
				AT_Check(UnitAlive(friend) and dx * dx + dy * dy < 100 * 100, "moved after the respawn timer ended: " .. math.sqrt(dx * dx + dy * dy))
				KillUnit(friend)
				AT_Wait(0.5)
				BlzEndUnitAbilityCooldown(hero, FourCC("A2P3"))
				castPoint(hero, "A2P3", "resurrection", GetUnitX(friend), GetUnitY(friend))
				AT_Wait(1.0)
				local orderBefore = GetUnitCurrentOrder(hero)
				local stopped = IssuePointOrder(hero, "move", GetUnitX(hero) - 300, GetUnitY(hero))
				AT_Log("INFO A2P3 move order at " .. string.format("%.2f", Clock.now()) .. ": order before " .. orderBefore .. ", move " .. tostring(stopped) .. ", order after " .. GetUnitCurrentOrder(hero) .. ", alive " .. tostring(UnitAlive(friend)))
				AT_Wait(3.0)
				AT_Log("INFO A2P3 end casts " .. table.concat(endCasts, " "))
				AT_Check(not UnitAlive(friend), "an interrupted channel revived the hero")
				AT_Check(Respawn.pending(friend), "the village respawn must still come")
				AT_Check(AT_WaitUntil(function() return UnitAlive(friend) end, 8), "village respawn did not happen")
			end)
			udg_HeroPlayer[2] = previous
			if not ok then
				error(err, 0)
			end
		end)
	end, {slow = true})

	AT_Test("balance_skill_A2P3_resurrection_ult_levels", function()
		local P2 = Player(1)
		SetPlayerAllianceStateBJ(P, P2, bj_ALLIANCE_ALLIED)
		SetPlayerAllianceStateBJ(P2, P, bj_ALLIANCE_ALLIED)
		local id = FourCC("A2P3")
		local cooldowns = {150, 120, 90}
		withHero("H00V", 60, function(hero)
			BlzSetUnitMaxMana(hero, 1000)
			local x, y = remoteSpot()
			local friend = CreateUnit(P2, FourCC("H001"), x + 300, y, 0)
			spawned[#spawned + 1] = friend
			SetHeroLevel(friend, 30, false)
			local previous = udg_HeroPlayer[2]
			udg_HeroPlayer[2] = friend
			local ok, err = pcall(function()
				local fx, fy = GetUnitX(friend), GetUnitY(friend)
				KillUnit(friend)
				AT_Wait(0.5)
				Ultimates.set(hero, 0)
				ready(hero, "A2P3")
				AT_Check(not IssuePointOrder(hero, "resurrection", fx, fy), "Resurrection cast while locked")
				for level = 1, 3 do
					Ultimates.set(hero, level)
					AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), cooldowns[level], 0.01), "cooldown at " .. level .. ": " .. BlzGetUnitAbilityCooldown(hero, id, level - 1))
					AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), 150, "mana at " .. level)
					if UnitAlive(friend) then
						KillUnit(friend)
						AT_Wait(0.5)
					end
					castPoint(hero, "A2P3", "resurrection", GetUnitX(friend), GetUnitY(friend))
					AT_Check(AT_WaitUntil(function() return UnitAlive(friend) end, 4.5), "not revived at level " .. level)
					local hp = GetWidgetLife(friend) / GetUnitState(friend, UNIT_STATE_MAX_LIFE)
					local mana = GetUnitState(friend, UNIT_STATE_MANA) / math.max(1, GetUnitState(friend, UNIT_STATE_MAX_MANA))
					AT_Log("INFO A2P3 level " .. level .. ": revived with " .. string.format("%.2f HP, %.2f mana", hp, mana))
					AT_Check(near(hp, Prophet.REVIVE_SHARE[level], 0.02), "HP share " .. hp .. " at " .. level)
					AT_Check(GetUnitState(friend, UNIT_STATE_MAX_MANA) <= 0 or near(mana, Prophet.REVIVE_SHARE[level], 0.02), "mana share " .. mana .. " at " .. level)
				end
			end)
			udg_HeroPlayer[2] = previous
			if not ok then
				error(err, 0)
			end
		end)
	end)

	AT_Test("balance_skill_A2P4_holy_nova", function()
		local row = SkillScaling.row("A2P4")
		local id = FourCC("A2P4")
		for _, level in ipairs({1, 3, 5}) do
			withHero("H00V", 45, function(hero)
				learn(hero, "A2P4", level)
				BlzSetUnitMaxMana(hero, 1000)
				AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), 9, 0.01), "cooldown at " .. level)
				AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), 70, "mana at " .. level)
				local inside = ally("hfoo", 300, 0)
				local outside = ally("hfoo", 560, 0)
				local enemy = dummy(AGGRO, 0, 400)
				local far = dummy(AGGRO, 0, 520)
				local heal, damage = SkillScaling.amount(hero, row, level, "second"), SkillScaling.amount(hero, row, level)
				local since, healSince = #events, #heals
				castNow(hero, "A2P4", "roar")
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 2), "Holy Nova did not hit")
				AT_Wait(0.2)
				local got = hits(since, hero, enemy)
				local healed, count = healsOn(healSince, hero, inside)
				AT_Log("INFO A2P4 level " .. level .. ": damage " .. string.format("%.1f", sum(got)) .. " (formula " .. string.format("%.1f", damage) .. "), heal " .. string.format("%.1f", healed) .. " (formula " .. string.format("%.1f", heal) .. ")")
				AT_Equal(#got, 1, "one hit on the enemy at 400")
				AT_Check(near(sum(got), damage), "Holy Nova damage " .. sum(got))
				AT_Equal(got[1].kind, Damage.ELEMENTAL, "holy damage is elemental")
				AT_Equal(count, 1, "one heal on the ally at 300")
				AT_Check(near(healed, heal), "Holy Nova heal " .. healed)
				AT_Equal(#hits(since, hero, far), 0, "the enemy at 520 was hit")
				AT_Equal(select(2, healsOn(healSince, hero, outside)), 0, "the ally at 560 was healed")
			end)
		end
	end)

	-- Defender
	local function defenderHero(fn)
		withHero("H00M", 45, function(hero)
			BlzSetUnitMaxHP(hero, 100000)
			SetWidgetLife(hero, 100000)
			BlzSetUnitMaxMana(hero, 1000)
			fn(hero)
		end)
	end

	local function eventOn(since, source, target)
		for i = since + 1, #events do
			if events[i].source == source and events[i].target == target then
				return events[i]
			end
		end
		return nil
	end

	local function wallUp(hero, level)
		Ultimates.set(hero, level)
		castNow(hero, "A2D6", "berserk")
		AT_Check(AT_WaitUntil(function() return Defender.wallLeft(hero) > 0 end, 2), "Shield Wall did not start")
		AT_Check(GetUnitAbilityLevel(hero, FourCC("B2D2")) > 0, "Shield Wall buff not shown")
	end

	AT_Test("balance_skill_A2D6_shield_wall", function()
		local reduction, share = Defender.WALL_REDUCTION, Defender.WALL_SHARE
		local cooldowns = {90, 80, 70}
		local P2 = Player(1)
		SetPlayerAllianceStateBJ(P, P2, bj_ALLIANCE_ALLIED)
		SetPlayerAllianceStateBJ(P2, P, bj_ALLIANCE_ALLIED)
		for level = 1, 3 do
			defenderHero(function(hero)
				Ultimates.set(hero, level)
				local id = FourCC("A2D6")
				AT_Check(near(BlzGetUnitAbilityCooldown(hero, id, level - 1), cooldowns[level], 0.01), "cooldown at " .. level .. ": " .. BlzGetUnitAbilityCooldown(hero, id, level - 1))
				AT_Equal(BlzGetUnitAbilityManaCost(hero, id, level - 1), 100, "mana at " .. level)
				SetUnitInvulnerable(hero, false)
				local x, y = remoteSpot()
				local enemy = dummy(AGGRO, 600)
				local target = dummy(AGGRO, 120)
				BlzSetUnitBaseDamage(hero, 99, 0)
				BlzSetUnitDiceNumber(hero, 1, 0)
				BlzSetUnitDiceSides(hero, 1, 0)
				local function attackOnce()
					local since = #events
					SetUnitInvulnerable(target, false)
					IssueTargetOrder(hero, "attack", target)
					AT_WaitUntil(function() return #hits(since, hero, target, true) >= 1 end, 4, 0.05)
					IssueImmediateOrder(hero, "stop")
					SetUnitInvulnerable(target, true)
					local list = hits(since, hero, target, true)
					return list[1] and list[1].amount
				end
				local plainAttack = attackOnce()
				local since = #events
				Damage.deal(enemy, hero, 100, Damage.ELEMENTAL)
				local plainHit = eventOn(since, enemy, hero).amount
				local started = Clock.now()
				wallUp(hero, level)
				since = #events
				Damage.deal(enemy, hero, 100, Damage.ELEMENTAL)
				local wallHit = eventOn(since, enemy, hero).amount
				local wallAttack = attackOnce()
				AT_Log("INFO A2D6 level " .. level .. ": hit " .. string.format("%.1f -> %.1f", plainHit, wallHit) .. ", attack " .. tostring(plainAttack) .. " -> " .. tostring(wallAttack))
				AT_Check(near(wallHit, plainHit * (1 - reduction[level]), 0.05), "Shield Wall reduction")
				AT_Check(plainAttack ~= nil and wallAttack ~= nil and near(wallAttack, plainAttack * 0.75, 0.05), "attack x 0.75 in the stance")
				local friend = CreateUnit(P2, FourCC("H001"), GetUnitX(hero) + 200, GetUnitY(hero), 0)
				spawned[#spawned + 1] = friend
				BlzSetUnitMaxHP(friend, 100000)
				SetWidgetLife(friend, 100000)
				local previous = udg_HeroPlayer[2]
				udg_HeroPlayer[2] = friend
				local ok, err = pcall(function()
					since = #events
					Damage.deal(enemy, hero, 100 * share[level], Damage.PHYSICAL)
					local reference = eventOn(since, enemy, hero).amount
					since = #events
					Damage.deal(enemy, friend, 100, Damage.ELEMENTAL)
					local onFriend = eventOn(since, enemy, friend)
					local onGuard = eventOn(since, enemy, hero)
					AT_Log("INFO A2D6 level " .. level .. " share: friend " .. tostring(onFriend and onFriend.amount) .. ", Defender " .. tostring(onGuard and onGuard.amount) .. " (direct " .. string.format("%.2f", reference) .. ")")
					local scale = Difficulty.hostileScale(AGGRO, P2, Difficulty.current())
					AT_Check(onFriend ~= nil and near(onFriend.amount, 100 * (1 - share[level]) * scale, 0.05), "ally keeps 1 - share")
					AT_Check(onGuard ~= nil and onGuard.kind == Damage.PHYSICAL and near(onGuard.amount, reference, 0.05), "Defender takes the share as a physical hit")
					local guardHits = 0
					for i = since + 1, #events do
						if events[i].target == hero then guardHits = guardHits + 1 end
					end
					AT_Equal(guardHits, 1, "the shared hit is not shared again")
					SetUnitPosition(friend, GetUnitX(hero) + 600, GetUnitY(hero))
					since = #events
					Damage.deal(enemy, friend, 100, Damage.ELEMENTAL)
					AT_Check(near(eventOn(since, enemy, friend).amount, 100 * scale, 0.05), "ally at 600 takes the full hit")
					AT_Equal(eventOn(since, enemy, hero), nil, "no share beyond 400")
					local left = Defender.wallLeft(hero)
					local duration = Defender.WALL_DURATION[level]
					AT_Log("INFO A2D6 level " .. level .. ": " .. string.format("%.2f", left) .. " s left after " .. string.format("%.2f", Clock.now() - started) .. " s, duration " .. duration)
					AT_Check(near(left + (Clock.now() - started), duration, 0.6), "Shield Wall lasts " .. duration .. " s")
					AT_Wait(left + 0.3)
					AT_Equal(Defender.wallLeft(hero), 0, "Shield Wall over")
					since = #events
					Damage.deal(enemy, hero, 100, Damage.ELEMENTAL)
					AT_Check(near(eventOn(since, enemy, hero).amount, plainHit, 0.05), "full damage after the wall ends")
				end)
				udg_HeroPlayer[2] = previous
				if not ok then
					error(err, 0)
				end
			end)
		end
	end)

	AT_Test("balance_skill_A2D5_shield_slam", function()
		local row = SkillScaling.row("A2D5")
		for _, level in ipairs({1, 3, 5}) do
			defenderHero(function(hero)
				learn(hero, "A2D5", level)
				local enemy = dummy(AGGRO, 150, 0, {awake = true})
				local control = dummy(AGGRO, 700, 0)
				local friend = dummy(P, 400, 400)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castTarget(hero, "A2D5", "slow", enemy)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "Shield Slam did not hit")
				local slammed = Clock.now()
				local function stunned()
					return IsUnitType(enemy, UNIT_TYPE_STUNNED) or GetUnitAbilityLevel(enemy, FourCC("BPSE")) > 0
				end
				AT_Check(AT_WaitUntil(stunned, 1.0, 0.05), "no stun")
				local stunFrom = Clock.now()
				local got = hits(since, hero, enemy)
				AT_Equal(#got, 1, "one hit")
				AT_Check(near(got[1].amount, expected, 1.0), "Shield Slam " .. got[1].amount .. ", formula " .. expected)
				AT_Equal(got[1].kind, Damage.PHYSICAL, "physical")
				local function dealt(source)
					local before = #events
					Damage.deal(source, friend, 100, Damage.ELEMENTAL)
					return eventOn(before, source, friend).amount
				end
				local weak, plain = dealt(enemy), dealt(control)
				AT_Check(near(weak, plain * (1 - Defender.SLAM_WEAKEN[level]), 0.05), "weakened " .. weak .. " vs " .. plain)
				AT_WaitUntil(function() return not stunned() end, 3, 0.05)
				local stun = Clock.now() - stunFrom
				AT_Log("INFO A2D5 level " .. level .. ": " .. string.format("%.1f", expected) .. " damage, stun " .. string.format("%.2f", stun) .. " s, weakened " .. string.format("%.1f -> %.1f", plain, weak))
				AT_Check(near(stun, Defender.SLAM_STUN[level], 0.3), "stun " .. stun .. " s, expected " .. Defender.SLAM_STUN[level])
				AT_Wait(Defender.SLAM_WEAKEN_TIME + 0.3 - (Clock.now() - slammed))
				AT_Check(near(dealt(enemy), dealt(control), 0.05), "weaken over after 6 s")
			end)
		end
	end)

	AT_Test("balance_skill_A2D3_shield_charge", function()
		local row = SkillScaling.row("A2D3")
		for level = 1, 2 do
			defenderHero(function(hero)
				learn(hero, "A2D3", level)
				local enemy = dummy(AGGRO, 500)
				local side = dummy(AGGRO, 500, 150)
				local far = dummy(AGGRO, 500, 450)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				castTarget(hero, "A2D3", "thunderbolt", enemy)
				AT_Check(AT_WaitUntil(function() return #hits(since, hero, enemy) >= 1 end, 3), "Shield Charge did not hit")
				AT_Wait(0.2)
				local dx, dy = GetUnitX(enemy) - GetUnitX(hero), GetUnitY(enemy) - GetUnitY(hero)
				local got = hits(since, hero, enemy)
				AT_Log("INFO A2D3 level " .. level .. ": " .. string.format("%.1f", sum(got)) .. ", formula " .. string.format("%.1f", expected) .. " (armor " .. BlzGetUnitArmor(hero) .. "), distance after " .. string.format("%.0f", math.sqrt(dx * dx + dy * dy)))
				AT_Check(math.sqrt(dx * dx + dy * dy) < 200, "the Defender did not reach the target")
				AT_Equal(#got, 1, "one hit on the target")
				AT_Check(near(sum(got), expected, 1.0), "Shield Charge " .. sum(got) .. ", formula " .. expected)
				AT_Equal(got[1].kind, Damage.PHYSICAL, "physical")
				AT_Equal(#hits(since, hero, side), 1, "enemy within 250 of the target hit")
				AT_Equal(#hits(since, hero, far), 0, "enemy at 450 from the target hit")
			end)
		end
	end)

	AT_Test("tier2_defender_taunt", function()
		defenderHero(function(hero)
			learn(hero, "A2D3", 1)
			SetUnitInvulnerable(hero, false)
			local bait = dummy(P, 700, 0, {awake = true})
			local a = dummy(AGGRO, 760, 60, {awake = true})
			local b = dummy(AGGRO, 760, -60, {awake = true})
			IssueTargetOrder(a, "attack", bait)
			IssueTargetOrder(b, "attack", bait)
			AT_Wait(1.0)
			castTarget(hero, "A2D3", "thunderbolt", a)
			AT_Wait(1.5)
			local since = #events
			AT_Wait(2.0)
			local onHero, onBait = 0, 0
			for i = since + 1, #events do
				local e = events[i]
				if e.isAttack and (e.source == a or e.source == b) then
					if e.target == hero then onHero = onHero + 1 elseif e.target == bait then onBait = onBait + 1 end
				end
			end
			AT_Log("INFO A2D3 taunt: attacks on the Defender " .. onHero .. ", on the bait " .. onBait)
			AT_Check(onHero >= 2 and onBait == 0, "taunted units attack the Defender")
		end)
	end)

	AT_Test("balance_skill_A2D4_retribution", function()
		local row = SkillScaling.row("A2D4")
		for level = 1, 2 do
			defenderHero(function(hero)
				learn(hero, "A2D4", level)
				SetUnitInvulnerable(hero, false)
				local attacker = dummy(AGGRO, 100, 0, {awake = true})
				BlzSetUnitAttackCooldown(attacker, 0.3, 0)
				local expected = SkillScaling.amount(hero, row, level)
				local since = #events
				IssueTargetOrder(attacker, "attack", hero)
				AT_Wait(3.0)
				local attacks, procs = {}, {}
				for i = since + 1, #events do
					local e = events[i]
					if e.source == attacker and e.target == hero and e.isAttack then
						attacks[#attacks + 1] = i
					elseif e.source == hero and e.target == attacker and not e.isAttack and e.amount > 0.001 then
						procs[#procs + 1] = e
					end
				end
				AT_Log("INFO A2D4 level " .. level .. ": " .. #attacks .. " attacks, " .. #procs .. " procs of " .. (procs[1] and string.format("%.1f", procs[1].amount) or "-") .. ", formula " .. string.format("%.1f", expected))
				AT_Check(#attacks >= 6, "attacker too slow: " .. #attacks)
				AT_Check(#procs >= 3 and #procs < #attacks, "procs limited to one per 0.5 s: " .. #procs .. " of " .. #attacks)
				for _, e in ipairs(procs) do
					AT_Check(near(e.amount, expected), "Retribution " .. e.amount .. ", formula " .. expected)
					AT_Equal(e.kind, Damage.ELEMENTAL, "elemental")
				end
			end)
		end
	end)

	AT_Test("balance_passive_A2D1_bulwark", function()
		defenderHero(function(hero)
			BlzSetUnitMaxHP(hero, 2000)
			SetWidgetLife(hero, 2000)
			local armor, life = BlzGetUnitArmor(hero), BlzGetUnitMaxHP(hero)
			learn(hero, "A2D1", 1)
			HeroPassives.refresh(hero)
			AT_Wait(1.5)
			local function check(level, label)
				local expectedArmor = level + 3 + 0.05 * GetHeroStr(hero, true)
				local gained = BlzGetUnitArmor(hero) - armor
				AT_Log("INFO A2D1 " .. label .. ": armor +" .. string.format("%.2f", gained) .. " (formula " .. string.format("%.2f", expectedArmor) .. "), max HP " .. BlzGetUnitMaxHP(hero) .. " from " .. life)
				AT_Check(near(gained, expectedArmor, 0.1), "Bulwark armor " .. label)
				local bonus = UnitDeltas.get(hero, "A2D1", "maxLife")
				local base = BlzGetUnitMaxHP(hero) - bonus
				AT_Equal(bonus, math.floor(base * ({0.06, 0.08})[level] + 0.5), "Bulwark max HP bonus " .. label .. " on " .. base)
				if label == "level 1" then
					AT_Equal(base, life, "base max HP unchanged")
				end
			end
			check(1, "level 1")
			SetHeroStr(hero, GetHeroStr(hero, false) + 20, true)
			HeroPassives.refresh(hero)
			check(1, "STR +20")
			SetUnitAbilityLevel(hero, FourCC("A2D1"), 2)
			HeroPassives.refresh(hero)
			AT_Wait(1.5)
			check(2, "level 2")
		end)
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

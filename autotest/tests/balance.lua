do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local HERO_OF = {
		A009 = "H00A", A01J = "H00J", A01K = "H00J", A01I = "H00J", A00T = "H00F", A01H = "H00G", A00W = "H00G", A01M = "H00H",
		A01G = "H00H", A01F = "H00I", A01N = "H00I", A01D = "H00D", A01C = "H00L", A05T = "H00C", A016 = "H00E", A01O = "H00E",
		A00R = "H00G", A01R = "H00F",
	}
	local ORDER_OF = {
		A009 = "thunderbolt", A01H = "sleep", A01J = "hex", A00T = "possession", A01K = "deathcoil",
		A01I = "acidbomb", A01G = "magicleash", A00W = "acidbomb", A01M = "darkconversion", A00R = "innerfire",
		A01F = "entanglingroots", A01N = "fanofknives", A01C = "fanofknives", A01D = "stomp", A016 = "controlmagic",
		A01O = "transmute", A01R = "innerfire", A05T = "windwalk",
	}
	local LEVEL = 3

	local events = {}
	Damage.onAfter(function(e)
		events[#events + 1] = {source = e.source, target = e.target, amount = e.amount, kind = e.kind, isAttack = e.isAttack}
	end)
	local heals = {}
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount, opts)
		local healed, crit = originalApply(source, target, amount, opts)
		heals[#heals + 1] = {source = source, target = target, amount = amount, healed = healed, crit = crit, noCrit = opts ~= nil and opts.noCrit}
		return healed, crit
	end

	local function remoteSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local spawned = {}

	local testPower = {}
	Stats.addSource(function(unit, totals)
		totals.spellPower = totals.spellPower + (testPower[unit] or 0)
	end)

	local function withHero(code, fn)
		local x, y = remoteSpot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, 20, false)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		for i = #spawned, 1, -1 do
			RemoveUnit(spawned[i])
			spawned[i] = nil
		end
		for slot = 0, 5 do
			local it = UnitItemInSlot(hero, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function dummy(owner, dx, life, awake)
		local x, y = remoteSpot()
		local u = CreateUnit(owner, FourCC("hfoo"), x + dx, y, 180)
		BlzSetUnitMaxHP(u, 100000)
		SetWidgetLife(u, life or 100000)
		BlzSetUnitRealField(u, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
		BlzSetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE, 4)
		BlzSetUnitArmor(u, 0)
		if not awake then
			PauseUnit(u, true)
		end
		spawned[#spawned + 1] = u
		return u
	end

	local function learn(hero, code, level)
		local id = FourCC(code)
		UnitAddAbility(hero, id)
		SetUnitAbilityLevel(hero, id, level)
		AT_Equal(GetUnitAbilityLevel(hero, id), level, code .. " level")
		return id
	end

	local function cast(hero, code, target)
		local id = FourCC(code)
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(hero, id)
		local order = ORDER_OF[code]
		local ok
		if target then
			ok = IssueTargetOrder(hero, order, target)
			if not ok then
				AT_Log("INFO " .. code .. ": '" .. order .. "' rejected on " .. GetUnitName(target) .. " life " .. GetWidgetLife(target) .. "/" .. GetUnitState(target, UNIT_STATE_MAX_LIFE)
					.. ", by id " .. tostring(IssueTargetOrderById(hero, OrderId(order), target)) .. ", ability level " .. GetUnitAbilityLevel(hero, id)
					.. ", mana " .. GetUnitState(hero, UNIT_STATE_MANA))

			end
		else
			ok = IssueImmediateOrder(hero, order)
		end
		AT_Check(ok, code .. ": order '" .. order .. "' rejected")
	end

	local function spellHits(since, source, target)
		local total, count = 0, 0
		for i = since + 1, #events do
			local e = events[i]
			-- Stock missiles with their damage field at 0 still raise a 0 damage event.
			if e.source == source and e.target == target and not e.isAttack and e.amount > 0.001 then
				total, count = total + e.amount, count + 1
			end
		end
		return total, count
	end

	local function healsOn(since, source, target)
		local total, count = 0, 0
		for i = since + 1, #heals do
			local h = heals[i]
			if h.source == source and h.target == target then
				total, count = total + h.healed, count + 1
			end
		end
		return total, count
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.5)
	end

	-- Every scripted skill: one cast at level 3 deals or heals the formula amount, and nothing else lands (no stock double-dip).
	for _, row in ipairs(SkillScaling.ROWS) do
		if row.tier == nil and row.kind == "damage" and row.shape ~= "backstab" then
			AT_Test("balance_skill_" .. row.code, function()
				withHero(HERO_OF[row.code], function(hero)
					learn(hero, row.code, LEVEL)
					local enemy = dummy(AGGRO, 150, 50000, row.code == "A01M")
					local expected = SkillScaling.amount(hero, row, LEVEL)
					local expectedCount = row.ticks or 1
					local since = #events
					cast(hero, row.code, row.shape ~= "aoe" and enemy or nil)
					AT_Check(AT_WaitUntil(function() return select(2, spellHits(since, hero, enemy)) >= expectedCount end, (row.duration or 0) + 4), row.code .. ": hits " .. select(2, spellHits(since, hero, enemy)) .. " of " .. expectedCount)
					AT_Wait(1.5)
					local total, count = spellHits(since, hero, enemy)
					AT_Log("INFO " .. row.code .. " level " .. LEVEL .. ": " .. string.format("%.1f", total) .. " in " .. count .. " hits, formula " .. string.format("%.1f", expected))
					AT_Equal(count, expectedCount, row.code .. " hits (a stock hit would add one)")
					AT_Check(near(total, expected), row.code .. " dealt " .. total .. ", formula " .. expected)
					for i = since + 1, #events do
						local e = events[i]
						if e.source == hero and e.target == enemy and not e.isAttack and e.amount > 0.001 then
							AT_Equal(e.kind, row.damage == "physical" and Damage.PHYSICAL or Damage.ELEMENTAL, row.code .. " damage kind")
						end
					end
					RemoveUnit(enemy)
				end)
			end)
		elseif row.tier == nil and row.kind == "heal" then
			AT_Test("balance_skill_" .. row.code, function()
				withHero(HERO_OF[row.code], function(hero)
					learn(hero, row.code, LEVEL)
					local ally = dummy(P, 150, 1000, true)
					if row.shape == "chain" then
						-- Stream of Light targets heroes only.
						RemoveUnit(ally)
						local x, y = remoteSpot()
						ally = CreateUnit(P, FourCC("H001"), x + 150, y, 180)
						spawned[#spawned + 1] = ally
						-- Strength adds regeneration that the regeneration field does not clear.
						SetHeroStr(ally, 0, true)
						BlzSetUnitMaxHP(ally, 100000)
						SetWidgetLife(ally, 1000)
						BlzSetUnitRealField(ally, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
					end
					local expected = SkillScaling.amount(hero, row, LEVEL)
					if row.shape == "chain" then
						expected = SkillScaling.chainShares(expected, row.targets, row.growth)[1]
					end
					local expectedCount = row.ticks or 1
					local since, life = #heals, GetWidgetLife(ally)
					cast(hero, row.code, ally)
					AT_Check(AT_WaitUntil(function() return select(2, healsOn(since, hero, ally)) >= expectedCount end, (row.duration or 0) + 4), row.code .. ": heals " .. select(2, healsOn(since, hero, ally)) .. " of " .. expectedCount)
					AT_Wait(1.5)
					local total, count = healsOn(since, hero, ally)
					local gained = GetWidgetLife(ally) - life
					AT_Log("INFO " .. row.code .. " level " .. LEVEL .. ": healed " .. string.format("%.1f", total) .. " in " .. count .. ", life +" .. string.format("%.1f", gained) .. ", formula " .. string.format("%.1f", expected))
					AT_Equal(count, expectedCount, row.code .. " heals")
					AT_Check(near(total, expected), row.code .. " healed " .. total .. ", formula " .. expected)
					AT_Check(near(gained, total, 1), row.code .. ": life +" .. gained .. " but scripted heals " .. total .. " (stock heal left?)")
					RemoveUnit(ally)
				end)
			end)
		end
	end

	AT_Test("balance_skill_A00R_self", function()
		withHero("H00G", function(hero)
			local row = SkillScaling.row("A00R")
			learn(hero, "A00R", 1)
			BlzSetUnitMaxHP(hero, 100000)
			SetWidgetLife(hero, 1000)
			BlzSetUnitRealField(hero, UNIT_RF_HIT_POINTS_REGENERATION_RATE, 0)
			local expected = SkillScaling.amount(hero, row, 1)
			local since = #heals
			cast(hero, "A00R", hero)
			AT_Check(AT_WaitUntil(function() return select(2, healsOn(since, hero, hero)) >= row.ticks end, row.duration + 4), "self heals " .. select(2, healsOn(since, hero, hero)) .. " of " .. row.ticks)
			local total = healsOn(since, hero, hero)
			AT_Check(near(total, expected), "A00R on self healed " .. total .. ", formula " .. expected)
		end)
	end)

	AT_Test("balance_skill_A01M_rejects_allies", function()
		withHero("H00H", function(hero)
			learn(hero, "A01M", 1)
			local ally = dummy(P, 150, 1000, true)
			SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
			AT_Check(not IssueTargetOrder(hero, ORDER_OF.A01M, ally), "A01M accepted an allied target")
		end)
	end)

	AT_Test("balance_skill_spell_power", function()
		withHero("H00F", function(hero)
			local row = SkillScaling.row("A00T")
			learn(hero, "A00T", 2)
			testPower[hero] = 0.20
			Stats.refresh(hero)
			AT_Check(near(Stats.get(hero, "spellPower"), 0.20, 0.001), "spell power " .. Stats.get(hero, "spellPower"))
			local enemy = dummy(AGGRO, 150)
			local expected = (row.flat[2] + row.k[2] * GetHeroInt(hero, true)) * 1.20
			local since = #events
			cast(hero, "A00T", enemy)
			AT_Check(AT_WaitUntil(function() return select(2, spellHits(since, hero, enemy)) >= 1 end, 4), "no hit")
			local total = spellHits(since, hero, enemy)
			testPower[hero] = nil
			AT_Check(near(total, expected), "A00T with 20 % spell power dealt " .. total .. ", expected " .. expected)
			RemoveUnit(enemy)
		end)
	end)

	AT_Test("balance_skill_A05T_backstab", function()
		withHero("H00C", function(hero)
			local row = SkillScaling.row("A05T")
			learn(hero, "A05T", LEVEL)
			local enemy = dummy(AGGRO, 120)
			local expected = SkillScaling.amount(hero, row, LEVEL)
			cast(hero, "A05T", nil)
			AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(hero, FourCC("BOwk")) > 0 end, 2), "no Wind Walk buff")
			AT_Wait(0.8)
			local since = #events
			AT_Check(IssueTargetOrder(hero, "attack", enemy), "attack order rejected")
			AT_Check(AT_WaitUntil(function() return select(2, spellHits(since, hero, enemy)) >= 1 end, 6), "no backstab bonus after the first attack")
			AT_Wait(0.5)
			IssueImmediateOrder(hero, "stop")
			local attacks = {}
			for i = since + 1, #events do
				local e = events[i]
				if e.source == hero and e.target == enemy and e.isAttack then
					attacks[#attacks + 1] = string.format("%.1f", e.amount)
				end
			end
			local total, count = spellHits(since, hero, enemy)
			local avg = Stats.attackDamage(hero)
			AT_Log("INFO A05T backstab " .. string.format("%.1f", total) .. ", formula " .. string.format("%.1f", expected) .. ", attacks " .. table.concat(attacks, " ") .. " (avg " .. avg .. ")")
			AT_Equal(count, 1, "backstab hits")
			AT_Check(near(total, expected), "backstab " .. total .. ", formula " .. expected)
			AT_Check(#attacks >= 1 and tonumber(attacks[1]) <= avg + 10, "the attack itself still carries a stock backstab: " .. tostring(attacks[1]))
			AT_Equal(GetUnitAbilityLevel(hero, FourCC("BOwk")), 0, "Wind Walk broken by the attack")
			RemoveUnit(enemy)
		end)
	end)

	AT_Test("balance_aoe_only_enemies", function()
		withHero("H00D", function(hero)
			local row = SkillScaling.row("A01D")
			learn(hero, "A01D", 1)
			local enemy = dummy(AGGRO, 120)
			local ally = dummy(P, -120)
			local far = dummy(AGGRO, 700)
			local since = #events
			cast(hero, "A01D", nil)
			AT_Check(AT_WaitUntil(function() return select(2, spellHits(since, hero, enemy)) >= 1 end, 3), "enemy in range not hit")
			AT_Wait(0.5)
			AT_Equal(select(2, spellHits(since, hero, ally)), 0, "ally hit")
			AT_Equal(select(2, spellHits(since, hero, far)), 0, "enemy out of range hit")
			RemoveUnit(enemy)
			RemoveUnit(ally)
			RemoveUnit(far)
		end)
	end)

	AT_Test("balance_arrow_fan_target_cap", function()
		withHero("H00I", function(hero)
			learn(hero, "A01N", 1)
			local enemies = {}
			for i = 1, 5 do
				enemies[i] = dummy(AGGRO, 60 + 40 * i)
			end
			local since = #events
			cast(hero, "A01N", nil)
			AT_Wait(1.0)
			local hit, seen = 0, {}
			for i = 1, 5 do
				local total, count = spellHits(since, hero, enemies[i])
				seen[i] = string.format("%d:%.0f@%.0f", count, total, math.sqrt((GetUnitX(enemies[i]) - GetUnitX(hero)) ^ 2 + (GetUnitY(enemies[i]) - GetUnitY(hero)) ^ 2))
				if count > 0 then
					hit = hit + 1
				end
			end
			AT_Log("INFO A01N cap: " .. table.concat(seen, " "))
			AT_Equal(hit, 3, "level 1 arrows hit the 3 nearest")
			AT_Check(select(2, spellHits(since, hero, enemies[1])) == 1 and select(2, spellHits(since, hero, enemies[5])) == 0, "nearest first")
			for i = 1, 5 do
				RemoveUnit(enemies[i])
			end
		end)
	end)

	local function realField(hero, code, field, level)
		return BlzGetAbilityRealLevelField(BlzGetUnitAbility(hero, FourCC(code)), ConvertAbilityRealLevelField(FourCC(field)), level - 1)
	end
	local function intField(hero, code, field, level)
		return BlzGetAbilityIntegerLevelField(BlzGetUnitAbility(hero, FourCC(code)), ConvertAbilityIntegerLevelField(FourCC(field)), level - 1)
	end

	AT_Test("balance_passive_steel_armor", function()
		withHero("H00A", function(hero)
			local plate = CreateItem(FourCC("ratc"), GetUnitX(hero), GetUnitY(hero))
			UnitAddItem(hero, plate)
			local hasPlate = UnitHasItem(hero, plate)
			local before = BlzGetUnitArmor(hero)
			learn(hero, "A008", 1)
			HeroPassives.refresh(hero)
			AT_Wait(1.5)
			local function check(level, label)
				local expected = HeroPassives.steelArmor(level, GetHeroStr(hero, true))
				local gained = BlzGetUnitArmor(hero) - before
				AT_Log("INFO A008 " .. label .. ": STR " .. GetHeroStr(hero, true) .. ", armor +" .. string.format("%.2f", gained) .. ", formula " .. string.format("%.2f", expected))
				AT_Check(near(realField(hero, "A008", "Had1", level), level, 0.01), "A008 aura flat part " .. label)
				AT_Check(near(gained, expected, 0.1), "A008 armor " .. label .. ": +" .. gained .. ", formula " .. expected)
			end
			check(1, "level 1")
			SetHeroStr(hero, GetHeroStr(hero, false) + 50, true)
			HeroPassives.refresh(hero)
			AT_Wait(1.5)
			check(1, "STR +50")
			SetUnitAbilityLevel(hero, FourCC("A008"), 4)
			HeroPassives.refresh(hero)
			AT_Wait(1.5)
			check(4, "level 4")
			HeroPassives.refresh(hero)
			HeroPassives.refresh(hero)
			AT_Wait(1.5)
			check(4, "after repeated refreshes")
			if hasPlate then
				local worn = BlzGetUnitArmor(hero)
				RemoveItem(plate)
				AT_Wait(0.5)
				before = before - (worn - BlzGetUnitArmor(hero))
				check(4, "after dropping an armor item")
			end
			SetHeroLevel(hero, 25, false)
			HeroPassives.refresh(hero)
			AT_Wait(1.0)
			check(4, "after a level-up")
		end)
	end)

	AT_Test("balance_passive_spirit_of_struggle", function()
		withHero("H00D", function(hero)
			learn(hero, "A01E", 1)
			local function check(level, label)
				HeroPassives.refresh(hero)
				local base = GetHeroStr(hero, false)
				local bonus = GetHeroStr(hero, true) - base
				AT_Log("INFO A01E " .. label .. ": base STR " .. base .. ", bonus " .. bonus)
				AT_Equal(bonus, HeroPassives.spiritBonus(level, base), "A01E bonus " .. label)
			end
			check(1, "level 1")
			SetHeroStr(hero, GetHeroStr(hero, false) + 40, true)
			check(1, "base STR +40")
			SetUnitAbilityLevel(hero, FourCC("A01E"), 5)
			check(5, "level 5")
			check(5, "refreshed again")
		end)
	end)

	AT_Test("balance_passive_druid_armour_block", function()
		withHero("H00D", function(hero)
			learn(hero, "A01B", 2)
			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 100000)
			SetWidgetLife(hero, 100000)
			-- Triggered damage is never an attack, so a footman with fixed damage really attacks the druid.
			local source = dummy(AGGRO, 100, nil, true)
			BlzSetUnitBaseDamage(source, 100, 0)
			BlzSetUnitDiceNumber(source, 1, 0)
			BlzSetUnitDiceSides(source, 1, 0)
			IssueTargetOrder(source, "attack", hero)
			local random = CombatStats.random
			local function hitOnce(roll)
				CombatStats.random = function() return roll end
				local since = #events
				local found = nil
				AT_WaitUntil(function()
					for i = since + 1, #events do
						if events[i].target == hero and events[i].source == source and events[i].isAttack then
							found = events[i].amount
							return true
						end
					end
					return false
				end, 6, 0.1)
				return found
			end
			local ok, err = pcall(function()
				local expected = HeroPassives.druidBlock(2, GetHeroStr(hero, true))
				AT_Check(near(Stats.get(hero, "blockChance"), 0.25, 0.0001), "A01B block chance " .. Stats.get(hero, "blockChance"))
				AT_Check(near(Stats.get(hero, "blockAmount"), expected, 0.0001), "A01B block amount " .. Stats.get(hero, "blockAmount") .. ", formula " .. expected)
				local plain = hitOnce(0.99)
				local blocked = hitOnce(0.00)
				AT_Log("INFO A01B: plain " .. tostring(plain) .. ", blocked " .. tostring(blocked) .. ", block " .. expected)
				AT_Check(plain ~= nil and blocked ~= nil, "no attack events")
				AT_Check(near(plain - blocked, expected, 0.05), "A01B blocked " .. (plain - blocked) .. ", formula " .. expected)
				AT_Check(near(hitOnce(0.2499), blocked, 0.05) and near(hitOnce(0.2501), plain, 0.05), "A01B blocks on a roll under 25 % only")
				AT_Equal(realField(hero, "A01B", "Ssk3", 2), 0.0, "stock reduction zeroed")
			end)
			CombatStats.random = random
			SetUnitInvulnerable(hero, true)
			RemoveUnit(source)
			if not ok then
				error(err, 0)
			end
		end)
	end)

	AT_Test("balance_call_of_courage", function()
		withHero("H00A", function(hero)
			learn(hero, "A00Q", 2)
			HeroPassives.refresh(hero)
			local expected = HeroPassives.courage(2, GetHeroStr(hero, true))
			AT_Equal(intField(hero, "A00Q", "Roa2", 2), expected, "Roa2 at level 2")
			AT_Check(near(realField(hero, "A00Q", "adur", 2), 7, 0.01), "A00Q duration " .. realField(hero, "A00Q", "adur", 2))
			local before = BlzGetUnitArmor(hero)
			SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
			-- Roar's targets do not include invulnerable units.
			SetUnitInvulnerable(hero, false)
			AT_Check(IssueImmediateOrder(hero, "roar"), "roar order rejected")
			AT_Wait(2.0)
			local gained = BlzGetUnitArmor(hero) - before
			AT_Log("INFO A00Q level 2: armor +" .. gained .. ", formula " .. expected .. ", buff B004 " .. GetUnitAbilityLevel(hero, FourCC("B004")) .. ", mana " .. GetUnitState(hero, UNIT_STATE_MANA) .. ", cooldown " .. BlzGetUnitAbilityCooldownRemaining(hero, FourCC("A00Q")))
			AT_Check(near(gained, expected, 0.1), "A00Q armor +" .. gained .. ", formula " .. expected)
		end)
	end)

	AT_Test("balance_skill_object_data", function()
		local x, y = remoteSpot()
		local probe = CreateUnit(P, FourCC("H00C"), x, y, 0)
		local function at(code, field, level, int)
			local id = FourCC(code)
			if GetUnitAbilityLevel(probe, id) == 0 then
				UnitAddAbility(probe, id)
			end
			SetUnitAbilityLevel(probe, id, level)
			return int and intField(probe, code, field, level) or realField(probe, code, field, level)
		end
		local cooldowns = {A009 = 10, A01J = 1.75, A01K = 12, A01I = 8, A00T = 1.5, A01H = 1.5, A00W = 15, A01M = 8, A01G = 1.5, A01F = 12,
			A01N = 7, A01D = 15, A01C = 10, A05T = 8, A016 = 1.5, A01O = 10, A00R = 12, A01R = 15}
		local zeroed = {A01K = {"Udc1"}, A01I = {"Nab4"},
			A00W = {"Nab4"}, A009 = {"Htb1"}, A01D = {"Wrs1"}, A01F = {"Eer1"}, A01N = {"Efk1"}, A01C = {"Efk1"}, A05T = {"Owk3"},
			A00R = {"Inf1", "Inf4"}, A01R = {"Inf4"}}
		for _, row in ipairs(SkillScaling.ROWS) do
			for level = 1, (cooldowns[row.code] and 5 or 0) do
				AT_Check(near(at(row.code, "acdn", level), cooldowns[row.code], 0.01), row.code .. " cooldown at " .. level .. ": " .. at(row.code, "acdn", level))
				for _, field in ipairs(zeroed[row.code] or {}) do
					AT_Check(near(at(row.code, field, level), 0, 0.01), row.code .. " stock " .. field .. " at " .. level .. ": " .. at(row.code, field, level))
				end
			end
		end
		for level = 1, 5 do
			AT_Equal(at("A00R", "Inf2", level, true), 0, "A00R armor bonus at " .. level)
		end
		for level, v in ipairs({1, 1, 1.5, 1.5, 1.5}) do
			AT_Check(near(at("A3E3", "ahdu", level), v, 0.01), "A01H hero stun (dummy A3E3) at " .. level)
		end
		for level = 1, 5 do
			AT_Check(near(at("A012", "Ocr1", level), 0, 0.001) and near(at("A012", "Ocr2", level), 1, 0.001) and near(at("A012", "Ocr3", level), 0, 0.01),
				"A012 engine crit off at " .. level .. " (the crit is the critChance / critDamage source)")
		end
		for level, v in ipairs({0.10, 0.12, 0.14, 0.16, 0.18}) do
			AT_Check(near(at("A017", "Cri3", level), -v, 0.001), "A017 bonus at " .. level)
			AT_Check(near(at("A017", "adur", level), 8, 0.01) and near(at("A017", "acdn", level), 16, 0.01), "A017 duration/cooldown at " .. level)
		end
		for level, v in ipairs({0.20, 0.25, 0.30, 0.35, 0.40}) do
			AT_Check(near(at("A01L", "Cac1", level), v, 0.001), "A01L bonus at " .. level)
		end
		for level, v in ipairs({-3, -4, -5, -6, -7}) do
			AT_Equal(at("A00V", "Roa2", level, true), v, "A00V armor at " .. level)
		end
		for _, row in ipairs(SkillScaling.ROWS) do
			local text = BlzGetAbilityExtendedTooltip(row.id, 2) or ""
			local formula = string.format("%g + %g x %s", row.flat[3], row.k[3], row.stat)
			AT_Check(text:find(formula, 1, true) ~= nil, row.code .. " level 3 tooltip lacks '" .. formula .. "': " .. text)
		end
		RemoveUnit(probe)
	end)

	AT_Test("balance_boss_hp", function()
		AT_Equal(Boss.playingUsers(), 1, "playing users in the autotest")
		for _, id in ipairs({"vulfern", "bernaoz", "taro", "amatista", "noaru", "cospar", "askara", "cronk", "balar"}) do
			local def = Boss.get(id)
			AT_Check(def ~= nil and def.level ~= nil, id .. " has no level")
			local u = def.unit
			AT_Equal(GetUnitLevel(u), def.level, id .. " unit level")
			if UnitAlive(u) then
				AT_Equal(BlzGetUnitMaxHP(u), Boss.baseHp(def.level), id .. " max HP for one player")
			end
		end
		AT_Equal(Boss.maxHp(12, 3), 12000, "Taro for 3 players")
	end)

	local function firstOf(code)
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, AGGRO, nil)
		local found = nil
		ForGroup(g, function()
			local u = GetEnumUnit()
			if found == nil and GetUnitTypeId(u) == FourCC(code) and UnitAlive(u) then
				found = u
			end
		end)
		DestroyGroup(g)
		return found
	end

	AT_Test("balance_creep_stats", function()
		local spider = firstOf("n00C")
		AT_Check(spider ~= nil, "no Spider on the map")
		AT_Equal(BlzGetUnitMaxHP(spider), 360, "Spider max HP")
		local owl = firstOf("n003")
		AT_Check(owl ~= nil, "no Wild Owl on the map")
		local avg = BlzGetUnitBaseDamage(owl, 0) + BlzGetUnitDiceNumber(owl, 0) * (BlzGetUnitDiceSides(owl, 0) + 1) / 2
		local cooldown = BlzGetUnitAttackCooldown(owl, 0)
		AT_Log("INFO Wild Owl: base " .. BlzGetUnitBaseDamage(owl, 0) .. " " .. BlzGetUnitDiceNumber(owl, 0) .. "d" .. BlzGetUnitDiceSides(owl, 0) .. ", cooldown " .. cooldown .. ", DPS " .. string.format("%.1f", avg / cooldown))
		AT_Check(math.abs(cooldown - 1.5) < 0.01, "Wild Owl cooldown " .. cooldown)
		AT_Check(avg / cooldown >= 37 and avg / cooldown <= 43, "Wild Owl DPS " .. avg / cooldown)
		local cronk = Boss.get("cronk").unit
		if UnitAlive(cronk) then
			local dps = (BlzGetUnitBaseDamage(cronk, 0) + BlzGetUnitDiceNumber(cronk, 0) * (BlzGetUnitDiceSides(cronk, 0) + 1) / 2) / BlzGetUnitAttackCooldown(cronk, 0)
			AT_Log("INFO Cronk raw DPS " .. string.format("%.1f", dps))
			AT_Check(math.abs(dps - 160) <= 5, "Cronk raw DPS " .. dps)
		end
	end)
end

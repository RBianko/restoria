do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local heals = {}
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount, opts)
		local healed, crit = originalApply(source, target, amount, opts)
		heals[#heals + 1] = {source = source, target = target, amount = amount, healed = healed, crit = crit, noCrit = opts ~= nil and opts.noCrit}
		return healed, crit
	end

	local healTexts = {}
	local nativeTag = CreateTextTagUnitBJ
	CreateTextTagUnitBJ = function(s, u, ...)
		local tag = nativeTag(s, u, ...)
		if type(s) == "string" and s:sub(1, 1) == "+" then
			healTexts[#healTexts + 1] = {text = s, unit = u, tag = tag}
		end
		return tag
	end

	local function textsOver(u, since)
		local found = {}
		for i = since + 1, #healTexts do
			if healTexts[i].unit == u then
				found[#found + 1] = healTexts[i]
			end
		end
		return found
	end

	local function near(a, b)
		return math.abs(a - b) <= 0.01
	end

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
	end

	local function withHero(code, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, 20, false)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	local function wounded(owner, life, dx)
		local x, y = spot()
		local u = CreateUnit(owner, FourCC("hfoo"), x + (dx or 150), y, 180)
		BlzSetUnitMaxHP(u, 1000)
		SetWidgetLife(u, life)
		PauseUnit(u, true)
		return u
	end

	local function give(u, code)
		local it = CreateItem(FourCC(code), GetUnitX(u), GetUnitY(u))
		UnitAddItem(u, it)
		AT_Check(UnitHasItem(u, it), code .. " not kept")
		return it
	end

	local function castHeal(caster, abilityCode, order, target)
		SetUnitState(caster, UNIT_STATE_MANA, GetUnitState(caster, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(caster, FourCC(abilityCode))
		local before = #heals
		AT_Check(IssueTargetOrder(caster, order, target), abilityCode .. ": order '" .. order .. "' rejected")
		local found = nil
		AT_WaitUntil(function()
			for i = before + 1, #heals do
				if heals[i].source == caster then
					found = heals[i]
					return true
				end
			end
			return false
		end, 6)
		AT_Check(found ~= nil, abilityCode .. ": no Heal.apply from the caster")
		return found
	end

	AT_Test("heal_power_and_text", function()
		withHero("H001", function(hero)
			local staff = give(hero, "I02G")
			AT_Check(near(Stats.get(hero, "healPower"), 0.02), "heal power " .. Stats.get(hero, "healPower"))
			local ally = wounded(P, 100)
			local since = #healTexts
			local healed = Heal.apply(hero, ally, 200)
			AT_Check(near(healed, 204), "healed " .. healed .. " ~= 200 x 1.02")
			AT_Check(near(GetWidgetLife(ally), 304), "life " .. GetWidgetLife(ally))
			local texts = textsOver(ally, since)
			AT_Equal(#texts, 1, "heal texts")
			AT_Equal(texts[1].text, "+204", "heal text")
			AT_Check(texts[1].tag ~= nil, "no text tag created")
			RemoveUnit(ally)
			RemoveItem(staff)
		end)
	end)

	AT_Test("heal_overheal_capped", function()
		withHero("H001", function(hero)
			local ally = wounded(P, 950)
			local since = #healTexts
			local healed = Heal.apply(hero, ally, 200)
			AT_Check(near(healed, 50), "healed " .. healed .. " ~= 50")
			AT_Check(near(GetWidgetLife(ally), 1000), "life " .. GetWidgetLife(ally))
			AT_Equal(textsOver(ally, since)[1].text, "+50", "heal text")
			since = #healTexts
			AT_Check(near(Heal.apply(hero, ally, 200), 0), "full life healed")
			AT_Equal(#textsOver(ally, since), 0, "texts at full life")
			RemoveUnit(ally)
		end)
	end)

	AT_Test("heal_high_elf_a000", function()
		withHero("H00K", function(hero)
			SelectHeroSkill(hero, FourCC("A000"))
			local level = GetUnitAbilityLevel(hero, FourCC("A000"))
			AT_Check(level >= 1, "A000 not learned")
			local staff = give(hero, "I02G")
			local ally = wounded(P, 100)
			local h = castHeal(hero, "A000", "charm", ally)
			local expected = (0.45 * GetHeroInt(hero, true) + level) * 1.02
			AT_Log("INFO A000 lvl=" .. level .. " base=" .. h.amount .. " healed=" .. h.healed)
			AT_Equal(h.target, ally, "A000 target")
			AT_Check(near(h.amount, 0.45 * GetHeroInt(hero, true) + level), "A000 base " .. h.amount)
			AT_Check(near(h.healed, expected), "A000 healed " .. h.healed .. " ~= " .. expected)
			RemoveUnit(ally)
			RemoveItem(staff)
		end)
	end)

	AT_Test("heal_magic_of_light_a016", function()
		withHero("H00E", function(hero)
			UnitAddAbility(hero, FourCC("A016"))
			local ally = wounded(P, 100)
			local h = castHeal(hero, "A016", "controlmagic", ally)
			AT_Equal(h.target, ally, "A016 target")
			local expected = SkillScaling.amount(hero, SkillScaling.row("A016"), GetUnitAbilityLevel(hero, FourCC("A016")))
			AT_Check(near(h.amount, expected), "A016 base " .. h.amount .. " ~= " .. expected)
			RemoveUnit(ally)
		end)
	end)

	AT_Test("heal_deception_of_death_a01k", function()
		withHero("H00J", function(hero)
			UnitAddAbility(hero, FourCC("A01K"))
			SetWidgetLife(hero, 50)
			local enemy = wounded(AGGRO, 1000)
			local h = castHeal(hero, "A01K", "deathcoil", enemy)
			AT_Equal(h.target, hero, "A01K heals the caster")
			local row = SkillScaling.row("A01K")
			local expected = SkillScaling.compute(row, GetUnitAbilityLevel(hero, row.id), GetHeroInt(hero, true), 0) * row.selfHeal
			AT_Check(near(h.amount, expected), "A01K base " .. h.amount .. " ~= " .. expected)
			RemoveUnit(enemy)
		end)
	end)

	AT_Test("heal_pet_potion", function()
		local hero, pet = udg_PetHero[1], udg_Pet[1]
		AT_Check(hero ~= nil and pet ~= nil, "no hero/pet")
		SetWidgetLife(hero, 1)
		SetWidgetLife(pet, GetUnitState(pet, UNIT_STATE_MAX_LIFE) * 0.5)
		local before = #heals
		local potion = CreateItem(FourCC("I017"), GetUnitX(pet), GetUnitY(pet))
		UnitAddItem(pet, potion)
		AT_Check(UnitHasItem(pet, potion), "pet refused I017")
		AT_Check(UnitUseItem(pet, potion), "pet could not use I017")
		AT_WaitUntil(function() return #heals > before end, 3)
		AT_Check(#heals > before, "no Heal.apply from the potion")
		local h = heals[before + 1]
		AT_Check(h.source == pet and h.target == hero and near(h.amount, 125), "potion heal " .. h.amount)
		SetWidgetLife(hero, GetUnitState(hero, UNIT_STATE_MAX_LIFE))
	end)

	AT_Test("heal_pet_potion_tiers", function()
		local hero, pet = udg_PetHero[1], udg_Pet[1]
		AT_Check(hero ~= nil and pet ~= nil, "no hero/pet")
		local maxLife, maxMana = BlzGetUnitMaxHP(hero), BlzGetUnitMaxMana(hero)
		BlzSetUnitMaxHP(hero, 5000)
		SetWidgetLife(hero, 1)
		SetWidgetLife(pet, GetUnitState(pet, UNIT_STATE_MAX_LIFE) * 0.5)
		local before = #heals
		local potion = CreateItem(FourCC("I56A"), GetUnitX(pet), GetUnitY(pet))
		UnitAddItem(pet, potion)
		AT_Check(UnitHasItem(pet, potion), "pet refused I56A")
		-- Every healing elixir shares the 20 s cooldown of its base AIh1 with I017 from heal_pet_potion.
		BlzEndUnitAbilityCooldown(pet, FourCC("A565"))
		AT_Check(UnitUseItem(pet, potion), "pet could not use I56A")
		AT_WaitUntil(function() return #heals > before end, 3)
		local h = heals[before + 1]
		AT_Check(h ~= nil and h.target == hero and near(h.amount, 1000), "tier 4 potion heal " .. tostring(h and h.amount))
		BlzSetUnitMaxMana(hero, 2000)
		SetUnitState(hero, UNIT_STATE_MANA, 0)
		SetUnitState(pet, UNIT_STATE_MANA, 0)
		local mana = CreateItem(FourCC("I567"), GetUnitX(pet), GetUnitY(pet))
		UnitAddItem(pet, mana)
		BlzEndUnitAbilityCooldown(pet, FourCC("A562"))
		AT_Check(UnitUseItem(pet, mana), "pet could not use I567")
		AT_Check(AT_WaitUntil(function() return GetUnitState(hero, UNIT_STATE_MANA) >= 119 end, 3), "tier 2 mana potion gave " .. GetUnitState(hero, UNIT_STATE_MANA))
		BlzSetUnitMaxHP(hero, maxLife)
		BlzSetUnitMaxMana(hero, maxMana)
		SetWidgetLife(hero, maxLife)
	end)

	AT_Test("heal_amatista_life_steal", function()
		local def = Boss.get("amatista")
		if def.state == Boss.DEAD then
			Boss.respawn("amatista")
		end
		Boss.reset("amatista")
		local hero = BT_Hero()
		SetUnitInvulnerable(hero, true)
		PauseUnit(hero, true)
		BT_Enter("amatista")
		local boss = def.unit
		local victim = nil
		local ok, err = pcall(function()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.ACTIVE end, 1, 0.05), "fight did not start")
			victim = CreateUnit(P, FourCC("hfoo"), GetUnitX(boss) + 120, GetUnitY(boss), 0)
			PauseUnit(victim, true)
			BlzSetUnitMaxHP(victim, 100000)
			SetWidgetLife(victim, 100000)
			def.fight.mark = victim
			SetWidgetLife(boss, GetUnitState(boss, UNIT_STATE_MAX_LIFE) - 1000)
			local before = #heals
			AT_WaitUntil(function()
				if GetUnitCurrentOrder(boss) ~= 851983 then
					IssueTargetOrder(boss, "attack", victim)
				end
				return #heals > before
			end, 8, 0.5)
			local h = heals[before + 1]
			AT_Check(h ~= nil and h.source == boss and h.target == boss and near(h.healed, BossShares.of("amatista", "markHeal")), "life steal heal " .. tostring(h and h.healed)
				.. " state=" .. tostring(def.state) .. " marked=" .. tostring(def.fight ~= nil and def.fight.mark == victim)
				.. " order=" .. GetUnitCurrentOrder(boss) .. " victim=" .. tostring(UnitAlive(victim)))
		end)
		if victim then
			RemoveUnit(victim)
		end
		Boss.reset("amatista")
		BT_Leave()
		PauseUnit(hero, false)
		AT_Check(ok, err)
	end)

	AT_Test("heal_noaru_bird", function()
		BT_NoaruFight(function(def)
			local boss = def.unit
			local heal = BossShares.of("noaru", "birdHeal")
			SetWidgetLife(boss, GetUnitState(boss, UNIT_STATE_MAX_LIFE) - heal - 1000)
			local before, textsBefore = #heals, #healTexts
			BT_FlyBird(Noaru.bird(def.fight))
			AT_Check(AT_WaitUntil(function() return #heals > before end, 2), "no Heal.apply when the bird arrived")
			local h = heals[before + 1]
			AT_Check(h.source == boss and h.target == boss and near(h.healed, heal), "Noaru heal " .. tostring(h.healed))
			local texts = textsOver(boss, textsBefore)
			AT_Equal(#texts, 1, "heal texts over the boss")
			AT_Equal(texts[1].text, "+" .. heal, "heal text over the boss")
		end)
	end)

	AT_Test("heal_no_number_on_boss_reset", function()
		BT_NoaruFight(function(def)
			local boss = def.unit
			local maxLife = GetUnitState(boss, UNIT_STATE_MAX_LIFE)
			SetWidgetLife(boss, maxLife * 0.6)
			local since = #healTexts
			BT_Wipe()
			AT_Check(AT_WaitUntil(function() return def.state == Boss.IDLE end, 3), "no reset after the wipe")
			AT_Check(GetWidgetLife(boss) >= maxLife * 0.99, "boss HP not restored")
			AT_Equal(#textsOver(boss, since), 0, "heal numbers over the boss during the reset")
			BT_AwaitRevive()
		end)
	end)
end

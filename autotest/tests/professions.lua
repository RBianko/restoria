do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local ORDER_PATROL = 851990

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 400, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 400
	end

	local function withHero(code, level, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC(code), x, y, 0)
		SetUnitInvulnerable(hero, true)
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		Professions.grantSkills(hero)
		local previous, previousPet, previousShow = udg_HeroPlayer[1], udg_PetHero[1], udg_PetShow[1]
		udg_HeroPlayer[1] = hero
		udg_PetHero[1] = hero
		local ok, err = pcall(fn, hero)
		local current = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = previous
		udg_PetHero[1] = previousPet
		udg_PetShow[1] = previousShow
		if current ~= hero and current ~= previous then
			for slot = 0, 5 do
				local it = UnitItemInSlot(current, slot)
				if it ~= nil then
					RemoveItem(it)
				end
			end
			RemoveUnit(current)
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

	local function give(u, code, charges)
		local it = CreateItem(FourCC(code), GetUnitX(u), GetUnitY(u))
		AT_Check(it ~= nil, "item " .. code .. " does not exist")
		if charges then
			SetItemCharges(it, charges)
		end
		UnitAddItem(u, it)
		AT_Check(UnitHasItem(u, it), GetUnitName(u) .. " refused " .. code)
		return it
	end

	local function slotOf(u, it)
		for slot = 0, 5 do
			if UnitItemInSlot(u, slot) == it then
				return slot
			end
		end
		return nil
	end

	local function walkToMentor(unit, profession)
		local mentor = Professions.mentorOf(profession)
		AT_Check(mentor ~= nil, "no mentor unit for " .. profession.id)
		AT_Tier2QuestDone(unit, profession)
		SetUnitPosition(unit, GetUnitX(mentor) + 100, GetUnitY(mentor))
		local dx, dy = GetUnitX(unit) - GetUnitX(mentor), GetUnitY(unit) - GetUnitY(mentor)
		AT_Check(dx * dx + dy * dy < Professions.MENTOR_RANGE * Professions.MENTOR_RANGE, "pathing pushed " .. GetUnitName(unit) .. " out of the mentor's range")
	end

	local function waitSwap(old)
		AT_WaitUntil(function() return udg_HeroPlayer[1] ~= old end, 3)
		return udg_HeroPlayer[1] ~= old and udg_HeroPlayer[1] or nil
	end

	local function professionById(id)
		for i = 1, #Professions.list do
			if Professions.list[i].id == id then
				return Professions.list[i]
			end
		end
		error("no profession " .. id)
	end

	local function abilityLevels(unit, codes)
		local out = {}
		for i = 1, #codes do
			out[i] = GetUnitAbilityLevel(unit, FourCC(codes[i]))
		end
		return table.concat(out, ",")
	end

	local SET_ABILITIES = {"A04Z", "A03K"}

	local function swapTest(profession, case)
		withHero(case.base, case.level, function(old)
			AddHeroXP(old, 37, false)
			local book = profession.book ~= nil and give(old, profession.book) or nil
			local bookSlot = book == nil and give(old, "I02Y") or nil
			local helmet = give(old, "I027")
			local filler = give(old, "I00B")
			local blade = give(old, "I028")
			local potion = give(old, "I017", 2)
			local branch = give(old, "I00H")
			RemoveItem(filler)
			if bookSlot ~= nil then
				RemoveItem(bookSlot)
			end
			Items.bind(branch, P)
			local slots = {[1] = helmet, [3] = blade, [4] = potion, [5] = branch}
			for slot = 1, 5 do
				if slots[slot] ~= nil then
					AT_Equal(slotOf(old, slots[slot]), slot, "test setup slot of " .. GetItemName(slots[slot]))
				end
			end
			local xp, sp, hp = GetHeroXP(old), Stats.get(old, "spellPower"), Stats.get(old, "healPower")
			local sets = abilityLevels(old, SET_ABILITIES)
			local expected = Professions.transitionLevels(profession, function(id) return GetUnitAbilityLevel(old, id) end)
			udg_PetShow[1] = 1
			walkToMentor(old, profession)
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no swap into " .. profession.code)
			AT_Equal(GetUnitTypeId(hero), profession.toId, "new hero type")
			AT_Equal(GetUnitTypeId(old), 0, "old hero removed")
			AT_Equal(GetHeroLevel(hero), case.level, "level kept")
			AT_Equal(GetHeroXP(hero), xp, "XP kept")
			if book ~= nil then
				AT_Equal(GetItemTypeId(book), 0, "book consumed")
			end
			for slot = 1, 5 do
				if slots[slot] ~= nil then
					AT_Equal(slotOf(hero, slots[slot]), slot, GetItemName(slots[slot]) .. " slot")
				end
			end
			AT_Equal(UnitItemInSlot(hero, 0), nil, "book slot empty")
			AT_Equal(UnitItemInSlot(hero, 2), nil, "gap kept")
			AT_Equal(GetItemCharges(potion), 2, "potion charges")
			AT_Equal(Items.ownerOf(branch), P, "binding kept")
			AT_Check(math.abs(Stats.get(hero, "spellPower") - sp) < 0.001 and math.abs(Stats.get(hero, "healPower") - hp) < 0.001, "spell/heal power " .. Stats.get(hero, "spellPower") .. "/" .. Stats.get(hero, "healPower") .. " ~= " .. sp .. "/" .. hp)
			AT_Equal(abilityLevels(hero, SET_ABILITIES), sets, "Bandit set A04Z,A03K levels")
			for i = 1, #profession.skills do
				local skill = profession.skills[i]
				AT_Equal(GetUnitAbilityLevel(hero, skill.id), expected[i], skill.code .. " level")
			end
			if profession.ult ~= nil then
				AT_Equal(GetUnitAbilityLevel(hero, profession.ult.id), 1, profession.ult.code .. " on the command card")
				AT_Check(Ultimates.locked(hero), profession.ult.code .. " locked after the swap")
				AT_Equal(GetPlayerTechCount(P, FourCC(Ultimates.TECH), true), 0, "unlock tech after the swap")
			end
			AT_Equal(udg_PetHero[1], hero, "pet follows the new hero")
			local pet = udg_Pet[1]
			local dx, dy = GetUnitX(pet) - GetUnitX(hero), GetUnitY(pet) - GetUnitY(hero)
			-- A patrol on a unit the pet already stands next to (or was just teleported to) ends at once.
			AT_Check(GetUnitCurrentOrder(pet) == ORDER_PATROL or dx * dx + dy * dy < 300 * 300, "pet neither following nor next to the hero: order " .. GetUnitCurrentOrder(pet) .. ", distance " .. math.sqrt(dx * dx + dy * dy))
			AT_Check(IsUnitSelected(hero, P), "new hero selected")
		end)
	end

	local function rejectionTest(profession, case)
		withHero(case.base, case.level, function(old)
			for i = 1, #case.books do
				give(old, case.books[i])
			end
			local since = #AT_Messages
			walkToMentor(old, profession)
			AT_Wait(0.5)
			local label = case.name .. " (" .. case.base .. " level " .. case.level .. ")"
			AT_Equal(udg_HeroPlayer[1], old, label .. " swapped")
			local expected = Professions.message(case.reason, case.closest)
			AT_Check(AT_MessagesSince(since, expected) ~= nil, label .. ": no message '" .. expected .. "'")
			for i = 1, #case.books do
				AT_Check(UnitHasItemOfTypeBJ(old, FourCC(case.books[i])), label .. ": book taken on a rejected swap")
			end
		end)
	end

	-- The granted skills at once at the min level, the 5 levels books reach, and nothing changes on level-up.
	local function skillsTest(profession, case)
		withHero(case.base, case.level, function(old)
			if profession.book ~= nil then
				give(old, profession.book)
			end
			local expected = Professions.transitionLevels(profession, function(id) return GetUnitAbilityLevel(old, id) end)
			walkToMentor(old, profession)
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no swap into " .. profession.code .. " at level " .. case.level)
			local codes = {}
			for i = 1, #profession.skills do
				local skill = profession.skills[i]
				codes[i] = skill.code
				AT_Equal(GetUnitAbilityLevel(hero, skill.id), expected[i], skill.code .. " at level " .. case.level)
				if expected[i] > 0 then
					AT_Equal(SkillBooks.maxLevel(hero, skill.id), 5, skill.code .. " levels (books reach 5)")
				end
			end
			if profession.ult ~= nil then
				AT_Equal(SkillBooks.maxLevel(hero, profession.ult.id), #Ultimates.LEVELS, profession.ult.code .. " levels (tomes reach " .. #Ultimates.LEVELS .. ")")
				codes[#codes + 1] = profession.ult.code
			end
			local before = abilityLevels(hero, codes)
			SetHeroLevel(hero, case.level + 6, false)
			AT_Equal(abilityLevels(hero, codes), before, "skill levels after level-up")
		end)
	end

	for i = 1, #Professions.list do
		local profession = Professions.list[i]
		local cases = ProfessionCases.build(profession, Professions.list, Professions.baseList)
		AT_Test("profession_" .. profession.id, function()
			swapTest(profession, cases.swap)
		end)
		AT_Test("profession_" .. profession.id .. "_rejections", function()
			AT_Check(#cases.rejections > 0, "no rejection cases")
			for j = 1, #cases.rejections do
				rejectionTest(profession, cases.rejections[j])
			end
		end)
		AT_Test("profession_" .. profession.id .. "_skills", function()
			skillsTest(profession, cases.skills)
		end)
	end

	AT_Test("profession_verify_reports_missing_objects", function()
		local bogus = Professions.compile({
			{id = "bogus", tier = 1, from = {"H004"}, to = "Hzz9", book = "Izz9", mentor = "hzz9", minLevel = 10, skills = {"Azz9"}},
		})
		local problems = table.concat((Professions.verifyInGame(bogus, {})), "\n")
		for _, code in ipairs({"Hzz9", "Izz9", "hzz9", "Azz9"}) do
			AT_Check(problems:find(code, 1, true) ~= nil, code .. " not reported: " .. problems)
		end
		AT_Equal(#Professions.verifyInGame(Professions.list, Professions.baseList), 0, "problems in the real table")
	end)

	AT_Test("profession_pet_near_mentor_ignored", function()
		local pet = udg_Pet[1]
		local since = #AT_Messages
		local x, y = GetUnitX(pet), GetUnitY(pet)
		walkToMentor(pet, professionById("warlock"))
		AT_Wait(0.5)
		SetUnitPosition(pet, x, y)
		AT_Equal(AT_MessagesSince(since, "can only be learned by"), nil, "message for the pet")
	end)

	local heals = {}
	local originalApply = Heal.apply
	Heal.apply = function(source, target, amount, opts)
		local healed, crit = originalApply(source, target, amount, opts)
		heals[#heals + 1] = {source = source, target = target, amount = amount, healed = healed, crit = crit, noCrit = opts ~= nil and opts.noCrit}
		return healed, crit
	end

	local spellDamage = {}
	Damage.onAfter(function(e)
		if not e.isAttack then
			spellDamage[#spellDamage + 1] = {source = e.source, target = e.target, amount = e.amount}
		end
	end)

	-- Far from the village: its regeneration would hide spell damage.
	local function remoteSpot()
		return GetRectCenterX(gg_rct________________098), GetRectCenterY(gg_rct________________098)
	end

	local function dummy(owner, code, dx)
		local x, y = remoteSpot()
		local u = CreateUnit(owner, FourCC(code), x + dx, y, 180)
		BlzSetUnitMaxHP(u, 1000)
		SetWidgetLife(u, 500)
		PauseUnit(u, true)
		return u
	end

	local function cast(hero, abilityId, order, target)
		SetUnitState(hero, UNIT_STATE_MANA, GetUnitState(hero, UNIT_STATE_MAX_MANA))
		BlzEndUnitAbilityCooldown(hero, abilityId)
		return IssueTargetOrder(hero, order, target)
	end

	AT_Test("profession_book_level", function()
		for i = 1, #Professions.list do
			local profession = Professions.list[i]
			if profession.bookId ~= nil then
				withHero(profession.from[1], profession.minLevel - 1, function(hero)
					local book = CreateItem(profession.bookId, GetUnitX(hero), GetUnitY(hero))
					AT_Equal(R2I(GetWidgetLife(book)), profession.minLevel, profession.book .. " required level")
					UnitAddItem(hero, book)
					AT_Check(not UnitHasItem(hero, book), profession.book .. " taken below level " .. profession.minLevel)
					SetHeroLevel(hero, profession.minLevel, false)
					UnitAddItem(hero, book)
					AT_Check(UnitHasItem(hero, book), profession.book .. " refused at level " .. profession.minLevel)
				end)
			end
		end
	end)

	AT_Test("profession_warlock_a01k_cast", function()
		withHero("H001", 20, function(old)
			give(old, "I003")
			walkToMentor(old, professionById("warlock"))
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no Warlock swap")
			SetUnitPosition(hero, remoteSpot())
			SetWidgetLife(hero, 100)
			local enemy = dummy(AGGRO, "hfoo", 200)
			local lifeBefore = GetWidgetLife(enemy)
			local before, hitsBefore = #heals, #spellDamage
			AT_Check(cast(hero, FourCC("A01K"), "deathcoil", enemy), "deathcoil order rejected")
			AT_Check(AT_WaitUntil(function() return #heals > before end, 6), "no caster heal")
			AT_Wait(1)
			local h = heals[before + 1]
			local row = SkillScaling.row("A01K")
			local damage = SkillScaling.amount(hero, row, 1)
			AT_Equal(h.target, hero, "A01K heals the caster")
			AT_Check(math.abs(h.amount - damage / 2) < 0.01, "A01K level 1 heal " .. h.amount .. " ~= half of " .. damage)
			-- The hero's own attacks on the enemy after the cast are not the spell's damage.
			local dealt = 0
			for i = hitsBefore + 1, #spellDamage do
				local e = spellDamage[i]
				if e.source == hero and e.target == enemy then
					dealt = dealt + e.amount
				end
			end
			AT_Log("INFO A01K level 1 damage to hfoo = " .. dealt .. " (life lost " .. (lifeBefore - GetWidgetLife(enemy)) .. "), formula " .. damage)
			AT_Check(math.abs(dealt - damage) <= 0.05 * damage, "A01K dealt " .. dealt .. ", formula " .. damage)
			RemoveUnit(enemy)
		end)
	end)

	AT_Test("skill_command_card_slots", function()
		for i = 1, #Professions.list do
			local profession = Professions.list[i]
			local used = {}
			for j = 1, #profession.skills do
				local skill = profession.skills[j]
				local x, y = BlzGetAbilityPosX(skill.id), BlzGetAbilityPosY(skill.id)
				local where = profession.id .. " " .. skill.code .. " at (" .. x .. ", " .. y .. ")"
				AT_Check(y == 2, where .. " is not on the bottom row")
				AT_Check(used[x] == nil, where .. " shares the slot with " .. tostring(used[x]))
				used[x] = skill.code
				if profession.tier == 2 then
					AT_Check(x == j - 1, where .. " should be in slot " .. j)
				end
				AT_Check((BlzGetAbilityTooltip(skill.id, 0) or ""):find("|r)", 1, true) == nil, where .. " title repeats the hotkey")
			end
			local ult = profession.ult
			if ult ~= nil then
				local where = profession.id .. " ult " .. ult.code .. " at (" .. BlzGetAbilityPosX(ult.id) .. ", " .. BlzGetAbilityPosY(ult.id) .. ")"
				AT_Check(BlzGetAbilityPosX(ult.id) == 2 and BlzGetAbilityPosY(ult.id) == 1, where .. " is not at (2, 1)")
				AT_Check((BlzGetAbilityTooltip(ult.id, 0) or ""):find("|r)", 1, true) == nil, where .. " title repeats the hotkey")
				for level = 0, #Ultimates.LEVELS - 2 do
					AT_Check((BlzGetAbilityExtendedTooltip(ult.id, level) or ""):find("Ultimate Tome", 1, true) ~= nil, where .. " tooltip " .. (level + 1) .. " does not name the Ultimate Tome")
				end
			end
		end
	end)

	AT_Test("object_data_texts", function()
		local a01k = FourCC("A01K")
		for level = 0, 2 do
			local text = BlzGetAbilityExtendedTooltip(a01k, level)
			AT_Log("INFO A01K extended tooltip " .. level .. ": " .. tostring(text))
			AT_Check(text ~= nil and text:find("Cooldown|r: 12 sec.", 1, true) ~= nil, "A01K tooltip " .. level .. " lacks the 12 s cooldown")
			AT_Check(not text:find("18 sec", 1, true), "A01K tooltip " .. level .. " still says 18 s")
			if level < 2 then
				AT_Check(text:find("Upgraded with Spellbooks.", 1, true) ~= nil, "A01K tooltip " .. level .. " lacks the Spellbooks line")
			end
		end
		for i = 1, #Professions.list do
			local skills = Professions.list[i].skills
			for j = 1, #skills do
				for level = 0, 4 do
					local code = skills[j].code
					local text = BlzGetAbilityExtendedTooltip(skills[j].id, level) or ""
					AT_Check(not text:find("Grows every", 1, true), code .. " tooltip " .. level .. " still grows every 5 levels")
					AT_Check(not text:find("Spell power increases", 1, true), code .. " tooltip " .. (level + 1) .. " still names spell power")
					AT_Check(text ~= "", code .. " has no extended tooltip at level " .. (level + 1))
					if level < 4 then
						AT_Check(text:find("Upgraded with Spellbooks.", 1, true) ~= nil, code .. " tooltip " .. (level + 1) .. " lacks the Spellbooks line")
					end
					local tip = BlzGetAbilityTooltip(skills[j].id, level) or ""
					AT_Check(tip:find("Level " .. (level + 1) .. " of 5", 1, true) ~= nil, code .. " title " .. (level + 1) .. ": " .. tip)
				end
			end
		end
		local x, y = remoteSpot()
		local fallen = CreateUnit(P, FourCC("H000"), x, y, 0)
		AT_Check(fallen ~= nil and IsHeroUnitId(FourCC("H000")), "restored Fallen H000 is not a hero type")
		if fallen then RemoveUnit(fallen) end
	end)

	AT_Test("profession_skill_data_levels", function()
		local x, y = remoteSpot()
		local probe = CreateUnit(P, FourCC("H00C"), x, y, 0)
		local function real(code, field, level)
			local id = FourCC(code)
			if GetUnitAbilityLevel(probe, id) == 0 then
				UnitAddAbility(probe, id)
			end
			SetUnitAbilityLevel(probe, id, level)
			return BlzGetAbilityRealLevelField(BlzGetUnitAbility(probe, id), ConvertAbilityRealLevelField(FourCC(field)), level - 1)
		end
		local function near(a, b) return math.abs(a - b) < 0.01 end
		local bard = professionById("bard")
		AT_Equal(bard.skills[3].code, "A05T", "Bard's third skill is the Wind Walk copy")
		AT_Equal(GetAbilityName(FourCC("A05T")), "Wind Walk", "A05T name")
		for level, values in ipairs({{0.1, 40, 20}, {0.4, 70, 35}, {0.7, 100, 50}, {1.0, 130, 65}, {1.3, 160, 80}}) do
			AT_Check(near(real("A05T", "Owk2", level), values[1]), "A05T move bonus at " .. level)
			AT_Check(near(real("A05T", "Owk3", level), 0), "A05T stock backstab zeroed at " .. level)
			AT_Check(near(real("A05T", "ahdu", level), values[3]), "A05T hero duration at " .. level)
		end

		for level, stun in ipairs({1, 1, 1.5, 1.5, 1.5}) do
			AT_Check(near(real("A3E3", "ahdu", level), stun), "A01H hero stun (dummy A3E3) " .. real("A3E3", "ahdu", level) .. " at " .. level)
		end

		RemoveUnit(probe)
	end)

	AT_Test("profession_enchantress_a016_cast", function()
		withHero("H00K", 20, function(old)
			give(old, "I00Z")
			walkToMentor(old, professionById("enchantress"))
			local hero = waitSwap(old)
			AT_Check(hero ~= nil, "no Enchantress swap")
			SetUnitPosition(hero, remoteSpot())
			local ally = dummy(P, "hfoo", 200)
			local before = #heals
			AT_Check(cast(hero, FourCC("A016"), "controlmagic", ally), "A016 on an ally rejected")
			AT_Check(AT_WaitUntil(function() return #heals > before end, 6), "no heal on the ally")
			local expected = SkillScaling.amount(hero, SkillScaling.row("A016"), 1)
			AT_Check(heals[before + 1].target == ally and math.abs(heals[before + 1].amount - expected) < 0.01, "A016 level 1 heal " .. heals[before + 1].amount .. " ~= " .. expected)
			RemoveUnit(ally)
			local undead = dummy(AGGRO, "ugho", 200)
			local lifeBefore = GetWidgetLife(undead)
			before = #heals
			local ordered = cast(hero, FourCC("A016"), "controlmagic", undead)
			AT_Wait(2)
			AT_Log("INFO A016 on an enemy undead: order accepted = " .. tostring(ordered) .. ", life " .. lifeBefore .. " -> " .. GetWidgetLife(undead))
			AT_Equal(#heals, before, "enemy healed")
			RemoveUnit(undead)
		end)
	end)
end

Professions = {}

do
	local REVIVE_EFFECT = "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl"
	local ORDER_PATROL = 851990
	local MENTOR_RANGE = 300
	local PROBE = "h01T"

	-- Append only, and append only inside each skills list: save v2 stores skill levels in this order.
	-- requirements[skill] is the hero level that unlocks a skill (was the R000 tech requirement).
	-- mentor is the unit type of the one preplaced unit that teaches the profession.
	local PROFESSIONS = {
		{
			id = "berserk", tier = 1, from = {"H004"}, to = "H00B", book = "I001", mentor = "h01L", minLevel = 10,
			skills = {"A012", "A00V", "A013"}, requirements = {A012 = 12, A00V = 15},
		},
		{
			id = "shaman", tier = 1, from = {"H004"}, to = "H00F", book = "I002", mentor = "h007", minLevel = 10,
			skills = {"A00T", "A01R", "A017"}, requirements = {A01R = 12, A017 = 15},
		},
		{
			id = "warlock", tier = 1, from = {"H001"}, to = "H00J", book = "I003", mentor = "h02G", minLevel = 10,
			skills = {"A01I", "A01J", "A01K"},
		},
		{
			id = "enchantress", tier = 1, from = {"H00K"}, to = "H00E", book = "I00Z", mentor = "h01K", minLevel = 10,
			skills = {"A016", "A01O", "A01P"},
		},
	}

	Professions.MENTOR_RANGE = MENTOR_RANGE

	-- Append only, also inside each skills list: save v2 stores a base hero's learned skill levels in this order.
	local BASE_SKILLS = {
		{hero = "H001", skills = {"A005", "A006"}},
		{hero = "H004", skills = {"A02Z", "A02U"}},
		{hero = "H00K", skills = {"A000", "A001"}},
		{hero = "H002", skills = {"A01S", "A003"}},
	}

	local function isRawcode(code, prefix)
		return type(code) == "string" and #code == 4 and code:sub(1, 1) == prefix and code:match("^%w+$") ~= nil
	end

	local function isPositiveInteger(n)
		return math.type(n) == "integer" and n >= 1
	end

	function Professions.compile(rows)
		local list, byId, byTarget, taught = {}, {}, {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Professions: row " .. i .. " (" .. tostring(row.id) .. ")"
			if type(row.id) ~= "string" or row.id == "" then
				error(name .. ": id must be a non-empty string", 2)
			end
			if byId[row.id] ~= nil then
				error(name .. ": id used twice", 2)
			end
			if not isPositiveInteger(row.tier) then
				error(name .. ": tier must be a positive integer", 2)
			end
			if not isRawcode(row.to, "H") then
				error(name .. ": to is not a hero rawcode", 2)
			end
			if byTarget[row.to] ~= nil then
				error(name .. ": " .. row.to .. " is already the hero of " .. byTarget[row.to].id, 2)
			end
			if not isRawcode(row.book, "I") then
				error(name .. ": book is not an item rawcode", 2)
			end
			if type(row.mentor) ~= "string" or #row.mentor ~= 4 or row.mentor:match("^%w+$") == nil then
				error(name .. ": mentor is not a unit rawcode", 2)
			end
			if not isPositiveInteger(row.minLevel) then
				error(name .. ": minLevel must be a positive integer", 2)
			end
			if type(row.from) ~= "table" or #row.from == 0 then
				error(name .. ": from is empty", 2)
			end
			local profession = {
				index = i, id = row.id, tier = row.tier, code = row.to, toId = FourCC(row.to), book = row.book,
				bookId = FourCC(row.book), mentor = row.mentor, mentorId = FourCC(row.mentor), minLevel = row.minLevel,
				from = {}, fromIds = {}, skills = {},
			}
			for j = 1, #row.from do
				local code = row.from[j]
				if not isRawcode(code, "H") then
					error(name .. ": from " .. tostring(code) .. " is not a hero rawcode", 2)
				end
				if code == row.to then
					error(name .. ": from and to are the same hero", 2)
				end
				local key = row.mentor .. " " .. code .. " " .. row.book
				if taught[key] ~= nil then
					error(name .. ": mentor " .. row.mentor .. " already teaches " .. taught[key] .. " to " .. code .. " for book " .. row.book, 2)
				end
				taught[key] = row.id
				profession.from[j] = code
				profession.fromIds[j] = FourCC(code)
			end
			if type(row.skills) ~= "table" or #row.skills == 0 then
				error(name .. ": no skills", 2)
			end
			local requirements = row.requirements or {}
			local seen = {}
			for j = 1, #row.skills do
				local code = row.skills[j]
				if not isRawcode(code, "A") then
					error(name .. ": skill " .. tostring(code) .. " is not an ability rawcode", 2)
				end
				if seen[code] then
					error(name .. ": skill " .. code .. " listed twice", 2)
				end
				seen[code] = true
				local level = requirements[code] or 0
				if level ~= 0 and not isPositiveInteger(level) then
					error(name .. ": requirement of " .. code .. " must be a positive integer", 2)
				end
				profession.skills[j] = {code = code, id = FourCC(code), level = level}
			end
			for code in pairs(requirements) do
				if not seen[code] then
					error(name .. ": requirement for " .. tostring(code) .. ", which is not one of its skills", 2)
				end
			end
			byId[row.id] = profession
			byTarget[row.to] = profession
			list[i] = profession
		end
		-- Tier 1 starts from a base hero; tier n from a tier n - 1 profession hero.
		for i = 1, #list do
			local profession = list[i]
			for j = 1, #profession.from do
				local source = byTarget[profession.from[j]]
				local sourceTier = source ~= nil and source.tier or 0
				if sourceTier ~= profession.tier - 1 then
					error("Professions: " .. profession.id .. " (tier " .. profession.tier .. ") cannot start from " .. profession.from[j] .. " (tier " .. sourceTier .. ")", 2)
				end
			end
		end
		return list
	end

	function Professions.compileBaseSkills(rows, professionList)
		local isProfession = {}
		for i = 1, #professionList do
			isProfession[professionList[i].code] = true
		end
		local list, byHero = {}, {}
		for i = 1, #rows do
			local row = rows[i]
			local name = "Professions: base skills row " .. i .. " (" .. tostring(row.hero) .. ")"
			if not isRawcode(row.hero, "H") then
				error(name .. ": hero is not a hero rawcode", 2)
			end
			if byHero[row.hero] ~= nil then
				error(name .. ": hero listed twice", 2)
			end
			if isProfession[row.hero] then
				error(name .. ": hero is a profession hero", 2)
			end
			if type(row.skills) ~= "table" or #row.skills == 0 then
				error(name .. ": no skills", 2)
			end
			local entry = {code = row.hero, id = FourCC(row.hero), skills = {}}
			local seen = {}
			for j = 1, #row.skills do
				local code = row.skills[j]
				if not isRawcode(code, "A") then
					error(name .. ": skill " .. tostring(code) .. " is not an ability rawcode", 2)
				end
				if seen[code] then
					error(name .. ": skill " .. code .. " listed twice", 2)
				end
				seen[code] = true
				entry.skills[j] = {code = code, id = FourCC(code), level = 0}
			end
			byHero[row.hero] = entry
			list[i] = entry
		end
		return list
	end

	-- Rows grouped by mentor in table order; candidates keep table order (the first one whose checks pass wins).
	function Professions.byMentor(list)
		local groups, byCode = {}, {}
		for i = 1, #list do
			local profession = list[i]
			local group = byCode[profession.mentor]
			if group == nil then
				group = {mentor = profession.mentor, mentorId = profession.mentorId, candidates = {}}
				byCode[profession.mentor] = group
				groups[#groups + 1] = group
			end
			group.candidates[#group.candidates + 1] = profession
		end
		return groups
	end

	-- exists = {hero = fn(code), item = fn(code), ability = fn(code), mentors = fn(code) -> placed count}.
	function Professions.verify(list, baseList, exists)
		local problems = {}
		local function need(ok, text)
			if not ok then
				problems[#problems + 1] = text
			end
		end
		local function skills(name, entries)
			for j = 1, #entries do
				need(exists.ability(entries[j].code), name .. ": skill " .. entries[j].code .. " is not an ability")
			end
		end
		for i = 1, #list do
			local profession = list[i]
			local name = "Professions: " .. profession.id
			need(exists.hero(profession.code), name .. ": to " .. profession.code .. " is not a hero type")
			for j = 1, #profession.from do
				need(exists.hero(profession.from[j]), name .. ": from " .. profession.from[j] .. " is not a hero type")
			end
			need(exists.item(profession.book), name .. ": book " .. profession.book .. " is not an item type")
			local placed = exists.mentors(profession.mentor)
			need(placed == 1, name .. ": mentor " .. profession.mentor .. " is placed " .. placed .. " times on the map, needs exactly 1")
			skills(name, profession.skills)
		end
		for i = 1, #baseList do
			local name = "Professions: base skills of " .. baseList[i].code
			need(exists.hero(baseList[i].code), name .. ": not a hero type")
			skills(name, baseList[i].skills)
		end
		return problems
	end

	local professions = Professions.compile(PROFESSIONS)
	Professions.list = professions
	Professions.baseList = Professions.compileBaseSkills(BASE_SKILLS, professions)

	local byHero, baseByHero = {}, {}
	for i = 1, #professions do
		byHero[professions[i].toId] = professions[i]
	end
	for i = 1, #Professions.baseList do
		baseByHero[Professions.baseList[i].id] = Professions.baseList[i]
	end

	function Professions.of(heroTypeId)
		return byHero[heroTypeId]
	end

	local NO_SKILLS = {}

	-- The skills save v2 stores for a hero type, in save order; learned = true for base skills bought with skill points.
	function Professions.savedSkills(heroTypeId)
		local profession = byHero[heroTypeId]
		if profession ~= nil then
			return profession.skills, false
		end
		local base = baseByHero[heroTypeId]
		if base ~= nil then
			return base.skills, true
		end
		return NO_SKILLS, false
	end

	local function startsFrom(profession, heroTypeId)
		for i = 1, #profession.fromIds do
			if profession.fromIds[i] == heroTypeId then
				return true
			end
		end
		return false
	end

	-- First failing check of one profession: "base", "level" or "book"; nil when it can be taken.
	function Professions.check(profession, heroTypeId, level, hasItem)
		if not startsFrom(profession, heroTypeId) then
			return "base"
		end
		if level < profession.minLevel then
			return "level"
		end
		if not hasItem(profession.bookId) then
			return "book"
		end
		return nil
	end

	-- Candidates share one mentor. The reason reported is the one of the first candidate for this base hero, if any.
	function Professions.choose(candidates, heroTypeId, level, hasItem)
		local reason, closest = nil, nil
		for i = 1, #candidates do
			local failed = Professions.check(candidates[i], heroTypeId, level, hasItem)
			if failed == nil then
				return candidates[i]
			end
			if closest == nil or (reason == "base" and failed ~= "base") then
				reason, closest = failed, candidates[i]
			end
		end
		return nil, reason, closest
	end

	function Professions.unlockedSkills(profession, level)
		local now, later = {}, {}
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			if level >= skill.level then
				now[#now + 1] = skill
			else
				later[#later + 1] = skill
			end
		end
		return now, later
	end

	-- Current levels of the hero's profession skills in the row's skills order (0 = not held); nil for a base hero.
	function Professions.skillLevels(hero)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return nil
		end
		local levels = {}
		for i = 1, #profession.skills do
			levels[i] = GetUnitAbilityLevel(hero, profession.skills[i].id)
		end
		return levels
	end

	local locked = {}

	local function announce(hero, skill)
		DisplayTimedTextToPlayer(GetOwningPlayer(hero), 0, 0, 10.00, "|cffffcc00New skill:|r " .. GetObjectName(skill.id))
	end

	function Professions.grantSkills(hero)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return
		end
		local now, later = Professions.unlockedSkills(profession, GetHeroLevel(hero))
		for i = 1, #now do
			if GetUnitAbilityLevel(hero, now[i].id) == 0 then
				UnitAddAbility(hero, now[i].id)
			end
		end
		locked[hero] = #later > 0 and later or nil
	end

	local function unlock(hero)
		local pending = locked[hero]
		if pending == nil then
			return
		end
		local level = GetHeroLevel(hero)
		local still = {}
		for i = 1, #pending do
			local skill = pending[i]
			if level >= skill.level then
				if GetUnitAbilityLevel(hero, skill.id) == 0 then
					UnitAddAbility(hero, skill.id)
				end
				announce(hero, skill)
			else
				still[#still + 1] = skill
			end
		end
		locked[hero] = #still > 0 and still or nil
	end

	local function heldItem(unit, itemId)
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and GetItemTypeId(item) == itemId then
				return item
			end
		end
		return nil
	end

	local function joinNames(codes)
		local names = {}
		for i = 1, #codes do
			names[i] = GetObjectName(FourCC(codes[i]))
		end
		return table.concat(names, " or ")
	end

	function Professions.message(reason, profession)
		local title = "|cffffcc00" .. GetObjectName(profession.toId) .. "|r"
		if reason == "base" then
			return title .. " can only be learned by: " .. joinNames(profession.from) .. "."
		elseif reason == "level" then
			return title .. " requires hero level " .. profession.minLevel .. "."
		end
		return title .. " requires " .. GetObjectName(profession.bookId) .. " in the hero's inventory."
	end

	function Professions.swap(old, profession)
		local owner = GetOwningPlayer(old)
		local pid = GetConvertedPlayerId(owner)
		local x, y, facing = GetUnitX(old), GetUnitY(old), GetUnitFacing(old)
		local level, xp = GetHeroLevel(old), GetHeroXP(old)
		local book = heldItem(old, profession.bookId)
		if book ~= nil then
			RemoveItem(book)
		end
		local hero = CreateUnit(owner, profession.toId, x, y, facing)
		-- Level before items: a level-1 hero rejects every item that needs a higher level.
		if level > 1 then
			SetHeroLevel(hero, level, false)
		end
		if xp > GetHeroXP(hero) then
			SetHeroXP(hero, xp, false)
		end
		udg_HeroPlayer[pid] = hero
		udg_PetHero[pid] = hero
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(old, slot)
			if item ~= nil then
				UnitRemoveItem(old, item)
				UnitAddItem(hero, item)
				if UnitItemInSlot(hero, slot) ~= item and UnitHasItem(hero, item) then
					UnitDropItemSlot(hero, item, slot)
				end
			end
		end
		RemoveUnit(old)
		SetUnitPosition(hero, x, y)
		Items.refresh(hero)
		Professions.grantSkills(hero)
		local pet = udg_Pet[pid]
		if pet ~= nil and udg_PetShow[pid] == 1 then
			IssueTargetOrderById(pet, ORDER_PATROL, hero)
		end
		SelectUnitForPlayerSingle(hero, owner)
		if GetLocalPlayer() == owner then
			PanCameraToTimed(x, y, 0.00)
		end
		DestroyEffect(AddSpecialEffectTarget(REVIVE_EFFECT, hero, "overhead"))
		return hero
	end

	local function onEnter(candidates)
		local unit = GetTriggerUnit()
		local owner = GetOwningPlayer(unit)
		if unit ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] then
			return
		end
		-- The swapped-in hero is created next to the mentor and comes into range too.
		local current = byHero[GetUnitTypeId(unit)]
		for i = 1, #candidates do
			if candidates[i] == current then
				return
			end
		end
		local profession, reason, closest = Professions.choose(candidates, GetUnitTypeId(unit), GetHeroLevel(unit), function(itemId)
			return heldItem(unit, itemId) ~= nil
		end)
		if profession == nil then
			DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message(reason, closest))
			return
		end
		Professions.swap(unit, profession)
	end

	-- Probes object data and the placed mentors; returns the problems and the mentor unit of each mentor type.
	function Professions.verifyInGame(list, baseList)
		local x, y = GetRectCenterX(gg_rct________________110), GetRectCenterY(gg_rct________________110)
		local neutral = Player(PLAYER_NEUTRAL_PASSIVE)
		local probe = CreateUnit(neutral, FourCC(PROBE), x, y, bj_UNIT_FACING)
		local wanted, placed, first = {}, {}, {}
		for i = 1, #list do
			wanted[list[i].mentorId] = true
		end
		local group = CreateGroup()
		for slot = 0, bj_MAX_PLAYER_SLOTS - 1 do
			GroupEnumUnitsOfPlayer(group, Player(slot), nil)
			ForGroup(group, function()
				local unit = GetEnumUnit()
				local typeId = GetUnitTypeId(unit)
				if wanted[typeId] then
					placed[typeId] = (placed[typeId] or 0) + 1
					first[typeId] = first[typeId] or unit
				end
			end)
			GroupClear(group)
		end
		DestroyGroup(group)
		local function memo(probeFn)
			local known = {}
			return function(code)
				if known[code] == nil then
					known[code] = probeFn(FourCC(code))
				end
				return known[code]
			end
		end
		local problems = Professions.verify(list, baseList, {
			hero = memo(function(id)
				local unit = CreateUnit(neutral, id, x, y, bj_UNIT_FACING)
				if unit == nil then
					return false
				end
				local ok = IsUnitType(unit, UNIT_TYPE_HERO)
				RemoveUnit(unit)
				return ok
			end),
			item = memo(function(id)
				local item = CreateItem(id, x, y)
				if item == nil then
					return false
				end
				RemoveItem(item)
				return true
			end),
			ability = memo(function(id)
				if not UnitAddAbility(probe, id) then
					return false
				end
				UnitRemoveAbility(probe, id)
				return true
			end),
			mentors = function(code)
				return placed[FourCC(code)] or 0
			end,
		})
		RemoveUnit(probe)
		local mentors = {}
		for i = 1, #list do
			mentors[list[i].mentor] = first[list[i].mentorId]
		end
		return problems, mentors
	end

	local mentorUnits = {}

	function Professions.mentorOf(profession)
		return mentorUnits[profession.mentor]
	end

	function Professions.init()
		OnUnitDeindex(function()
			locked[GetIndexedUnit()] = nil
		end)
		local problems, mentors = Professions.verifyInGame(professions, Professions.baseList)
		if #problems > 0 then
			error(table.concat(problems, "; "))
		end
		mentorUnits = mentors
		local groups = Professions.byMentor(professions)
		for i = 1, #groups do
			local candidates = groups[i].candidates
			local trigger = CreateTrigger()
			TriggerRegisterUnitInRange(trigger, mentors[groups[i].mentor], MENTOR_RANGE, nil)
			TriggerAddAction(trigger, function()
				onEnter(candidates)
			end)
		end
	end

	Events.onUnit(EVENT_PLAYER_HERO_LEVEL, function(hero)
		unlock(hero)
	end)
end

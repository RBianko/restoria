Professions = {}

do
	local REVIVE_EFFECT = "Abilities\\Spells\\Human\\ReviveHuman\\ReviveHuman.mdl"
	local ORDER_PATROL = 851990

	-- Append only, and append only inside each skills list: save v2 stores skill levels in this order.
	-- requirements[skill] is the hero level that unlocks a skill (was the R000 tech requirement).
	local PROFESSIONS = {
		{
			id = "berserk", tier = 1, from = {"H004"}, to = "H00B", book = "I001", rect = "gg_rct________________100", minLevel = 10,
			skills = {"A012", "A00V", "A013"}, requirements = {A012 = 12, A00V = 15},
		},
		{
			id = "shaman", tier = 1, from = {"H004"}, to = "H00F", book = "I002", rect = "gg_rct________________102", minLevel = 10,
			skills = {"A00T", "A01R", "A017"}, requirements = {A01R = 12, A017 = 15},
		},
		{
			id = "warlock", tier = 1, from = {"H001"}, to = "H00J", book = "I003", rect = "gg_rct________________103", minLevel = 10,
			skills = {"A01I", "A01J", "A01K"},
		},
		{
			id = "enchantress", tier = 1, from = {"H00K"}, to = "H00E", book = "I00Z", rect = "gg_rct________________104", minLevel = 10,
			skills = {"A016", "A01O", "A01P"},
		},
	}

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
		local list, byId, byTarget = {}, {}, {}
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
			if type(row.rect) ~= "string" or row.rect:sub(1, 7) ~= "gg_rct_" then
				error(name .. ": rect must name a gg_rct_ global", 2)
			end
			if not isPositiveInteger(row.minLevel) then
				error(name .. ": minLevel must be a positive integer", 2)
			end
			if type(row.from) ~= "table" or #row.from == 0 then
				error(name .. ": from is empty", 2)
			end
			local profession = {
				index = i, id = row.id, tier = row.tier, code = row.to, toId = FourCC(row.to), book = row.book,
				bookId = FourCC(row.book), rect = row.rect, minLevel = row.minLevel, from = {}, fromIds = {}, skills = {},
			}
			for j = 1, #row.from do
				local code = row.from[j]
				if not isRawcode(code, "H") then
					error(name .. ": from " .. tostring(code) .. " is not a hero rawcode", 2)
				end
				if code == row.to then
					error(name .. ": from and to are the same hero", 2)
				end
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

	-- Candidates share one rect. The reason reported is the one of the first candidate for this base hero, if any.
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
		-- The swapped-in hero is created inside the rect and enters it too.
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

	function Professions.init()
		local byRect, rectNames = {}, {}
		for i = 1, #professions do
			local profession = professions[i]
			local rect = _G[profession.rect]
			if rect == nil then
				error("Professions: " .. profession.id .. ": no rect " .. profession.rect)
			end
			if byRect[profession.rect] == nil then
				byRect[profession.rect] = {}
				rectNames[#rectNames + 1] = profession.rect
			end
			local candidates = byRect[profession.rect]
			candidates[#candidates + 1] = profession
		end
		for i = 1, #rectNames do
			local candidates = byRect[rectNames[i]]
			local region = CreateRegion()
			RegionAddRect(region, _G[rectNames[i]])
			local trigger = CreateTrigger()
			TriggerRegisterEnterRegion(trigger, region, nil)
			TriggerAddAction(trigger, function()
				onEnter(candidates)
			end)
		end
		OnUnitDeindex(function()
			locked[GetIndexedUnit()] = nil
		end)
	end

	Events.onUnit(EVENT_PLAYER_HERO_LEVEL, function(hero)
		unlock(hero)
	end)
end

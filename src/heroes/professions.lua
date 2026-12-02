Professions = {}

do
	local SWAP_PUFF = "Abilities\\Spells\\Orc\\FeralSpirit\\feralspirittarget.mdl"
	local SWAP_LIGHT = "Abilities\\Spells\\Human\\Resurrect\\ResurrectTarget.mdl"
	local ORDER_PATROL = 851990
	local MENTOR_RANGE = 200
	local PROBE = "h01T"

	-- Append only, and append only inside each skills list: save v2 stores skill levels in this order.
	-- mentor is the unit type of the one preplaced unit that teaches the profession.
	local PROFESSIONS = {
		{id = "berserk", tier = 1, from = {"H004"}, to = "H00B", book = "I001", mentor = "h01L", minLevel = 10, skills = {"A012", "A00V", "A013"}},
		{id = "shaman", tier = 1, from = {"H004"}, to = "H00F", book = "I002", mentor = "h007", minLevel = 10, skills = {"A00T", "A01R", "A017"}},
		{id = "warlock", tier = 1, from = {"H001"}, to = "H00J", book = "I003", mentor = "h02G", minLevel = 10, skills = {"A01I", "A01J", "A01K"}},
		{id = "enchantress", tier = 1, from = {"H00K"}, to = "H00E", book = "I00Z", mentor = "h01K", minLevel = 10, skills = {"A016", "A01O", "A01P"}},
		{id = "knight", tier = 1, from = {"H001"}, to = "H00A", book = "I004", mentor = "h01L", minLevel = 10, skills = {"A009", "A008", "A00Q"}},
		{id = "battle_druid", tier = 1, from = {"H002"}, to = "H00D", book = "I00X", mentor = "h01O", minLevel = 10, skills = {"A01B", "A01D", "A01E"}},
		{id = "druid", tier = 1, from = {"H002"}, to = "H00G", book = "I00S", mentor = "h02F", minLevel = 10, skills = {"A00R", "A01H", "A00W"}},
		{id = "mage", tier = 1, from = {"H002"}, to = "H00H", book = "I00V", mentor = "h006", minLevel = 10, skills = {"A01M", "A01G", "A018"}},
		{id = "archer", tier = 1, from = {"H00K"}, to = "H00I", book = "I00U", mentor = "h02H", minLevel = 10, skills = {"A01N", "A01L", "A01F"}},
		{id = "cursed", tier = 1, from = {"H00K"}, to = "H00L", book = "I00Y", mentor = "h01R", minLevel = 10, skills = {"A01C", "A019", "A01A"}},
		{id = "bard", tier = 1, from = {"H00K"}, to = "H00C", book = "I00W", mentor = "h02E", minLevel = 10, skills = {"A015", "A00S", "A05T"}},
	}

	-- Same append-only rules; a skill also in the parent row is kept with its level, only granted ones come with the swap.
	-- ult is saved after the skills, so a row with an ult never gets a fifth regular skill.
	local TIER2_PROFESSIONS = {
		{id = "rider", tier = 2, from = {"H00B"}, to = "H00N", mentor = "h2M1", minLevel = 40,
			skills = {"A013", "A2R1", "A2R2", "A2R3"}, ult = "A2R4"},
		{id = "sorcerer", tier = 2, from = {"H00H"}, to = "H00U", mentor = "h2M2", minLevel = 40,
			skills = {"A2S1", "A2S2", "A2S3", "A2S4"}, inherits = {A2S1 = "A01M"}, ult = "A2S5"},
		{id = "prophet", tier = 2, from = {"H00E"}, to = "H00V", mentor = "h2M3", minLevel = 40,
			skills = {"A016", "A2P1", "A2P2", "A2P4"}, ult = "A2P3"},
		{id = "defender", tier = 2, from = {"H00A"}, to = "H00M", mentor = "h2M4", minLevel = 40,
			skills = {"A2D1", "A2D5", "A2D3", "A2D4"}, inherits = {A2D1 = "A008"}, ult = "A2D6"},
		{id = "fallen", tier = 2, from = {"H00A"}, to = "H000", mentor = "h2M5", minLevel = 40,
			skills = {"A2F1", "A2F2", "A2F3", "A2F4"}, inherits = {A2F1 = "A009"}, ult = "A2F5"},
		{id = "paladin", tier = 2, from = {"H00A"}, to = "H00P", mentor = "h2M6", minLevel = 40,
			skills = {"A00Q", "A2L1", "A2L2", "A2L3"}, ult = "A2L4"},
		{id = "overlord", tier = 2, from = {"H00J"}, to = "H003", mentor = "h2M7", minLevel = 40,
			skills = {"A01I", "A2O1", "A2O2", "A2O3"}, ult = "A2O4"},
		{id = "warcrafter", tier = 2, from = {"H00F"}, to = "H2W0", mentor = "h2M8", minLevel = 40,
			skills = {"A01R", "A2W1", "A2W2", "A2W3"}, ult = "A2W6"},
		{id = "seer", tier = 2, from = {"H00F"}, to = "H00S", mentor = "h2M9", minLevel = 40,
			skills = {"A2E1", "A2E2", "A2E3", "A2E4"}, inherits = {A2E1 = "A00T"}, ult = "A2E5"},
		{id = "soul_warden", tier = 2, from = {"H00D"}, to = "H00X", mentor = "h2MA", minLevel = 40,
			skills = {"A2U4", "A2U1", "A2U2", "A2U3"}, inherits = {A2U4 = "A01B"}, ult = "A2U5"},
		{id = "keeper", tier = 2, from = {"H00G"}, to = "H00T", mentor = "h2MB", minLevel = 40,
			skills = {"A2K1", "A2K5", "A2K3", "A2K4"}, inherits = {A2K1 = "A00R"}, ult = "A2K2"},
		{id = "herald", tier = 2, from = {"H00C"}, to = "H00Q", mentor = "h2MC", minLevel = 40,
			skills = {"A2H1", "A2H2", "A2H3", "A2H4"}, inherits = {A2H1 = "A05T"}, ult = "A2H6"},
		{id = "sniper", tier = 2, from = {"H00I"}, to = "H00W", mentor = "h2MD", minLevel = 40,
			skills = {"A01L", "A2N1", "A2N2", "A2N3"}, ult = "A2N5"},
		{id = "damned", tier = 2, from = {"H00L"}, to = "H02L", mentor = "h2ME", minLevel = 40,
			skills = {"A019", "A2M1", "A2M2", "A2M3"}, ult = "A2M4"},
	}

	Professions.MENTOR_RANGE = MENTOR_RANGE
	-- An upgraded skill starts at UPGRADE_LEVEL when its parent was at UPGRADE_FROM or more, else at 1.
	Professions.UPGRADE_FROM = 3
	Professions.UPGRADE_LEVEL = 2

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
			if (row.book ~= nil or row.tier == 1) and not isRawcode(row.book, "I") then
				error(name .. ": book is not an item rawcode", 2)
			end
			if row.questDone ~= nil and type(row.questDone) ~= "function" then
				error(name .. ": questDone must be a function", 2)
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
				bookId = row.book ~= nil and FourCC(row.book) or nil, mentor = row.mentor, mentorId = FourCC(row.mentor),
				minLevel = row.minLevel, questDone = row.questDone, from = {}, fromIds = {}, skills = {}, skillByCode = {},
			}
			for j = 1, #row.from do
				local code = row.from[j]
				if not isRawcode(code, "H") then
					error(name .. ": from " .. tostring(code) .. " is not a hero rawcode", 2)
				end
				if code == row.to then
					error(name .. ": from and to are the same hero", 2)
				end
				local key = row.mentor .. " " .. code .. " " .. tostring(row.book)
				if taught[key] ~= nil then
					error(name .. ": mentor " .. row.mentor .. " already teaches " .. taught[key] .. " to " .. code .. " for book " .. tostring(row.book), 2)
				end
				taught[key] = row.id
				profession.from[j] = code
				profession.fromIds[j] = FourCC(code)
			end
			if type(row.skills) ~= "table" or #row.skills == 0 then
				error(name .. ": no skills", 2)
			end
			if row.requirements ~= nil then
				error(name .. ": requirements are gone, a profession grants every skill when taken", 2)
			end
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
				profession.skills[j] = {code = code, id = FourCC(code), tier = row.tier}
				profession.skillByCode[code] = profession.skills[j]
			end
			local granted = row.granted or row.skills
			if type(granted) ~= "table" or #granted == 0 then
				error(name .. ": granted is empty", 2)
			end
			for j = 1, #granted do
				local skill = profession.skillByCode[granted[j]]
				if skill == nil then
					error(name .. ": granted skill " .. tostring(granted[j]) .. " is not in skills", 2)
				end
				skill.granted = true
			end
			if row.inherits ~= nil and type(row.inherits) ~= "table" then
				error(name .. ": inherits must be a table", 2)
			end
			for upgrade, parent in pairs(row.inherits or {}) do
				local skill = profession.skillByCode[upgrade]
				if skill == nil then
					error(name .. ": inherited skill " .. tostring(upgrade) .. " is not in skills", 2)
				end
				if not isRawcode(parent, "A") then
					error(name .. ": " .. upgrade .. " inherits from " .. tostring(parent) .. ", not an ability rawcode", 2)
				end
				skill.parent = parent
				skill.parentId = FourCC(parent)
			end
			profession.saved = {}
			for j = 1, #profession.skills do
				profession.saved[j] = profession.skills[j]
			end
			if row.ult ~= nil then
				if row.tier < 2 then
					error(name .. ": only tier 2 and up has an ult", 2)
				end
				if not isRawcode(row.ult, "A") then
					error(name .. ": ult " .. tostring(row.ult) .. " is not an ability rawcode", 2)
				end
				if seen[row.ult] then
					error(name .. ": ult " .. row.ult .. " is also a regular skill", 2)
				end
				profession.ult = {code = row.ult, id = FourCC(row.ult), tier = row.tier, ultimate = true}
				profession.saved[#profession.saved + 1] = profession.ult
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
		-- Lowest tier first, so a parent's skill tiers are known when a kept skill takes its tier.
		local order = {}
		for i = 1, #list do
			order[i] = list[i]
		end
		table.sort(order, function(a, b)
			if a.tier ~= b.tier then
				return a.tier < b.tier
			end
			return a.index < b.index
		end)
		for i = 1, #order do
			local profession = order[i]
			local name = "Professions: " .. profession.id
			for j = 1, #profession.skills do
				local skill = profession.skills[j]
				local keptTier = nil
				for p = 1, #profession.from do
					local parent = byTarget[profession.from[p]]
					local same = parent ~= nil and parent.skillByCode[skill.code] or nil
					if skill.parent ~= nil then
						if parent == nil or parent.skillByCode[skill.parent] == nil then
							error(name .. ": " .. skill.code .. " upgrades " .. skill.parent .. ", which " .. profession.from[p] .. " does not have", 2)
						end
						if same ~= nil then
							error(name .. ": " .. skill.code .. " is kept from " .. parent.id .. " and cannot also be an upgrade", 2)
						end
					elseif same ~= nil then
						if keptTier ~= nil and keptTier ~= same.tier then
							error(name .. ": kept skill " .. skill.code .. " has different tiers in its parents", 2)
						end
						keptTier = same.tier
					end
				end
				if keptTier ~= nil then
					if #profession.from > 1 then
						for p = 1, #profession.from do
							if byTarget[profession.from[p]].skillByCode[skill.code] == nil then
								error(name .. ": kept skill " .. skill.code .. " is missing in " .. profession.from[p], 2)
							end
						end
					end
					if not skill.granted then
						error(name .. ": kept skill " .. skill.code .. " must be granted", 2)
					end
					skill.kept = true
					skill.tier = keptTier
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
				entry.skills[j] = {code = code, id = FourCC(code)}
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
			if profession.book ~= nil then
				need(exists.item(profession.book), name .. ": book " .. profession.book .. " is not an item type")
			end
			local placed = exists.mentors(profession.mentor)
			need(placed == 1, name .. ": mentor " .. profession.mentor .. " is placed " .. placed .. " times on the map, needs exactly 1")
			skills(name, profession.saved)
		end
		for i = 1, #baseList do
			local name = "Professions: base skills of " .. baseList[i].code
			need(exists.hero(baseList[i].code), name .. ": not a hero type")
			skills(name, baseList[i].skills)
		end
		return problems
	end

	local byHero, baseByHero, nextByHero = {}, {}, {}

	function Professions.install(list, baseList)
		Professions.list = list
		Professions.baseList = baseList
		byHero, baseByHero, nextByHero = {}, {}, {}
		for i = 1, #list do
			byHero[list[i].toId] = list[i]
		end
		for i = 1, #list do
			local profession = list[i]
			for j = 1, #profession.fromIds do
				local parent = byHero[profession.fromIds[j]]
				if parent ~= nil then
					local next = nextByHero[parent.toId]
					if next == nil then
						next = {}
						nextByHero[parent.toId] = next
					end
					next[#next + 1] = profession
				end
			end
		end
		for i = 1, #baseList do
			baseByHero[baseList[i].id] = baseList[i]
		end
	end

	local rows = {}
	for i = 1, #PROFESSIONS do
		rows[#rows + 1] = PROFESSIONS[i]
	end
	for i = 1, #TIER2_PROFESSIONS do
		rows[#rows + 1] = TIER2_PROFESSIONS[i]
	end
	local compiled = Professions.compile(rows)
	Professions.install(compiled, Professions.compileBaseSkills(BASE_SKILLS, compiled))

	function Professions.of(heroTypeId)
		return byHero[heroTypeId]
	end

	local NO_SKILLS = {}

	function Professions.nextOf(heroTypeId)
		return nextByHero[heroTypeId] or NO_SKILLS
	end

	-- The skills save v2 stores for a hero type, in save order; learned = true for base skills bought with skill points.
	function Professions.savedSkills(heroTypeId)
		local profession = byHero[heroTypeId]
		if profession ~= nil then
			return profession.saved, false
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

	-- First failing check of one profession: "base", "level", "book" or "quest"; nil when it can be taken.
	function Professions.check(profession, heroTypeId, level, hasItem, questDone)
		if not startsFrom(profession, heroTypeId) then
			return "base"
		end
		if level < profession.minLevel then
			return "level"
		end
		if profession.bookId ~= nil and not hasItem(profession.bookId) then
			return "book"
		end
		if questDone ~= nil and not questDone(profession) then
			return "quest"
		end
		return nil
	end

	-- Candidates share one mentor. The reason reported is the one of the first candidate for this base hero, if any.
	function Professions.choose(candidates, heroTypeId, level, hasItem, questDone)
		local reason, closest = nil, nil
		for i = 1, #candidates do
			local failed = Professions.check(candidates[i], heroTypeId, level, hasItem, questDone)
			if failed == nil then
				return candidates[i]
			end
			if closest == nil or (reason == "base" and failed ~= "base") then
				reason, closest = failed, candidates[i]
			end
		end
		return nil, reason, closest
	end

	function Professions.transitionLevels(profession, oldLevelOf)
		local levels = {}
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			local level = 0
			if skill.granted then
				level = 1
				if skill.kept then
					level = math.max(oldLevelOf(skill.id), 1)
				elseif skill.parentId ~= nil and oldLevelOf(skill.parentId) >= Professions.UPGRADE_FROM then
					level = Professions.UPGRADE_LEVEL
				end
			end
			levels[i] = level
		end
		if profession.ult ~= nil then
			levels[#profession.skills + 1] = 0
		end
		return levels
	end

	-- levels in savedSkills order; a missing ult level (older save codes) leaves the ult locked.
	function Professions.applyLevels(hero, levels)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return
		end
		for i = 1, #profession.skills do
			local id, level = profession.skills[i].id, levels[i] or 0
			if level > 0 then
				if GetUnitAbilityLevel(hero, id) == 0 then
					UnitAddAbility(hero, id)
				end
				if level > 1 then
					SetUnitAbilityLevel(hero, id, level)
				end
			end
		end
		if profession.ult ~= nil then
			Ultimates.set(hero, levels[#profession.skills + 1] or 0)
		end
	end

	function Professions.levelOf(hero, skill)
		if skill.ultimate then
			return Ultimates.level(hero)
		end
		return GetUnitAbilityLevel(hero, skill.id)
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

	function Professions.grantSkills(hero)
		local profession = byHero[GetUnitTypeId(hero)]
		if profession == nil then
			return
		end
		for i = 1, #profession.skills do
			local skill = profession.skills[i]
			if skill.granted and GetUnitAbilityLevel(hero, skill.id) == 0 then
				UnitAddAbility(hero, skill.id)
			end
		end
		if profession.ult ~= nil and GetUnitAbilityLevel(hero, profession.ult.id) == 0 then
			Ultimates.set(hero, 0)
		end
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

	function Professions.message(reason, profession, mentorId)
		local title = "|cffffcc00" .. GetObjectName(profession.toId) .. "|r"
		if reason == "base" then
			return title .. " can only be learned by: " .. joinNames(profession.from) .. "."
		elseif reason == "level" then
			return title .. " requires hero level " .. profession.minLevel .. "."
		elseif reason == "quest" then
			return title .. ": " .. GetObjectName(profession.mentorId) .. " has a task for you first."
		elseif reason == "ready" then
			return "You can become " .. title .. ". Return to " .. GetObjectName(mentorId) .. "."
		elseif reason == "seek" then
			return "To become " .. title .. ", find " .. GetObjectName(profession.mentorId) .. "."
		end
		return title .. " requires " .. GetObjectName(profession.bookId) .. " in the hero's inventory."
	end

	function Professions.newlyReady(heroTypeId, level, told)
		local ready = {}
		local next = Professions.nextOf(heroTypeId)
		for i = 1, #next do
			if level >= next[i].minLevel and not told[next[i]] then
				told[next[i]] = true
				ready[#ready + 1] = next[i]
			end
		end
		return ready
	end

	function Professions.swap(old, profession)
		local owner = GetOwningPlayer(old)
		local pid = GetConvertedPlayerId(owner)
		local x, y, facing = GetUnitX(old), GetUnitY(old), GetUnitFacing(old)
		local level, xp = GetHeroLevel(old), GetHeroXP(old)
		local levels = Professions.transitionLevels(profession, function(id)
			return GetUnitAbilityLevel(old, id)
		end)
		if profession.bookId ~= nil then
			local book = heldItem(old, profession.bookId)
			if book ~= nil then
				RemoveItem(book)
			end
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
		Professions.applyLevels(hero, levels)
		local pet = udg_Pet[pid]
		if pet ~= nil and udg_PetShow[pid] == 1 then
			IssueTargetOrderById(pet, ORDER_PATROL, hero)
		end
		SelectUnitForPlayerSingle(hero, owner)
		if GetLocalPlayer() == owner then
			PanCameraToTimed(x, y, 0.00)
		end
		DestroyEffect(AddSpecialEffect(SWAP_PUFF, x, y))
		local light = AddSpecialEffectTarget(SWAP_LIGHT, hero, "origin")
		local t = CreateTimer()
		TimerStart(t, 2.00, false, function()
			DestroyTimer(t)
			DestroyEffect(light)
		end)
		SetUnitAnimation(hero, "spell")
		QueueUnitAnimation(hero, "stand")
		return hero
	end

	local mentorUnits = {}

	function Professions.mentorOf(profession)
		return mentorUnits[profession.mentor]
	end

	local function guide(unit, current)
		local owner = GetOwningPlayer(unit)
		local next = Professions.nextOf(current.toId)
		for i = 1, #next do
			if GetHeroLevel(unit) >= next[i].minLevel then
				DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message("seek", next[i]))
				local mentor = mentorUnits[next[i].mentor]
				if mentor ~= nil then
					PingMinimapForPlayer(owner, GetUnitX(mentor), GetUnitY(mentor), 5.00)
				end
			end
		end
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
			if current ~= nil and candidates[i].toId == current.toId then
				guide(unit, current)
				return
			end
		end
		local profession, reason, closest = Professions.choose(candidates, GetUnitTypeId(unit), GetHeroLevel(unit), function(itemId)
			return heldItem(unit, itemId) ~= nil
		end, function(candidate)
			return candidate.questDone == nil or candidate.questDone(unit)
		end)
		if profession == nil then
			DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message(reason, closest))
			return
		end
		Professions.swap(unit, profession)
	end

	local told = {}

	local function onLevel(hero)
		local owner = GetOwningPlayer(hero)
		local current = byHero[GetUnitTypeId(hero)]
		if current == nil or hero ~= udg_HeroPlayer[GetConvertedPlayerId(owner)] then
			return
		end
		local seen = told[hero]
		if seen == nil then
			seen = {}
			told[hero] = seen
		end
		local ready = Professions.newlyReady(current.toId, GetHeroLevel(hero), seen)
		for i = 1, #ready do
			DisplayTimedTextToPlayer(owner, 0, 0, 30.00, Professions.message("ready", ready[i], current.mentorId))
		end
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


	function Professions.init()
		local list = Professions.list
		local problems, mentors = Professions.verifyInGame(list, Professions.baseList)
		if #problems > 0 then
			error(table.concat(problems, "; "))
		end
		mentorUnits = mentors
		local groups = Professions.byMentor(list)
		for i = 1, #groups do
			local candidates = groups[i].candidates
			local trigger = CreateTrigger()
			TriggerRegisterUnitInRange(trigger, mentors[groups[i].mentor], MENTOR_RANGE, nil)
			TriggerAddAction(trigger, function()
				onEnter(candidates)
			end)
		end
		Events.onUnit(EVENT_PLAYER_HERO_LEVEL, onLevel)
		OnUnitDeindex(function()
			told[GetIndexedUnit()] = nil
		end)
	end
end

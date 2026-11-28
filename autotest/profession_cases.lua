ProfessionCases = {}

do
	local SWAP_LEVEL = 20

	local function contains(codes, code)
		for i = 1, #codes do
			if codes[i] == code then
				return true
			end
		end
		return false
	end

	local function candidatesOf(profession, list)
		local groups = Professions.byMentor(list)
		for i = 1, #groups do
			if groups[i].mentor == profession.mentor then
				return groups[i].candidates
			end
		end
		return {profession}
	end

	local function wrongBase(candidates, list, baseList)
		local pool = {}
		for i = 1, #baseList do
			pool[#pool + 1] = baseList[i].code
		end
		for i = 1, #list do
			pool[#pool + 1] = list[i].code
		end
		for i = 1, #pool do
			local taken = false
			for j = 1, #candidates do
				if contains(candidates[j].from, pool[i]) or candidates[j].code == pool[i] then
					taken = true
				end
			end
			if not taken then
				return pool[i]
			end
		end
		return nil
	end

	-- Swap, rejection and unlock cases for one row; each rejection carries the reason and row Professions.choose reports.
	function ProfessionCases.build(profession, list, baseList)
		local candidates = candidatesOf(profession, list)
		local swapLevel = math.max(SWAP_LEVEL, profession.minLevel)
		local cases = {swap = {base = profession.from[1], level = swapLevel}, rejections = {}}
		local function reject(name, base, level, books)
			if base == nil then
				return
			end
			local held = {}
			for i = 1, #books do
				held[FourCC(books[i])] = true
			end
			local chosen, reason, closest = Professions.choose(candidates, FourCC(base), level, function(id)
				return held[id] == true
			end)
			if chosen == nil then
				cases.rejections[#cases.rejections + 1] = {name = name, base = base, level = level, books = books, reason = reason, closest = closest}
			end
		end
		reject("wrong base", wrongBase(candidates, list, baseList), swapLevel, {profession.book})
		if profession.minLevel > 1 then
			reject("low level", profession.from[1], profession.minLevel - 1, {profession.book})
		end
		reject("no book", profession.from[1], profession.minLevel, {})
		local levels, seen = {}, {}
		for i = 1, #profession.skills do
			local level = profession.skills[i].level
			if level > profession.minLevel and not seen[level] then
				seen[level] = true
				levels[#levels + 1] = level
			end
		end
		table.sort(levels)
		if #levels > 0 then
			cases.unlocks = {base = profession.from[1], level = profession.minLevel, levels = levels}
		end
		return cases
	end
end

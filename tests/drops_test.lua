local root = arg[1]

function FourCC(s) return s end
udg_Quest_Index = {[3] = 3, [4] = 4, [6] = 6, [7] = 7, [9] = 9}
udg_Quest_Part = {[3] = 0, [4] = 0, [6] = 0, [7] = 0, [9] = 0}
QuestKit = {IDLE = "idle", get = function() return {state = "idle"} end}

local function check(ok, message)
	if not ok then
		error(message, 2)
	end
end

dofile(root .. "/src/quests/chain.lua")
dofile(root .. "/src/systems/drops.lua")

local function codes(entries)
	local out = {}
	for i = 1, #entries do
		out[i] = entries[i].code or ("make:" .. entries[i].make)
	end
	return table.concat(out, ",")
end

local function row(unit)
	for _, r in ipairs(Drops.creeps) do
		if r.unit == unit then
			return r
		end
	end
end

local function bossRow(id)
	for _, r in ipairs(Drops.bosses) do
		if r.boss == id then
			return r
		end
	end
end

check(#Drops.creeps == 21, "21 creep rows, got " .. #Drops.creeps)

local function describe(r)
	local groups = {}
	for _, g in ipairs(r.groups) do
		local items = {}
		for _, e in ipairs(g.entries) do
			items[#items + 1] = e.weight == 1 and e.code or (e.code .. "*" .. string.format("%g", e.weight))
		end
		groups[#groups + 1] = g.name .. " " .. string.format("%g", g.chance) .. ": " .. table.concat(items, ",")
	end
	return table.concat(groups, "; ")
end

local TABLE = {
	n001 = "materials 10: I01F; gear 5: I00F,I00I; elixirs 2.5: I017,I018",
	n002 = "gear 5: I00C,I008,I00G; resources 2.5: I01F; elixirs 2.5: I017,I018",
	n005 = "materials 10: I01F; gear 5: I00A,I015; resources 2.5: I01H; elixirs 2.5: I017,I018",
	n009 = "materials 10: I01F; gear 5: I00H*5,I00D*6; elixirs 2.5: I017,I018",
	n007 = "materials 10: I01F; gear 5: I00J,I02C,I01P; resources 2.5: I01U; elixirs 2.5: I017,I018",
	n00H = "materials 10: I01H; gear 5: I018*10,I00B*5,I000*5; resources 2.5: I016; elixirs 2.5: I017,I018",
	n00C = "recipes 2.5: I01M; gear 5: I02H,I00B,I000; crafted 0.1: I01L; resources 2.5: I016; elixirs 2.5: I566,I567",
	n00D = "recipes 2.5: I01N; gear 5: I02G,I02E,I00L; crafted 0.1: I01O; resources 2.5: I01F,I016; elixirs 2.5: I566,I567",
	n006 = "recipes 2.5: I02R,I025,I02W,I022; crafted 0.4: I02N,I024,I027,I01E; resources 2.5: I01U; elixirs 2.5: I566,I567",
	n003 = "recipes 2.5: I02T,I01T,I01A,I02Q; crafted 0.4: I02O,I01Q,I021,I026; resources 2.5: I01F; elixirs 2.5: I566,I567",
	n00J = "resources 2.5: I01I,I01K; elixirs 2.5: I566,I567",
	n00K = "resources 2.5: I01I,I023; elixirs 2.5: I566,I567",
	ngh2 = "recipes 2.5: I044,I045; materials 10: I03I; gear 1: I03C; resources 2.5: I01I; elixirs 2.5: I568,I569",
	ndmu = "recipes 2.5: I045; materials 12: I03I; gear 2: I039,I03A; resources 2.5: I01K,I023; elixirs 2.5: I568,I569",
	n019 = "recipes 2.5: I561*0.75,I562*0.75,I044*0.5; materials 14: I03I; crafted 0.2: I03R,I03U; elixirs 2.5: I568,I569",
	n01A = "recipes 2.5: I560,I562; materials 16: I03I; gear 0.5: I039; crafted 0.2: I03N,I03U; elixirs 2.5: I568,I569",
	n5C1 = "recipes 2.5: I555; materials 12: I540; gear 2: I502,I500; elixirs 2.5: I56A,I56B",
	n5C4 = "recipes 2.5: I565*0.75,I555*0.5; materials 12: I540*12,I541*10; gear 1: I503; crafted 0.1: I516; elixirs 2.5: I56A,I56B",
	n5C5 = "recipes 2.5: I554,I553*0.5; materials 14: I540; gear 1: I505; resources 2.5: I01I; elixirs 2.5: I56A,I56B",
	n5C6 = "recipes 2.5: I564*0.75,I554*0.5; materials 14: I540*14,I542*10; gear 0.5: I505; crafted 0.1: I513; elixirs 2.5: I56A,I56B",
	n5C7 = "recipes 2.5: I563,I553; materials 20: I540; gear 0.5: I500; crafted 0.1: I510; resources 2.5: I01J; elixirs 2.5: I56A,I56B",
}
for unit, expected in pairs(TABLE) do
	check(row(unit) ~= nil and describe(row(unit)) == expected, unit .. " groups: " .. (row(unit) and describe(row(unit)) or "missing"))
end
local EARLY = {["Wolf Forest"] = true, ["Deep Forest"] = true, ["Poisonous Lands"] = true, ["Magic Grove"] = true}
local LOW = {I01F = true, I01H = true, I01G = true, I01U = true, I016 = true}
local MID = {I01I = true, I01J = true, I01K = true, I01V = true, I023 = true}
local function groupNamed(r, name)
	for _, g in ipairs(r.groups) do
		if g.name == name then
			return g.entries
		end
	end
	return {}
end
local resourceZones = {}
local ELIXIRS = {
	["Wolf Forest"] = {"I017", "I018"}, ["Deep Forest"] = {"I017", "I018"},
	["Poisonous Lands"] = {"I566", "I567"}, ["Magic Grove"] = {"I566", "I567"}, ["Bandit Camps"] = {"I566", "I567"},
	["Frozen Valley"] = {"I568", "I569"}, ["The Deadly Way"] = {"I56A", "I56B"},
}
local elixirRows = 0
for _, r in ipairs(Drops.creeps) do
	for _, g in ipairs(r.groups) do
		if g.name == "recipes" then
			check(g.chance == 2.5, r.unit .. ": recipes roll at 2.5 %")
		elseif g.name == "materials" then
			check(g.chance >= 10, r.unit .. ": materials roll at 10 % or more")
		elseif g.name == "gear" then
			check(not EARLY[r.zone] or g.chance == 5, r.unit .. ": gear rolls at 5 % up to Magic Grove")
		elseif g.name == "resources" then
			check(g.chance == 2.5, r.unit .. ": resources roll at 2.5 %")
			local tier = EARLY[r.zone] and LOW or MID
			for _, e in ipairs(g.entries) do
				check(tier[e.code] and e.weight == 1, r.unit .. ": " .. e.code .. " is a " .. (EARLY[r.zone] and "low" or "mid") .. " tier material at weight 1")
				for _, m in ipairs(groupNamed(r, "materials")) do
					check(m.code ~= e.code, r.unit .. ": resources repeat the materials item " .. e.code)
				end
			end
			resourceZones[r.zone] = (resourceZones[r.zone] or 0) + 1
		elseif g.name == "elixirs" then
			local tier = ELIXIRS[r.zone]
			check(g.chance == 2.5 and tier ~= nil and #g.entries == 2 and g.entries[1].code == tier[1] and g.entries[2].code == tier[2]
				and g.entries[1].weight == g.entries[2].weight, r.unit .. ": elixirs 2.5 %, HP and mana of the zone's tier at equal weight")
			elixirRows = elixirRows + 1
		else
			check(g.name == "crafted" and g.chance <= 0.5, r.unit .. ": crafted items at 0.5 % at most")
		end
	end
end
check(row("n006").zone == "Magic Grove" and row("n001").zone == "Wolf Forest", "zones")
local creepZones, resourceRows = {}, 0
for _, r in ipairs(Drops.creeps) do
	creepZones[r.zone] = true
end
for zone in pairs(creepZones) do
	check((resourceZones[zone] or 0) >= 2, zone .. ": resources on at least two creep types")
	resourceRows = resourceRows + resourceZones[zone]
end
check(resourceRows == 14, "resources on 14 of 21 creep types, got " .. resourceRows)
check(elixirRows == #Drops.creeps, "every creep type has an elixirs group")
check(row("n00J").zone == "Bandit Camps" and row("n00K").zone == "Bandit Camps", "Bandits and Burgals drop in the Bandit Camps")

local BOSS_IDS = {"vulfern", "bernaoz", "taro", "amatista", "noaru", "cospar", "askara", "cronk", "balar", "grif"}
check(#Drops.bosses == 10, "10 boss rows")
for i, id in ipairs(BOSS_IDS) do
	check(Drops.bosses[i].boss == id, "boss row " .. i .. " is " .. id)
end

local function allCodes(r)
	local out = {}
	for _, g in ipairs(r.groups) do
		out[#out + 1] = codes(g.entries)
	end
	return table.concat(out, ",")
end
local function groupOf(r, name)
	for _, g in ipairs(r.groups) do
		if g.name == name then
			return g
		end
	end
end
local function describeBoss(r)
	local groups = {}
	for _, g in ipairs(r.groups) do
		local items = {}
		for _, e in ipairs(g.entries) do
			if e.when == nil then
				local s = e.code
				if g.kind ~= "always" and e.weight ~= 1 then
					s = s .. "*" .. string.format("%g", e.weight)
				end
				if e.countRange ~= nil then
					items[#items + 1] = s .. "x" .. e.countRange[1] .. "-" .. e.countRange[2]
				else
					items[#items + 1] = e.count > 1 and (s .. "x" .. e.count) or s
				end
			end
		end
		if #items > 0 then
			local head = g.name .. " " .. (g.kind == "chance" and string.format("%g", g.chance) or g.kind) .. (g.scaled and "+" or "")
			groups[#groups + 1] = head .. ": " .. table.concat(items, ",")
		end
	end
	return table.concat(groups, "; ")
end

-- The appendix of the boss loot design; "+" marks a group whose counts scale with the participants.
local BOSS_TABLE = {
	vulfern = "always always+: I029x2,I01Fx3; gear slot: I02A*15,I00K*30,I02U*25,I00A*15,I00C*15; recipes slot: I01B*40,I01Z*40,I01M*20; books slot: I001*50,I002*25,I00Y*25; materials 50+: I01Hx2,I020,I01J; unique 9.6: I598",
	bernaoz = "always always+: I029x3,I01J; gear slot: I012*20,I00B*25,I00L*20,I00J*20,I01L*15; recipes slot: I01M*50,I01N*30,I022*20; books slot: I00S*25,I004*25,I00W*25,I00X*25; materials 60+: I01Kx2,I020x2,I01I; unique 9.6: I599",
	taro = "always always+: I029x3,I01I; gear slot: I02C*25,I01P*25,I01O*20,I000*15,I02G*15; recipes slot: I01N*50,I01M*30,I025*20; books slot: I00U*25,I00V*25,I003*25,I00Z*25; materials 60+: I01Jx2,I020x2,I01K; unique 9.6: I59A; trophies always: I019",
	amatista = "always always+: I029x3,I020x4; gear slot: I02I*25,I01E*15,I024*15,I026*15,I02N*15; recipes slot: I025*25,I02Q*25,I022*25,I02R*25; books slot: I02Y*40,I035*60; materials 80+: I01Jx3,I01Ix2,I01Kx2; unique 9.6: I02P",
	noaru = "always always+: I029x3,I020x3; gear slot: I007*12,I013*12,I027*12,I028*12,I02M*12,I02O*12,I02Z*14,I030*14; recipes slot: I02S*20,I02X*20,I02W*20,I02T*20,I01T*20; books slot: I02Y*20,I035*40,I037*40; materials 75+: I023x3,I01Kx3,I01Vx3; unique 9.6: I59B",
	cospar = "always always+: I029x4,I596,I5E2x0-3; gear slot: I588,I589,I58A,I58B,I58C,I58D; recipes slot: I593,I594,I595; books slot: I035*20,I037*40,I038*40; materials 60+: I01Kx4,I01Ix3,I01Jx4; unique 9.6: I597",
	askara = "always always+: I029x4,I03J,I03Ix3,I5E2x0-3; gear slot: I03Q*30,I03R*20,I03S*20,I03B*15,I03C*15; recipes slot: I561*40,I03Z*30,I044*30; books slot: I037*50,I038*50; materials 60+: I01Yx2,I01Wx2,I01Xx2; unique 9.6: I03W",
	cronk = "always always+: I029x4,I03Kx2,I03Ix4,I5E2x0-3; gear slot: I03T*30,I03U*20,I03V*20,I03D*15,I03A*15; recipes slot: I562*40,I040*30,I045*30; books slot: I037*25,I038*75; materials 60+: I01X*2x2,I01Wx2,I01Yx2; unique 9.6: I03X",
	balar = "always always+: I029x5,I03L,I03Ix5,I5E3x0-3; gear slot: I03P*30,I03N*20,I03O*20,I03E*15,I039*15; recipes slot: I560*40,I041*30,I03M*30; books slot: I038*40,I2B1*60; materials 60+: I01Y*2x3,I01Wx2,I01Xx2; unique 8: I03Y",
	grif = "always always+: I029x6,I543x2,I540x6,I5E3x0-3; gear slot: I512*25,I514*25,I518*25,I511*9,I515*8,I517*8; recipes slot: I563*2,I564*2,I565*2,I550,I551,I552; books slot: I2B1*30,I2B2*30,I2B3*20,I2U1*20; materials 60+: I541x4,I542x4,I01Yx4; unique 22.4: I520*10,I521*10,I522*8",
}
for id, expected in pairs(BOSS_TABLE) do
	check(describeBoss(bossRow(id)) == expected, id .. " groups: " .. describeBoss(bossRow(id)))
end

-- Kinds per kill at 3 participants (distinct rawcodes, chain trophies left out): exact minimum, maximum and mean.
local function present(e)
	if e.countRange == nil then
		return 1
	end
	local low, high = e.countRange[1], e.countRange[2]
	return (high - math.max(low, 1) + 1) / (high - low + 1)
end
local function kinds(r, players)
	local low, high, mean, seen = 0, 0, 0, {}
	for _, g in ipairs(r.groups) do
		local open = {}
		for _, e in ipairs(g.entries) do
			if e.when == nil then
				check(not seen[e.code], r.boss .. ": " .. e.code .. " sits in two groups")
				seen[e.code] = true
				open[#open + 1] = e
			end
		end
		if g.kind == "always" then
			for _, e in ipairs(open) do
				local p = present(e)
				low, high, mean = low + (p == 1 and 1 or 0), high + 1, mean + p
			end
		elseif g.kind == "slot" then
			local n = math.min(Drops.slotSize(players), #open)
			low, high, mean = low + n, high + n, mean + n
		elseif #open > 0 then
			high, mean = high + 1, mean + g.chance / 100
		end
	end
	return low, high, mean
end
for _, id in ipairs(BOSS_IDS) do
	local r = bossRow(id)
	local low, high, mean = kinds(r, 3)
	check(low >= 5 and mean >= 5 and mean <= 8, id .. ": " .. low .. "-" .. high .. " kinds per kill at 3 participants, mean " .. mean)
	local slots = {}
	for _, g in ipairs(r.groups) do
		if g.kind == "slot" then
			slots[#slots + 1] = g.name
		end
	end
	check(table.concat(slots, ",") == "gear,recipes,books", id .. ": a gear, a recipe and a book slot")
	check(#groupOf(r, "gear").entries >= 5, id .. ": at least 5 gear entries")
	local low5 = kinds(r, 5)
	check(low5 == low + 3, id .. ": the three slots give 2 items each at 5 participants")
end
do
	local unique = groupOf(bossRow("cospar"), "unique")
	check(unique and unique.kind == "chance" and unique.chance == 9.6 and not unique.scaled and #unique.entries == 1
		and unique.entries[1].code == "I597" and unique.entries[1].count == 1, "Cospar's Gilded Sabre is an unscaled 9.6 % unique group")
	local low, high, mean = kinds(bossRow("cospar"), 3)
	check(low == 5 and high == 8 and math.abs(mean - 6.446) < 1e-9, "Cospar kinds per kill at 3 participants: " .. low .. "-" .. high .. ", mean " .. mean)
end
for _, id in ipairs(BOSS_IDS) do
	local unique = groupOf(bossRow(id), "unique")
	check(unique ~= nil and unique.kind == "chance" and not unique.scaled and #unique.entries >= 1, id .. " has an unscaled unique group")
end
local UNIQUE_KINDS = {vulfern = 5.596, bernaoz = 5.696, taro = 6.696, amatista = 5.896, noaru = 5.846}
for id, want in pairs(UNIQUE_KINDS) do
	local unique = groupOf(bossRow(id), "unique")
	check(unique.chance == 9.6 and #unique.entries == 1, id .. ": one unique at 9.6 %")
	local low, high, mean = kinds(bossRow(id), 3)
	check(math.abs(mean - want) < 1e-9, id .. " mean kinds per kill at 3 participants: " .. mean)
end
local STONES = {vulfern = "I020", bernaoz = "I020", taro = "I020", amatista = "I020", noaru = "I020",
	cospar = "I5E2", askara = "I5E2", cronk = "I5E2", balar = "I5E3", grif = "I5E3"}
for id, stone in pairs(STONES) do
	for _, other in ipairs({"I020", "I5E2", "I5E3"}) do
		check((allCodes(bossRow(id)):find(other, 1, true) ~= nil) == (other == stone), id .. " drops only the " .. stone .. " stone")
	end
end
for _, id in ipairs({"amatista", "noaru", "cospar", "askara", "cronk", "balar", "grif"}) do
	local always = groupOf(bossRow(id), "always")
	local entry = always.entries[#always.entries]
	local fixed = id == "amatista" and 4 or id == "noaru" and 3 or nil
	local count = fixed ~= nil and entry.count == fixed and entry.countRange == nil
		or fixed == nil and entry.count == nil and entry.countRange[1] == 0 and entry.countRange[2] == 3
	check(always.scaled and entry.code == STONES[id] and count,
		id .. ": the stone is the last scaled always entry, " .. (fixed or "0-3") .. " for 3 participants")
end
check(allCodes(bossRow("taro")):find("I019", 1, true), "Taro drops the gate key")
check(allCodes(bossRow("vulfern")):find("I001", 1, true), "Vulfern drops the Berserk book")
for _, step in ipairs(Chain.STEPS) do
	local trophies = groupOf(bossRow(step.boss), "trophies")
	local last = trophies and trophies.entries[#trophies.entries]
	check(trophies and trophies.kind == "always" and not trophies.scaled and last.code == step.trophy and last.when ~= nil and last.count == 1,
		step.boss .. ": the chain trophy " .. step.trophy .. " is a gated entry of an unscaled always group")
end

local function expectError(fn, pattern, label)
	local ok, err = pcall(fn)
	check(not ok, label .. ": no error")
	check(tostring(err):find(pattern, 1, true), label .. ": unexpected error " .. tostring(err))
end
local function zones(groups, extra)
	local r = {unit = "n001", groups = groups}
	for k, v in pairs(extra or {}) do r[k] = v end
	return {{zone = "Z", creeps = {r}}}
end
local function group(items, extra)
	local g = {name = "g", chance = 5, items = items}
	for k, v in pairs(extra or {}) do g[k] = v end
	return {g}
end
local function boss(groups)
	return {{boss = "b", groups = groups}}
end
local function always(items, extra)
	local g = {name = "always", always = true, items = items}
	for k, v in pairs(extra or {}) do g[k] = v end
	return g
end
local function slot(items, extra)
	local g = {name = "gear", slot = true, items = items}
	for k, v in pairs(extra or {}) do g[k] = v end
	return g
end
expectError(function() Drops.compile(zones({}), {}) end, "no groups", "no groups")
expectError(function() Drops.compile(zones(group({})), {}) end, "Z n001 g: no items", "empty group")
expectError(function() Drops.compile(zones(group({"I01"})), {}) end, "I01 is not an item rawcode", "short item code")
expectError(function() Drops.compile(zones(group({5})), {}) end, "5 is not an item rawcode", "a number as an item")
expectError(function() Drops.compile(zones(group({"I01F"}, {chance = 0})), {}) end, "chance must be above 0", "zero group chance")
expectError(function() Drops.compile(zones(group({"I01F"}, {chance = 101})), {}) end, "chance must be above 0", "group chance above 100")
expectError(function() Drops.compile(zones(group({"I01F"}, {chance = false})), {}) end, "chance must be above 0", "missing group chance")
expectError(function() Drops.compile(zones(group({{"I01F", 0}})), {}) end, "weight must be above 0", "zero weight")
expectError(function() Drops.compile(zones(group({{"I01F", -1}})), {}) end, "weight must be above 0", "negative weight")
expectError(function() Drops.compile(zones(group({{"I01F"}})), {}) end, "weight must be above 0", "table item without a weight")
expectError(function() Drops.compile(zones(group({{"I01F", 1, chance = 3}})), {}) end, "unknown field chance", "chance on a group item")
expectError(function() Drops.compile(zones(group({{"I01F", 1, when = true}})), {}) end, "when must be a function", "bad when")
expectError(function() Drops.compile(zones(group({{make = "x", 1}})), {}) end, "a make entry is {make = name, weight = n}", "make with positional weight")
expectError(function() Drops.compile(zones(group({"I01F"}, {pick = "one"})), {}) end, "unknown field pick", "unknown group field")
expectError(function() Drops.compile(zones({{chance = 5, items = {"I01F"}}}), {}) end, "missing or duplicate group name", "group without a name")
expectError(function()
	Drops.compile(zones({{name = "a", chance = 5, items = {"I01F"}}, {name = "a", chance = 1, items = {"I01H"}}}), {})
end, "duplicate group name a", "duplicate group name")
expectError(function() Drops.compile({{zone = "Z", creeps = {{unit = "n001", items = {{"I01F", 5}}}}}}, {}) end, "unknown field items", "old creep row shape")
expectError(function() Drops.compile(zones(group({"I01F"}), {pick = "one"}), {}) end, "unknown field pick", "pick on a creep row")
expectError(function() Drops.compile({{zone = "Z", creeps = {{unit = "n1", groups = group({"I01F"})}}}}, {}) end, "unit is not a rawcode", "bad unit")
expectError(function()
	Drops.compile({{zone = "A", creeps = {{unit = "n001", groups = group({"I01F"})}}}, {zone = "B", creeps = {{unit = "n001", groups = group({"I01F"})}}}}, {})
end, "unit listed twice", "unit in two zones")
expectError(function() Drops.compile({{zone = "A"}, {zone = "A"}}, {}) end, "duplicate name A", "duplicate zone")
expectError(function() Drops.compile({}, boss({})) end, "no groups", "boss without groups")
expectError(function() Drops.compile({}, {{boss = "b", items = {{"I01F", 5}}}}) end, "unknown field items", "old boss row shape")
expectError(function() Drops.compile({}, {{boss = "b", pick = "each", groups = {always({"I01F"})}}}) end, "unknown field pick", "pick on a boss row")
expectError(function() Drops.compile({}, {{boss = "b", groups = {always({"I01F"})}}, {boss = "b", groups = {always({"I01F"})}}}) end,
	"missing or duplicate boss id", "duplicate boss")
expectError(function() Drops.compile({}, boss({always({})})) end, "b always: no items", "empty boss group")
expectError(function() Drops.compile({}, boss({{name = "g", items = {"I01F"}}})) end, "exactly one of always = true, slot = true or chance = n", "group without a kind")
expectError(function() Drops.compile({}, boss({always({"I01F"}, {chance = 5})})) end, "exactly one of", "always with a chance")
expectError(function() Drops.compile({}, boss({slot({"I01F", "I01H"}, {always = true})})) end, "exactly one of", "always and slot")
expectError(function() Drops.compile({}, boss({always({"I01F"}, {always = 1})})) end, "exactly one of", "always must be true")
expectError(function() Drops.compile(zones(group({"I01F"}, {always = true, chance = nil})), {}) end, "unknown field always", "always on a creep group")
expectError(function() Drops.compile(zones({{name = "g", slot = true, items = {"I01F", "I01H"}}}), {}) end, "unknown field slot", "slot on a creep group")
expectError(function() Drops.compile(zones(group({{"I01F", 1, count = 2}})), {}) end, "unknown field count", "count on a creep item")
expectError(function() Drops.compile(zones(group({"I01F"}, {scaled = true})), {}) end, "unknown field scaled", "scaled on a creep group")
expectError(function() Drops.compile({}, boss({always({{"I01F", 5}})})) end, "unknown field 2", "a weight in always")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = 0}})})) end, "count must be a positive integer", "zero count")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = 1.5}})})) end, "count must be a positive integer", "fractional count")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {3, 3}}})})) end, "a count range is {low, high} with integers 0 <= low < high", "an empty range")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {3, 1}}})})) end, "a count range is", "a reversed range")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {-1, 2}}})})) end, "a count range is", "a negative low")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {0, 2.5}}})})) end, "a count range is", "a fractional high")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {0}}})})) end, "a count range is", "a range without high")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {0, 3, 5}}})})) end, "unknown field 3", "a range with a third value")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = {0, 3}}})})) end, "no always or slot group with an ungated item",
	"a boss whose only always entry may roll 0")
expectError(function() Drops.compile({}, boss({{name = "m", chance = 50, items = {{"I01F", 1, count = -1}}}})) end, "count must be a positive integer", "negative count")
expectError(function() Drops.compile({}, boss({slot({"I01F"})})) end, "a slot needs at least 2 items", "one-item slot")
expectError(function() Drops.compile({}, boss({slot({"I01F", {"I01F", 3}})})) end, "I01F twice in a slot", "a rawcode twice in a slot")
expectError(function() Drops.compile({}, boss({slot({{"I01F", 0}, "I01H"})})) end, "weight must be above 0", "zero slot weight")
expectError(function() Drops.compile({}, boss({slot({"I01F", "I01H"}, {scaled = true})})) end, "scaled = true is for always and chance groups", "scaled slot")
expectError(function() Drops.compile({}, boss({always({"I01F"}, {scaled = 1})})) end, "scaled = true is for always and chance groups", "scaled must be true")
expectError(function() Drops.compile({}, boss({{name = "m", chance = 0, items = {"I01F"}}})) end, "chance must be above 0", "zero boss group chance")
expectError(function() Drops.compile({}, boss({always({{"I01F", count = 2, chanse = 3}})})) end, "unknown field chanse", "typo field")
expectError(function() Drops.compile({}, boss({always({"I01F"}, {fixed = true})})) end, "unknown field fixed", "unknown boss group field")
expectError(function() Drops.compile({}, boss({{name = "m", chance = 100, items = {"I01F"}}})) end, "no always or slot group with an ungated item", "a boss of chance groups only")
expectError(function() Drops.compile({}, boss({always({{"I01F", when = function() return true end}})})) end, "no always or slot group with an ungated item",
	"a boss whose only always entry is gated")

local function seq(values)
	local i = 0
	return function()
		i = i + 1
		return values[i] or 101
	end
end
local rolls = 0
local weighted = Drops.compileGroups({{name = "w", chance = 10, items = {"I001", {"I002", 3}}}}, "t")
check(codes(Drops.rollGroups(weighted, seq({10, 0}))) == "I001", "a group hit at its chance drops one item")
check(codes(Drops.rollGroups(weighted, seq({10, 25}))) == "I001", "pick roll 25 of weights 1:3 is the first item")
check(codes(Drops.rollGroups(weighted, seq({10, 25.01}))) == "I002", "pick roll above 25 is the second item")
check(codes(Drops.rollGroups(weighted, seq({10, 100}))) == "I002", "pick roll 100 is the last item")
rolls = 0
check(codes(Drops.rollGroups(weighted, function() rolls = rolls + 1 return 10.01 end)) == "" and rolls == 1, "a group miss takes no pick roll")
local two = Drops.compileGroups({{name = "a", chance = 5, items = {"I001", "I002"}}, {name = "b", chance = 10, items = {"I003", "I004"}}}, "t")
check(codes(Drops.rollGroups(two, seq({0, 100, 0, 0}))) == "I002,I003", "two groups both drop on one kill, one item each")
check(codes(Drops.rollGroups(two, seq({101, 0, 75}))) == "I004", "a missed group leaves the next one rolling")
local gate = true
local gatedGroups = Drops.compileGroups({
	{name = "a", chance = 100, items = {{"I001", 1, when = function() return gate end}, {"I002", 1}}},
	{name = "b", chance = 100, items = {{"I003", 1, when = function() return gate end}}},
}, "t")
check(codes(Drops.rollGroups(gatedGroups, seq({0, 0, 0, 0}))) == "I001,I003", "open gated items are picked")
gate = false
rolls = 0
check(codes(Drops.rollGroups(gatedGroups, function() rolls = rolls + 1 return 0 end)) == "I002" and rolls == 2,
	"a gated-off item is left out of the pick, a group with nothing open does not roll")

math.randomseed(7)
local counts, trials = {}, 200000
local recipes, any = 0, 0
for _ = 1, trials do
	local hits = Drops.rollGroups(row("n006").groups, function() return math.random() * 100 end)
	for _, hit in ipairs(hits) do
		counts[hit.code] = (counts[hit.code] or 0) + 1
	end
	any = any + (#hits > 0 and 1 or 0)
end
local function near(code, expected)
	check(math.abs((counts[code] or 0) / trials - expected) < 0.002, code .. " rate " .. (counts[code] or 0) / trials .. ", expected " .. expected)
end
for _, code in ipairs({"I02R", "I025", "I02W", "I022"}) do
	near(code, 0.00625)
	recipes = recipes + counts[code]
end
check(math.abs(recipes / trials - 0.025) < 0.003, "a Sowuh drops a recipe in 2.5 % of kills: " .. recipes / trials)
local miss = 1
for _, g in ipairs(row("n006").groups) do
	miss = miss * (1 - g.chance / 100)
end
check(math.abs(any / trials - (1 - miss)) < 0.003, "a Sowuh drops anything in " .. (1 - miss) * 100 .. " % of kills: " .. any / trials)
math.randomseed(11)
counts = {}
for _ = 1, trials do
	for _, hit in ipairs(Drops.rollGroups(row("n5C4").groups, function() return math.random() * 100 end)) do
		counts[hit.code] = (counts[hit.code] or 0) + 1
	end
end
near("I540", 0.12 * 12 / 22)
near("I541", 0.12 * 10 / 22)

local function hitCodes(hits)
	local out = {}
	for i = 1, #hits do
		local code = hits[i].entry.code
		out[i] = hits[i].count > 1 and (code .. "x" .. hits[i].count) or code
	end
	return table.concat(out, ",")
end
local function counter()
	local n = 0
	return function() n = n + 1 return 0 end, function() return n end
end

for players, size in pairs({[1] = 1, [2] = 1, [3] = 1, [4] = 2, [5] = 2, [6] = 2, [7] = 2}) do
	check(Drops.slotSize(players) == size, "slot size at " .. players .. " players is " .. size)
end
local SCALE = {[1] = {1, 1, 2, 2}, [2] = {1, 2, 3, 5}, [3] = {1, 3, 5, 7}, [4] = {1, 4, 7, 9}, [5] = {2, 5, 8, 12}, [6] = {2, 6, 10, 14}}
for count, want in pairs(SCALE) do
	for i, players in ipairs({1, 3, 5, 7}) do
		check(Drops.scale(count, players) == want[i], "count " .. count .. " at " .. players .. " players is " .. want[i] .. ", got " .. Drops.scale(count, players))
		check(Drops.scale(count, players) == math.max(1, math.floor(count * players / 3 + 0.5)), "scale formula")
	end
end

local gate = true
local G = Drops.compileGroups({
	{name = "always", always = true, scaled = true, items = {{"I029", count = 2}, "I01F"}},
	{name = "gear", slot = true, items = {{"I001", 50}, {"I002", 30}, {"I003", 20}}},
	{name = "materials", chance = 60, scaled = true, items = {{"I01H", 1, count = 2}, "I020"}},
	{name = "unique", chance = 10, items = {"I03W"}},
	{name = "trophies", always = true, items = {{"I02L", when = function() return gate end}}},
}, "t", true)
local zero, used = counter()
check(hitCodes(Drops.rollBoss(G, 3, zero)) == "I029x2,I01F,I001,I01Hx2,I03W,I02L" and used() == 5,
	"random 0 at 3 players: every always entry, the first slot entry, every chance group hits its first entry; one roll per pick and per chance group")
check(hitCodes(Drops.rollBoss(G, 5, function() return 0 end)) == "I029x3,I01Fx2,I001,I002,I01Hx3,I03W,I02L",
	"5 players: scaled counts, 2 slot items, the unscaled unique and trophy stay at 1")
check(hitCodes(Drops.rollBoss(G, 1, function() return 0 end)) == "I029,I01F,I001,I01H,I03W,I02L", "1 player: every scaled count is at least 1")
check(hitCodes(Drops.rollBoss(G, 7, function() return 0 end)) == "I029x5,I01Fx2,I001,I002,I01Hx5,I03W,I02L", "7 players")
check(hitCodes(Drops.rollBoss(G, 3, function() return 100 end)) == "I029x2,I01F,I003,I02L", "random 100: the last slot entry, every chance group below 100 misses")
check(hitCodes(Drops.rollBoss(G, 4, function() return 100 end)) == "I029x3,I01F,I003,I002,I02L", "random 100 at 4 players: the last two slot entries, last first")
check(hitCodes(Drops.rollBoss(G, 3, seq({50, 60, 100}))) == "I029x2,I01F,I001,I020,I02L", "a slot roll at the top of the first band and a chance roll equal to the chance: ")
check(hitCodes(Drops.rollBoss(G, 3, seq({50.01, 60.01}))) == "I029x2,I01F,I002,I02L", "a slot roll above the first band is the second entry; a chance roll above the chance misses")
gate = false
check(hitCodes(Drops.rollBoss(G, 3, function() return 0 end)) == "I029x2,I01F,I001,I01Hx2,I03W", "a closed trophy does not drop")
gate = true

local R = Drops.compileGroups({
	{name = "always", always = true, scaled = true, items = {"I029", {"I5E2", count = {0, 3}}}},
	{name = "fixed", always = true, items = {{"I5E3", count = {1, 2}}}},
}, "t", true)
check(R[1].entries[2].count == nil and R[1].entries[2].countRange[1] == 0 and R[1].entries[2].countRange[2] == 3, "a count range compiles to countRange")
local asked = {}
local function ints(values)
	local i = 0
	return function(low, high)
		asked[#asked + 1] = low .. "-" .. high
		i = i + 1
		return values[i]
	end
end
local WANT = {[0] = "I029,I5E3", [1] = "I029,I5E2,I5E3", [2] = "I029,I5E2x2,I5E3", [3] = "I029,I5E2x3,I5E3"}
for n = 0, 3 do
	asked = {}
	check(hitCodes(Drops.rollBoss(R, 3, function() return 0 end, ints({n, 1}))) == WANT[n] and table.concat(asked, ",") == "0-3,1-2",
		"a rolled " .. n .. " at 3 players: " .. WANT[n] .. "; one randomInt(low, high) per ranged entry, in order")
end
check(hitCodes(Drops.rollBoss(R, 5, function() return 0 end, ints({3, 2}))) == "I029x2,I5E2x5,I5E3x2", "a rolled count scales like a fixed one; an unscaled group does not")
check(hitCodes(Drops.rollBoss(R, 1, function() return 0 end, ints({2, 1}))) == "I029,I5E2,I5E3", "1 player: a rolled 2 scales to 1")
check(hitCodes(Drops.rollBoss(R, 7, function() return 0 end, ints({0, 1}))) == "I029x2,I5E3", "a rolled 0 stays 0 at any player count")
local seen, rolls = {}, 40000
math.randomseed(11)
for _ = 1, rolls do
	local n = 0
	for _, hit in ipairs(Drops.rollBoss(R, 3, function() return 0 end, function(low, high) return math.random(low, high) end)) do
		if hit.entry.code == "I5E2" then
			n = hit.count
		end
	end
	check(n >= 0 and n <= 3, "a stone count out of 0..3: " .. n)
	seen[n] = (seen[n] or 0) + 1
end
for n = 0, 3 do
	check(math.abs((seen[n] or 0) / rolls - 0.25) < 0.01, "count " .. n .. " in " .. (seen[n] or 0) / rolls .. " of kills, expected 0.25")
end
local nativeInt, intArgs = GetRandomInt, nil
function GetRandomInt(low, high) intArgs = low .. "-" .. high return 2 end
check(Drops.randomInt(0, 3) == 2 and intArgs == "0-3", "Drops.randomInt is the synced GetRandomInt")
asked = {}
check(hitCodes(Drops.rollBoss(R, 3, function() return 0 end)) == "I029,I5E2x2,I5E3x2", "rollBoss defaults to Drops.randomInt")
GetRandomInt = nativeInt

for _ = 1, 5000 do
	for players = 1, 7 do
		local hits = Drops.rollBoss(G, players, function() return math.random() * 100 end)
		local slotCodes, seen = 0, {}
		for _, hit in ipairs(hits) do
			if hit.entry.code == "I001" or hit.entry.code == "I002" or hit.entry.code == "I003" then
				slotCodes = slotCodes + 1
				check(not seen[hit.entry.code], "a slot never gives one item twice")
				seen[hit.entry.code] = true
			end
		end
		check(slotCodes == Drops.slotSize(players), players .. " players: slot gave " .. slotCodes)
		check(#hits >= 4, "a kill is never empty")
	end
end

local open = true
local small = Drops.compileGroups({
	{name = "a", slot = true, items = {{"I001", 1, when = function() return open end}, "I002"}},
	{name = "b", slot = true, items = {{"I003", 1, when = function() return open end}, {"I004", 1, when = function() return open end}}},
}, "t", true)
zero, used = counter()
check(hitCodes(Drops.rollBoss(small, 4, zero)) == "I001,I002,I003,I004" and used() == 4, "open gated entries are drawn")
open = false
zero, used = counter()
check(hitCodes(Drops.rollBoss(small, 4, zero)) == "I002" and used() == 1, "a slot draws at most its open entries; a slot with none open drops nothing and takes no roll")

math.randomseed(5)
local W = Drops.compileGroups({{name = "gear", slot = true, items = {{"I001", 15}, {"I002", 15}, {"I003", 20}, {"I004", 50}}}}, "t", true)
local weights, total = {I001 = 15, I002 = 15, I003 = 20, I004 = 50}, 100
for _, players in ipairs({3, 4}) do
	local drawn = {}
	for _ = 1, trials do
		for _, hit in ipairs(Drops.rollBoss(W, players, function() return math.random() * 100 end)) do
			drawn[hit.entry.code] = (drawn[hit.entry.code] or 0) + 1
		end
	end
	for code, w in pairs(weights) do
		local want = w / total
		if players == 4 then
			for other, v in pairs(weights) do
				if other ~= code then
					want = want + v / total * w / (total - v)
				end
			end
		end
		check(math.abs(drawn[code] / trials - want) < 0.005, players .. " players: " .. code .. " in " .. drawn[code] / trials .. " of kills, expected " .. want)
	end
end

local badCreep = {zone = "Z", unit = "nbad", groups = Drops.compileGroups({{name = "a", chance = 5, items = {"I001"}}, {name = "b", chance = 5, items = {"Ibad", {make = "missing", weight = 1}}}}, "t")}
local goodCreep = {zone = "Z", unit = "ngod", groups = Drops.compileGroups({{name = "a", chance = 5, items = {"I001"}}}, "t")}
local badBoss = {boss = "ghost", groups = Drops.compileGroups({always({"I001"}), slot({"I002", "Ibad"})}, "t", true)}
local problems, broken = Drops.verify({badCreep, goodCreep}, {badBoss},
	{item = function(c) return c ~= "Ibad" end, unit = function(c) return c ~= "nbad" end, boss = function(id) return id ~= "ghost" end})
local text = table.concat(problems, "; ")
check(#problems == 5 and text:find("boss ghost: Ibad is not an item type", 1, true), "5 problems, boss groups walked: " .. text)
check(broken[badCreep] and broken[badBoss] and not broken[goodCreep], "only the rows with a problem are broken")
check(text:find("Ibad is not an item type", 1, true) and text:find("nbad: not a unit type", 1, true)
	and text:find("no maker missing", 1, true) and text:find("no Boss.define with this id", 1, true), text)

local created, effects, shown = {}, 0, {}
local CHARGED = {I01F = true, I01H = true, I020 = true, I5E2 = true, I5E3 = true, I01J = true, I01K = true, I01I = true, I596 = true, I540 = true, I543 = true, I03I = true, I541 = true}
function CreateItem(id, x, y)
	local it = {code = id, x = x, y = y, charges = (CHARGED[id] or id == "I029") and 1 or 0}
	created[#created + 1] = it
	return it
end
function GetItemCharges(it) return it.charges end
function SetItemCharges(it, n) it.charges = n end
function GetItemTypeId(it) return it.code end
function IsItemPowerup(it) return it.code == "I029" end
function s__ItemStack__staticgetindex(id) return (id == "I020" or id == "I5E2" or id == "I5E3") and 5 or 25 end
function RemoveItem(it) it.removed = true end
function GetItemName(it) return "name:" .. it.code end
function CreateUnit(owner, id, x, y, f) return {typeId = id} end
function RemoveUnit(u) end
function Player(i) return i end
PLAYER_NEUTRAL_PASSIVE = 15
bj_UNIT_FACING = 270
gg_rct________________110 = {}
function GetRectCenterX() return 0 end
function GetRectCenterY() return 0 end
function AddSpecialEffect() effects = effects + 1 return {} end
function DestroyEffect() end
function GetPlayersAll() return "all" end
function DisplayTimedTextToForce(f, d, msg) shown[#shown + 1] = msg end
function IsUnitHidden(u) return u.hidden == true end
function GetUnitX(u) return u.x end
function GetUnitY(u) return u.y end
function GetUnitTypeId(u) return u.typeId end
function GetUnitName(u) return u.typeId end
function GetRandomReal(lo, hi) return 0 end
local intRoll = "high"
function GetRandomInt(lo, hi) return intRoll == "high" and hi or lo end
EVENT_PLAYER_UNIT_DEATH = "death"
local onDeath
Events = {onUnit = function(event, fn) check(event == "death", "death handler") onDeath = fn end}
local bosses = {}
for _, id in ipairs(BOSS_IDS) do
	bosses[id] = {id = id, name = "Boss " .. id, unit = {typeId = "boss", x = 1, y = 2}}
end
local inGame = 1
Boss = {get = function(id) return bosses[id] end}
BossMeter = {participants = function(id, gen) return inGame end}

local made = {}
Drops.maker("example", function(x, y, source)
	made[#made + 1] = {x = x, y = y, source = source}
	return CreateItem("I0AF", x, y)
end)
expectError(function() Drops.maker("example", function() end) end, "registered twice", "duplicate maker")

Drops.init()

created = {}
onDeath({typeId = "n003", x = 10, y = 20})
check(#created == #row("n003").groups and created[1].code == "I02T" and created[2].code == "I02O" and created[3].code == "I01F"
	and created[1].x == 10 and created[1].y == 20 and effects == 1,
	"a Wild Owl drops the first item of each group at the death point, with one effect")
created = {}
onDeath({typeId = "n003", x = 10, y = 20, hidden = true})
check(#created == 0, "a hidden unit drops nothing")
onDeath({typeId = "hfoo", x = 0, y = 0})
check(#created == 0, "a unit without a row drops nothing")

inGame = 3
shown = {}
onDeath(bosses.vulfern.unit)
check(codes(created) == "I029,I029,I01F,I02A,I01B,I001,I01H,I598,I02L", "Vulfern at random 0 and 3 players: " .. codes(created))
check(created[3].charges == 3 and created[7].charges == 2, "Animal Skin x3 and Torn Cloth x2 are one stack each")
check(shown[2] == "|cffffcc00Congratulations! You killed: Boss vulfern |cffffcc00!|r", "boss announcement: " .. tostring(shown[2]))
check(table.concat(shown, "|", 5, #shown - 1) == "name:I029 x2|name:I01F x3|name:I02A|name:I01B|name:I001|name:I01H x2|name:I598|name:I02L"
	and #shown == 5 + 8 and shown[#shown] == "|cffffcc00--------------------------------------------|r",
	"one announce line per hit, a count above 1 shown: " .. table.concat(shown, "|", 5, #shown - 1))
udg_Quest_Part[3] = 1
created = {}
onDeath(bosses.vulfern.unit)
check(codes(created) == "I029,I029,I01F,I02A,I01B,I001,I01H,I598", "the trophy drops only while its quest is not started")
udg_Quest_Part[3], udg_Quest_Part[4] = 0, 1
created = {}
onDeath(bosses.vulfern.unit)
check(codes(created) == "I029,I029,I01F,I02A,I01B,I001,I01H,I598", "no trophy once the quest it opens is taken")
udg_Quest_Part[4] = 0
inGame = 1
created = {}
onDeath(bosses.vulfern.unit)
check(codes(created) == "I029,I01F,I02A,I01B,I001,I01H,I598,I02L" and created[2].charges == 1, "1 player: every count is 1: " .. codes(created))
inGame = 5
created = {}
onDeath(bosses.vulfern.unit)
check(codes(created) == "I029,I029,I029,I01F,I02A,I00K,I01B,I01Z,I001,I002,I01H,I598,I02L" and created[4].charges == 5 and created[11].charges == 3,
	"5 players: two items per slot, counts scaled: " .. codes(created))
inGame = 0
created = {}
onDeath(bosses.vulfern.unit)
check(codes(created) == "I029,I01F,I02A,I01B,I001,I01H,I598,I02L", "a count of 0 players rolls for 1")
inGame = 3
created = {}
onDeath({typeId = "boss", x = 1, y = 2})
check(#created == 0, "another unit of a boss type drops nothing")

local probe = Drops.compileGroups({{name = "m", chance = 100, items = {{make = "example", weight = 1}}}, {name = "c", chance = 100, items = {"I001"}}}, "t")
local items = Drops.spawn(Drops.rollGroups(probe, Drops.random), 5, 6, "killer")
check(#items == 2 and items[1].code == "I0AF" and made[1].x == 5 and made[1].source == "killer", "a make entry drops the item its maker creates")

local stock = Drops.compileGroups({always({"I029", "I020", "I01F", {make = "example"}}, {scaled = true})}, "t", true)
local e = stock[1].entries
created = {}
local spawned, lines = Drops.spawn({{entry = e[1], count = 3}, {entry = e[2], count = 7}, {entry = e[3], count = 4}, {entry = e[4], count = 2}, e[3]}, 0, 0, nil)
check(#spawned == 3 + 2 + 1 + 2 + 1, "coins and maker items one by one, stacks split at the stack limit: " .. #spawned)
check(created[1].code == "I029" and created[3].code == "I029" and created[1].charges == 1 and created[3].charges == 1, "three separate coins, each as created (the game gives a Gold Coin a charge)")
check(created[4].code == "I020" and created[4].charges == 5 and created[5].code == "I020" and created[5].charges == 2, "7 Reinforcement Stones: a stack of 5 and one of 2")
check(created[6].code == "I01F" and created[6].charges == 4, "4 Animal Skins in one stack")
check(created[9].code == "I01F" and created[9].charges == 1, "a bare entry is one item")
check(#lines == 5 and lines[1].item == created[1] and lines[1].count == 3 and lines[2].count == 7 and lines[3].count == 4
	and lines[4].count == 2 and lines[5].count == 1, "one line per hit with its count")

created = {}
onDeath(bosses.grif.unit)
check(codes(created) == "I029,I029,I029,I029,I029,I029,I543,I540,I5E3,I512,I563,I2B1,I541,I520" and created[7].charges == 2 and created[8].charges == 6
	and created[9].charges == 3 and created[13].charges == 4, "Grif at random 0 and 3 players: " .. codes(created))
inGame = 7
created = {}
onDeath(bosses.balar.unit)
local stoneStacks = {}
for _, it in ipairs(created) do
	if it.code == "I5E3" then
		stoneStacks[#stoneStacks + 1] = it.charges
	end
end
check(table.concat(stoneStacks, ",") == "5,2", "Balar at 7 participants: 7 Superior Enhancement Stones in a stack of 5 and one of 2")
inGame = 3
local nativeRandom = Drops.random
Drops.random = function() return 100 end
created, shown = {}, {}
onDeath(bosses.cospar.unit)
Drops.random = nativeRandom
check(codes(created) == "I029,I029,I029,I029,I596,I5E2,I58D,I595,I038,I581",
	"Cospar at random 100: the always group, the last entry of each slot, no chance group, the trophy: " .. codes(created))
check(table.concat(shown, "|", 5, #shown - 1) == "name:I029 x4|name:I596|name:I5E2 x3|name:I58D|name:I595|name:I038|name:I581", "Cospar announce")
intRoll = "low"
Drops.random = function() return 100 end
created, shown = {}, {}
onDeath(bosses.cospar.unit)
Drops.random = nativeRandom
intRoll = "high"
check(codes(created) == "I029,I029,I029,I029,I596,I58D,I595,I038,I581" and #shown == 5 + 6,
	"Cospar with a rolled 0: no stone and no announce line for it: " .. codes(created))
created = {}
onDeath({typeId = "n5C7", x = 0, y = 0})
check(codes(created) == "I563,I540,I500,I510,I01J,I56A", "an Abomination drops one item of each of its six groups")

-- A zone whose objects are missing (another lane's creeps, a boss not defined yet) must not cost the other zones their loot.
bosses.grif = nil
local missingUnits = {n5C1 = true}
function CreateUnit(owner, id, x, y, f)
	if missingUnits[id] then return nil end
	return {typeId = id}
end
local okInit, initErr = pcall(Drops.init)
check(not okInit and tostring(initErr):find("rows skipped", 1, true) and tostring(initErr):find("grif", 1, true)
	and tostring(initErr):find("n5C1: not a unit type", 1, true), "init reports the skipped rows: " .. tostring(initErr))
check(not bossRow("grif").live and not row("n5C1").live and row("n5C4").live and bossRow("balar").live, "only broken rows are off")
created = {}
onDeath({typeId = "n003", x = 1, y = 1})
check(#created == #row("n003").groups, "other zones still drop after a skipped row")
created = {}
onDeath({typeId = "n5C1", x = 1, y = 1})
check(#created == 0, "a skipped creep row drops nothing")

print("DROPS_OK")

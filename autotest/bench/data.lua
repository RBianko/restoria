BenchData = {}

BenchData.ROLES = {
	knight = {id = "knight", base = "H001", profession = "H00A", items = "tank"},
	berserk = {id = "berserk", base = "H004", profession = "H00B", items = "melee"},
	warlock = {id = "warlock", base = "H001", profession = "H00J", items = "caster"},
	mage = {id = "mage", base = "H002", profession = "H00H", items = "caster"},
	enchantress = {id = "enchantress", base = "H00K", profession = "H00E", items = "healer"},
	druid = {id = "druid", base = "H002", profession = "H00G", items = "healer"},
	archer = {id = "archer", base = "H00K", profession = "H00I", items = "ranged"},
}

BenchData.TTK_ROLES = {"knight", "berserk", "warlock", "mage", "archer"}
BenchData.TTD_ROLES = {"knight", "berserk", "warlock", "mage", "enchantress", "archer"}
BenchData.HEAL_ROLES = {"enchantress", "druid"}
-- Boss parties by player count, fought one after another; slots are tank, dps, healer.
BenchData.PARTIES = {
	[1] = {{"knight"}, {"berserk"}, {"mage"}},
	[3] = {{"knight", "berserk", "enchantress"}},
}

-- One zone per level with the strongest creep of that zone a hero of the level fights.
BenchData.ZONES = {
	{level = 6, zone = "Deep Forest", creep = "n009"},
	{level = 10, zone = "Deep Forest", creep = "n007"},
	{level = 17, zone = "Poisonous Lands", creep = "n00D"},
	{level = 23, zone = "Magic Grove", creep = "n003"},
	{level = 33, zone = "Bandit Camps", creep = "n00K"},
	{level = 37, zone = "Frozen Valley", creep = "ndmu"},
	{level = 42, zone = "Frozen Valley", creep = "n01A"},
}

-- Adds the damage dealers kill first, as players would; the tank of a party stays on the boss.
BenchData.FOCUS = {
	noaru = function(def)
		return def.fight and def.fight.bird
	end,
}

-- Skills the engine refuses to cast by order: their zero casts are logged, not failed.
BenchData.KNOWN_UNCASTABLE = {}

BenchData.BOSSES ={"vulfern", "bernaoz", "taro", "amatista", "noaru", "cospar", "askara", "cronk", "balar"}

-- Profession skill level assumed at hero level L (the balance model's schedule).
function BenchData.professionSkillLevel(level)
	if level < 10 then
		return 0
	elseif level < 20 then
		return 1
	elseif level < 25 then
		return 2
	elseif level < 28 then
		return 3
	elseif level < 30 then
		return 4
	end
	return 5
end

-- No items exist between level 25 and the Frozen Valley's 35 and 40.
function BenchData.itemTier(level)
	if level >= 40 then
		return 40
	elseif level >= 35 then
		return 35
	end
	return math.min(25, 5 * math.floor(level / 5))
end

-- Real map items by item tier (required level = item life); each list is a legal 6-slot set for the hero.
BenchData.LOADOUTS = {
	tank = {
		[5] = {"I00K", "I008", "I009", "I00G", "I00A", "I02A"},
		[10] = {"I00K", "I01L", "I009", "I02C", "I00L", "I02A"},
		[15] = {"I01E", "I02H", "I009", "I02I", "I00L", "I014"},
		[20] = {"I01E", "I02B", "I021", "I02I", "I00L", "I014"},
		[25] = {"I01E", "I02B", "I02Z", "I02I", "I033", "I014"},
		[35] = {"I039", "I02B", "I02Z", "I03A", "I03G", "I03E"},
		[40] = {"I039", "I03O", "I03N", "I03A", "I03P", "I03E"},
	},
	melee = {
		[5] = {"I00K", "I008", "I006", "I00G", "I00A", "I02A"},
		[10] = {"I00K", "I01L", "I02C", "I006", "I012", "I02A"},
		[15] = {"I01E", "I02H", "I02I", "I02C", "I012", "I014"},
		[20] = {"I027", "I028", "I026", "I02I", "I014", "I02P"},
		[25] = {"I027", "I028", "I026", "I030", "I014", "I02P"},
		[35] = {"I039", "I043", "I03G", "I026", "I03E", "I014"},
		[40] = {"I039", "I043", "I03G", "I03H", "I03E", "I014"},
	},
	caster = {
		[5] = {"I015", "I008", "I00H", "I02U", "I00F", "I02A"},
		[10] = {"I00B", "I000", "I00H", "I01O", "I02A", "I02U"},
		[15] = {"I02N", "I00B", "I000", "I02G", "I01O", "I02A"},
		[20] = {"I02M", "I02N", "I02O", "I000", "I02G", "I01O"},
		[25] = {"I02M", "I02N", "I02O", "I031", "I000", "I032"},
		[35] = {"I03B", "I000", "I03F", "I02M", "I03W", "I03E"},
		[40] = {"I03Q", "I03R", "I03S", "I03F", "I000", "I03W"},
	},
	healer = {
		[5] = {"I015", "I008", "I00H", "I02U", "I00F", "I02A"},
		[10] = {"I00B", "I000", "I00H", "I01O", "I02A", "I02U"},
		[15] = {"I00B", "I02G", "I000", "I01O", "I02N", "I02A"},
		[20] = {"I00B", "I02G", "I000", "I01O", "I02N", "I02O"},
		[25] = {"I00B", "I02G", "I000", "I01O", "I02N", "I032"},
		[35] = {"I03C", "I02G", "I00B", "I03F", "I03E", "I032"},
		[40] = {"I03C", "I02G", "I00B", "I03F", "I03E", "I03S"},
	},
	ranged = {
		[5] = {"I00K", "I008", "I00I", "I00G", "I00D", "I02A"},
		[10] = {"I00K", "I01L", "I00I", "I01P", "I012", "I02A"},
		[15] = {"I024", "I01L", "I00I", "I01P", "I012", "I02P"},
		[20] = {"I01Q", "I024", "I01R", "I01L", "I012", "I02P"},
		[25] = {"I01Q", "I024", "I01R", "I034", "I012", "I02P"},
		[35] = {"I01Q", "I024", "I01R", "I03D", "I03E", "I02P"},
		[40] = {"I03T", "I03U", "I03V", "I03D", "I03E", "I03X"},
	},
}

-- Walkable areas with no units, regions or trees (bench_map survey); pads are picked inside them at runtime after a pathing check.
BenchData.AREAS = {
	{minX = 4000, minY = -26000, maxX = 16000, maxY = -16000},
	{minX = 2000, minY = 12000, maxX = 16000, maxY = 18000},
}
BenchData.PAD_SPACING = 2000
BenchData.MAX_PADS = 32

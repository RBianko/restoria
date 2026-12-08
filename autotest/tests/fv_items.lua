do
	local P = Player(0)

	-- Expected gains per item; abilities lists the bonus abilities the item must put on the hero.
	FV_ITEMS = {
		{code = "I039", level = 35, armor = 5, str = 8, life = 150, abilities = {"A011"}, absent = {"A06I"}},
		{code = "I03A", level = 35, attack = 30, critChance = 0.08, absent = {"A05S", "A060"}},
		{code = "I03B", level = 35, int = 5, spellPower = 0.07, spellCritChance = 0.05, spellCritDamage = 0.20},
		{code = "I03C", level = 35, int = 5, healPower = 0.08, spellCritChance = 0.04, abilities = {"A077"}, absent = {"A069"}},
		{code = "I03D", level = 35, moveSpeed = 10, life = 100, dodge = 0.04},
		{code = "I03E", level = 35, str = 8, agi = 8, int = 8, life = 150, abilities = {"A05Q"}},
		{code = "I03F", level = 35, int = 12, life = 50, abilities = {"A069"}, absent = {"A3R2"}},
		{code = "I03G", level = 35, str = 10, life = 250, dodge = 0.05},
		{code = "I03H", level = 40, str = 10, critChance = 0.06, abilities = {"A06G"}, absent = {"A061"}},
		{code = "I03N", level = 40, armor = 6, life = 100, str = 5, parry = 0.06},
		{code = "I03O", level = 40, armor = 5, life = 200, parry = 0.06, abilities = {"A011"}, absent = {"A065"}},
		{code = "I03P", level = 40, str = 10, life = 300, abilities = {"A5I8"}, absent = {"A066"}},
		{code = "I03Q", level = 40, int = 15, life = 250, abilities = {"A077"}, absent = {"A069"}},
		{code = "I03R", level = 40, int = 5, spellPower = 0.08, castingSpeed = 0.35, absent = {"A069", "A05O"}},
		{code = "I03S", level = 40, int = 10, spellPower = 0.06, spellCritChance = 0.05, spellCritDamage = 0.20, absent = {"A069"}},
		{code = "I03T", level = 40, attack = 30, agi = 8, critChance = 0.06, absent = {"A06B"}},
		{code = "I03U", level = 40, attack = 25, critDamage = 0.15, abilities = {"A06E"}},
		{code = "I03V", level = 40, agi = 12, abilities = {"A5ID"}, absent = {"A06G"}},
		{code = "I03W", level = 37, int = 12, spellPower = 0.08, spellCritChance = 0.05, castingSpeed = 0.10, absent = {"A00M"}},
		{code = "I03X", level = 41, agi = 15, life = 250, abilities = {"A06J", "A06E"}, absent = {"A06I"}},
		{code = "I03Y", level = 45, attack = 40, str = 15, armor = 3, abilities = {"A00Z", "AIob"}, absent = {"A02I"}},
		{code = "I042", level = 25, attack = 40, critDamage = 0.40, absent = {"A060", "A00E"}},
		{code = "I043", level = 35, attack = 55, str = 15, critChance = 0.05, absent = {"A02I"}},
		{code = "I02Z", level = 25, armor = 4, life = 100, parry = 0.04},
		{code = "I030", level = 25, attack = 20, critChance = 0.03, abilities = {"A060"}},
		{code = "I031", level = 25, spellPower = 0.05, castingSpeed = 0.22, abilities = {"A3VB"}, absent = {"A077"}},
		{code = "I032", level = 25, int = 5, healPower = 0.04, spellCritChance = 0.03, abilities = {"A3VC"}, absent = {"A069", "A077"}},
		{code = "I034", level = 25, moveSpeed = 5, agi = 8, dodge = 0.04},
		{code = "I027", level = 20, str = 15, life = 100, abilities = {"A05X", "A05P"}},
		{code = "I028", level = 20, attack = 20, str = 8},
		{code = "I02M", level = 20, life = 100, mana = 100, spellPower = 0.02},
		{code = "I02N", level = 15, int = 8, abilities = {"A077"}},
		{code = "I02O", level = 20, int = 8, mana = 100, abilities = {"A3VA"}, absent = {"A077"}},
		{code = "I01E", level = 15, armor = 3, str = 3, life = 50},
		{code = "I02B", level = 20, armor = 3, life = 100, abilities = {"A05L"}},
		{code = "I021", level = 20, armor = 4, str = 3, life = 50},
		{code = "I01Q", level = 20, attack = 20, agi = 6},
		{code = "I024", level = 15, agi = 8, str = 3, int = 3, life = 50},
	}

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
	end

	function FV_WithHero(level, fn)
		local x, y = spot()
		local hero = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(hero, true)
		SetHeroLevel(hero, level, false)
		local previous = udg_HeroPlayer[1]
		udg_HeroPlayer[1] = hero
		local ok, err = pcall(fn, hero)
		udg_HeroPlayer[1] = previous
		RemoveUnit(hero)
		if not ok then
			error(err, 0)
		end
	end

	function FV_Snapshot(hero)
		return {
			str = GetHeroStr(hero, true), agi = GetHeroAgi(hero, true), int = GetHeroInt(hero, true),
			armor = BlzGetUnitArmor(hero), life = BlzGetUnitMaxHP(hero), mana = BlzGetUnitMaxMana(hero),
			attack = Stats.attackBonus(hero), moveSpeed = GetUnitMoveSpeed(hero),
			spellPower = Stats.get(hero, "spellPower"), healPower = Stats.get(hero, "healPower"),
			critChance = Stats.get(hero, "critChance"), critDamage = Stats.get(hero, "critDamage"),
			spellCritChance = Stats.get(hero, "spellCritChance"), spellCritDamage = Stats.get(hero, "spellCritDamage"),
			castingSpeed = Stats.get(hero, "castingSpeed"), dodge = Stats.get(hero, "dodge"), parry = Stats.get(hero, "parry"),
		}
	end

	FV_COMBAT_STATS = {"critChance", "critDamage", "spellCritChance", "spellCritDamage", "castingSpeed", "dodge", "parry"}

	-- Attribute side effects (HP per STR, armor per AGI, MP per INT) are measured, not assumed.
	function FV_AttributeRates(hero)
		local before = FV_Snapshot(hero)
		SetHeroStr(hero, GetHeroStr(hero, false) + 10, true)
		SetHeroAgi(hero, GetHeroAgi(hero, false) + 10, true)
		SetHeroInt(hero, GetHeroInt(hero, false) + 10, true)
		local after = FV_Snapshot(hero)
		SetHeroStr(hero, GetHeroStr(hero, false) - 10, true)
		SetHeroAgi(hero, GetHeroAgi(hero, false) - 10, true)
		SetHeroInt(hero, GetHeroInt(hero, false) - 10, true)
		return {life = (after.life - before.life) / 10, armor = (after.armor - before.armor) / 10, mana = (after.mana - before.mana) / 10}
	end

	local function near(actual, expected, label)
		AT_Check(math.abs(actual - expected) < 0.01, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
	end

	function FV_CheckGains(hero, before, spec, rates, label)
		local after = FV_Snapshot(hero)
		local str, agi, int = spec.str or 0, spec.agi or 0, spec.int or 0
		near(after.str - before.str, str, label .. " strength")
		near(after.agi - before.agi, agi, label .. " agility")
		near(after.int - before.int, int, label .. " intelligence")
		near(after.armor - before.armor, (spec.armor or 0) + agi * rates.armor, label .. " armor")
		near(after.life - before.life, (spec.life or 0) + str * rates.life, label .. " max life")
		near(after.mana - before.mana, (spec.mana or 0) + int * rates.mana, label .. " max mana")
		near(after.attack - before.attack, spec.attack or 0, label .. " attack bonus")
		near(after.moveSpeed - before.moveSpeed, spec.moveSpeed or 0, label .. " move speed")
		near(after.spellPower - before.spellPower, spec.spellPower or 0, label .. " spell power")
		near(after.healPower - before.healPower, spec.healPower or 0, label .. " heal power")
		for _, stat in ipairs(FV_COMBAT_STATS) do
			near(after[stat] - before[stat], spec[stat] or 0, label .. " " .. stat)
		end
		for _, code in ipairs(spec.abilities or {}) do
			AT_Check(GetUnitAbilityLevel(hero, FourCC(code)) > 0, label .. " missing ability " .. code)
		end
		for _, code in ipairs(spec.absent or {}) do
			AT_Equal(GetUnitAbilityLevel(hero, FourCC(code)), 0, label .. " still has ability " .. code)
		end
	end

	AT_Test("fv_items_level_and_stats", function()
		for _, spec in ipairs(FV_ITEMS) do
			FV_WithHero(spec.level - 1, function(hero)
				local x, y = spot()
				local it = CreateItem(FourCC(spec.code), x, y)
				AT_Check(it ~= nil, spec.code .. " does not exist")
				AT_Equal(R2I(GetWidgetLife(it)), spec.level, spec.code .. " required level")
				UnitAddItem(hero, it)
				AT_Check(not UnitHasItem(hero, it), spec.code .. " kept below its level")
				SetHeroLevel(hero, spec.level, false)
				local rates = FV_AttributeRates(hero)
				local before = FV_Snapshot(hero)
				UnitAddItem(hero, it)
				AT_Check(UnitHasItem(hero, it), spec.code .. " refused at its level")
				FV_CheckGains(hero, before, spec, rates, spec.code)
				RemoveItem(it)
				AT_Wait(0.1)
				near(FV_Snapshot(hero).str, before.str, spec.code .. " strength back after the drop")
			end)
		end
		AT_Log("INFO checked " .. #FV_ITEMS .. " Frozen Valley items", true)
	end)

	AT_Test("fv_items_signet_recipe", function()
		FV_WithHero(40, function(hero)
			local x, y = spot()
			local function give(code, charges)
				local it = CreateItem(FourCC(code), x, y)
				SetItemCharges(it, charges)
				UnitAddItem(hero, it)
				return it
			end
			local shards = give("I03I", 9)
			give("I01Y", 2)
			give("I020", 2)
			give("I03M", 0)
			local found = false
			for slot = 0, 5 do
				local it = UnitItemInSlot(hero, slot)
				found = found or (it ~= nil and GetItemTypeId(it) == FourCC("I03E"))
			end
			AT_Check(not found, "Signet crafted with 9 shards")
			give("I03I", 1)
			local signet = nil
			for slot = 0, 5 do
				local it = UnitItemInSlot(hero, slot)
				if it ~= nil and GetItemTypeId(it) == FourCC("I03E") then
					signet = it
				end
			end
			AT_Check(signet ~= nil, "Signet of the Frozen Heart not crafted")
			AT_Check(Items.ownerOf(signet) == P, "Signet not bound to the crafter")
			AT_Check(GetItemTypeId(shards) == 0, "shards not consumed")
		end)
	end)
	local function specOf(code)
		for _, spec in ipairs(FV_ITEMS) do
			if spec.code == code then
				return spec
			end
		end
	end

	local function plus(a, b)
		local sum = {abilities = {}}
		for _, t in ipairs({a, b}) do
			for k, v in pairs(t) do
				if k == "abilities" or (k == "absent" and t == b) then
					sum[k] = sum[k] or {}
					for _, code in ipairs(v) do
						sum[k][#sum[k] + 1] = code
					end
				elseif type(v) == "number" and k ~= "level" then
					sum[k] = (sum[k] or 0) + v
				end
			end
		end
		return sum
	end

	local SET_CASES = {
		{name = "Frostbound", tooltip = "A06V", items = {"I03N", "I03O", "I03P"},
			tiers = {[2] = {armor = 3, life = 150, abilities = {"A06M", "A06N"}}, [3] = {str = 10, abilities = {"A06O", "A06P"}}}},
		{name = "Askara's", tooltip = "A06W", items = {"I03Q", "I03R", "I03S"},
			tiers = {[2] = {mana = 100, spellPower = 0.05, abilities = {"A06Q"}}, [3] = {spellPower = 0.04, healPower = 0.04}}},
		{name = "Packleader's", tooltip = "A06X", items = {"I03T", "I03U", "I03V"},
			tiers = {[2] = {attack = 15, agi = 10, abilities = {"A06R", "A06S"}}, [3] = {agi = 8, abilities = {"A06T", "A06U"}}}},
	}

	AT_Test("fv_sets_tiers", function()
		for _, case in ipairs(SET_CASES) do
			FV_WithHero(40, function(hero)
				local rates = FV_AttributeRates(hero)
				local x, y = spot()
				for pieces = 1, 3 do
					local before = FV_Snapshot(hero)
					local it = CreateItem(FourCC(case.items[pieces]), x, y)
					UnitAddItem(hero, it)
					AT_Check(UnitHasItem(hero, it), case.items[pieces] .. " refused")
					FV_CheckGains(hero, before, plus(specOf(case.items[pieces]), case.tiers[pieces] or {}), rates, case.name .. " " .. pieces .. " pieces")
					AT_Equal(GetUnitAbilityLevel(hero, FourCC(case.tooltip)), pieces, case.name .. " tooltip level")
				end
				AT_Equal(ItemSets.pieces(hero)[case.name], 3, case.name .. " pieces")
			end)
		end
	end)

	AT_Test("fv_unique_one_per_hero", function()
		FV_WithHero(50, function(hero)
			local x, y = spot()
			local seal = CreateItem(FourCC("I03W"), x, y)
			UnitAddItem(hero, seal)
			AT_Check(UnitHasItem(hero, seal), "Seal refused")
			local since = #AT_Messages
			local collar = CreateItem(FourCC("I03X"), x, y)
			UnitAddItem(hero, collar)
			AT_Check(not UnitHasItem(hero, collar), "second unique item kept")
			AT_Check(AT_MessagesSince(since, "only one") ~= nil, "no unique message")
			RemoveItem(seal)
			UnitAddItem(hero, collar)
			AT_Check(UnitHasItem(hero, collar), "Collar refused after the Seal left")
		end)
	end)

	local function hostile(code, x, y)
		local u = CreateUnit(Player(PLAYER_NEUTRAL_AGGRESSIVE), FourCC(code), x, y, 0)
		BlzSetUnitMaxHP(u, 100000)
		SetUnitState(u, UNIT_STATE_LIFE, 100000)
		return u
	end

	AT_Test("fv_unique_hush", function()
		FV_WithHero(50, function(hero)
			local x, y = spot()
			UnitAddItem(hero, CreateItem(FourCC("I03W"), x, y))
			local target = hostile("ngh2", x + 150, y)
			PauseUnit(target, true)
			local native = UniqueItems.random
			UniqueItems.random = function() return 0 end
			local ok, err = pcall(function()
				Damage.deal(hero, target, 10, Damage.ELEMENTAL)
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("BNsi")) > 0 end, 1.0), "spell damage did not silence")
				AT_Check(AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("BNsi")) == 0 end, 3.0), "silence lasted over 2 s")
				Damage.deal(hero, target, 10, Damage.ELEMENTAL)
				AT_Wait(0.5)
				AT_Equal(GetUnitAbilityLevel(target, FourCC("BNsi")), 0, "silenced again inside the 8 s cooldown")
			end)
			UniqueItems.random = native
			RemoveUnit(target)
			AT_Check(ok, err)
		end)
	end)

	AT_Test("fv_unique_call_of_the_pack", function()
		FV_WithHero(50, function(hero)
			local x, y = spot()
			local collar = CreateItem(FourCC("I03X"), x, y)
			UnitAddItem(hero, collar)
			AT_Check(UnitUseItem(hero, collar), "Collar could not be used")
			local wolves = {}
			AT_WaitUntil(function()
				wolves = {}
				local g = CreateGroup()
				GroupEnumUnitsInRange(g, GetUnitX(hero), GetUnitY(hero), 600, nil)
				ForGroup(g, function()
					local u = GetEnumUnit()
					if GetUnitTypeId(u) == FourCC(UniqueItems.PACK.unit) and GetOwningPlayer(u) == P and UnitAlive(u) then
						wolves[#wolves + 1] = u
					end
				end)
				DestroyGroup(g)
				return #wolves >= 2
			end, 2.0)
			AT_Equal(#wolves, 2, "frost wolves summoned")
			for _, u in ipairs(wolves) do
				AT_Equal(BlzGetUnitMaxHP(u), UniqueItems.PACK.life, "wolf max life")
				AT_Equal(Stats.attackDamage(u), UniqueItems.PACK.damage + 0.0, "wolf average damage")
				RemoveUnit(u)
			end
		end)
	end)

	AT_Test("fv_unique_frostbite", function()
		FV_WithHero(50, function(hero)
			local x, y = spot()
			local axe = CreateItem(FourCC("I03Y"), x, y)
			UnitAddItem(hero, axe)
			local orb = BlzGetItemAbility(axe, FourCC("AIob"))
			AT_Check(orb ~= nil, "Frostrage has no Orb of Frost")
			AT_Equal(BlzGetAbilityRealLevelField(orb, ABILITY_RLF_DAMAGE_BONUS_IDAM, 0), 0.0, "orb bonus damage")
			local target = hostile("ngh2", x + 120, y)
			PauseUnit(target, true)
			IssueTargetOrder(hero, "attack", target)
			local slowed = AT_WaitUntil(function() return GetUnitAbilityLevel(target, FourCC("Bfro")) > 0 end, 6.0)
			RemoveUnit(target)
			AT_Check(slowed, "attacks did not slow the target")
		end)
	end)

	AT_Test("fv_set_recipes", function()
		local cases = {
			{result = "I03S", needs = {{"I03Z", 0}, {"I03J", 0}, {"I03I", 8}, {"I01I", 4}, {"I01Y", 2}}},
			{result = "I03V", needs = {{"I040", 0}, {"I03K", 2}, {"I03I", 8}, {"I01X", 3}}},
			{result = "I03O", needs = {{"I041", 0}, {"I03L", 0}, {"I03I", 10}, {"I01Y", 3}}},
		}
		for _, case in ipairs(cases) do
			FV_WithHero(40, function(hero)
				local x, y = spot()
				for _, need in ipairs(case.needs) do
					local it = CreateItem(FourCC(need[1]), x, y)
					SetItemCharges(it, need[2])
					UnitAddItem(hero, it)
				end
				local found = nil
				for slot = 0, 5 do
					local it = UnitItemInSlot(hero, slot)
					if it ~= nil and GetItemTypeId(it) == FourCC(case.result) then
						found = it
					end
				end
				AT_Check(found ~= nil, case.result .. " not crafted")
				AT_Check(Items.ownerOf(found) == P, case.result .. " not bound")
			end)
		end
	end)
	AT_Test("fv_two_hand_slot", function()
		FV_WithHero(40, function(hero)
			local x, y = spot()
			local sword = CreateItem(FourCC("I030"), x, y)
			UnitAddItem(hero, sword)
			local axe = CreateItem(FourCC("I042"), x, y)
			UnitAddItem(hero, axe)
			AT_Check(not UnitHasItem(hero, axe), "two-hand weapon kept beside a one-hand weapon")
			RemoveItem(sword)
			UnitAddItem(hero, axe)
			AT_Check(UnitHasItem(hero, axe), "two-hand weapon refused with free hands")
			local shield = CreateItem(FourCC("I02Z"), x, y)
			UnitAddItem(hero, shield)
			AT_Check(not UnitHasItem(hero, shield), "shield kept beside a two-hand weapon")
			RemoveItem(shield)
		end)
	end)
end
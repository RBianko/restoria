do
	local P = Player(0)

	-- Expected gains per item; abilities lists the bonus abilities the item must put on the hero.
	FV_ITEMS = {
		{code = "I039", level = 35, armor = 5, str = 8, life = 150},
		{code = "I03A", level = 35, attack = 30, str = 8, abilities = {"A060"}},
		{code = "I03B", level = 35, int = 10, mana = 75, spellPower = 0.08},
		{code = "I03C", level = 35, int = 8, mana = 100, healPower = 0.08},
		{code = "I03D", level = 35, moveSpeed = 10, agi = 5, life = 100},
		{code = "I03E", level = 35, str = 8, agi = 8, int = 8, life = 150, abilities = {"A05Q"}},
		{code = "I03F", level = 35, int = 10, mana = 250},
		{code = "I03G", level = 35, str = 12, life = 300},
		{code = "I03H", level = 40, str = 15, abilities = {"A061"}},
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
		}
	end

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
		for _, code in ipairs(spec.abilities or {}) do
			AT_Check(GetUnitAbilityLevel(hero, FourCC(code)) > 0, label .. " missing ability " .. code)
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
			local shards = give("I03I", 7)
			give("I020", 2)
			give("I03M", 0)
			local found = false
			for slot = 0, 5 do
				local it = UnitItemInSlot(hero, slot)
				found = found or (it ~= nil and GetItemTypeId(it) == FourCC("I03E"))
			end
			AT_Check(not found, "Signet crafted with 7 shards")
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
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	local watched = {}
	local beforeHook = nil

	Damage.onBefore(function(e)
		if beforeHook then
			beforeHook(e)
		end
	end)

	Damage.onAfter(function(e)
		local list = watched[e.target]
		if list then
			list[#list + 1] = {source = e.source, amount = e.amount, kind = e.kind, isAttack = e.isAttack, isSpell = e.isSpell}
		end
	end)

	local function spot()
		return GetRectCenterX(gg_rct_HeroSpawn1stVillage) - 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
	end

	local function caster()
		local x, y = spot()
		local u = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(u, true)
		return u
	end

	local function dummy(defenseType, armor, dx)
		local x, y = spot()
		local u = CreateUnit(AGGRO, FourCC("hfoo"), x + (dx or 150), y, 180)
		BlzSetUnitMaxHP(u, 1000000)
		SetWidgetLife(u, 1000000)
		PauseUnit(u, true)
		BlzSetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE, defenseType)
		BlzSetUnitArmor(u, armor)
		AT_Equal(BlzGetUnitIntegerField(u, UNIT_IF_DEFENSE_TYPE), defenseType, "defense type set")
		return u
	end

	local function near(a, b, tolerance)
		return math.abs(a - b) <= (tolerance or 0.01)
	end

	AT_Test("damage_armor_types", function()
		local source = caster()
		-- Defense types follow war3mapMisc.txt: 4 normal, 5 hero, 6 divine; "Normal" there is ATTACK_TYPE_MELEE, "Spells" ATTACK_TYPE_NORMAL.
		local cases = {
			{5, 0, Damage.PHYSICAL, 90},
			{5, 0, Damage.ELEMENTAL, 85},
			{6, 0, Damage.ELEMENTAL, 75},
			{6, 0, Damage.PHYSICAL, 100},
			{4, 0, Damage.ELEMENTAL, 100},
			{4, 10, Damage.PHYSICAL, 62.5},
			{4, 10, Damage.ELEMENTAL, 100},
		}
		for _, c in ipairs(cases) do
			local label = c[3] .. " vs defense " .. c[1] .. " armor " .. c[2]
			local target = dummy(c[1], c[2])
			local list = {}
			watched[target] = list
			local life = GetWidgetLife(target)
			Damage.deal(source, target, 100, c[3])
			watched[target] = nil
			local lost = life - GetWidgetLife(target)
			AT_Log("INFO " .. label .. ": event " .. tostring(list[1] and list[1].amount) .. ", life lost " .. lost)
			AT_Equal(#list, 1, label .. ": events")
			AT_Equal(list[1].kind, c[3], label .. ": kind")
			AT_Check(list[1].isSpell and not list[1].isAttack, label .. ": isSpell/isAttack")
			AT_Check(near(list[1].amount, c[4]), label .. ": amount " .. list[1].amount .. " ~= " .. c[4])
			AT_Check(near(lost, c[4], 0.5), label .. ": life lost " .. lost .. " ~= " .. c[4])
			RemoveUnit(target)
		end
		RemoveUnit(source)
	end)

	AT_Test("damage_nested_restores_outer", function()
		local source = caster()
		local outer = dummy(4, 0, 150)
		local inner = dummy(4, 0, 300)
		local outerList, innerList = {}, {}
		watched[outer], watched[inner] = outerList, innerList
		local seenAfterNested = nil
		beforeHook = function(e)
			if e.target == outer then
				Damage.deal(source, inner, 50, Damage.ELEMENTAL)
				e.amount = 33
				seenAfterNested = {source = e.source, target = e.target, kind = e.kind}
			end
		end
		local outerLife, innerLife = GetWidgetLife(outer), GetWidgetLife(inner)
		Damage.deal(source, outer, 100, Damage.PHYSICAL)
		beforeHook = nil
		watched[outer], watched[inner] = nil, nil
		local outerLost, innerLost = outerLife - GetWidgetLife(outer), innerLife - GetWidgetLife(inner)
		AT_Log("INFO nested: outer lost " .. outerLost .. ", inner lost " .. innerLost)
		AT_Check(seenAfterNested ~= nil, "outer handler ran")
		AT_Check(seenAfterNested.source == source and seenAfterNested.target == outer, "outer source/target after nested damage")
		AT_Equal(seenAfterNested.kind, Damage.PHYSICAL, "outer kind after nested damage")
		AT_Equal(#innerList, 1, "inner events")
		AT_Equal(innerList[1].kind, Damage.ELEMENTAL, "inner kind")
		AT_Check(near(innerList[1].amount, 50), "inner amount " .. innerList[1].amount)
		AT_Equal(#outerList, 1, "outer events")
		AT_Equal(outerList[1].kind, Damage.PHYSICAL, "outer onAfter kind")
		AT_Check(near(outerList[1].amount, 33), "outer onAfter amount " .. outerList[1].amount)
		AT_Check(near(outerLost, 33, 0.5), "outer life lost " .. outerLost .. " ~= 33")
		AT_Check(near(innerLost, 50, 0.5), "inner life lost " .. innerLost .. " ~= 50")
		RemoveUnit(outer)
		RemoveUnit(inner)
		RemoveUnit(source)
	end)

	AT_Test("damage_attack_matches_stats", function()
		local itemLevelRule = IsTriggerEnabled(gg_trg_Item_Lvl)
		DisableTrigger(gg_trg_Item_Lvl)
		local attacker = caster()
		local item = CreateItem(FourCC("ratc"), GetUnitX(attacker), GetUnitY(attacker))
		local added = UnitAddItem(attacker, item)
		if itemLevelRule then
			EnableTrigger(gg_trg_Item_Lvl)
		end
		AT_Check(added, "ratc not added")
		-- ratc carries AItx (+200 damage), AId0 (+100 armor), A02X (+300 life), A05D; only AItx is attack bonus.
		AT_Equal(Stats.attackBonus(attacker), 200, "Stats.attackBonus with ratc")
		local target = dummy(4, 0, 120)
		PauseUnit(target, false)
		local list = {}
		watched[target] = list
		AT_Check(IssueTargetOrder(attacker, "attack", target), "attack order rejected")
		local hits = {}
		local got = AT_WaitUntil(function()
			hits = {}
			for i = 1, #list do
				if list[i].source == attacker then
					hits[#hits + 1] = list[i]
				end
			end
			return #hits >= 3
		end, 15)
		watched[target] = nil
		IssueImmediateOrder(attacker, "stop")
		local avg = Stats.attackDamage(attacker)
		local dice, sides = BlzGetUnitDiceNumber(attacker, 0), BlzGetUnitDiceSides(attacker, 0)
		local half = dice * (sides - 1) / 2
		local amounts = {}
		for i = 1, #hits do
			amounts[i] = string.format("%.2f", hits[i].amount)
		end
		AT_Log("INFO attack: base " .. BlzGetUnitBaseDamage(attacker, 0) .. " " .. dice .. "d" .. sides
			.. " primary " .. Stats.primaryAttributeDamage(attacker) .. " (STR " .. GetHeroStr(attacker, true) .. ")"
			.. " bonus " .. Stats.attackBonus(attacker) .. " avg " .. avg .. "; hits " .. table.concat(amounts, " "))
		AT_Check(got, "fewer than 3 attacks landed: " .. #hits)
		-- H001 object data: base 5, primary STR; the engine's base damage already holds the primary bonus.
		AT_Check(near(BlzGetUnitBaseDamage(attacker, 0), 5 + GetHeroStr(attacker, true) * 0.5, 1), "base damage includes primary attribute")
		for i = 1, #hits do
			local e = hits[i]
			AT_Check(e.isAttack and not e.isSpell, "hit " .. i .. ": isAttack/isSpell")
			AT_Equal(e.kind, Damage.PHYSICAL, "hit " .. i .. ": kind")
			AT_Check(e.amount >= avg - half - 0.01 and e.amount <= avg + half + 0.01, "hit " .. i .. ": " .. e.amount .. " outside " .. (avg - half) .. ".." .. (avg + half))
		end
		RemoveUnit(target)
		RemoveUnit(attacker)
	end)

	AT_Test("damage_printer_final_amount", function()
		local source = caster()
		local target = dummy(4, 0)
		local texts = {}
		local native = CreateTextTagUnitBJ
		CreateTextTagUnitBJ = function(s, u, ...)
			if u == target then
				texts[#texts + 1] = s
			end
			return native(s, u, ...)
		end
		beforeHook = function(e)
			if e.target == target then
				e.amount = 77
			end
		end
		Damage.deal(source, target, 100, Damage.PHYSICAL)
		Damage.deal(source, target, 100, Damage.ELEMENTAL)
		beforeHook = nil
		CreateTextTagUnitBJ = native
		AT_Equal(table.concat(texts, ","), "77,77", "printed texts")
		RemoveUnit(target)
		RemoveUnit(source)
	end)
end

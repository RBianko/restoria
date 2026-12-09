do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	-- Open ground: the old spot (3500, -10000) has forest from 50 east of it.
	local QUIET_X, QUIET_Y = 2800, -10000

	local function quiet(hero)
		SetUnitX(hero, QUIET_X)
		SetUnitY(hero, QUIET_Y)
		IssueImmediateOrder(hero, "stop")
	end

	local function give(unit, code)
		local it = CreateItem(FourCC(code), GetUnitX(unit), GetUnitY(unit))
		AT_Check(it ~= nil, code .. " does not exist")
		UnitAddItem(unit, it)
		AT_Check(UnitHasItem(unit, it), code .. " refused")
		return it
	end

	local function foe(code, dx, dy, life)
		local u = CreateUnit(AGGRO, FourCC(code or "hfoo"), QUIET_X + dx, QUIET_Y + dy, 180)
		BlzSetUnitMaxHP(u, life or 100000)
		SetWidgetLife(u, life or 100000)
		return u
	end

	local function near(actual, expected, tolerance, label)
		AT_Check(math.abs(actual - expected) <= tolerance, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
	end

	-- A test may shorten an effect's numbers; the production values are pinned by the plain tests.
	local function withNumbers(table, changes, fn)
		local old = {}
		for k, v in pairs(changes) do
			old[k] = table[k]
			table[k] = v
		end
		local ok, err = pcall(fn)
		for k, v in pairs(old) do
			table[k] = v
		end
		if not ok then
			error(err, 0)
		end
	end

	local function cleanup(units, fn)
		local ok, err = pcall(fn)
		for _, u in ipairs(units) do
			RemoveUnit(u)
		end
		if not ok then
			error(err, 0)
		end
	end

	local function landed(source, target)
		local _, amount = Damage.deal(source, target, 100, Damage.PHYSICAL, Damage.NO_CRIT)
		return amount
	end

	local function cooldownLeft(unit, code)
		return BlzGetUnitAbilityCooldownRemaining(unit, FourCC(code))
	end

	AT_Test("bu_sabre_duel", function()
		FV_WithHero(35, function(hero)
			quiet(hero)
			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 1000000)
			SetWidgetLife(hero, 1000000)
			local opponent = foe("hfoo", 200, 0)
			local other = nil
			cleanup({opponent}, function()
				withNumbers(UniqueItems.DUEL, {cooldown = 2.0}, function()
					local sabre = give(hero, UniqueItems.SABRE)
					local dealt0, taken0 = landed(hero, opponent), landed(opponent, hero)
					AT_Check(UnitUseItemTarget(hero, sabre, opponent), "the Sabre could not be used on the footman")
					AT_Check(AT_WaitUntil(function() return UniqueItems.inDuel(hero, opponent) end, 2.0, 0.05), "no duel after the use")
					AT_Check(BuffBar.entry(hero, "cospar_duel") ~= nil, "no Duel entry on the buff bar")
					near(landed(hero, opponent), dealt0 * 1.2, 0.5, "damage to the opponent in the duel")
					near(landed(opponent, hero), taken0 * 0.8, 0.5, "damage from the opponent in the duel")
					other = foe("hfoo", 150, 150)
					PauseUnit(other, true)
					near(landed(hero, other), dealt0, 0.5, "damage to a third unit")
					AT_Check(UniqueItems.inDuel(hero, opponent), "a skill hit on a third unit ended the duel")
					IssueTargetOrder(hero, "attack", other)
					local before = GetWidgetLife(other)
					local hit = AT_WaitUntil(function() return GetWidgetLife(other) < before end, 6.0, 0.05)
					RemoveUnit(other)
					AT_Check(hit, "the hero did not attack the other footman")
					AT_Check(not UniqueItems.inDuel(hero, opponent), "an attack on another enemy did not end the duel")
					AT_Check(BuffBar.entry(hero, "cospar_duel") == nil, "the Duel entry outlived the duel")
					near(landed(hero, opponent), dealt0, 0.5, "damage to the opponent after the duel")
					IssueImmediateOrder(hero, "stop")
					AT_Check(AT_WaitUntil(function() return cooldownLeft(hero, UniqueItems.DUEL.ability) <= 0 end, 3.0), "shortened cooldown did not end")
					AT_Check(UnitUseItemTarget(hero, sabre, opponent), "the Sabre could not be used again")
					AT_Check(AT_WaitUntil(function() return UniqueItems.inDuel(hero, opponent) end, 2.0, 0.05), "no second duel")
					UnitRemoveItem(hero, sabre)
					AT_Wait(0.1)
					AT_Check(not UniqueItems.inDuel(hero, opponent), "dropping the Sabre did not end the duel")
					near(landed(hero, opponent), dealt0, 0.5, "damage to the opponent after the drop")
					RemoveItem(sabre)
				end)
			end)
		end)
	end)

	AT_Test("bu_sabre_duel_ends_on_death_and_keeps_its_cooldown", function()
		FV_WithHero(35, function(hero)
			quiet(hero)
			local opponent = foe("hfoo", 200, 0)
			cleanup({opponent}, function()
				withNumbers(UniqueItems.DUEL, {cooldown = 4.0}, function()
					local sabre = give(hero, UniqueItems.SABRE)
					AT_Check(UnitUseItemTarget(hero, sabre, opponent), "the Sabre could not be used")
					AT_Check(AT_WaitUntil(function() return UniqueItems.inDuel(hero, opponent) end, 2.0, 0.05), "no duel after the use")
					near(cooldownLeft(hero, UniqueItems.DUEL.ability), 4.0, 0.6, "item cooldown follows the script")
					KillUnit(opponent)
					AT_Check(not UniqueItems.inDuel(hero, opponent), "the opponent's death did not end the duel")
					UnitRemoveItem(hero, sabre)
					AT_Wait(0.5)
					UnitAddItem(hero, sabre)
					AT_Check(UnitHasItem(hero, sabre), "the Sabre was refused back")
					AT_Check(cooldownLeft(hero, UniqueItems.DUEL.ability) > 2.0, "drop and pickup skipped the cooldown")
					local second = foe("hfoo", 200, 100)
					cleanup({second}, function()
						UnitUseItemTarget(hero, sabre, second)
						AT_Wait(1.0)
						AT_Check(not UniqueItems.inDuel(hero, second), "a duel started inside the cooldown")
					end)
					RemoveItem(sabre)
				end)
			end)
		end)
	end)

	AT_Test("bu_sabre_duel_not_on_pet", function()
		FV_WithHero(35, function(hero)
			quiet(hero)
			local pet = CreateUnit(P, FourCC("H001"), QUIET_X - 100, QUIET_Y, 0)
			SetHeroLevel(pet, 35, false)
			local opponent = foe("hfoo", 200, 0)
			cleanup({pet, opponent}, function()
				local sabre = give(pet, UniqueItems.SABRE)
				UnitUseItemTarget(pet, sabre, opponent)
				AT_Wait(1.5)
				AT_Check(not UniqueItems.inDuel(pet, opponent), "a unit that is not the player's hero started a duel")
				AT_Check(BuffBar.entry(pet, "cospar_duel") == nil, "Duel entry on the pet")
			end)
		end)
	end)

	local BU_ITEMS = {
		{code = "I598", level = 5, str = 4, critChance = 0.02, abilities = {"A3U1"}},
		{code = "I599", level = 10, armor = 2, life = 50, parry = 0.03, abilities = {"A066", "A00K", "A3U4"}},
		{code = "I59A", level = 12, healPower = 0.05, spellCritChance = 0.02, absent = {"AItj"}},
		{code = "I02P", level = 20, attack = 10, agi = 12, critChance = 0.03, abilities = {"A3U2", "A06F", "A3U5"}, absent = {"A046", "A02V", "A02Y"}},
		{code = "I59B", level = 27, int = 6, spellPower = 0.07, castingSpeed = 0.12, abilities = {"A3U3", "A077", "A3U6"}},
	}

	AT_Test("bu_items_level_and_stats", function()
		for _, spec in ipairs(BU_ITEMS) do
			FV_WithHero(spec.level - 1, function(hero)
				quiet(hero)
				local it = CreateItem(FourCC(spec.code), QUIET_X, QUIET_Y)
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
			end)
		end
	end)

	local damageLog = nil
	local healLog = nil
	local hooked = false

	local function hook()
		if hooked then
			return
		end
		hooked = true
		Damage.onAfter(function(e)
			if damageLog ~= nil then
				damageLog(e)
			end
		end)
		Heal.onApplied(function(source, target, healed)
			if healLog ~= nil then
				healLog(source, target, healed)
			end
		end)
	end

	local function withRandom(value, fn)
		local native = CombatStats.random
		CombatStats.random = function() return value end
		local ok, err = pcall(fn)
		CombatStats.random = native
		if not ok then
			error(err, 0)
		end
	end

	local function withBossStandIn(unit, fn)
		local native = Boss.isBoss
		Boss.isBoss = function(u) return u == unit or native(u) end
		local ok, err = pcall(fn)
		Boss.isBoss = native
		if not ok then
			error(err, 0)
		end
	end

	local function nextAttack(hero, target, timeout)
		local got = nil
		damageLog = function(e)
			if got == nil and e.source == hero and e.target == target and e.isAttack then
				got = {amount = e.amount, crit = e.crit}
			end
		end
		IssueTargetOrder(hero, "attack", target)
		AT_WaitUntil(function() return got ~= nil end, timeout or 6.0, 0.03)
		damageLog = nil
		IssueImmediateOrder(hero, "stop")
		return got
	end

	AT_Test("bu_fang_throat", function()
		hook()
		FV_WithHero(20, function(hero)
			quiet(hero)
			BlzSetUnitDiceNumber(hero, 1, 0)
			BlzSetUnitDiceSides(hero, 1, 0)
			give(hero, UniqueItems.FANG)
			local target = foe("hfoo", 100, 0)
			PauseUnit(target, true)
			cleanup({target}, function()
				withRandom(1.0, function()
					SetWidgetLife(target, 20000)
					local low = nextAttack(hero, target)
					AT_Check(low ~= nil, "no attack on the footman at 20 % life")
					AT_Check(low.crit, "an attack on a footman at 20 % life did not crit")
					AT_Wait(0.5)
					SetWidgetLife(target, 30000)
					local high = nextAttack(hero, target)
					AT_Check(high ~= nil, "no attack on the footman at 30 % life")
					AT_Check(not high.crit, "an attack on a footman at 30 % life crit")
					AT_Check(math.abs(low.amount / high.amount - (CombatStats.CRIT_BASE + Stats.get(hero, "critDamage"))) < 0.01,
						"the crit is not at the hero's multiplier: " .. low.amount .. " vs " .. high.amount)
				end)
			end)
		end)
	end)

	AT_Test("bu_hide_roar", function()
		hook()
		local nativeTag = CreateTextTagUnitBJ
		FV_WithHero(10, function(hero)
			quiet(hero)
			SetUnitInvulnerable(hero, false)
			BlzSetUnitMaxHP(hero, 10000)
			SetWidgetLife(hero, 4000)
			local hide = give(hero, UniqueItems.HIDE)
			local pack, standIn = {}, foe("hfoo", -350, 0)
			IssueImmediateOrder(standIn, "holdposition")
			for i = 1, 3 do
				local u = foe("hfoo", 350, (i - 2) * 120)
				BlzSetUnitAttackCooldown(u, 0.4, 0)
				IssueImmediateOrder(u, "holdposition")
				pack[i] = u
			end
			local all = {standIn, pack[1], pack[2], pack[3]}
			cleanup(all, function()
				withBossStandIn(standIn, function()
					withNumbers(UniqueItems.ROAR, {seconds = 4.0}, function()
						AT_Wait(0.3)
						for i = 1, 3 do
							AT_Check(GetUnitCurrentOrder(pack[i]) ~= 851983, "footman " .. i .. " attacked before the roar")
						end
						local heals = {}
						healLog = function(source, target, healed)
							if source == hero and target == hero then
								heals[#heals + 1] = healed
							end
						end
						local texts = {}
						CreateTextTagUnitBJ = function(text, u, ...)
							if u == hero and type(text) == "string" and text:sub(1, 1) == "+" then
								texts[#texts + 1] = {t = Clock.now(), n = tonumber(text:sub(2))}
							end
							return nativeTag(text, u, ...)
						end
						AT_Check(UnitUseItem(hero, hide), "the Hide could not be used")
						AT_Check(AT_WaitUntil(function() return UniqueItems.roaring(hero) end, 2.0, 0.05), "no roar after the use")
						AT_Check(BuffBar.entry(hero, "bernaoz_roar") ~= nil, "no Ancient Roar entry on the buff bar")
						AT_Wait(0.2)
						for i = 1, 3 do
							AT_Equal(GetUnitCurrentOrder(pack[i]), 851983, "footman " .. i .. " order after the roar")
						end
						AT_Check(GetUnitCurrentOrder(standIn) ~= 851983, "the boss stand-in was taunted")
						near(BlzGetUnitAbilityCooldownRemaining(hero, FourCC(UniqueItems.ROAR.ability)), 30.0, 0.6, "Ancient Roar cooldown")
						AT_Check(AT_WaitUntil(function() return not UniqueItems.roaring(hero) end, 6.0), "the roar did not end")
						AT_Wait(0.3)
						healLog = nil
						CreateTextTagUnitBJ = nativeTag
						AT_Check(BuffBar.entry(hero, "bernaoz_roar") == nil, "the Ancient Roar entry outlived the roar")
						AT_Equal(#heals, UniqueItems.ROAR.cap, "heals per roar")
						local total, shown = 0, 0
						for _, h in ipairs(heals) do
							near(h, 10000 * UniqueItems.ROAR.share, 1.0, "heal per hit")
							total = total + h
						end
						AT_Log(string.format("INFO roar heal numbers %d for %d heals", #texts, #heals))
						AT_Check(#texts >= 1 and #texts < #heals, "heal numbers: " .. #texts .. " for " .. #heals .. " heals")
						for i, text in ipairs(texts) do
							shown = shown + text.n
							if i > 1 then
								AT_Check(text.t - texts[i - 1].t >= UniqueItems.ROAR.step - 0.05, "two roar heal numbers within one step")
							end
						end
						near(shown, total, #texts, "summed roar heal numbers")
						UnitRemoveItem(hero, hide)
						AT_Wait(0.3)
						UnitAddItem(hero, hide)
						AT_Check(UnitHasItem(hero, hide), "the Hide was refused back")
						AT_Check(BlzGetUnitAbilityCooldownRemaining(hero, FourCC(UniqueItems.ROAR.ability)) > 20.0, "drop and pickup skipped the cooldown")
						UnitUseItem(hero, hide)
						AT_Wait(1.0)
						AT_Check(not UniqueItems.roaring(hero), "a roar started inside the cooldown")
					end)
				end)
			end)
			healLog = nil
			CreateTextTagUnitBJ = nativeTag
			SetUnitInvulnerable(hero, true)
		end)
	end)

	AT_Test("bu_hide_roar_ends_on_drop", function()
		FV_WithHero(10, function(hero)
			quiet(hero)
			local hide = give(hero, UniqueItems.HIDE)
			AT_Check(UnitUseItem(hero, hide), "the Hide could not be used")
			AT_Check(AT_WaitUntil(function() return UniqueItems.roaring(hero) end, 2.0, 0.05), "no roar after the use")
			UnitRemoveItem(hero, hide)
			AT_Wait(0.1)
			AT_Check(not UniqueItems.roaring(hero), "dropping the Hide did not end the roar")
			AT_Check(BuffBar.entry(hero, "bernaoz_roar") == nil, "the Ancient Roar entry outlived the drop")
			RemoveItem(hide)
		end)
	end)

	-- A second and a third player's hero are Player 1 and 2 units registered as their heroes for the test.
	local function withAllies(fn)
		local saved = {udg_HeroPlayer[2], udg_HeroPlayer[3]}
		local a = CreateUnit(Player(1), FourCC("H001"), QUIET_X + 150, QUIET_Y, 0)
		local b = CreateUnit(Player(2), FourCC("H001"), QUIET_X - 150, QUIET_Y, 0)
		udg_HeroPlayer[2], udg_HeroPlayer[3] = a, b
		for _, u in ipairs({a, b}) do
			SetUnitInvulnerable(u, true)
			BlzSetUnitMaxHP(u, 5000)
			SetWidgetLife(u, 1000)
		end
		local ok, err = pcall(fn, a, b)
		udg_HeroPlayer[2], udg_HeroPlayer[3] = saved[1], saved[2]
		RemoveUnit(a)
		RemoveUnit(b)
		if not ok then
			error(err, 0)
		end
	end

	AT_Test("bu_fetish_bloodlust", function()
		FV_WithHero(12, function(hero)
			quiet(hero)
			local fetish = give(hero, UniqueItems.FETISH)
			withAllies(function(a, b)
				local base = BlzGetUnitAttackCooldown(a, 0)
				local delta = UniqueItems.bloodlustDelta(base)
				AT_Check(Heal.apply(hero, a, 100) > 0, "the heal on the ally restored nothing")
				AT_Check(UniqueItems.bloodlusting(a), "a heal on another player's hero gave no Bloodlust")
				near(BlzGetUnitAttackCooldown(a, 0), base + delta, 0.001, "the ally's attack cooldown")
				AT_Check(BuffBar.entry(a, "taro_bloodlust") ~= nil, "no Bloodlust entry on the ally's bar")
				Heal.apply(hero, b, 100)
				AT_Check(UniqueItems.bloodlusting(b), "a heal on a third hero gave no Bloodlust")
				AT_Check(not UniqueItems.bloodlusting(a), "Bloodlust stayed on the first ally after it moved")
				near(BlzGetUnitAttackCooldown(a, 0), base, 0.001, "the first ally's attack cooldown back")
				AT_Check(BuffBar.entry(a, "taro_bloodlust") == nil, "the first ally's Bloodlust entry outlived it")
				SetWidgetLife(hero, GetWidgetLife(hero) * 0.5)
				Heal.apply(hero, hero, 100)
				AT_Check(not UniqueItems.bloodlusting(hero), "a heal on the holder himself gave Bloodlust")
				withNumbers(UniqueItems.BLOODLUST, {seconds = 1.0}, function()
					Heal.apply(hero, a, 100)
					AT_Check(UniqueItems.bloodlusting(a), "no Bloodlust on the second heal")
					AT_Check(AT_WaitUntil(function() return not UniqueItems.bloodlusting(a) end, 2.0), "Bloodlust did not run out")
					near(BlzGetUnitAttackCooldown(a, 0), base, 0.001, "attack cooldown after Bloodlust ran out")
				end)
				Heal.apply(hero, b, 100)
				AT_Check(UniqueItems.bloodlusting(b), "no Bloodlust before the drop")
				UnitRemoveItem(hero, fetish)
				AT_Wait(0.1)
				AT_Check(not UniqueItems.bloodlusting(b), "dropping the Fetish did not end Bloodlust")
				Heal.apply(hero, a, 100)
				AT_Check(not UniqueItems.bloodlusting(a), "a heal without the Fetish gave Bloodlust")
				RemoveItem(fetish)
			end)
		end)
	end)

	AT_Test("bu_fetish_bloodlust_not_from_pet", function()
		FV_WithHero(12, function(hero)
			quiet(hero)
			local pet = CreateUnit(P, FourCC("H001"), QUIET_X, QUIET_Y + 150, 0)
			SetHeroLevel(pet, 12, false)
			cleanup({pet}, function()
				give(pet, UniqueItems.FETISH)
				withAllies(function(a)
					Heal.apply(pet, a, 100)
					AT_Check(not UniqueItems.bloodlusting(a), "a heal by a unit that is not the player's hero gave Bloodlust")
				end)
			end)
		end)
	end)

	AT_Test("bu_sting_web", function()
		hook()
		FV_WithHero(20, function(hero)
			quiet(hero)
			BlzSetUnitDiceNumber(hero, 1, 0)
			BlzSetUnitDiceSides(hero, 1, 0)
			local sting = give(hero, UniqueItems.STING)
			local target = foe("hfoo", 100, 0)
			local standIn = foe("hfoo", -100, 0)
			IssueImmediateOrder(target, "holdposition")
			IssueImmediateOrder(standIn, "holdposition")
			cleanup({target, standIn}, function()
				withRandom(1.0, function()
					withNumbers(UniqueItems.WEB, {seconds = 6.0, cooldown = 0.5}, function()
						local plain = nextAttack(hero, target)
						AT_Check(plain ~= nil and plain.amount > 0, "no plain attack on the footman")
						AT_Check(UnitUseItemTarget(hero, sting, target), "the Sting could not be used")
						AT_Check(AT_WaitUntil(function() return UniqueItems.rooted(target) end, 2.0, 0.05), "the footman was not webbed")
						local x, y = GetUnitX(target), GetUnitY(target)
						IssuePointOrder(target, "move", x + 600, y)
						AT_Wait(1.0)
						near(GetUnitX(target), x, 5, "the webbed footman moved")
						local webbed = nextAttack(hero, target)
						AT_Check(webbed ~= nil, "no attack on the webbed footman")
						near(webbed.amount / plain.amount, 1 + UniqueItems.WEB.bonus, 0.01, "attack bonus on the webbed footman")
						AT_Check(AT_WaitUntil(function() return not UniqueItems.rooted(target) end, 6.0), "the web did not end")
						local after = nextAttack(hero, target)
						AT_Check(after ~= nil, "no attack after the web")
						near(after.amount / plain.amount, 1.0, 0.01, "attack after the web")
						withBossStandIn(standIn, function()
							AT_Check(UnitUseItemTarget(hero, sting, standIn), "the Sting could not be used on the stand-in")
							AT_Wait(1.0)
							AT_Check(not UniqueItems.rooted(standIn), "the boss stand-in was rooted")
						end)
					end)
				end)
			end)
		end)
	end)

	local function along(cx, cy, angle, d)
		return cx + d * Cos(angle), cy + d * Sin(angle)
	end

	local function lineOpen(cx, cy, angle, from, to)
		for d = from, to, 8 do
			if not Dash.walkable(along(cx, cy, angle, d)) then
				return false
			end
		end
		return true
	end

	local function gateLine(cx, cy)
		for i = 0, 7 do
			local a = i * bj_PI / 8
			if lineOpen(cx, cy, a, -300, -208) and lineOpen(cx, cy, a, 208, 300) and not lineOpen(cx, cy, a, -200, 200) then
				return a
			end
		end
		return nil
	end

	AT_Test("bu_orb_step", function()
		hook()
		FV_WithHero(27, function(hero)
			quiet(hero)
			local orb = give(hero, UniqueItems.ORB)
			local target = foe("hfoo", 900, 0)
			PauseUnit(target, true)
			cleanup({target}, function()
				withRandom(1.0, function()
					withNumbers(UniqueItems.STEP, {cooldown = 0.5}, function()
						local x0, y0 = GetUnitX(hero), GetUnitY(hero)
						local open = nil
						for i = 0, 7 do
							if open == nil and lineOpen(x0, y0, i * bj_PI / 4, 0, 420) then
								open = i * bj_PI / 4
							end
						end
						AT_Check(open ~= nil, "no open line of 420 around the quiet spot")
						local tx, ty = along(x0, y0, open, 400)
						-- UnitUseItemPoint returns false for this point item active even when it casts.
						UnitUseItemPoint(hero, orb, tx, ty)
						AT_Check(AT_WaitUntil(function() return UniqueItems.stepping(hero) end, 2.0, 0.03), "no Arcane Step window after the dash")
						local dx, dy = GetUnitX(hero) - x0, GetUnitY(hero) - y0
						near(math.sqrt(dx * dx + dy * dy), 400, 20, "dash length")
						AT_Check(BuffBar.entry(hero, "noaru_step") ~= nil, "no Arcane Step entry on the buff bar")
						local crit = nil
						damageLog = function(e)
							if e.source == hero and e.target == target then
								crit = e.crit
							end
						end
						Damage.deal(hero, target, 100, Damage.ELEMENTAL)
						AT_Equal(crit, true, "a magic skill hit inside the window")
						Damage.deal(hero, target, 100, Damage.PHYSICAL)
						AT_Equal(crit, true, "a physical skill hit inside the window")
						Damage.deal(hero, target, 100, Damage.ELEMENTAL, Damage.NO_CRIT)
						AT_Equal(crit, false, "a NO_CRIT tick inside the window")
						AT_Check(AT_WaitUntil(function() return not UniqueItems.stepping(hero) end, 3.0), "the window did not end")
						Damage.deal(hero, target, 100, Damage.ELEMENTAL)
						damageLog = nil
						AT_Equal(crit, false, "a skill hit after the window")
						AT_Check(AT_WaitUntil(function() return BuffBar.entry(hero, "noaru_step") == nil end, 0.5, 0.05),
							"the Arcane Step entry outlived the window by more than a buff bar poll")
						local def = Chain.GATES[1]
						local gate = Chain.gate(def.zone)
						AT_Check(gate ~= nil, "no gate to step through")
						local wasOpen = Chain.isOpen(def.zone)
						ModifyGateBJ(bj_GATEOPERATION_CLOSE, gate)
						AT_Wait(0.1)
						local ok, err = pcall(function()
							local angle = gateLine(def.x, def.y)
							AT_Check(angle ~= nil, "no line through the closed gate")
							local sx, sy = along(def.x, def.y, angle, -250)
							SetUnitX(hero, sx)
							SetUnitY(hero, sy)
							IssueImmediateOrder(hero, "stop")
							AT_Wait(0.6)
							local tx, ty = along(def.x, def.y, angle, 250)
							UnitUseItemPoint(hero, orb, tx, ty)
							AT_Check(AT_WaitUntil(function() return UniqueItems.stepping(hero) end, 2.0, 0.03), "no landing at the gate")
							local past = (GetUnitX(hero) - def.x) * Cos(angle) + (GetUnitY(hero) - def.y) * Sin(angle)
							AT_Check(past < 0, "stepped through the closed gate: " .. string.format("%.0f", past) .. " past its middle")
						end)
						if wasOpen then
							ModifyGateBJ(bj_GATEOPERATION_OPEN, gate)
						end
						if not ok then
							error(err, 0)
						end
					end)
				end)
			end)
			damageLog = nil
		end)
	end)

	AT_Test("bu_orb_step_not_on_pet", function()
		FV_WithHero(27, function(hero)
			quiet(hero)
			local pet = CreateUnit(P, FourCC("H001"), QUIET_X, QUIET_Y + 200, 0)
			SetHeroLevel(pet, 27, false)
			cleanup({pet}, function()
				local orb = give(pet, UniqueItems.ORB)
				local x0 = GetUnitX(pet)
				UnitUseItemPoint(pet, orb, x0 + 400, GetUnitY(pet))
				AT_Wait(1.5)
				AT_Check(math.abs(GetUnitX(pet) - x0) < 50, "a unit that is not the player's hero dashed")
				AT_Check(not UniqueItems.stepping(pet), "Arcane Step window on a unit that is not the player's hero")
			end)
		end)
	end)

	local function clearSlots(unit)
		for slot = 0, 5 do
			local it = UnitItemInSlot(unit, slot)
			if it ~= nil then
				RemoveItem(it)
			end
		end
	end

	local function load(code)
		local before = udg_HeroPlayer[1]
		local since = #AT_Messages
		AT_Chat(P, "-load " .. code)
		AT_Wait(0.3)
		AT_Equal(AT_MessagesSince(since, "Load failed"), nil, "load failed")
		AT_Check(udg_HeroPlayer[1] ~= before, "no new hero after -load")
		SetUnitInvulnerable(udg_HeroPlayer[1], true)
		return udg_HeroPlayer[1]
	end

	local function save()
		AT_LastSaveCode = nil
		AT_Chat(P, "-save")
		AT_Check(AT_LastSaveCode ~= nil, "-save produced no code")
		return AT_LastSaveCode
	end

	local BOSS_UNIQUES = {
		{id = "vulfern", chance = 9.6, codes = {"I598"}}, {id = "bernaoz", chance = 9.6, codes = {"I599"}},
		{id = "taro", chance = 9.6, codes = {"I59A"}}, {id = "amatista", chance = 9.6, codes = {"I02P"}},
		{id = "noaru", chance = 9.6, codes = {"I59B"}}, {id = "cospar", chance = 9.6, codes = {"I597"}},
		{id = "askara", chance = 9.6, codes = {"I03W"}}, {id = "cronk", chance = 9.6, codes = {"I03X"}},
		{id = "balar", chance = 8, codes = {"I03Y"}}, {id = "grif", chance = 22.4, codes = {"I520"}},
	}

	AT_Test("bu_unique_rows", function()
		for _, case in ipairs(BOSS_UNIQUES) do
			local def = Boss.get(case.id)
			AT_Check(def ~= nil and def.state ~= Boss.ABSENT, case.id .. " is not on the map")
			local unique = nil
			for _, row in ipairs(Drops.bosses) do
				if row.boss == case.id then
					AT_Check(row.live and row.def == def, case.id .. " loot row is not bound to the boss")
					for _, g in ipairs(row.groups) do
						if g.name == "unique" then
							unique = g
						end
					end
				end
			end
			AT_Check(unique ~= nil and unique.kind == "chance" and unique.chance == case.chance and not unique.scaled,
				case.id .. " has no unscaled " .. case.chance .. " % unique group")
			if def.state == Boss.DEAD then
				AT_Check(Boss.respawn(case.id) ~= nil, case.id .. " not respawned")
				AT_Wait(0.5)
			end
			BT_WithLoot(3, 0, function()
				BT_Leave()
				local loot, handles = BT_KillForLoot(case.id)
				AT_Log("INFO " .. case.id .. " drops at random 0, 3 participants: [" .. loot .. "]")
				for _, code in ipairs(case.codes) do
					AT_Equal(handles[code], 1, case.id .. " drops " .. code .. " once when the unique group hits")
				end
				AT_Check(Boss.respawn(case.id) ~= nil, case.id .. " not respawned after the kill")
				AT_Wait(0.5)
			end)
		end
	end)

	AT_Test("bu_save_load", function()
		for _, code in ipairs({"I598", "I599", "I59A", "I59B", "I02P"}) do
			local hero = load(save())
			if GetHeroLevel(hero) < 27 then
				SetHeroLevel(hero, 27, false)
			end
			clearSlots(hero)
			if udg_Pet[1] ~= nil then
				clearSlots(udg_Pet[1])
			end
			local it = CreateItem(FourCC(code), GetUnitX(hero), GetUnitY(hero))
			Items.bind(it, P)
			UnitAddItem(hero, it)
			AT_Check(UnitHasItem(hero, it), "hero refused " .. code)
			load(save())
			local found = {}
			EnumItemsInRect(gg_rct_LoadingAreaRed, nil, function()
				local item = GetEnumItem()
				if Items.ownerOf(item) == P then
					found[#found + 1] = GetItemTypeId(item) == FourCC(code) and code or ("other " .. GetItemTypeId(item))
					RemoveItem(item)
				end
			end)
			AT_Equal(table.concat(found, ","), code, code .. " back after the load")
		end
	end)
end

do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local QUIET_X, QUIET_Y = 3500, -10000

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
end

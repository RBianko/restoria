do
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)
	local CREEP = "n019"
	local PILE = "nsog"
	local RISEN = "nsoc"

	local function living(code)
		local result = {}
		local g = CreateGroup()
		GroupEnumUnitsOfPlayer(g, AGGRO, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			if GetUnitTypeId(u) == FourCC(code) and UnitAlive(u) then
				result[#result + 1] = u
			end
		end)
		DestroyGroup(g)
		return result
	end

	local function spawn(code, x, y)
		local u = CreateUnit(AGGRO, FourCC(code), x, y, 0)
		PauseUnit(u, true)
		return u
	end

	AT_Test("creep_respawn_slot_handoff", function()
		CreepRespawn.helper(PILE)
		CreepRespawn.helper(RISEN)
		local creeps = living(CREEP)
		local before = #creeps
		local u = creeps[1]
		local slot = CreepRespawn.slotOf(u)
		AT_Check(slot ~= nil, CREEP .. " has no creep respawn slot")
		local x, y = GetUnitX(u), GetUnitY(u)
		local h = udg_HeroPlayer[1]
		local hx, hy = GetUnitX(h), GetUnitY(h)
		local fog = PK_TestCommandsFog and PK_TestCommandsFog[0]
		if fog then
			FogModifierStop(fog)
		end
		local ok, err = pcall(function()
			KillUnit(u)
			AT_Check(udg_Respmob_baza_timer_life[slot] > 0, "creep death not registered")
			local pile = spawn(PILE, x, y)
			AT_Equal(CreepRespawn.handOff(u, pile), slot, "hand-off to the pile")
			AT_Equal(udg_Respmob_baza_timer_life[slot], 0.00, "hand-off cancels the timer")
			AT_Wait(1)
			local risen = spawn(RISEN, x, y)
			AT_Equal(CreepRespawn.handOff(pile, risen), slot, "hand-off to the risen unit")
			RemoveUnit(pile)
			AT_Wait(6)
			AT_Equal(#living(CREEP), before - 1, "no respawn while a chain link lives")
			AT_Equal(udg_Respmob_baza_timer_life[slot], 0.00, "no timer while a chain link lives")

			local gold = GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD)
			local xp = GetHeroXP(h)
			SetUnitPosition(h, x + 150, y)
			UnitDamageTarget(h, risen, 100000, false, false, ATTACK_TYPE_CHAOS, DAMAGE_TYPE_UNIVERSAL, WEAPON_TYPE_WHOKNOWS)
			AT_Check(AT_WaitUntil(function() return not UnitAlive(risen) end, 2), "risen unit did not die")
			AT_Equal(GetPlayerState(Player(0), PLAYER_STATE_RESOURCE_GOLD), gold, "helper gives no gold")
			AT_Equal(GetHeroXP(h), xp, "helper gives no XP")
			AT_Check(udg_Respmob_baza_timer_life[slot] > 0, "the last link's death starts the timer")
			-- Respmob never respawns a creep on a spot a user player sees.
			SetUnitPosition(h, hx, hy)

			udg_Respmob_baza_timer_life[slot] = math.max(udg_Respmob_gametime, 0.01)
			local back = AT_WaitUntil(function()
				local n = udg_Respmob_baza_unit[slot]
				return n ~= risen and UnitAlive(n) and GetUnitTypeId(n) == FourCC(CREEP)
			end, 15)
			AT_Check(back, CREEP .. " not respawned")
			AT_Equal(#living(CREEP), before, CREEP .. " count after the chain")
			AT_Equal(#living(RISEN) + #living(PILE), 0, "no chain unit left")
			local n = udg_Respmob_baza_unit[slot]
			AT_Check(math.abs(GetUnitX(n) - x) < 1 and math.abs(GetUnitY(n) - y) < 1, "respawned away from its spot")
		end)
		if fog then
			FogModifierStart(fog)
		end
		SetUnitPosition(h, hx, hy)
		if not ok then
			error(err, 0)
		end
	end)
end

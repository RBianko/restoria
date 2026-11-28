do
	local P = Player(0)
	local AGGRO = Player(PLAYER_NEUTRAL_AGGRESSIVE)

	AT_Test("core_spells_register", function()
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) + 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) + 300
		local caster = CreateUnit(P, FourCC("H001"), x, y, 0)
		SetUnitInvulnerable(caster, true)
		local target = CreateUnit(AGGRO, FourCC("hfoo"), x + 200, y, 180)
		BlzSetUnitMaxHP(target, 100000)
		SetWidgetLife(target, 100000)
		PauseUnit(target, true)
		UnitAddAbility(caster, FourCC("AUdc"))
		BlzSetUnitMaxMana(caster, 1000)
		SetUnitState(caster, UNIT_STATE_MANA, 1000)
		local got = nil
		Spells.register("AUdc", function(c, t, level, tx, ty)
			got = {caster = c, target = t, level = level, x = tx, y = ty}
		end)
		AT_Check(IssueTargetOrder(caster, "deathcoil", target), "deathcoil order rejected")
		AT_Check(AT_WaitUntil(function() return got ~= nil end, 5), "Spells handler not called")
		AT_Check(got.caster == caster, "caster")
		AT_Check(got.target == target, "target")
		AT_Equal(got.level, 1, "level")
		AT_Log("INFO spell target point " .. string.format("%.0f,%.0f", got.x, got.y) .. " target unit at " .. string.format("%.0f,%.0f", GetUnitX(target), GetUnitY(target)))
		RemoveUnit(target)
		RemoveUnit(caster)
	end)

	AT_Test("core_events_after_init", function()
		local x, y = GetRectCenterX(gg_rct_HeroSpawn1stVillage) - 300, GetRectCenterY(gg_rct_HeroSpawn1stVillage) - 300
		local u = CreateUnit(P, FourCC("hfoo"), x, y, 0)
		local seen = {}
		Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, function(unit)
			if unit == u then seen[#seen + 1] = "first" end
		end)
		Events.onUnit(EVENT_PLAYER_UNIT_ISSUED_POINT_ORDER, function(unit)
			if unit == u then seen[#seen + 1] = "second" end
		end)
		IssuePointOrder(u, "move", x + 100, y)
		AT_Wait(0.1)
		AT_Equal(table.concat(seen, ","), "first,second", "handler order")
		RemoveUnit(u)
	end)

	AT_Test("core_events_chat", function()
		local got = {}
		Events.onPlayerChat("-coretest", true, function(p, msg) got[#got + 1] = "exact:" .. msg end)
		Events.onPlayerChat("-coreprefix ", false, function(p, msg)
			AT_Check(p == P, "chat player")
			got[#got + 1] = "prefix:" .. msg
		end)
		AT_Chat(P, "-coretest")
		AT_Chat(P, "-coretest more")
		AT_Chat(P, "-coreprefix abc")
		AT_Equal(table.concat(got, ","), "exact:-coretest,prefix:-coreprefix abc", "chat dispatch")
	end)
end

DummyCast = {
	LIFE = 3.00,
}

do
	local DUMMY = "h01T"
	local TIMED_LIFE = FourCC("BTLF")

	-- The dummy (invulnerable, locust, no model, 999999 mana) turns slowly, so it is created facing the target.
	local function dummyFor(source, abilityCode, level, x, y, tx, ty)
		local id = FourCC(abilityCode)
		local dummy = CreateUnit(GetOwningPlayer(source), FourCC(DUMMY), x, y, bj_RADTODEG * Atan2(ty - y, tx - x))
		UnitAddAbility(dummy, id)
		if level > 1 then
			SetUnitAbilityLevel(dummy, id, level)
		end
		-- h01T spawns with 0 mana, so a stock spell with a mana cost is rejected unless the cost is zeroed.
		BlzSetUnitAbilityManaCost(dummy, id, level - 1, 0)
		BlzSetUnitAbilityCooldown(dummy, id, level - 1, 0)
		UnitApplyTimedLife(dummy, TIMED_LIFE, DummyCast.LIFE)
		return dummy
	end

	function DummyCast.target(source, abilityCode, level, order, target)
		local x, y = GetUnitX(source), GetUnitY(source)
		local dummy = dummyFor(source, abilityCode, level, x, y, GetUnitX(target), GetUnitY(target))
		return IssueTargetOrder(dummy, order, target), dummy
	end

	function DummyCast.point(source, abilityCode, level, order, x, y)
		local sx, sy = GetUnitX(source), GetUnitY(source)
		local dummy = dummyFor(source, abilityCode, level, sx, sy, x, y)
		return IssuePointOrder(dummy, order, x, y), dummy
	end

	function DummyCast.instant(source, abilityCode, level, order, x, y)
		local dummy = dummyFor(source, abilityCode, level, x, y, x + 1, y)
		return IssueImmediateOrder(dummy, order), dummy
	end
end

Heal = {
	NO_CRIT = {noCrit = true},
	QUIET = {noCrit = true, quiet = true},
	rules = {},
}

do
	local function show(target, healed, crit)
		local tag
		if crit then
			tag = CreateTextTagUnitBJ("+" .. I2S(healed), target, 0.00, 15.00, 100.00, 75.00, 0.00, 0)
			SetTextTagVelocityBJ(tag, 90.00, GetRandomReal(75.00, 105.00))
		else
			tag = CreateTextTagUnitBJ("+" .. I2S(healed), target, 0.00, 11.00, 5.00, 100.00, 10.00, 0)
			SetTextTagPos(tag, GetUnitX(target) + GetRandomReal(-80.00, 16.00), GetUnitY(target), GetRandomReal(-32.00, 40.00))
			SetTextTagVelocityBJ(tag, GetRandomReal(50.00, 100.00), GetRandomReal(45.00, 135.00))
		end
		SetTextTagPermanent(tag, false)
		SetTextTagLifespan(tag, 2.70)
		SetTextTagFadepoint(tag, 1.10)
	end

	function Heal.showNumber(target, healed)
		local shown = R2I(healed + 0.50)
		if shown > 0 and target ~= nil and UnitAlive(target) then
			show(target, shown, false)
		end
	end

	local appliedHandlers = {}

	-- handler(source, target, healed) runs after every heal that restored life.
	function Heal.onApplied(handler)
		assert(type(handler) == "function", "Heal.onApplied: handler must be a function")
		appliedHandlers[#appliedHandlers + 1] = handler
	end

	-- Units that are not a player's hero (pets, bosses) have no heal power, so their heals stay at the base amount.
	-- opts Heal.NO_CRIT: ticks, item procs and heals taken from damage (lifesteal) never crit. Second result: it crit.
	-- opts Heal.QUIET: no crit and no number; the caller shows a summed one with Heal.showNumber.
	function Heal.apply(source, target, amount, opts)
		if target == nil or not UnitAlive(target) then
			return 0.0
		end
		local power = source ~= nil and Stats.get(source, "healPower") or 0.0
		local factor = nil
		if source ~= nil and Heal.rules.crit ~= nil and amount > 0 and not (opts ~= nil and opts.noCrit) then
			factor = SafeCall(Heal.rules.crit, source)
		end
		local before = GetUnitState(target, UNIT_STATE_LIFE)
		SetUnitState(target, UNIT_STATE_LIFE, before + amount * (1.00 + power) * (factor or 1.00))
		local healed = GetUnitState(target, UNIT_STATE_LIFE) - before
		local shown = R2I(healed + 0.50)
		if shown > 0 and not (opts ~= nil and opts.quiet) then
			show(target, shown, factor ~= nil)
		end
		if healed > 0 then
			for i = 1, #appliedHandlers do
				SafeCall(appliedHandlers[i], source, target, healed)
			end
		end
		return healed, factor ~= nil
	end
end

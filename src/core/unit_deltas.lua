UnitDeltas = {}

do
	-- Only what a source added is ever taken back; items and other scripts changing the same field are left alone.
	function UnitDeltas.newLedger()
		local ledger = {total = 0}
		local amounts = {}

		function ledger.set(key, amount)
			local change = amount - (amounts[key] or 0)
			if amount == 0 then
				amounts[key] = nil
			else
				amounts[key] = amount
			end
			ledger.total = ledger.total + change
			return change
		end

		function ledger.get(key)
			return amounts[key] or 0
		end

		return ledger
	end

	local FIELDS = {
		armor = {
			read = function(u) return BlzGetUnitRealField(u, UNIT_RF_DEFENSE) end,
			write = function(u, value) BlzSetUnitRealField(u, UNIT_RF_DEFENSE, value) end,
		},
		-- Max life is an integer; the current life keeps its share of the maximum.
		maxLife = {
			integer = true,
			read = function(u) return BlzGetUnitMaxHP(u) end,
			write = function(u, value)
				local before = BlzGetUnitMaxHP(u)
				local life = GetWidgetLife(u)
				BlzSetUnitMaxHP(u, value)
				if before > 0 and life > 0.405 then
					SetWidgetLife(u, math.max(life * value / before, 1.00))
				end
			end,
		},
		attackCooldown = {
			read = function(u) return BlzGetUnitAttackCooldown(u, 0) end,
			write = function(u, value) BlzSetUnitAttackCooldown(u, value, 0) end,
		},
		-- On a hero the getter and the setter both count the primary attribute bonus, so a delta still adds up.
		baseDamage = {
			integer = true,
			read = function(u) return BlzGetUnitBaseDamage(u, 0) end,
			write = function(u, value) BlzSetUnitBaseDamage(u, value, 0) end,
		},
		-- GetUnitMoveSpeed is the live speed (slows, items): writing it back would bake them into the base for good.
		moveSpeed = {
			natural = function(u) return GetUnitDefaultMoveSpeed(u) end,
			write = function(u, value) SetUnitMoveSpeed(u, value) end,
		},
	}

	local ledgers = {}
	local timedId = 0
	local watching = false

	local function ledgerOf(unit, field, create)
		local fields = ledgers[unit]
		if fields == nil then
			if not create then
				return nil
			end
			if not watching then
				watching = true
				OnUnitDeindex(function()
					ledgers[GetIndexedUnit()] = nil
				end)
			end
			fields = {}
			ledgers[unit] = fields
		end
		local ledger = fields[field]
		if ledger == nil and create then
			ledger = UnitDeltas.newLedger()
			fields[field] = ledger
		end
		return ledger
	end

	function UnitDeltas.set(unit, key, field, amount)
		local spec = FIELDS[field]
		assert(spec ~= nil, "UnitDeltas: unknown field " .. tostring(field))
		if spec.integer then
			amount = math.floor(amount + 0.5)
		end
		local ledger = ledgerOf(unit, field, amount ~= 0)
		if ledger == nil then
			return 0
		end
		local change = ledger.set(key, amount)
		if change ~= 0 then
			if spec.natural ~= nil then
				spec.write(unit, spec.natural(unit) + ledger.total)
			else
				spec.write(unit, spec.read(unit) + change)
			end
		end
		return change
	end

	function UnitDeltas.get(unit, key, field)
		local ledger = ledgerOf(unit, field, false)
		return ledger ~= nil and ledger.get(key) or 0
	end

	function UnitDeltas.total(unit, field)
		local ledger = ledgerOf(unit, field, false)
		return ledger ~= nil and ledger.total or 0
	end

	function UnitDeltas.base(unit, field)
		local spec = FIELDS[field]
		assert(spec ~= nil, "UnitDeltas: unknown field " .. tostring(field))
		if spec.natural ~= nil then
			return spec.natural(unit)
		end
		return spec.read(unit) - UnitDeltas.total(unit, field)
	end

	-- show = {name, icon, tip, harmful} puts the change on the buff bar of the hero for its duration.
	function UnitDeltas.timed(unit, field, amount, duration, show)
		timedId = timedId + 1
		local key = "timed " .. timedId
		UnitDeltas.set(unit, key, field, amount)
		local timer = CreateTimer()
		local function undo()
			if timer == nil then
				return
			end
			DestroyTimer(timer)
			timer = nil
			if GetUnitTypeId(unit) ~= 0 then
				UnitDeltas.set(unit, key, field, 0)
			end
			if show ~= nil then
				SafeCall(BuffBar.hide, unit, "delta_" .. key)
			end
		end
		TimerStart(timer, duration, false, undo)
		if show ~= nil then
			SafeCall(BuffBar.show, unit, "delta_" .. key, {name = show.name, icon = show.icon, tip = show.tip, harmful = show.harmful, duration = duration})
		end
		return undo
	end
end

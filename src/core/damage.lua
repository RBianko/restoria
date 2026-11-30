Damage = {
	PHYSICAL = "physical",
	ELEMENTAL = "elemental",
	MAX_DEPTH = 8,
}

do
	local beforeHandlers = {}
	local afterHandlers = {}
	local finalHandlers = {}
	local pending = nil
	local depth = 0

	local function runAll(handlers, event)
		for i = 1, #handlers do
			SafeCall(handlers[i], event)
		end
	end

	local function claim(source, target)
		if pending ~= nil and not pending.used and pending.source == source and pending.target == target then
			pending.used = true
			return pending
		end
		return nil
	end

	local function onDamaged()
		if depth >= Damage.MAX_DEPTH then
			return
		end
		local source, target = GetEventDamageSource(), BlzGetEventDamageTarget()
		local isAttack = BlzGetEventIsAttack()
		local original = GetEventDamage()
		local own = claim(source, target)
		local event = {
			source = source,
			target = target,
			amount = original,
			kind = own ~= nil and own.kind or Damage.PHYSICAL,
			isAttack = isAttack,
			isSpell = not isAttack,
		}
		depth = depth + 1
		runAll(beforeHandlers, event)
		runAll(finalHandlers, event)
		if event.amount < 0 then
			event.amount = 0
		end
		if event.amount ~= original then
			BlzSetEventDamage(event.amount)
		end
		if own ~= nil then
			own.landed = event.amount
		end
		runAll(afterHandlers, event)
		depth = depth - 1
	end

	function Damage.onBefore(handler)
		assert(type(handler) == "function", "Damage.onBefore: handler must be a function")
		beforeHandlers[#beforeHandlers + 1] = handler
	end

	-- Runs after every onBefore handler, whenever it was registered: for floors and caps on the final amount.
	function Damage.onFinal(handler)
		assert(type(handler) == "function", "Damage.onFinal: handler must be a function")
		finalHandlers[#finalHandlers + 1] = handler
	end

	function Damage.onAfter(handler)
		assert(type(handler) == "function", "Damage.onAfter: handler must be a function")
		afterHandlers[#afterHandlers + 1] = handler
	end

	-- Physical uses MELEE + NORMAL (armor applies), elemental NORMAL ("Spells") + MAGIC, like the legacy spells.
	-- The second result is the amount the hit landed with after every onBefore handler (0 if no event fired).
	function Damage.deal(source, target, amount, kind)
		kind = kind or Damage.PHYSICAL
		if depth >= Damage.MAX_DEPTH then
			error("Damage.deal: damage nested deeper than " .. Damage.MAX_DEPTH, 2)
		end
		local attackType, damageType = ATTACK_TYPE_MELEE, DAMAGE_TYPE_NORMAL
		if kind == Damage.ELEMENTAL then
			attackType, damageType = ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC
		end
		local outer = pending
		local own = {source = source, target = target, kind = kind, landed = 0.00}
		pending = own
		local dealt = UnitDamageTarget(source, target, amount, false, false, attackType, damageType, WEAPON_TYPE_WHOKNOWS)
		pending = outer
		return dealt, own.landed
	end

	function Damage.init()
		Events.onUnit(EVENT_PLAYER_UNIT_DAMAGED, onDamaged)
	end
end

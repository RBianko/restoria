Damage = {
	PHYSICAL = "physical",
	ELEMENTAL = "elemental",
	MAX_DEPTH = 8,
	NO_CRIT = {noCrit = true},
	rules = {},
}

do
	local beforeHandlers = {}
	local afterHandlers = {}
	local finalHandlers = {}
	local critForcers = {}
	local avoidedHandlers = {}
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

	-- Only attacks and Damage.deal hits crit; other engine damage (stock spells, cleave splash) never does.
	local function critical(event, own)
		local rule = Damage.rules.crit
		if rule == nil or (own == nil and not event.isAttack) or (own ~= nil and own.noCrit) or event.amount <= 0 then
			return
		end
		local forced = false
		for i = 1, #critForcers do
			if SafeCall(critForcers[i], event) == true then
				forced = true
				break
			end
		end
		local factor = SafeCall(rule, event, forced)
		if factor ~= nil then
			event.amount = event.amount * factor
			event.crit = true
		end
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
			crit = false,
		}
		depth = depth + 1
		-- Dodge and parry: an avoided attack lands 0 and runs no onBefore, onFinal or onAfter handler, only onAvoided.
		if own == nil and isAttack and Damage.rules.avoid ~= nil then
			local avoided = SafeCall(Damage.rules.avoid, event)
			if avoided ~= nil then
				event.amount = 0.00
				event.avoided = avoided
				BlzSetEventDamage(0.00)
				runAll(avoidedHandlers, event)
				depth = depth - 1
				return
			end
		end
		critical(event, own)
		runAll(beforeHandlers, event)
		-- Block takes its flat amount off what every onBefore handler left, before the onFinal floors and caps.
		if own == nil and isAttack and Damage.rules.block ~= nil and event.amount > 0 then
			local left = SafeCall(Damage.rules.block, event)
			if left ~= nil and left < event.amount then
				event.blocked = event.amount - left
				event.amount = left
			end
		end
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

	function Damage.onAvoided(handler)
		assert(type(handler) == "function", "Damage.onAvoided: handler must be a function")
		avoidedHandlers[#avoidedHandlers + 1] = handler
	end

	-- predicate(event) returning true makes a hit that may crit a sure crit; it runs before every onBefore handler.
	function Damage.critIf(predicate)
		assert(type(predicate) == "function", "Damage.critIf: predicate must be a function")
		critForcers[#critForcers + 1] = predicate
	end

	-- Physical uses MELEE + NORMAL (armor applies), elemental NORMAL ("Spells") + MAGIC, like the legacy spells.
	-- The second result is the amount the hit landed with after every onBefore handler (0 if no event fired).
	-- opts Damage.NO_CRIT: ticks, item procs, reflected and redirected damage never crit.
	function Damage.deal(source, target, amount, kind, opts)
		kind = kind or Damage.PHYSICAL
		if depth >= Damage.MAX_DEPTH then
			error("Damage.deal: damage nested deeper than " .. Damage.MAX_DEPTH, 2)
		end
		local attackType, damageType = ATTACK_TYPE_MELEE, DAMAGE_TYPE_NORMAL
		if kind == Damage.ELEMENTAL then
			attackType, damageType = ATTACK_TYPE_NORMAL, DAMAGE_TYPE_MAGIC
		end
		local outer = pending
		local own = {source = source, target = target, kind = kind, landed = 0.00, noCrit = opts ~= nil and opts.noCrit == true}
		pending = own
		local dealt = UnitDamageTarget(source, target, amount, false, false, attackType, damageType, WEAPON_TYPE_WHOKNOWS)
		pending = outer
		return dealt, own.landed
	end

	function Damage.init()
		Events.onUnit(EVENT_PLAYER_UNIT_DAMAGED, onDamaged)
	end
end

Spells = {}

do
	local handlers = {}
	local castListeners = {}
	local listening = false

	function Spells.cast(caster, abilityId, target, level, x, y)
		for i = 1, #castListeners do
			SafeCall(castListeners[i], caster, abilityId, target, level, x, y)
		end
	end

	local function onSpellEffect(caster)
		local abilityId = GetSpellAbilityId()
		local entry = handlers[abilityId]
		local target, level = GetSpellTargetUnit(), GetUnitAbilityLevel(caster, abilityId)
		local x, y = GetSpellTargetX(), GetSpellTargetY()
		if entry ~= nil and entry.castTime ~= nil then
			Cast.begin(caster, entry, target, level, x, y)
			return
		end
		if entry ~= nil then
			SafeCall(entry.handler, caster, target, level, x, y)
		end
		Spells.cast(caster, abilityId, target, level, x, y)
	end

	local function listen()
		if not listening then
			listening = true
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_EFFECT, onSpellEffect)
		end
	end

	function Spells.register(abilityId, handler, opts)
		if type(abilityId) == "string" then
			abilityId = FourCC(abilityId)
		end
		assert(type(handler) == "function", "Spells.register: handler must be a function")
		if handlers[abilityId] ~= nil then
			error("Spells.register: ability " .. abilityId .. " registered twice", 2)
		end
		local entry = {id = abilityId, handler = handler}
		if opts ~= nil and opts.castTime ~= nil then
			entry.castTime = opts.castTime
			entry.label = opts.label
			entry.filler = opts.filler
			Cast.define(entry)
		end
		handlers[abilityId] = entry
		listen()
	end

	-- A spell went off: at the effect for instant skills, at the end of the cast for cast-time skills.
	function Spells.onCast(fn)
		assert(type(fn) == "function", "Spells.onCast: fn must be a function")
		castListeners[#castListeners + 1] = fn
		listen()
	end
end

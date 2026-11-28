Spells = {}

do
	local handlers = {}
	local listening = false

	local function onSpellEffect(caster)
		local abilityId = GetSpellAbilityId()
		local handler = handlers[abilityId]
		if handler then
			handler(caster, GetSpellTargetUnit(), GetUnitAbilityLevel(caster, abilityId), GetSpellTargetX(), GetSpellTargetY())
		end
	end

	function Spells.register(abilityId, handler)
		if type(abilityId) == "string" then
			abilityId = FourCC(abilityId)
		end
		assert(type(handler) == "function", "Spells.register: handler must be a function")
		if handlers[abilityId] ~= nil then
			error("Spells.register: ability " .. abilityId .. " registered twice", 2)
		end
		handlers[abilityId] = handler
		if not listening then
			listening = true
			Events.onUnit(EVENT_PLAYER_UNIT_SPELL_EFFECT, onSpellEffect)
		end
	end
end

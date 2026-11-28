-- Trigger: SP_Init
function Trig_SP_InitActions()
	-- --------------------
	-- Spell Power
	SaveReal(YDHT, FourCC("I00H"), 0x7A49924C, 0.05)
	SaveReal(YDHT, FourCC("I000"), 0x7A49924C, 0.10)
	SaveReal(YDHT, FourCC("I031"), 0x7A49924C, 0.15)
	SaveReal(YDHT, FourCC("I02M"), 0x7A49924C, 0.20)
	-- --------------------
	-- --------------------
	-- Heal Power
	SaveReal(YDHT, FourCC("I00H"), 0x8AD50ED0, 0.05)
	SaveReal(YDHT, FourCC("I02G"), 0x8AD50ED0, 0.10)
	SaveReal(YDHT, FourCC("I00B"), 0x8AD50ED0, 0.10)
	-- --------------------
end

function InitTrig_SP_Init()
	gg_trg_SP_Init = CreateTrigger()
	TriggerAddAction(gg_trg_SP_Init, Trig_SP_InitActions)
end

function SpellPower_OnItem(unit, itemTypeId, sign)
	for _, key in ipairs({0x7A49924C, 0x8AD50ED0}) do
		local value = LoadReal(YDHT, itemTypeId, key)
		if value > 0.00 then
			SaveReal(YDHT, GetHandleId(unit), key, LoadReal(YDHT, GetHandleId(unit), key) + sign * value)
		end
	end
end

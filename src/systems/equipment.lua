-- Trigger: Bound Setup
--
-- Default melee game initialization for all players
function Trig_Bound_SetupActions()
	-- IB_FloatingTextLifeTime sets the duration of the Floating Text
	-- IB_FloatingTextLifeTimeFade sets the fading duration of the Floating Text, it is suggested this value should be half the IB_FloatingTextLifeTime value
	-- IB_FloatingTextSpeed sets the speed of the Floating Text
	-- IB_WarningMessage sets the message that would appear for the Floating Text, you should leave a space at end of the message
	-- ----------
	-- DATA CONFIGURABLES
	udg_IB_FloatingTextLifeTime = 3.00
	udg_IB_FloatingTextLifeTimeFade = 1.50
	udg_IB_FloatingTextSpeed = 32.00
	-- END OF DATA CONFIGURABLES
	-- ----------
	-- MISC CONFIGURABLES
	udg_MessageColor = "|cffffcc00"
	udg_IB_WarningMessage = "This item *bound* to: "
	-- END OF MISC CONFIGURABLES
	-- ----------
	udg_PlayerColor[1] = "|CFFFF0303"
	udg_PlayerColor[2] = "|CFF0042FF"
	udg_PlayerColor[3] = "|CFF1CB619"
	udg_PlayerColor[4] = "|CFF540081"
	udg_PlayerColor[5] = "|CFFFFFF01"
	udg_PlayerColor[6] = "|CFFFE8A0E"
	udg_PlayerColor[7] = "|CFF20C000"
	udg_PlayerColor[8] = "|CFFE55BB0"
	udg_PlayerColor[9] = "|CFF959697"
	udg_PlayerColor[10] = "|CFF7EBFF1"
	udg_PlayerColor[11] = "|CFF106246"
	udg_PlayerColor[12] = "|CFF4E2A04"
end

function InitTrig_Bound_Setup()
	gg_trg_Bound_Setup = CreateTrigger()
	TriggerAddAction(gg_trg_Bound_Setup, Trig_Bound_SetupActions)
end


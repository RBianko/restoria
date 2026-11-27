--===========================================================================
-- Trigger: SecretAdd
--===========================================================================
function Trig_SecretAddActions()
	SetUnitInvulnerable(gg_unit_n00F_0106, true)
end

--===========================================================================
function InitTrig_SecretAdd()
	gg_trg_SecretAdd = CreateTrigger()
	TriggerAddAction(gg_trg_SecretAdd, Trig_SecretAddActions)
end


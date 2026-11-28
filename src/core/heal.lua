Heal = {}

-- Heal power is not applied here yet; callers that use it multiply before calling.
function Heal.apply(source, target, amount)
	udg_NextHealSource = source
	udg_NextHealTarget = target
	udg_NextHealAmount = amount
	TriggerExecute(gg_trg_Heal_Unit)
end

function InitAtkDebugCommand()
	if not DEV_MODE then return end
	local trig = CreateTrigger()
	for i = 0, bj_MAX_PLAYERS - 1 do
		TriggerRegisterPlayerChatEvent(trig, Player(i), "-atk", true)
	end
	TriggerAddAction(trig, function()
		local p = GetTriggerPlayer()
		local g = CreateGroup()
		GroupEnumUnitsSelected(g, p, nil)
		ForGroup(g, function()
			local u = GetEnumUnit()
			DisplayTimedTextToPlayer(p, 0, 0, 30, GetUnitName(u)
				.. ": base " .. BlzGetUnitBaseDamage(u, 0)
				.. " (incl. primary " .. R2S(Stats.primaryAttributeDamage(u)) .. ")"
				.. " dice " .. BlzGetUnitDiceNumber(u, 0) .. "d" .. BlzGetUnitDiceSides(u, 0)
				.. " bonus " .. Stats.attackBonus(u)
				.. " = ATK " .. R2S(Stats.attackDamage(u))
				.. " | ARM " .. R2S(BlzGetUnitArmor(u)))
		end)
		DestroyGroup(g)
	end)
end

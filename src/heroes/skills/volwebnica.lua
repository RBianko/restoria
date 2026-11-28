Spells.register("A016", function(caster, target, level)
	local amount = 75.00 + 25.00 * level
	if GetPlayerController(GetOwningPlayer(target)) == GetPlayerController(Player(PLAYER_NEUTRAL_AGGRESSIVE)) then
		UnitDamageTargetBJ(caster, target, amount, ATTACK_TYPE_NORMAL, DAMAGE_TYPE_NORMAL)
	else
		Heal.apply(caster, target, amount)
	end
end)

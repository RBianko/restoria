Damage = {
	PHYSICAL = "physical",
	ELEMENTAL = "elemental",
}

-- The PK engine turns ATTACK_TYPE_NORMAL into magic damage; physical spells use MELEE like the legacy triggers.
function Damage.deal(source, target, amount, kind)
	kind = kind or Damage.PHYSICAL
	local attackType = ATTACK_TYPE_MELEE
	if kind == Damage.ELEMENTAL then
		attackType = ATTACK_TYPE_NORMAL
	end
	PK_DE_DamageTarget(source, target, amount, kind, attackType, WEAPON_TYPE_WHOKNOWS, false)
end

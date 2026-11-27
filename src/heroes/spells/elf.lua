-- Trigger: Elf0 Mana Strike
function Trig_Elf0_Mana_StrikeConditions()
	return GetSpellAbilityId() == FourCC("A01S")
end

function Trig_Elf0_Mana_StrikeActions()
	local ydl_localvar_step = LoadInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76)
	ydl_localvar_step = ydl_localvar_step + 3
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xCFDE6C76, ydl_localvar_step)
	SaveInteger(YDLOC, GetHandleId(GetTriggeringTrigger()), 0xECE825E7, ydl_localvar_step)
	-- //////////
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D, GetTriggerUnit())
	YDTRIGGER_SET_unit(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181, GetSpellTargetUnit())
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D9B99E2, UnitAverageAttackDamage(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D)))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648, I2R(GetUnitAbilityLevel(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), GetSpellAbilityId())))
	-- //////////
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5, 0.00)
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x828322F5)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xD958862E))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221, LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x2D9B99E2))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF, 1.75 + (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xE151D648) * 0.25))
	SaveReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F, (LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xB8043221) * LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x3682E5FF)) + LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x7C8FD00E))
	-- //////////
	PK_DE_DamageTarget(LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0xC303079D), LoadUnitHandle(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x312C4181), LoadReal(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step, 0x9DF2862F), udg_type_physical, ATTACK_TYPE_MELEE, WEAPON_TYPE_WHOKNOWS, false)
	FlushChildHashtable(YDLOC, GetHandleId(GetTriggeringTrigger()) * ydl_localvar_step)
end

function InitTrig_Elf0_Mana_Strike()
	gg_trg_Elf0_Mana_Strike = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Elf0_Mana_Strike, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Elf0_Mana_Strike, Condition(Trig_Elf0_Mana_StrikeConditions))
	TriggerAddAction(gg_trg_Elf0_Mana_Strike, Trig_Elf0_Mana_StrikeActions)
end

-- Trigger: Elf0 Nature Strike
function Trig_Elf0_Nature_StrikeConditions()
	return GetSpellAbilityId() == FourCC("A003")
end

function Trig_Elf0_Nature_StrikeActions()
	local caster = GetTriggerUnit()
	local target = GetSpellTargetUnit()
	local level = GetUnitAbilityLevel(caster, GetSpellAbilityId())
	local stats = GetHeroStr(caster, true) + GetHeroAgi(caster, true) + GetHeroInt(caster, true)
	local spellPower = LoadReal(YDHT, GetHandleId(caster), 0x7A49924C)
	local damage = stats * (0.80 + 0.20 * level) * (spellPower + 1.00)
	local dx = GetUnitX(target) - GetUnitX(caster)
	local dy = GetUnitY(target) - GetUnitY(caster)
	local hit = CreateTimer()
	TimerStart(hit, SquareRoot(dx * dx + dy * dy) / 800.00, false, function()
		PK_DE_DamageTarget(caster, target, damage, udg_type_elemental, ATTACK_TYPE_NORMAL, WEAPON_TYPE_WHOKNOWS, false)
		DestroyTimer(hit)
	end)
end

function InitTrig_Elf0_Nature_Strike()
	gg_trg_Elf0_Nature_Strike = CreateTrigger()
	TriggerRegisterAnyUnitEventBJ(gg_trg_Elf0_Nature_Strike, EVENT_PLAYER_UNIT_SPELL_EFFECT)
	TriggerAddCondition(gg_trg_Elf0_Nature_Strike, Condition(Trig_Elf0_Nature_StrikeConditions))
	TriggerAddAction(gg_trg_Elf0_Nature_Strike, Trig_Elf0_Nature_StrikeActions)
end

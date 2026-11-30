Ultimates = {
	TOME = "I2U1",
	TECH = "R2U0",
	-- Hero level the Ultimate Tome needs for ultimate level n.
	LEVELS = {50, 55, 60},
}

do
	local TOME = FourCC(Ultimates.TOME)
	local TECH = FourCC(Ultimates.TECH)
	local LEARN_EFFECT = "Abilities\\Spells\\Items\\AIam\\AIamTarget.mdl"
	local levels = {}

	-- The next ultimate level a tome gives, or nil and why: "profession", "none", "max" or "level" (plus the hero level needed).
	function Ultimates.plan(profession, current, heroLevel)
		if profession == nil or profession.tier < 2 then
			return nil, "profession"
		end
		if profession.ult == nil then
			return nil, "none"
		end
		local nextLevel = current + 1
		if nextLevel > #Ultimates.LEVELS then
			return nil, "max"
		end
		if heroLevel < Ultimates.LEVELS[nextLevel] then
			return nil, "level", Ultimates.LEVELS[nextLevel]
		end
		return nextLevel
	end

	function Ultimates.message(reason, profession, value)
		if reason == "profession" then
			return "Only tier-2 profession heroes can use the Ultimate Tome."
		elseif reason == "none" then
			return "|cffffcc00" .. GetObjectName(profession.toId) .. "|r has no ultimate yet."
		end
		local name = "|cffffcc00" .. GetAbilityName(profession.ult.id) .. "|r"
		if reason == "max" then
			return name .. " is already at its highest level."
		elseif reason == "level" then
			return name .. " needs hero level " .. value .. " for the next Ultimate Tome."
		elseif reason == "learned" then
			return name .. " is now level " .. value .. "."
		end
		error("Ultimates.message: unknown reason " .. tostring(reason))
	end

	-- 0 = locked: the ability stays on the hero at level 1, dark until the tome is used.
	function Ultimates.level(hero)
		return levels[hero] or 0
	end

	function Ultimates.locked(hero)
		local profession = Professions.of(GetUnitTypeId(hero))
		return profession ~= nil and profession.ult ~= nil and Ultimates.level(hero) == 0
	end

	-- The lock is the player's tech requirement, so it follows the player's one hero.
	local function syncTech(player, unlocked)
		local have = GetPlayerTechCount(player, TECH, true)
		if unlocked and have == 0 then
			SetPlayerTechResearched(player, TECH, 1)
		elseif not unlocked and have > 0 then
			BlzDecPlayerTechResearched(player, TECH, have)
		end
	end

	function Ultimates.set(hero, level)
		local profession = Professions.of(GetUnitTypeId(hero))
		if profession == nil or profession.ult == nil then
			return
		end
		local id = profession.ult.id
		if GetUnitAbilityLevel(hero, id) == 0 then
			UnitAddAbility(hero, id)
		end
		SetUnitAbilityLevel(hero, id, math.max(level, 1))
		levels[hero] = level
		syncTech(GetOwningPlayer(hero), level > 0)
	end

	local function onUse(unit)
		local item = GetManipulatedItem()
		if GetItemTypeId(item) ~= TOME then
			return
		end
		local player = GetOwningPlayer(unit)
		local profession = Professions.of(GetUnitTypeId(unit))
		local nextLevel, reason, need = Ultimates.plan(profession, Ultimates.level(unit), GetHeroLevel(unit))
		if nextLevel == nil then
			DisplayTimedTextToPlayer(player, 0, 0, 20.00, Ultimates.message(reason, profession, need))
			return
		end
		RemoveItem(item)
		Ultimates.set(unit, nextLevel)
		DestroyEffect(AddSpecialEffectTarget(LEARN_EFFECT, unit, "origin"))
		DisplayTimedTextToPlayer(player, 0, 0, 20.00, Ultimates.message("learned", profession, nextLevel))
	end

	function Ultimates.init()
		Events.onUnit(EVENT_PLAYER_UNIT_USE_ITEM, onUse)
		OnUnitDeindex(function()
			levels[GetIndexedUnit()] = nil
		end)
	end
end

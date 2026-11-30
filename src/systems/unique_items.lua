UniqueItems = {
	SEAL = "I03W",
	COLLAR = "I03X",
	FROSTRAGE = "I03Y",
	HUSH = {chance = 10, seconds = 2.00, cooldown = 8.00, scrub = 500.00},
	PACK = {unit = "nwwg", life = 1000, damage = 45},
}

do
	local SILENCE = FourCC("ANsi")
	local SILENCE_BUFF = FourCC("BNsi")
	local FROST_ORB = FourCC("AIob")
	local cooling = {}

	local function holds(unit, code)
		local id = FourCC(code)
		for slot = 0, bj_MAX_INVENTORY - 1 do
			local item = UnitItemInSlot(unit, slot)
			if item ~= nil and GetItemTypeId(item) == id then
				return item
			end
		end
		return nil
	end

	local function isHero(unit)
		return unit ~= nil and unit == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(unit))]
	end

	-- roll is in [0, 100]; a hit puts the holder on cooldown until UniqueItems.hushReady(state, holder).
	function UniqueItems.hushRoll(state, holder, roll)
		if state[holder] or roll > UniqueItems.HUSH.chance then
			return false
		end
		state[holder] = true
		return true
	end

	function UniqueItems.hushReady(state, holder)
		state[holder] = nil
	end

	UniqueItems.random = function()
		return GetRandomReal(0.00, 100.00)
	end

	local function silence(source, target)
		local hush = UniqueItems.HUSH
		local x, y = GetUnitX(target), GetUnitY(target)
		local dummy = CreateUnit(GetOwningPlayer(source), FourCC("h01T"), x, y, 0.00)
		UnitApplyTimedLife(dummy, FourCC("BTLF"), 2.00)
		UnitAddAbility(dummy, SILENCE)
		BlzSetUnitAbilityManaCost(dummy, SILENCE, 0, 0)
		BlzSetUnitAbilityCooldown(dummy, SILENCE, 0, 0.00)
		IssuePointOrder(dummy, "silence", x, y)
		-- Stock Silence ignores runtime duration and area, so the buff is trimmed to the target and to HUSH.seconds by script.
		local t = CreateTimer()
		TimerStart(t, 0.20, false, function()
			local g = CreateGroup()
			GroupEnumUnitsInRange(g, x, y, hush.scrub, nil)
			ForGroup(g, function()
				local u = GetEnumUnit()
				if u ~= target then
					UnitRemoveAbility(u, SILENCE_BUFF)
				end
			end)
			DestroyGroup(g)
			TimerStart(t, math.max(hush.seconds - 0.20, 0.00), false, function()
				UnitRemoveAbility(target, SILENCE_BUFF)
				DestroyTimer(t)
			end)
		end)
	end

	local function onDamage(event)
		local source, target = event.source, event.target
		if not event.isSpell or event.amount <= 0 or not isHero(source) or holds(source, UniqueItems.SEAL) == nil then
			return
		end
		if not UnitAlive(target) or not IsUnitEnemy(target, GetOwningPlayer(source)) or IsUnitType(target, UNIT_TYPE_STRUCTURE) then
			return
		end
		if UniqueItems.hushRoll(cooling, source, UniqueItems.random()) then
			silence(source, target)
			local t = CreateTimer()
			TimerStart(t, UniqueItems.HUSH.cooldown, false, function()
				DestroyTimer(t)
				UniqueItems.hushReady(cooling, source)
			end)
		end
	end

	local function onSummon()
		local summoned, summoner = GetSummonedUnit(), GetSummoningUnit()
		local pack = UniqueItems.PACK
		if GetUnitTypeId(summoned) ~= FourCC(pack.unit) or holds(summoner, UniqueItems.COLLAR) == nil then
			return
		end
		BlzSetUnitMaxHP(summoned, pack.life)
		SetUnitState(summoned, UNIT_STATE_LIFE, pack.life)
		BlzSetUnitDiceNumber(summoned, 1, 0)
		BlzSetUnitDiceSides(summoned, 1, 0)
		BlzSetUnitBaseDamage(summoned, pack.damage - 1, 0)
	end

	-- The stock Orb of Frost carries bonus damage the item's stat budget does not include.
	local function onItemsChanged(unit)
		local item = holds(unit, UniqueItems.FROSTRAGE)
		if item ~= nil then
			local ability = BlzGetItemAbility(item, FROST_ORB)
			if ability ~= nil then
				BlzSetAbilityRealLevelField(ability, ABILITY_RLF_DAMAGE_BONUS_IDAM, 0, 0.00)
			end
		end
	end

	function UniqueItems.init()
		Damage.onAfter(onDamage)
		Events.onUnit(EVENT_PLAYER_UNIT_SUMMON, onSummon)
		Items.onChanged(onItemsChanged)
		OnUnitDeindex(function()
			cooling[GetIndexedUnit()] = nil
		end)
	end
end

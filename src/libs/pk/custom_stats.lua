PK_CSS_AbilitiesList = __jarray(0)
PK_CSS_Power = __jarray(0)
PK_CSS_LastSetWasSuccessful = false

function PK_CSS_SetBonus(u, mode, amount, bonusType)
	local specifyMaxBonusMult = s__PK_CSS_MinMax[(bonusType * 4) + 2]
	local difference = 30 - specifyMaxBonusMult
	local i = specifyMaxBonusMult - 1
	local max = 0
	local min = 0
	local minBase = 0
	local maxState = 0.0
	local uHid = GetHandleId(u)
	local own = LoadInteger(PK_CV, uHid, 32 + bonusType)
	local currentAbility = 0
	local lessThanZero = false
	--prints("own " + I2S(own) + " amount " + I2S(amount), 10)
	-- Если юнита не существует
	PK_CSS_LastSetWasSuccessful = false
	if u == nil then
		return
	end
	-- Если значение 0 и при этом режим не "установить" то ничего не делать
	if (amount == 0) and (mode ~= 0) then
		return
	end
	-- Не существующий вид бонуса
	if (bonusType < 0) or (bonusType > 10) then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, ("|cffff0000[CSS Error]|r Invalid bonus type (" .. I2S(bonusType)) .. ")")
		return
	end
	--
	if mode == 1 then
		amount = amount + own
	elseif mode == 2 then
		amount = -amount + own
	end
	-- Установка мин и макс значений конкретных статов
	--print("бонус тип " + I2S(bonusType))
	minBase = s__PK_CSS_MinMax[(bonusType * 4) + 0]
	min = -minBase
	max = s__PK_CSS_MinMax[(bonusType * 4) + 1] - 1
	--print("Min " + I2S(min))
	--print("Max " + I2S(max))
	-- Если значение больше или меньше чем текущий предел (множитель)
	if amount > max then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((((((("|cffff0000[CSS Error]|r [Amount + Own > Max] Unit: " .. GetUnitName(u)) .. " Amount: ") .. I2S(amount)) .. " Own: ") .. I2S(own)) .. " Max: ") .. I2S(max)) .. " BonusType: ") .. I2S(bonusType))
		return
	elseif amount < min then
		DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((((((("|cffff0000[CSS Error]|r [Amount + Own < Min] Unit: " .. GetUnitName(u)) .. " Amount: ") .. I2S(amount)) .. " Own: ") .. I2S(own)) .. " Min: ") .. I2S(min)) .. " BonusType: ") .. I2S(bonusType))
		return
	end
	-- Проверка здоровья и маны чтобы не упали до 0 или ниже
	if bonusType == 8 then
		maxState = GetUnitState(u, UNIT_STATE_MAX_LIFE)
		if (maxState > 0) and ((amount + maxState) <= 0) then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((("|cffff0000[CSS Error]|r [Amount + Max Hp <= 0] " .. GetUnitName(u)) .. " Max Hp: ") .. R2S(maxState)) .. " Amount: ") .. R2S(amount))
			return
		end
	end
	if bonusType == 9 then
		maxState = GetUnitState(u, UNIT_STATE_MAX_MANA)
		if (maxState > 0) and ((amount + maxState) <= 0) then
			DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, (((("|cffff0000[CSS Error]|r [Amount + Max Mp <= 0] " .. GetUnitName(u)) .. " Max Mp: ") .. R2S(maxState)) .. " Amount: ") .. R2S(amount))
			return
		end
	end
	-- Если итоговое значение юнита = 0 то просто удаляем запись из хеш-таблицы
	if amount == 0 then
		RemoveSavedInteger(PK_CV, uHid, 32 + bonusType)
	else
		SaveInteger(PK_CV, uHid, 32 + bonusType, amount)
	end
	lessThanZero = false
	-- Если значение меньше 0 то добавляем способность с отрицательным бонусом (последняя в списке)
	if amount < 0 then
		i = s__PK_CSS_MinMax[(bonusType * 4) + 3]
		amount = minBase + amount
		lessThanZero = true
	end
	--print("i перед циклом " + I2S(i))
	--print("amount " + I2S(amount))
	-- Добавляем и удаляем нужные для конкретного значения способности циклом
	while true do
		currentAbility = PK_CSS_AbilitiesList[(i + bonusType) + (bonusType * 30)]
		if amount >= PK_CSS_Power[i] then
			UnitAddAbility(u, currentAbility)
			UnitMakeAbilityPermanent(u, true, currentAbility)
			--print("Add: " + GetObjectName(currentAbility))
			amount = amount - PK_CSS_Power[i]
		else
			UnitRemoveAbility(u, currentAbility)
			--print("Remove: " + GetObjectName(currentAbility))
		end
		i = i - 1
		if i < 0 then break end
	end
	--
	currentAbility = PK_CSS_AbilitiesList[((30 * (bonusType + 1)) + bonusType) - difference]
	--print("ищу абилку отнятия в массиве " + I2S(((_PK_CSS_MaxBonusMult * (bonusType + 1)) + bonusType) - difference))
	--print("абилка отнятия " + GetObjectName(currentAbility))
	if lessThanZero then
		UnitAddAbility(u, currentAbility)
		UnitMakeAbilityPermanent(u, true, currentAbility)
		--print("Add: " + GetObjectName(currentAbility))
	else
		UnitRemoveAbility(u, currentAbility)
		--print("Remove: " + GetObjectName(currentAbility))
	end
	PK_CSS_LastSetWasSuccessful = true
end

function PK_CSS_ClearBonus(u, bonusType, removeAbilities)
	if u == nil then
		return
	end
	if (bonusType > 10) or (bonusType < 0) then
		return
	end
	if removeAbilities then
		PK_CSS_SetBonus(u, 0, 0, bonusType)
	else
		RemoveSavedInteger(PK_CV, GetHandleId(u), 32 + bonusType)
	end
end

function PK_CSS_ClearAll(u, removeAbilities)
	local i = 0
	while true do
		if i > 10 then break end
		PK_CSS_ClearBonus(u, i, removeAbilities)
		i = i + 1
	end
end

function PK_CSS_GetBonus(u, bonusType)
	if (bonusType > 10) or (bonusType < 0) then
		return 0
	end
	return LoadInteger(PK_CV, GetHandleId(u), 32 + bonusType)
end

function PK_CSS_GetBonusLimit(bonusType, limit)
	if (bonusType > 10) or (bonusType < 0) then
		return 0
	end
	if limit == 0 then
		return s__PK_CSS_MinMax[(bonusType * 4) + limit]
	else
		return s__PK_CSS_MinMax[(bonusType * 4) + limit] - 1
	end
end

function sc__Bag_getCurrentBag takes unit u returns integer
    set f__arg_unit1=u
    call TriggerEvaluate(st__Bag_getCurrentBag)
 return f__result_integer
endfunction

function sc__Bag_setCurrentBag takes unit u,integer whichBag returns boolean
    set f__arg_unit1=u
    set f__arg_integer1=whichBag
    call TriggerEvaluate(st__Bag_setCurrentBag)
 return f__result_boolean
endfunction

function sc__UnitInventory_getFreeSlot takes unit u returns integer
        local integer i= 0
        local integer max= UnitInventorySize(u)
        loop
            exitwhen i >= max
            if UnitItemInSlot(u, i) == null then
                return i
            endif
            set i=i + 1
        endloop
        return - 1
endfunction

function sc__UnitInventory_getItemSlot takes unit u,item it returns integer
        local integer i= 0
        local integer max= UnitInventorySize(u)
        loop
            exitwhen i >= max
            if UnitItemInSlot(u, i) == it then
                return i
            endif
            set i=i + 1
        endloop
        return - 1
endfunction

function sc__UnitInventory_stackItem takes unit u,item it returns boolean
    set f__arg_unit1=u
    set f__arg_item1=it
    call TriggerEvaluate(st__UnitInventory_stackItem)
 return f__result_boolean
endfunction

function sc__UnitInventory__set_drop_enabled takes boolean flag returns nothing
        set Inventory__drop_enabled_p=flag
endfunction

function sc__InventoryData_isItemOwned takes item it returns boolean
    set f__arg_item1=it
    call TriggerEvaluate(st__InventoryData_isItemOwned)
 return f__result_boolean
endfunction

function sc__InventoryData_getItemVector takes item it returns integer
    set f__arg_item1=it
    call TriggerEvaluate(st__InventoryData_getItemVector)
 return f__result_integer
endfunction

function sc__InventoryData_removeItem takes integer this,item it returns boolean
    set f__arg_this=this
    set f__arg_item1=it
    call TriggerEvaluate(st__InventoryData_removeItem)
 return f__result_boolean
endfunction

function s__InventoryData__allocate takes nothing returns integer
 local integer this=si__InventoryData_F
    if (this!=0) then
        set si__InventoryData_F=si__InventoryData_V[this]
    else
        set si__InventoryData_I=si__InventoryData_I+1
        set this=si__InventoryData_I
    endif
    if (this>8190) then
        return 0
    endif

    set si__InventoryData_V[this]=-1
 return this
endfunction

function s__InventoryData_deallocate takes integer this returns nothing
    if this==null then
        return
    elseif (si__InventoryData_V[this]!=-1) then
        return
    endif
    set si__InventoryData_V[this]=si__InventoryData_F
    set si__InventoryData_F=this
endfunction

function sc__UnitDex_Remove takes unit u,boolean runEvents returns boolean
    set f__arg_unit1=u
    set f__arg_boolean1=runEvents
    call TriggerEvaluate(st__UnitDex_Remove)
 return f__result_boolean
endfunction

function sc___prototype22_execute takes integer i returns nothing

    call TriggerExecute(st___prototype22[i])
endfunction

function sc___prototype22_evaluate takes integer i returns nothing

    call TriggerEvaluate(st___prototype22[i])

endfunction

function YDWEGetForceOfPlayerNull takes player whichPlayer returns force
    local force f= CreateForce()
    call ForceAddPlayer(f, whichPlayer)
    set yd_NullTempForce=f
    set f=null
    return yd_NullTempForce
endfunction

function YDWEGetInventoryIndexOfItemTypeBJNull takes unit whichUnit,integer itemId returns integer
    local integer index= 0
	if itemId != 0 then
		loop
			if GetItemTypeId(UnitItemInSlot(whichUnit, index)) == itemId then
				return index + 1
			endif
			set index=index + 1
			exitwhen index >= bj_MAX_INVENTORY
		endloop
	endif
    return 0
endfunction

function YDWEGetItemOfTypeFromUnitBJNull takes unit whichUnit,integer itemId returns item
    local integer index= 0
    loop
        set yd_NullTempItem=UnitItemInSlot(whichUnit, index)
        if GetItemTypeId(yd_NullTempItem) == itemId then
            return yd_NullTempItem
        endif
        set index=index + 1
        exitwhen index >= bj_MAX_INVENTORY
    endloop
    return null
endfunction

function YDWEGetPlayersAlliesNull takes player whichPlayer returns force
    local force f= CreateForce()
    call ForceEnumAllies(f, whichPlayer, null)
    set yd_NullTempForce=f
    set f=null
    return yd_NullTempForce
endfunction

function YDWEGetPlayersByMapControlNull takes mapcontrol whichControl returns force
    local force f= CreateForce()
    local integer playerIndex
    local player indexPlayer
    set playerIndex=0
    loop
        set indexPlayer=Player(playerIndex)
        if GetPlayerController(indexPlayer) == whichControl then
            call ForceAddPlayer(f, indexPlayer)
        endif
        set playerIndex=playerIndex + 1
        exitwhen playerIndex == bj_MAX_PLAYER_SLOTS
    endloop
    set indexPlayer=null
    set yd_NullTempForce=f
    set f=null
    return yd_NullTempForce
endfunction

function YDWEGetPlayersMatchingNull takes boolexpr filter returns force
    local force f= CreateForce()
    call ForceEnumPlayers(f, filter)
    call DestroyBoolExpr(filter)
    set yd_NullTempForce=f
    set f=null
    return yd_NullTempForce
endfunction

function YDWEGetUnitsInRangeOfLocMatchingNull takes real radius,location whichLocation,boolexpr filter returns group
    local group g= CreateGroup()
    call GroupEnumUnitsInRangeOfLoc(g, whichLocation, radius, filter)
    call DestroyBoolExpr(filter)
    set yd_NullTempGroup=g
    set g=null
    return yd_NullTempGroup
endfunction

function YDWEGetUnitsInRectMatchingNull takes rect r,boolexpr filter returns group
    local group g= CreateGroup()
    call GroupEnumUnitsInRect(g, r, filter)
    call DestroyBoolExpr(filter)
    set yd_NullTempGroup=g
    set g=null
    return yd_NullTempGroup
endfunction

function YDWEGetUnitsOfPlayerMatchingNull takes player whichPlayer,boolexpr filter returns group
    local group g= CreateGroup()
    call GroupEnumUnitsOfPlayer(g, whichPlayer, filter)
    call DestroyBoolExpr(filter)
    set yd_NullTempGroup=g
    set g=null
    return yd_NullTempGroup
endfunction

function YDWEGetUnitsSelectedAllNull takes player whichPlayer returns group
    local group g= CreateGroup()
    call SyncSelections()
    call GroupEnumUnitsSelected(g, whichPlayer, null)
    set yd_NullTempGroup=g
    set g=null
    return yd_NullTempGroup
endfunction

function YDWEMultiboardSetItemStyleBJNull takes multiboard mb,integer col,integer row,boolean showValue,boolean showIcon returns nothing
    local integer curRow= 0
    local integer curCol= 0
    local integer numRows= MultiboardGetRowCount(mb)
    local integer numCols= MultiboardGetColumnCount(mb)
    local multiboarditem mbitem= null
    // Loop over rows, using 1-based index
    loop
        set curRow=curRow + 1
        exitwhen curRow > numRows
        // Apply setting to the requested row, or all rows (if row is 0)
        if ( row == 0 or row == curRow ) then
            // Loop over columns, using 1-based index
            set curCol=0
            loop
                set curCol=curCol + 1
                exitwhen curCol > numCols
                // Apply setting to the requested column, or all columns (if col is 0)
                if ( col == 0 or col == curCol ) then
                    set mbitem=MultiboardGetItem(mb, curRow - 1, curCol - 1)
                    call MultiboardSetItemStyle(mbitem, showValue, showIcon)
                    call MultiboardReleaseItem(mbitem)
                endif
            endloop
        endif
    endloop
    set mbitem=null
endfunction

function YDWEMultiboardSetItemValueBJNull takes multiboard mb,integer col,integer row,string val returns nothing
    local integer curRow= 0
    local integer curCol= 0
    local integer numRows= MultiboardGetRowCount(mb)
    local integer numCols= MultiboardGetColumnCount(mb)
    local multiboarditem mbitem= null
    // Loop over rows, using 1-based index
    loop
        set curRow=curRow + 1
        exitwhen curRow > numRows
        // Apply setting to the requested row, or all rows (if row is 0)
        if ( row == 0 or row == curRow ) then
            // Loop over columns, using 1-based index
            set curCol=0
            loop
                set curCol=curCol + 1
                exitwhen curCol > numCols
                // Apply setting to the requested column, or all columns (if col is 0)
                if ( col == 0 or col == curCol ) then
                    set mbitem=MultiboardGetItem(mb, curRow - 1, curCol - 1)
                    call MultiboardSetItemValue(mbitem, val)
                    call MultiboardReleaseItem(mbitem)
                endif
            endloop
        endif
    endloop
    set mbitem=null
endfunction

function YDWEMultiboardSetItemWidthBJNull takes multiboard mb,integer col,integer row,real width returns nothing
    local integer curRow= 0
    local integer curCol= 0
    local integer numRows= MultiboardGetRowCount(mb)
    local integer numCols= MultiboardGetColumnCount(mb)
    local multiboarditem mbitem= null
    // Loop over rows, using 1-based index
    loop
        set curRow=curRow + 1
        exitwhen curRow > numRows
        // Apply setting to the requested row, or all rows (if row is 0)
        if ( row == 0 or row == curRow ) then
            // Loop over columns, using 1-based index
            set curCol=0
            loop
                set curCol=curCol + 1
                exitwhen curCol > numCols
                // Apply setting to the requested column, or all columns (if col is 0)
                if ( col == 0 or col == curCol ) then
                    set mbitem=MultiboardGetItem(mb, curRow - 1, curCol - 1)
                    call MultiboardSetItemWidth(mbitem, width / 100.0)
                    call MultiboardReleaseItem(mbitem)
                endif
            endloop
        endif
    endloop
    set mbitem=null
endfunction

function YDWETriggerRegisterEnterRectSimpleNull takes trigger trig,rect r returns event
 local integer rHid= GetHandleId(r)
	set yd_NullTempRegion=LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == null then
		set yd_NullTempRegion=CreateRegion()
		call SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		call RegionAddRect(yd_NullTempRegion, r)
		call SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		call SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	endif
    return TriggerRegisterEnterRegion(trig, yd_NullTempRegion, null)
endfunction

function YDWETriggerRegisterLeaveRectSimpleNull takes trigger trig,rect r returns event
 local integer rHid= GetHandleId(r)
	set yd_NullTempRegion=LoadRegionHandle(PK_Stable, rHid, 1)
	if yd_NullTempRegion == null then
		set yd_NullTempRegion=CreateRegion()
		call SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) - 32, GetRectMaxY(r) - 32)
		call RegionAddRect(yd_NullTempRegion, r)
		call SetRect(r, GetRectMinX(r), GetRectMinY(r), GetRectMaxX(r) + 32, GetRectMaxY(r) + 32)
		call SaveRegionHandle(PK_Stable, rHid, 1, yd_NullTempRegion)
	endif
    return TriggerRegisterLeaveRegion(trig, yd_NullTempRegion, null)
endfunction

function PK_CSS_SetBonus takes unit u,integer mode,integer amount,integer bonusType returns nothing
 local integer specifyMaxBonusMult= s__PK_CSS_MinMax[(bonusType)*(4)+2]
 local integer difference= 30 - specifyMaxBonusMult
    local integer i= specifyMaxBonusMult - 1
    local integer max
    local integer min
 local integer minBase
    local real maxState
    local integer uHid= GetHandleId(u)
    local integer own= LoadInteger(PK_CV, uHid, 32 + bonusType)
    local integer currentAbility
    local boolean lessThanZero
    //prints("own " + I2S(own) + " amount " + I2S(amount), 10)
    // Если юнита не существует
	set PK_CSS_LastSetWasSuccessful=false
    if u == null then
        return
    endif
    // Если значение 0 и при этом режим не "установить" то ничего не делать
    if amount == 0 and mode != 0 then
        return
    endif
    // Не существующий вид бонуса
    if bonusType < 0 or bonusType > 10 then
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, "|cffff0000[CSS Error]|r Invalid bonus type (" + I2S(bonusType) + ")")
        return
    endif
    //
    if mode == 1 then // add
set amount=amount + own
    elseif mode == 2 then // distract
set amount=- amount + own
    endif
    // Установка мин и макс значений конкретных статов
	//print("бонус тип " + I2S(bonusType))
	set minBase=s__PK_CSS_MinMax[(bonusType)*(4)+0]
	set min=- minBase
    set max=s__PK_CSS_MinMax[(bonusType)*(4)+1] - 1
	//print("Min " + I2S(min))
	//print("Max " + I2S(max))
    // Если значение больше или меньше чем текущий предел (множитель)
    if amount > max then
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, "|cffff0000[CSS Error]|r [Amount + Own > Max] Unit: " + GetUnitName(u) + " Amount: " + I2S(amount) + " Own: " + I2S(own) + " Max: " + I2S(max) + " BonusType: " + I2S(bonusType))
        return
    elseif amount < min then
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, "|cffff0000[CSS Error]|r [Amount + Own < Min] Unit: " + GetUnitName(u) + " Amount: " + I2S(amount) + " Own: " + I2S(own) + " Min: " + I2S(min) + " BonusType: " + I2S(bonusType))
        return
    endif
    // Проверка здоровья и маны чтобы не упали до 0 или ниже
    if bonusType == 8 then
        set maxState=GetUnitState(u, UNIT_STATE_MAX_LIFE)
        if maxState > 0 and amount + maxState <= 0 then
            call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, "|cffff0000[CSS Error]|r [Amount + Max Hp <= 0] " + GetUnitName(u) + " Max Hp: " + R2S(maxState) + " Amount: " + R2S(amount))
            return
        endif
    endif
    if bonusType == 9 then
        set maxState=GetUnitState(u, UNIT_STATE_MAX_MANA)
        if maxState > 0 and amount + maxState <= 0 then
            call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 10, "|cffff0000[CSS Error]|r [Amount + Max Mp <= 0] " + GetUnitName(u) + " Max Mp: " + R2S(maxState) + " Amount: " + R2S(amount))
            return
        endif
    endif
    // Если итоговое значение юнита = 0 то просто удаляем запись из хеш-таблицы
    if amount == 0 then
        call RemoveSavedInteger(PK_CV, uHid, 32 + bonusType)
    else
        call SaveInteger(PK_CV, uHid, 32 + bonusType, amount)
    endif
    set lessThanZero=false
    // Если значение меньше 0 то добавляем способность с отрицательным бонусом (последняя в списке)
    if amount < 0 then
		set i=s__PK_CSS_MinMax[(bonusType)*(4)+3]
        set amount=minBase + amount
        set lessThanZero=true
    endif
	//print("i перед циклом " + I2S(i))
	//print("amount " + I2S(amount))
    // Добавляем и удаляем нужные для конкретного значения способности циклом
    loop
        set currentAbility=PK_CSS_AbilitiesList[i + bonusType + ( bonusType * 30 )]
        if amount >= PK_CSS_Power[i] then
            call UnitAddAbility(u, currentAbility)
            call UnitMakeAbilityPermanent(u, true, currentAbility)
            //print("Add: " + GetObjectName(currentAbility))
            set amount=amount - PK_CSS_Power[i]
        else
            call UnitRemoveAbility(u, currentAbility)
            //print("Remove: " + GetObjectName(currentAbility))
        endif
        set i=i - 1
        exitwhen i < 0
    endloop
    //
    set currentAbility=PK_CSS_AbilitiesList[( ( 30 * ( bonusType + 1 ) ) + bonusType ) - difference]
	//print("ищу абилку отнятия в массиве " + I2S(((_PK_CSS_MaxBonusMult * (bonusType + 1)) + bonusType) - difference))
    //print("абилка отнятия " + GetObjectName(currentAbility))
    if lessThanZero then
        call UnitAddAbility(u, currentAbility)
        call UnitMakeAbilityPermanent(u, true, currentAbility)
        //print("Add: " + GetObjectName(currentAbility))
    else
        call UnitRemoveAbility(u, currentAbility)
        //print("Remove: " + GetObjectName(currentAbility))
    endif
	set PK_CSS_LastSetWasSuccessful=true
endfunction

function PK_CSS_ClearBonus takes unit u,integer bonusType,boolean removeAbilities returns nothing
    if u == null then
        return
    endif
    if bonusType > 10 or bonusType < 0 then
        return
    endif
    if removeAbilities then
        call PK_CSS_SetBonus(u , 0 , 0 , bonusType)
    else
        call RemoveSavedInteger(PK_CV, GetHandleId(u), 32 + bonusType)
    endif
endfunction

function PK_CSS_ClearAll takes unit u,boolean removeAbilities returns nothing
    local integer i= 0
    loop
        exitwhen i > 10
        call PK_CSS_ClearBonus(u , i , removeAbilities)
        set i=i + 1
    endloop
endfunction

function PK_CSS_GetBonus takes unit u,integer bonusType returns integer
    if bonusType > 10 or bonusType < 0 then
        return 0
    endif
    return LoadInteger(PK_CV, GetHandleId(u), 32 + bonusType)
endfunction

function PK_CSS_GetBonusLimit takes integer bonusType,integer limit returns integer
    if bonusType > 10 or bonusType < 0 then
        return 0
    endif
	if limit == 0 then
		return s__PK_CSS_MinMax[(bonusType)*(4)+limit]
	else
		return s__PK_CSS_MinMax[(bonusType)*(4)+limit] - 1
	endif
endfunction

function PK_DE_SetEventDamage takes real dmg returns nothing
    set PKG_DE_DamageEventAmount=dmg
endfunction

function PK_DE_SetEventDamageType takes string dmgType returns nothing
    set PKG_DE_StringHash=dmgType
    set PKG_DE_NextDamageType=StringHash(PKG_DE_StringHash)
endfunction

function PK_DE_DamageTarget takes unit source,unit target,real dmg,string dmgType,attacktype aType,weapontype wType,boolean antiRecursion returns nothing
    local damagetype damageType
    local string savedStringHash
    local real savedDamage
    if PKG_DE_AntiRecursion then
        return
    endif
    // Сохраняем значения первого эвента.
    // Это нужно чтобы после того как новый урон дойдет до конца, восстановить все данные старого урона и корректно завершить их расчеты
    set savedStringHash=PKG_DE_StringHash
    set savedDamage=PKG_DE_DamageEventAmount
    //print("какой тип сохранил " + savedStringHash)
    //
    set PKG_DE_StringHash=dmgType
    set PKG_DE_NextDamageType=StringHash(PKG_DE_StringHash)
    if aType == ATTACK_TYPE_NORMAL then
        set damageType=DAMAGE_TYPE_MAGIC
    else
        set damageType=DAMAGE_TYPE_NORMAL
    endif
    // Запрещаем рекурсию, больше урон не нанесется пока событие нового урона не дойдет до конца
    set PKG_DE_AntiRecursion=antiRecursion
    call UnitDamageTarget(source, target, dmg, false, false, aType, damageType, wType)
    // Восстанавливаем значения первого эвента
    set PKG_DE_StringHash=savedStringHash
    set PKG_DE_NextDamageType=StringHash(PKG_DE_StringHash)
    //print("какой тип восстановил " + savedStringHash)
    set PKG_DE_DamageEventAmount=savedDamage
    set damageType=null
endfunction

function ClearUnitIndex takes nothing returns nothing
    if GetUnitUserData(PKG_DE_UDexUnits[PKG_DE_UDex]) == 0 then
        set PKG_DE_UnitIndexLock[PKG_DE_UDex]=( PKG_DE_UnitIndexLock[PKG_DE_UDex] - 1 )
        if PKG_DE_UnitIndexLock[PKG_DE_UDex] == 0 then
            set PKG_DE_UDexNext[PKG_DE_UDexPrev[PKG_DE_UDex]]=PKG_DE_UDexNext[PKG_DE_UDex]
            set PKG_DE_UDexPrev[PKG_DE_UDexNext[PKG_DE_UDex]]=PKG_DE_UDexPrev[PKG_DE_UDex]
            set PKG_DE_UDexPrev[PKG_DE_UDex]=0
            set PKG_DE_UnitIndexEvent=0.00
            set PKG_DE_UnitIndexEvent=2.00
            set PKG_DE_UnitIndexEvent=0.00
            set PKG_DE_UDexUnits[PKG_DE_UDex]=null
            set PKG_DE_UDexNext[PKG_DE_UDex]=PKG_DE_UDexRecycle
            set PKG_DE_UDexRecycle=PKG_DE_UDex
        endif
    endif
endfunction

function IndexUnit takes nothing returns boolean
    local integer pdex= PKG_DE_UDex
    local integer ndex
    // -
    // You can customize the following block - if conditions are false the (Matching unit) won't be indexed.
    // -
    if PKG_DE_UnitIndexerEnabled == true and GetUnitUserData(GetFilterUnit()) == 0 then
        set PKG_DE_UDexWasted=( PKG_DE_UDexWasted + 1 )
        if PKG_DE_UDexWasted == 32 then
            set PKG_DE_UDexWasted=0
            set PKG_DE_UDex=PKG_DE_UDexNext[0]
            loop
                exitwhen PKG_DE_UDex == 0
                set ndex=PKG_DE_UDexNext[PKG_DE_UDex]
                call ClearUnitIndex()
                set PKG_DE_UDex=ndex
            endloop
        endif
        if PKG_DE_UDexRecycle == 0 then
            set PKG_DE_UDex=( PKG_DE_UDexGen + 1 )
            set PKG_DE_UDexGen=PKG_DE_UDex
        else
            set PKG_DE_UDex=PKG_DE_UDexRecycle
            set PKG_DE_UDexRecycle=PKG_DE_UDexNext[PKG_DE_UDex]
        endif
        set PKG_DE_UDexUnits[PKG_DE_UDex]=GetFilterUnit()
        call SetUnitUserData(PKG_DE_UDexUnits[PKG_DE_UDex], PKG_DE_UDex)
        set PKG_DE_UDexPrev[PKG_DE_UDexNext[0]]=PKG_DE_UDex
        set PKG_DE_UDexNext[PKG_DE_UDex]=PKG_DE_UDexNext[0]
        set PKG_DE_UDexNext[0]=PKG_DE_UDex
        set PKG_DE_UnitIndexLock[PKG_DE_UDex]=1
        set PKG_DE_UnitIndexEvent=0.00
        set PKG_DE_UnitIndexEvent=1.00
        set PKG_DE_UnitIndexEvent=0.00
        set PKG_DE_UDex=pdex
    endif
        return false
endfunction

function DmgEvResetVars takes nothing returns nothing
    local integer i= PKG_DE_DmgEvRecursionN - 2
    set PKG_DE_DmgEvRecursionN=i + 1
    if i >= 0 then
        set PKG_DE_DamageEventPrevAmt=PKG_DE_LastDmgPrevAmount[i]
        set PKG_DE_DamageEventAmount=PKG_DE_LastDmgValue[i]
        set PKG_DE_DamageEventSource=PKG_DE_LastDmgSource[i]
        set PKG_DE_DamageEventTarget=PKG_DE_LastDmgTarget[i]
        set PKG_DE_IsDamageSpell=PKG_DE_LastDmgWasSpell[i]
        set PKG_DE_DamageEventType=PKG_DE_LastDmgPrevType[i]
    endif
endfunction

function CheckDamagedLifeEvent takes boolean clear returns nothing
    if clear then
        set PKG_DE_NextDamageOverride=false
        set PKG_DE_NextDamageType=0
        set PKG_DE_StringHash=null
    endif
    if PKG_DE_DmgEvTrig != null then
        call DestroyTrigger(PKG_DE_DmgEvTrig)
        set PKG_DE_DmgEvTrig=null
        if PKG_DE_IsDamageSpell then
            call SetWidgetLife(PKG_DE_DamageEventTarget, RMaxBJ(PKG_DE_LastDamageHP, 0.41))
            if PKG_DE_LastDamageHP <= 0.405 then
                if PKG_DE_DamageEventType < 0 then
                    call SetUnitExploded(PKG_DE_DamageEventTarget, true)
                endif
                //Kill the unit
                call DisableTrigger(PKG_DE_DamageEventTrigger)
                call UnitDamageTarget(PKG_DE_DamageEventSource, PKG_DE_DamageEventTarget, - 999, false, false, null, DAMAGE_TYPE_UNIVERSAL, null)
                call EnableTrigger(PKG_DE_DamageEventTrigger)
            endif
        elseif GetUnitAbilityLevel(PKG_DE_DamageEventTarget, PKG_DE_DamageBlockingAbility) > 0 then
            call UnitRemoveAbility(PKG_DE_DamageEventTarget, PKG_DE_DamageBlockingAbility)
            call SetWidgetLife(PKG_DE_DamageEventTarget, PKG_DE_LastDamageHP)
        endif
        if PKG_DE_DamageEventAmount != 0.00 and not PKG_DE_HideDamageFrom[GetUnitUserData(PKG_DE_DamageEventSource)] then
            set PKG_DE_AfterDamageEvent=0.00
            set PKG_DE_AfterDamageEvent=1.00
            set PKG_DE_AfterDamageEvent=0.00
        endif
        call DmgEvResetVars()
    endif
endfunction

function DmgEvOnAOEEnd takes nothing returns nothing
    if PKG_DE_DamageEventAOE > 1 then
        set PKG_DE_AOEDamageEvent=0.00
        set PKG_DE_AOEDamageEvent=1.00
        set PKG_DE_AOEDamageEvent=0.00
        set PKG_DE_DamageEventAOE=1
    endif
    set PKG_DE_DamageEventLevel=1
    set PKG_DE_EnhancedDamageTarget=null
    call GroupClear(PKG_DE_DamageEventAOEGroup)
endfunction

function DmgEvOnExpire takes nothing returns nothing
    set PKG_DE_DmgEvStarted=false
    call CheckDamagedLifeEvent(true)
    //Reset things so they don't perpetuate for AoE/Level target detection
    call DmgEvOnAOEEnd()
    set PKG_DE_DamageEventTarget=null
    set PKG_DE_DamageEventSource=null
endfunction

function PreCheckDamagedLifeEvent takes nothing returns boolean
    call CheckDamagedLifeEvent(true)
    return false
endfunction

function OnUnitDamage takes nothing returns boolean
    local boolean override= PKG_DE_DamageEventOverride
    local integer i
    local integer e= PKG_DE_DamageEventLevel
    local integer a= PKG_DE_DamageEventAOE
    local string s
    local real prevAmount
    local real life
    local real prevLife
    local unit u
    local unit f
    call CheckDamagedLifeEvent(false) //in case the unit state event failed and the 0.00 second timer hasn't yet expired
set i=PKG_DE_DmgEvRecursionN - 1 //Had to be moved here due to false recursion tracking
if i < 0 then
        //Added 25 July 2017 to detect AOE damage or multiple single-target damage
        set u=PKG_DE_DamageEventTarget
        set f=PKG_DE_DamageEventSource
    elseif i < 16 then
        set PKG_DE_LastDmgPrevAmount[i]=PKG_DE_DamageEventPrevAmt
        set PKG_DE_LastDmgValue[i]=PKG_DE_DamageEventAmount
        set PKG_DE_LastDmgSource[i]=PKG_DE_DamageEventSource
        set PKG_DE_LastDmgTarget[i]=PKG_DE_DamageEventTarget
        set PKG_DE_LastDmgWasSpell[i]=PKG_DE_IsDamageSpell
        set PKG_DE_LastDmgPrevType[i]=PKG_DE_DamageEventType
    else
        set s="WARNING: Recursion error when dealing damage! Make sure when you deal damage from within a DamageEvent trigger, do it like this:\n\n"
        set s=s + "Trigger - Turn off (This Trigger)\n"
        set s=s + "Unit - Cause...\n"
        set s=s + "Trigger - Turn on (This Trigger)"
        
        //Delete the next couple of lines to disable the in-game recursion crash warnings
        call ClearTextMessages()
        call DisplayTimedTextToPlayer(GetLocalPlayer(), 0.00, 0.00, 999.00, s)
        return false
    endif
    set PKG_DE_DmgEvRecursionN=i + 2
    set prevAmount=GetEventDamage()
    set PKG_DE_DamageEventTarget=GetTriggerUnit()
    set PKG_DE_DamageEventSource=GetEventDamageSource()
    
    set PKG_DE_DamageEventAmount=prevAmount
    
    set PKG_DE_DamageEventType=PKG_DE_NextDamageType
    set PKG_DE_NextDamageType=0
    set PKG_DE_DamageEventOverride=PKG_DE_NextDamageOverride
    set PKG_DE_NextDamageOverride=false
    
    if i < 0 then
        //Added 25 July 2017 to detect AOE damage or multiple single-target damage
        if PKG_DE_DamageEventType == 0 then
            if f == PKG_DE_DamageEventSource then
                //Source has damaged more than once
                if IsUnitInGroup(PKG_DE_DamageEventTarget, PKG_DE_DamageEventAOEGroup) then
                    //Added 5 August 2017 to improve tracking of enhanced damage against, say, Pulverize
                    set PKG_DE_DamageEventLevel=PKG_DE_DamageEventLevel + 1
                    set PKG_DE_EnhancedDamageTarget=PKG_DE_DamageEventTarget
                else
                    //Multiple targets hit by this source - flag as AOE
                    set PKG_DE_DamageEventAOE=PKG_DE_DamageEventAOE + 1
                endif
            else
                //New damage source - unflag everything
                set u=PKG_DE_DamageEventSource
                set PKG_DE_DamageEventSource=f
                call DmgEvOnAOEEnd()
                set PKG_DE_DamageEventSource=u
            endif
            call GroupAddUnit(PKG_DE_DamageEventAOEGroup, PKG_DE_DamageEventTarget)
        endif
        if not PKG_DE_DmgEvStarted then
            set PKG_DE_DmgEvStarted=true
            call TimerStart(PKG_DE_DmgEvTimer, 0.00, false, function DmgEvOnExpire)
        endif
    endif
    
    if prevAmount == 0.00 then
        if not PKG_DE_HideDamageFrom[GetUnitUserData(PKG_DE_DamageEventSource)] then
            set PKG_DE_DamageEventPrevAmt=0.00
            set PKG_DE_DamageEvent=0.00
            set PKG_DE_DamageEvent=2.00
            set PKG_DE_DamageEvent=0.00
        endif
        call DmgEvResetVars()
    else
        set u=PKG_DE_DamageEventTarget
        set PKG_DE_IsDamageSpell=prevAmount < 0.00
        if PKG_DE_IsDamageSpell then
            set prevAmount=- PKG_DE_DamageEventAmount
            set life=1.00
            if IsUnitType(u, UNIT_TYPE_ETHEREAL) and not IsUnitType(u, UNIT_TYPE_HERO) then
                set life=life * PKG_DE_DAMAGE_FACTOR_ETHEREAL //1.67
endif
            if GetUnitAbilityLevel(u, 'Aegr') > 0 then
                set life=life * PKG_DE_DAMAGE_FACTOR_ELUNES //0.80
endif
            if PKG_DE_DmgEvBracers != 0 and IsUnitType(u, UNIT_TYPE_HERO) then
                //Inline of UnitHasItemOfTypeBJ without the potential handle ID leak.
                set i=6
                loop
                    set i=i - 1
                    if GetItemTypeId(UnitItemInSlot(u, i)) == PKG_DE_DmgEvBracers then
                        set life=life * PKG_DE_DAMAGE_FACTOR_BRACERS //0.67
exitwhen true
                    endif
                    exitwhen i == 0
                endloop
            endif
            set PKG_DE_DamageEventAmount=prevAmount * life
        endif
        set PKG_DE_DamageEventPrevAmt=prevAmount
        set PKG_DE_DamageModifierEvent=0.00
        if not PKG_DE_DamageEventOverride then
            set PKG_DE_DamageModifierEvent=1.00
            if not PKG_DE_DamageEventOverride then
                set PKG_DE_DamageModifierEvent=2.00
                set PKG_DE_DamageModifierEvent=3.00
            endif
        endif
        set PKG_DE_DamageEventOverride=override
        if PKG_DE_DamageEventAmount > 0.00 then
            set PKG_DE_DamageModifierEvent=4.00
        endif
        set PKG_DE_DamageModifierEvent=0.00
        if not PKG_DE_HideDamageFrom[GetUnitUserData(PKG_DE_DamageEventSource)] then
            set PKG_DE_DamageEvent=0.00
            set PKG_DE_DamageEvent=1.00
            set PKG_DE_DamageEvent=0.00
        endif
        call CheckDamagedLifeEvent(true) //in case the unit state event failed from a recursive damage event

        //All events have run and the damage amount is finalized.
        set life=GetWidgetLife(u)
        set PKG_DE_DmgEvTrig=CreateTrigger()
        call TriggerAddCondition(PKG_DE_DmgEvTrig, Filter(function PreCheckDamagedLifeEvent))
        if not PKG_DE_IsDamageSpell then
            if PKG_DE_DamageEventAmount != prevAmount then
                set life=life + prevAmount - PKG_DE_DamageEventAmount
                if GetUnitState(u, UNIT_STATE_MAX_LIFE) < life then
                    set PKG_DE_LastDamageHP=life - prevAmount
                    call UnitAddAbility(u, PKG_DE_DamageBlockingAbility)
                endif
                call SetWidgetLife(u, RMaxBJ(life, 0.42))
            endif
            call TriggerRegisterUnitStateEvent(PKG_DE_DmgEvTrig, u, UNIT_STATE_LIFE, LESS_THAN, RMaxBJ(0.41, life - prevAmount / 2.00))
        else
            set PKG_DE_LastDamageHP=GetUnitState(u, UNIT_STATE_MAX_LIFE)
            set prevLife=life
            if life + prevAmount * 0.75 > PKG_DE_LastDamageHP then
                set life=RMaxBJ(PKG_DE_LastDamageHP - prevAmount / 2.00, 1.00)
                call SetWidgetLife(u, life)
                set life=( life + PKG_DE_LastDamageHP ) / 2.00
            else
                set life=life + prevAmount * 0.50
            endif
            set PKG_DE_LastDamageHP=prevLife - ( prevAmount - ( prevAmount - PKG_DE_DamageEventAmount ) )
            call TriggerRegisterUnitStateEvent(PKG_DE_DmgEvTrig, u, UNIT_STATE_LIFE, GREATER_THAN, life)
        endif
    endif
    set u=null
    set f=null
    return false
endfunction

function CreateDmgEvTrg takes nothing returns nothing
    set PKG_DE_DamageEventTrigger=CreateTrigger()
    call TriggerAddCondition(PKG_DE_DamageEventTrigger, Filter(function OnUnitDamage))
endfunction

function SetupDmgEv takes nothing returns boolean
    local integer i= PKG_DE_UDex
    local unit u
    if PKG_DE_UnitIndexEvent == 1.00 then
        set u=PKG_DE_UDexUnits[i]
        if GetUnitAbilityLevel(u, 'Aloc') == 0 then
            set PKG_DE_UnitDamageRegistered[i]=true
            call TriggerRegisterUnitEvent(PKG_DE_DamageEventTrigger, u, EVENT_UNIT_DAMAGED)
            call UnitAddAbility(u, PKG_DE_SpellDamageAbility)
            call UnitMakeAbilityPermanent(u, true, PKG_DE_SpellDamageAbility)
        endif
        set u=null
    else
        set PKG_DE_HideDamageFrom[i]=false
        if PKG_DE_UnitDamageRegistered[i] then
            set PKG_DE_UnitDamageRegistered[i]=false
            set PKG_DE_DamageEventsWasted=PKG_DE_DamageEventsWasted + 1
            if PKG_DE_DamageEventsWasted == 32 then //After 32 registered units have been removed...
set PKG_DE_DamageEventsWasted=0
                
                //Rebuild the mass EVENT_UNIT_DAMAGED trigger:
                call DestroyTrigger(PKG_DE_DamageEventTrigger)
                call CreateDmgEvTrg()
                set i=PKG_DE_UDexNext[0]
                loop
                    exitwhen i == 0
                    if PKG_DE_UnitDamageRegistered[i] then
                        call TriggerRegisterUnitEvent(PKG_DE_DamageEventTrigger, PKG_DE_UDexUnits[i], EVENT_UNIT_DAMAGED)
                    endif
                    set i=PKG_DE_UDexNext[i]
                endloop
            endif
        endif
    endif
    return false
endfunction

function PK_DamageEventTrigActions takes nothing returns nothing
    local integer i= 0
    loop
        exitwhen i >= AAxPKDamageEngine___DamageEventNumber
        if AAxPKDamageEngine___DamageEventQueue[i] != null and IsTriggerEnabled(AAxPKDamageEngine___DamageEventQueue[i]) and TriggerEvaluate(AAxPKDamageEngine___DamageEventQueue[i]) then
            call TriggerExecute(AAxPKDamageEngine___DamageEventQueue[i])
        endif
        set i=i + 1
    endloop
    set PKG_DE_AntiRecursion=false
endfunction

function PK_AfterDamageEventTrigActions takes nothing returns nothing
    local integer i= 0
    loop
        exitwhen i >= AAxPKDamageEngine___AfterDamageEventNumber
        if AAxPKDamageEngine___AfterDamageEventQueue[i] != null and IsTriggerEnabled(AAxPKDamageEngine___AfterDamageEventQueue[i]) and TriggerEvaluate(AAxPKDamageEngine___AfterDamageEventQueue[i]) then
            call TriggerExecute(AAxPKDamageEngine___AfterDamageEventQueue[i])
        endif
        set i=i + 1
    endloop
endfunction

function PK_DE_Config takes nothing returns nothing
    // -
    // This trigger's conditions let you filter out units you don't want detection for.
    // NOTE: By default, units with Locust will not pass the check.
    // TIP: The unit is called UDexUnits[UDex] and its custom value is UDex
    // -
    // Copy the Cheat Death Ability from Object Editor into your map and set the following variable respectively:
    // -
    set PKG_DE_DamageBlockingAbility='pa16'
    // -
    // Copy the Detect Spell Damage Ability from Object Editor into your map and set the following variable respectively:
    // -
    set PKG_DE_SpellDamageAbility='pa17'
    // -
    // You can add extra classifications here if you want to differentiate between your triggered damage
    // Use DamageTypeExplosive (or any negative value damage type) if you want a unit killed by that damage to explode
    // -
    set PKG_DE_DamageTypeExplosive=- 1
    set PKG_DE_DamageTypeCriticalStrike=1
    set PKG_DE_DamageTypeHeal=2
    set PKG_DE_DamageTypeReduced=3
    set PKG_DE_DamageTypeBlocked=4
    // -
    // Leave the next Set statement disabled if you modified the Spell Damage Reduction item ability to 1.67 reduction
    // Otherwise, if you removed that ability from Runed Bracers, you'll need to enable this line:
    // -
    //set PKG_DE_DmgEvBracers = 'brac'
    // -
    // Set the damage multiplication factor (1.00 being unmodified, increasing in damage over 1.00 and at 0 damage with 0.00)
    // NOTE. With the default values, Runed Bracers is reduces 33%, Elune's Grace reduces 20% and Ethereal increases 67%
    // -
    set PKG_DE_DAMAGE_FACTOR_BRACERS=0.67
    set PKG_DE_DAMAGE_FACTOR_ELUNES=0.80
    set PKG_DE_DAMAGE_FACTOR_ETHEREAL=1.67
    // -
    // Added 25 July 2017 to allow detection of things like Bash or Pulverize or AOE spread
    // -
    set PKG_DE_DamageEventAOE=1
    set PKG_DE_DamageEventLevel=1
    // -
    // Do not enable any of the following lines as they are simply variable declarations to make copying easier
    // -
endfunction

function PK_DE_DamageEvent takes trigger trg returns nothing
    local integer i
    local boolexpr b
    local region re
    local trigger t
    local rect r
    if trg == null then
        set b=null
        set re=null
        set t=null
        set r=null
        return
    endif
    //
    if AAxPKDamageEngine___DamageEventNumber == 0 then
        call PK_DE_Config()
        call InitTrig_Damage_Engine()
        set PK_DamageEventTrigger=CreateTrigger()
        call TriggerRegisterVariableEvent(PK_DamageEventTrigger, "PKG_DE_DamageModifierEvent", EQUAL, 1.00)
        call TriggerAddAction(PK_DamageEventTrigger, function PK_DamageEventTrigActions)
        //
        set i=bj_MAX_PLAYER_SLOTS
        set b=Filter(function IndexUnit)
        set re=CreateRegion()
        set t=CreateTrigger()
        set r=GetWorldBounds()
        call RegionAddRect(re, r)
        call TriggerRegisterEnterRegion(t, re, b)
        call TriggerClearActions(t)
        call TriggerAddAction(t, function ClearUnitIndex)
        set PKG_DE_UnitIndexerEnabled=true
            loop
                set i=i - 1
                call GroupEnumUnitsOfPlayer(bj_lastCreatedGroup, Player(i), b)
                exitwhen i == 0
            endloop
            call RemoveRect(r)
            set re=null
            set r=null
            set t=null
            set b=null
        set PKG_DE_UnitIndexEvent=3.00
        set PKG_DE_UnitIndexEvent=0.00
    endif
    set AAxPKDamageEngine___DamageEventQueue[AAxPKDamageEngine___DamageEventNumber]=trg
    set AAxPKDamageEngine___DamageEventNumber=AAxPKDamageEngine___DamageEventNumber + 1
endfunction

function PK_DE_AfterDamageEvent takes trigger trg returns nothing
    if trg == null then
        return
    endif
    //
    if AAxPKDamageEngine___AfterDamageEventNumber == 0 then
        set PK_AfterDamageEventTrigger=CreateTrigger()
        call TriggerRegisterVariableEvent(PK_AfterDamageEventTrigger, "PKG_DE_DamageEvent", EQUAL, 1.00)
        call TriggerAddAction(PK_AfterDamageEventTrigger, function PK_AfterDamageEventTrigActions)
    endif
    set AAxPKDamageEngine___AfterDamageEventQueue[AAxPKDamageEngine___AfterDamageEventNumber]=trg
    set AAxPKDamageEngine___AfterDamageEventNumber=AAxPKDamageEngine___AfterDamageEventNumber + 1
endfunction

function PK_AfterStart takes nothing returns nothing
 local timer t= GetExpiredTimer()
	set PK_LocalPlayer=GetLocalPlayer()
	call PauseTimer(t)
	call DestroyTimer(t)
	set t=null
endfunction

function PK_MapInit takes nothing returns nothing
 local timer t= CreateTimer()
 local integer i= 0
 local integer i2= 0
 local unit u
 local integer array idx
 local trigger trig
		// Установка мин и макс значений
		// Первый индекс = бонусы
		// Второй индекс 0 = мин 1 = макс 2 = Множитель. 3 = Сколько можно отнять (множитель).
		// Armor
		set s__PK_CSS_MinMax[(0)*(4)+0]= 8388608
		set s__PK_CSS_MinMax[(0)*(4)+1]= 8388608
		set s__PK_CSS_MinMax[(0)*(4)+2]= 23
		set s__PK_CSS_MinMax[(0)*(4)+3]= 22
		// Attack Speed
		set s__PK_CSS_MinMax[(1)*(4)+0]= 8192
		set s__PK_CSS_MinMax[(1)*(4)+1]= 8192
		set s__PK_CSS_MinMax[(1)*(4)+2]= 13
		set s__PK_CSS_MinMax[(1)*(4)+3]= 12
		// Damage
		set s__PK_CSS_MinMax[(2)*(4)+0]= 1073741824
		set s__PK_CSS_MinMax[(2)*(4)+1]= 1073741824
		set s__PK_CSS_MinMax[(2)*(4)+2]= 30
		set s__PK_CSS_MinMax[(2)*(4)+3]= 29
		// Agility
		set s__PK_CSS_MinMax[(3)*(4)+0]= 524288
		set s__PK_CSS_MinMax[(3)*(4)+1]= 8388608
		set s__PK_CSS_MinMax[(3)*(4)+2]= 23
		set s__PK_CSS_MinMax[(3)*(4)+3]= 18
		// Intelligence
		set s__PK_CSS_MinMax[(4)*(4)+0]= 524288
		set s__PK_CSS_MinMax[(4)*(4)+1]= 8388608
		set s__PK_CSS_MinMax[(4)*(4)+2]= 23
		set s__PK_CSS_MinMax[(4)*(4)+3]= 18
		// Strength
		set s__PK_CSS_MinMax[(5)*(4)+0]= 524288
		set s__PK_CSS_MinMax[(5)*(4)+1]= 8388608
		set s__PK_CSS_MinMax[(5)*(4)+2]= 23
		set s__PK_CSS_MinMax[(5)*(4)+3]= 18
		// Health Regen
		set s__PK_CSS_MinMax[(6)*(4)+0]= 8388608
		set s__PK_CSS_MinMax[(6)*(4)+1]= 33554432
		set s__PK_CSS_MinMax[(6)*(4)+2]= 25
		set s__PK_CSS_MinMax[(6)*(4)+3]= 22
		// Mana Regen
		set s__PK_CSS_MinMax[(7)*(4)+0]= 4194304
		set s__PK_CSS_MinMax[(7)*(4)+1]= 4194304
		set s__PK_CSS_MinMax[(7)*(4)+2]= 22
		set s__PK_CSS_MinMax[(7)*(4)+3]= 21
		// Health Bonus
		set s__PK_CSS_MinMax[(8)*(4)+0]= 8388608
		set s__PK_CSS_MinMax[(8)*(4)+1]= 67108864
		set s__PK_CSS_MinMax[(8)*(4)+2]= 26
		set s__PK_CSS_MinMax[(8)*(4)+3]= 22
		// Mana Bonus
		set s__PK_CSS_MinMax[(9)*(4)+0]= 8388608
		set s__PK_CSS_MinMax[(9)*(4)+1]= 67108864
		set s__PK_CSS_MinMax[(9)*(4)+2]= 26
		set s__PK_CSS_MinMax[(9)*(4)+3]= 22
		// Sight Range
		set s__PK_CSS_MinMax[(10)*(4)+0]= 8192
		set s__PK_CSS_MinMax[(10)*(4)+1]= 8192
		set s__PK_CSS_MinMax[(10)*(4)+2]= 13
		set s__PK_CSS_MinMax[(10)*(4)+3]= 12
		set i=0
		loop
			exitwhen i > 30
			if i < 10 then
				set idx[i]=i
			elseif i > 9 and i < 35 then
				set idx[i]='a' - '0' + ( i - 10 )
			elseif i > 34 and i < 60 then
				set idx[i]='A' - '0' + ( i - 35 )
			endif
			set i=i + 1
		endloop
		set i=0
		loop
			exitwhen i > 30
			if i < 27 then // (26) 67108864
set PK_CSS_AbilitiesList[i + 8 + ( 30 * 8 )]='ZxE0' + idx[i]
				set PK_CSS_AbilitiesList[i + 9 + ( 30 * 9 )]='ZxD0' + idx[i]
			endif
			if i < 26 then // (25) 33554432
set PK_CSS_AbilitiesList[i + 6 + ( 30 * 6 )]='ZxJ0' + idx[i]
			endif
			if i < 24 then // (23) 8388608
set PK_CSS_AbilitiesList[i + 0 + ( 30 * 0 )]='ZxA0' + idx[i]
				set PK_CSS_AbilitiesList[i + 3 + ( 30 * 3 )]='ZxG0' + idx[i]
				set PK_CSS_AbilitiesList[i + 4 + ( 30 * 4 )]='ZxH0' + idx[i]
				set PK_CSS_AbilitiesList[i + 5 + ( 30 * 5 )]='ZxF0' + idx[i]
			endif
			if i < 23 then // (22) 4194304
set PK_CSS_AbilitiesList[i + 7 + ( 30 * 7 )]='ZxK0' + idx[i]
			endif
			if i < 14 then // (13) 8192
//print("положил в массив " + I2S(i + 1 + (_PK_CSS_MaxBonusMult * 1)) + " абилку " + GetObjectName(_PK_CSS_AbilId_AttackSpeed + idx[i]))
set PK_CSS_AbilitiesList[i + 1 + ( 30 * 1 )]='ZxI0' + idx[i]
				set PK_CSS_AbilitiesList[i + 10 + ( 30 * 10 )]='ZxC0' + idx[i]
			endif
			// (30) 1073741824 
			set PK_CSS_AbilitiesList[i + 2 + ( 30 * 2 )]='ZxB0' + idx[i]
			//print("В массиве под номером: " + I2S(i + (_PK_CSS_MaxBonusMult * 10) + 1) + " Абилка " + GetObjectName(PK_CSS_AbilitiesList[i + (_PK_CSS_MaxBonusMult * 10) + 1]) )
			set i=i + 1
		endloop
		
		set i=0
		set i2=1
		loop
			exitwhen i > 30
			set PK_CSS_Power[i]=i2
			set i2=i2 * 2
			set i=i + 1
		endloop
	    set u=CreateUnit(Player(PLAYER_NEUTRAL_PASSIVE), 'hfoo', 0, 0, 0.00)
		set i=0
		
		loop
			exitwhen i > 30
			call UnitAddAbility(u, 'ZxE0' + idx[i])
			call UnitAddAbility(u, 'ZxD0' + idx[i])
			call UnitAddAbility(u, 'ZxJ0' + idx[i])
			call UnitAddAbility(u, 'ZxA0' + idx[i])
			call UnitAddAbility(u, 'ZxG0' + idx[i])
			call UnitAddAbility(u, 'ZxH0' + idx[i])
			call UnitAddAbility(u, 'ZxF0' + idx[i])
			call UnitAddAbility(u, 'ZxK0' + idx[i])
			call UnitAddAbility(u, 'ZxI0' + idx[i])
			call UnitAddAbility(u, 'ZxC0' + idx[i])
			call UnitAddAbility(u, 'ZxB0' + idx[i])
			set i=i + 1
		endloop
		call RemoveUnit(u)
		//print("SSSS")
		set Trg_PK_TestCommands=CreateTrigger()
		set i=0
		loop
			exitwhen i > bj_MAX_PLAYERS
			if GetPlayerController(Player(i)) == MAP_CONTROL_USER and GetPlayerSlotState(Player(i)) == PLAYER_SLOT_STATE_PLAYING then
				call TriggerRegisterPlayerUnitEvent(Trg_PK_TestCommands, Player(i), EVENT_PLAYER_UNIT_SELECTED, null)
				call TriggerRegisterPlayerChatEvent(Trg_PK_TestCommands, Player(i), "", false)
				set PK_TestCommandsFog[i]=CreateFogModifierRect(Player(i), FOG_OF_WAR_VISIBLE, bj_mapInitialPlayableArea, true, false)
				call FogModifierStart(PK_TestCommandsFog[i])
				set PK_TestCommandsFogState[i]=true
				set PK_TestCommandsUnit[i]=null
				set PK_TestCommandsControl[i]=false
			endif
			set i=i + 1
		endloop
		call TriggerAddAction(Trg_PK_TestCommands, function PK_TestCommandsActivate)
		call DisplayTimedTextToPlayer(GetLocalPlayer(), 0, 0, 60, "|cff00ff00[Test commands activated]|r |cffffcc00Dont forget turn off before map release.|r\n|cffffcc00You can see list of commands by|r|cff00ff00 -testlist |r|cff00ffff1/2/3/etc|r")
	call TimerStart(t, 0, false, function PK_AfterStart)
	set t=null
	set u=null
endfunction

function YDWEGetUnitsInRangeOfLocAllNull takes real radius,location whichLocation returns group
    return YDWEGetUnitsInRangeOfLocMatchingNull(radius , whichLocation , null)
endfunction

function YDWEGetUnitsInRectAllNull takes rect r returns group
    return YDWEGetUnitsInRectMatchingNull(r , null)
endfunction

function YDWEGetUnitsOfPlayerAllNull takes player whichPlayer returns group
    return YDWEGetUnitsOfPlayerMatchingNull(whichPlayer , null)
endfunction

function RegisterPlayerUnitEvent takes playerunitevent whichEvent,code cb returns nothing
    local integer eventId= GetHandleId(whichEvent)
    local integer index= 0
    loop
        if RegisterNativeEvent(index , eventId) then
            call TriggerRegisterPlayerUnitEvent((RegisterNativeEvent__triggers[(eventId)]), Player(index), whichEvent, null) // INLINED!!
        endif
        set index=index + 1
        exitwhen index == 16
    endloop
    call TriggerAddCondition((RegisterNativeEvent__triggers[(eventId)]), Condition(cb)) // INLINED!!
endfunction

function RegisterPlayerUnitEventForPlayer takes player whichPlayer,playerunitevent whichEvent,code cb returns nothing
    local integer eventId= GetHandleId(whichEvent)
    if RegisterNativeEvent(GetPlayerId(whichPlayer) , eventId) then
        call TriggerRegisterPlayerUnitEvent((RegisterNativeEvent__triggers[(eventId)]), whichPlayer, whichEvent, null) // INLINED!!
    endif
    call TriggerAddCondition((RegisterNativeEvent__triggers[(eventId)]), Condition(cb)) // INLINED!!
endfunction

function GetPlayerUnitEventTrigger takes playerunitevent whichEvent returns trigger
    return (RegisterNativeEvent__triggers[(GetHandleId(whichEvent))]) // INLINED!!
endfunction

function InitGlobals takes nothing returns nothing
    local integer i= 0
    set i=0
    loop
        exitwhen ( i > 7 )
        set udg_ReviveHeroSeconds[i]=CreateTimer()
        set i=i + 1
    endloop
    set udg_UDex=0
    set udg_UDexRecycle=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_UDexNext[i]=0
        set i=i + 1
    endloop
    set udg_UDexGen=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_UDexPrev[i]=0
        set i=i + 1
    endloop
    set udg_UnitIndexEvent=0
    set udg_UnitIndexerEnabled=false
    set udg_UDexWasted=0
    set udg_Spell_TempInt=0
    set udg_Spell_Itemlvl=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Spell_Power[i]=0
        set i=i + 1
    endloop
    set udg_AbilityTempNumber=0
    set udg_Exp_player_group=CreateForce()
    set i=0
    loop
        exitwhen ( i > 7 )
        set udg_HeroLevel[i]=0
        set i=i + 1
    endloop
    set udg_AzusBuff=false
    set udg_Number_Total_Quest=0
    set udg_New_Quest_Message=""
    set udg_Complete_Quest_Message=""
    set udg_End_Quest_Message=""
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Index[i]=0
        set i=i + 1
    endloop
    set udg_Quest_Number=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Name[i]=""
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Description[i]=""
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Icon[i]=""
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Creep_Name[i]=""
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Kills_Total[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Reward_Gold[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Reward_Lumber[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Reward_Exp[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Item_As_a_Reward[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Charges_Item1[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Charges_Item2[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Charges_Item3[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Charges_Item4[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Charges_Item5[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Charges_Item6[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Part[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Kills_Actual[i]=0
        set i=i + 1
    endloop
    set udg_Kills_Message=""
    set udg_PlayerNumber=0
    set udg_ExpGain=0
    set udg_Bounty=0
    set udg_BountyExpGroup=CreateGroup()
    set udg_ExpPoint=0
    set udg_ExpPointR=0
    set udg_ExpGainINT1=0
    set udg_TempInt=0
    set udg_ExpGainINT2=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Reward_Lvl[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_DescriptionR[i]=""
        set i=i + 1
    endloop
    set udg_Quest_DescriptionR_End=""
    set udg_Items_Integer_1=0
    set udg_Items_Integer_2=0
    set udg_Items_Integer_3=0
    set udg_Items_Variable_1=0
    set udg_Items_Variable_2=0
    set udg_Items_Variable_3=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Quest_Dif[i]=""
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 7 )
        set udg_Sovuh7run[i]=0
        set i=i + 1
    endloop
    set udg_Sovuh7runCount=0
    set udg_Respmob_time=0
    set udg_Respmob_time_level=0
    set udg_Respmob_chastota=0
    set udg_Respmob_pleer_resp_int=0
    set udg_Respmob_pleer_game_int=0
    set udg_Respmob_A=0
    set udg_Respmob_pleer_game_group=CreateForce()
    set udg_Respmob_avto_unit_int=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Respmob_baza_angle[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Respmob_baza_timelife[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Respmob_baza_timer_life[i]=0
        set i=i + 1
    endloop
    set udg_Respmob_trigger_boolean=false
    set udg_Respmob_boolen_life=false
    set udg_Respmob_gametime=0
    set udg_Alphabet=""
    set udg_UPPER_CASE_COLOR=""
    set udg_LOWER_CASE_COLOR=""
    set udg_OTHER_CHARS_COLOR=""
    set udg_SavePlayerName=false
    set udg_HeroCount=0
    set udg_ItemCount=0
    set udg_LOAD_VALID=false
    set udg_Compress=""
    set udg_Base=0
    set udg_SAVE_FAIL_REASON=""
    set udg_PreloadName=""
    set udg_SaveCount=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Save[i]=0
        set i=i + 1
    endloop
    set udg_Code=""
    set udg_LoadCount=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Load[i]=0
        set i=i + 1
    endloop
    set udg_RandomNumber=0
    set udg_SovuhCount=0
    set udg_IB_FloatingTextLifeTime=0
    set udg_IB_FloatingTextLifeTimeFade=0
    set udg_IB_FloatingTextSpeed=0
    set udg_MessageColor=""
    set udg_IB_WarningMessage=""
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_PlayerColor[i]=""
        set i=i + 1
    endloop
    set udg_IB_Key=0
    set udg_TempPlayerGroup=CreateForce()
    set udg_IB_IsOwned=false
    set udg_TempForce=CreateForce()
    set udg_TempGroup=CreateGroup()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_VKSetup[i]=0
        set i=i + 1
    endloop
    set udg_DA_Hero_Ability_Level=0
    set udg_DA_Number_of_Charges=0
    set udg_DA_Radius_Level_AoE=0
    set udg_DA_Radius_AoE=0
    set udg_DA_Base_Damage=0
    set udg_DA_Damage_Group=CreateGroup()
    set udg_DA_Loop_Distance=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_MagSurce[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Rune7owner[i]=null
        set i=i + 1
    endloop
    set udg_Recipe_Effect=""
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Recipe_ItemAmount_1[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Recipe_ItemAmount_2[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Recipe_ItemAmount_3[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Recipe_ItemAmount_4[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Recipe_ItemAmount_5[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_Recipe_ItemAmount_6[i]=0
        set i=i + 1
    endloop
    set udg_SP_Value=0
    set udg_SP_Key=0
    set udg_SP_CurrentValue=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_UnitIndexLock[i]=0
        set i=i + 1
    endloop
    set udg_TimeOfGame=0
    set udg_ItemHeroClassCount=0
    set udg_str=""
    set udg_DmgEvN=0
    set udg_DmgEvLife=0
    set udg_DmgTypPrev=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_UnitDamageRegistered[i]=false
        set i=i + 1
    endloop
    set udg_DmgEvTimer=CreateTimer()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_TimerGlobal[i]=CreateTimer()
        set i=i + 1
    endloop
    set udg_ID_Count=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_ID_Chance1[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_ID_Chance3[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_ID_Chance5[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_ID_Chance4[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_ID_Chance2[i]=0
        set i=i + 1
    endloop
    set udg_ID_Random=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance1[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance7[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance2[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance3[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance4[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance5[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance6[i]=0
        set i=i + 1
    endloop
    set udg_IDB_Count=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance9[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance8[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_Chance10[i]=0
        set i=i + 1
    endloop
    set udg_ItemLevel=0
    set udg_VKCheck=false
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_VKColors[i]=""
        set i=i + 1
    endloop
    set udg_VKAble=false
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_VKVotes[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_VKVoted[i]=0
        set i=i + 1
    endloop
    set udg_VKTime=CreateTimer()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_PetShow[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IDB_BossName[i]=""
        set i=i + 1
    endloop
    set udg_AmatistaEggTimer=CreateTimer()
    set udg_NumberofTicks=0
    set udg_CastingBarSize=0
    set udg_BarOffset=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_PlayerColors[i]=""
        set i=i + 1
    endloop
    set udg_LoadingBarText=""
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_BeginCastTime[i]=0
        set i=i + 1
    endloop
    set udg_Temp_Real=0
    set udg_TempReal=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_EndCastTime[i]=0
        set i=i + 1
    endloop
    set udg_TempString=""
    set udg_TempBoolean=false
    set udg_CastingGroup=CreateGroup()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_BossPPL[i]=0
        set i=i + 1
    endloop
    set udg_AmatistaShakle=0
    set udg_AmatistaShakleGroup=CreateGroup()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_BossPhase[i]=0
        set i=i + 1
    endloop
    set udg_damage=0
    set udg_GDD_Event=0
    set udg_GDD_Damage=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_GDD__Integers[i]=0
        set i=i + 1
    endloop
    set udg_GDD__LeftMapGroup=CreateGroup()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_SkillHunger[i]=0
        set i=i + 1
    endloop
    set udg_Skill_padshii3temp=0
    set udg_PlayersCount=0
    set udg_DifficultyLife=0
    set i=0
    loop
        exitwhen ( i > 10 )
        set udg_TeleportDT[i]=DialogCreate()
        set i=i + 1
    endloop
    set udg_HeroExp=0
    set i=0
    loop
        exitwhen ( i > 10 )
        set udg_ItemHeroName[i]=""
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 99 )
        set udg_Channel[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 9 )
        set udg_SpellCalcSource[i]=0
        set i=i + 1
    endloop
    set udg_SpellPower=0
    set udg_SpellCalcResult=0
    set udg_i=0
    set udg_ISS_Param_Ability_Number=0
    set udg_ISS_Param_Item_Type_Number=0
    set udg_ISS_Param_Index=0
    set udg_DTA_TotalDamageDealt=0
    set udg_DTA_Time=0
    set udg_DTA_Interval=0
    set udg_DTA_SpecialEffect=""
    set udg_DTA_EffectAttachmentPoint=""
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DT_Integers[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DT_Damage[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DT_DamagePerInterval[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DT_IntervalReals[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DT_ReachedInterval[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DT_ReachedDamage[i]=0
        set i=i + 1
    endloop
    set udg_Sample_Group=CreateGroup()
    set udg_MapName=""
    set udg_LocalFiles_WarningMessage=""
    set udg_SaveShowCode=false
    set udg_SaveHeroName=false
    set udg_HeroXPConstant=0
    set udg_HeroXPLevelFactor=0
    set udg_HeroXPPrevLevelFactor=0
    set udg_HeroXPRequired=0
    set udg_SaveUnitMaxStat=0
    set udg_SaveUnitTypeMax=0
    set udg_SaveItemTypeMax=0
    set udg_SaveAbilityTypeMax=0
    set udg_SaveLoadEvent=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_SaveValue[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_SaveMaxValue[i]=0
        set i=i + 1
    endloop
    set udg_SaveTempInt=0
    set udg_SaveLoadEvent_Code=""
    set udg_SaveLoad_Slot=0
    set udg_SaveTempString=""
    set udg_SaveTempReal=0
    set udg_SaveLoad_SaveToDisk=false
    set udg_SaveLoad_Directory=""
    set udg_SaveLoad_Alphabet=""
    set udg_SaveLoad_CheckName=false
    set udg_SaveLoad_Security=false
    set udg_SaveLoad_HyphenSpace=0
    set udg_SaveLoad_SeperationChar=""
    set udg_SaveLoad_Lower=""
    set udg_SaveLoad_Number=""
    set udg_SaveLoad_Upper=""
    set udg_SaveLoad_MaxValue=0
    set udg_SaveLoad_HeroCount=0
    set udg_SaveLoad_AbilityCount=0
    set udg_SaveLoad_ItemCount=0
    set udg_SaveLoad_Full=""
    set udg_SaveLoad_Error=""
    set udg_SaveLoad_Base=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_SaveLoad_Char[i]=""
        set i=i + 1
    endloop
    set udg_SaveLoad_Filename=""
    set udg_SaveLoad_Valid=false
    set udg_AbilityLevel=0
    set udg_Bag=0
    set udg_Slot=0
    set i=0
    loop
        exitwhen ( i > 7 )
        set udg_SaveLoad_SpotHero[i]=null
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 7 )
        set udg_SaveLoad_SpotPet[i]=null
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 6 )
        set udg_SkillsLevel_Index[i]=0
        set i=i + 1
    endloop
    set udg_MultiboardPlayers=null
    set i=0
    loop
        exitwhen ( i > 7 )
        set udg_HeroItemLevel[i]=0
        set i=i + 1
    endloop
    set udg_MultiboardIndex=0
    set i=0
    loop
        exitwhen ( i > 5 )
        set udg_RB_Resp_Timer[i]=CreateTimer()
        set i=i + 1
    endloop
    set udg_tempGroup=CreateGroup()
    set udg_Text_Duration=0
    set udg_TextSize_dmg=0
    set udg_TextSize_spells=0
    set udg_DeathEvent=0
    set udg_DamageEvent=0
    set udg_AfterDamageEvent=0
    set udg_HEAL_THRESHOLD=0
    set udg_HEAL_CHECK_INTERVAL=0
    set udg_heal_timer=CreateTimer()
    set udg_REGEN_STRENGTH_VALUE=0
    set udg_REGEN_THRESHOLD=0
    set udg_REGEN_EVENT_INTERVAL=0
    set udg_heal_exitwhen=0
    set udg_heal_count=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_heal_indices[i]=0
        set i=i + 1
    endloop
    set udg_heal_life=0
    set udg_heal_diff=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_heal_lastLife[i]=0
        set i=i + 1
    endloop
    set udg_heal_amount=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_heal_regen[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_regen_buildup[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_regen_timeleft[i]=0
        set i=i + 1
    endloop
    set udg_HealEvent=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_heal_indexRef[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_heal_inSys[i]=false
        set i=i + 1
    endloop
    set udg_heal_check=false
    set udg_NextHealAmount=0
    set udg_DamageEventAmount=0
    set udg_DamageTypeExplosive=0
    set udg_DamageTypeCriticalStrike=0
    set udg_DamageTypeHeal=0
    set udg_DamageTypeReduced=0
    set udg_DamageTypeBlocked=0
    set udg_DmgEvRecursionN=0
    set udg_DamageEventPrevAmt=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_LastDmgPrevAmount[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_LastDmgValue[i]=0
        set i=i + 1
    endloop
    set udg_IsDamageSpell=false
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_LastDmgWasSpell[i]=false
        set i=i + 1
    endloop
    set udg_DamageEventType=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_LastDmgPrevType[i]=0
        set i=i + 1
    endloop
    set udg_DoNotClearNext=false
    set udg_NextDamageOverride=false
    set udg_NextDamageType=0
    set udg_LastDamageHP=0
    set udg_DmgEvStarted=false
    set udg_DmgEvRunning=false
    set udg_DmgEvRecursionLevel=0
    set udg_DamageEventOverride=false
    set udg_DamageModifierEvent=0
    set udg_DmgEvPrevLife=0
    set udg_DamageEventsWasted=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IsUnitAlive[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_IsUnitReincarnating[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DEvRemoved[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DEvBlock[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_CargoTransportGroup[i]=CreateGroup()
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_CEvSpecial[i]=false
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_CEvPrev[i]=0
        set i=i + 1
    endloop
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_CEvNext[i]=0
        set i=i + 1
    endloop
    set udg_CEvUnloadTimer=CreateTimer()
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_CEvBlock[i]=false
        set i=i + 1
    endloop
    set udg_CargoEvent=0
    set i=0
    loop
        exitwhen ( i > 1 )
        set udg_DEvList[i]=0
        set i=i + 1
    endloop
    set udg_UnitTypeEvent=0
    set udg_DEvTimer=CreateTimer()
    set udg_type_elemental="elemental"
    set udg_LevelUpSkills_dialog=DialogCreate()
    set udg_Proff_count=0
    set udg_type_physical="physical"
endfunction

function Unit000025_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('I029', 70)
        call RandomDistAddItem(- 1, 30)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 1
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 2
        call RandomDistReset()
        call RandomDistAddItem('I001', 100)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function Unit000041_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('I00S', 100)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function Unit000155_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 1
        call RandomDistReset()
        call RandomDistAddItem('I029', 75)
        call RandomDistAddItem(- 1, 25)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 2
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 3
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 4
        call RandomDistReset()
        call RandomDistAddItem('I029', 25)
        call RandomDistAddItem(- 1, 75)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 5
        call RandomDistReset()
        call RandomDistAddItem('I019', 100)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function Unit000166_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('I029', 100)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 1
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 2
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
        // Item set 3
        call RandomDistReset()
        call RandomDistAddItem('I029', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function Unit000180_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('modt', 1)
        call RandomDistAddItem(- 1, 99)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function Unit000499_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('kymn', 100)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function Unit000513_DropItems takes nothing returns nothing
    local widget trigWidget= null
    local unit trigUnit= null
    local integer itemID= 0
    local boolean canDrop= true
    set trigWidget=bj_lastDyingWidget
    if ( trigWidget == null ) then
        set trigUnit=GetTriggerUnit()
    endif
    if ( trigUnit != null ) then
        set canDrop=not IsUnitHidden(trigUnit)
        if ( canDrop and GetChangingUnit() != null ) then
            set canDrop=( GetChangingUnitPrevOwner() == Player(PLAYER_NEUTRAL_AGGRESSIVE) )
        endif
    endif
    if ( canDrop ) then
        // Item set 0
        call RandomDistReset()
        call RandomDistAddItem('I002', 50)
        call RandomDistAddItem(- 1, 50)
        set itemID=RandomDistChoose()
        if ( trigUnit != null ) then
            call UnitDropItem(trigUnit, itemID)
        else
            call WidgetDropItem(trigWidget, itemID)
        endif
    endif
    set bj_lastDyingWidget=null
    call DestroyTrigger(GetTriggeringTrigger())
endfunction

function CreateAllDestructables takes nothing returns nothing
    local destructable d
    local trigger t
    local real life
    set gg_dest_B004_12312=CreateDestructable('B004', 2688.0, - 6016.0, 270.000, 1.000, 0)
endfunction

function CreateAllItems takes nothing returns nothing
    local integer itemID
    call CreateItem('I003', 889.7, 5076.1)
    call CreateItem('I004', - 786.8, 1316.6)
    call CreateItem('I00E', - 10086.7, - 7225.6)
    call CreateItem('I00H', - 1901.8, - 6402.1)
    call CreateItem('I00L', - 10037.3, - 7211.3)
    call CreateItem('I00U', - 3992.7, - 4151.1)
    call CreateItem('I00V', - 2090.0, 1106.7)
    call CreateItem('I00W', 1833.0, 641.8)
    call CreateItem('I00X', - 8644.0, - 10546.1)
    call CreateItem('I00Y', 3172.5, - 15191.6)
    call CreateItem('I00Z', - 1839.2, 2351.5)
    call CreateItem('I020', - 5639.9, - 13564.6)
    call CreateItem('I020', 2454.3, 5126.8)
    call CreateItem('I020', 2809.8, - 7802.0)
    call CreateItem('I020', 943.0, - 10598.3)
    call CreateItem('I020', - 1312.4, - 1565.2)
    call CreateItem('I020', - 4744.1, - 5658.0)
    call CreateItem('I02D', - 9330.1, - 7605.4)
    call CreateItem('gold', 1048.2, 5074.1)
    call CreateItem('gold', - 3756.5, - 12889.9)
    call CreateItem('gold', - 757.1, 1684.5)
    call CreateItem('oflg', 21046.7, - 9355.3)
endfunction

function CreateBuildingsForPlayer0 takes nothing returns nothing
    local player p= Player(0)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 480.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer1 takes nothing returns nothing
    local player p= Player(1)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 800.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer2 takes nothing returns nothing
    local player p= Player(2)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 1120.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer3 takes nothing returns nothing
    local player p= Player(3)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 1440.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer4 takes nothing returns nothing
    local player p= Player(4)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 1760.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer5 takes nothing returns nothing
    local player p= Player(5)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 2080.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer6 takes nothing returns nothing
    local player p= Player(6)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'halt', 2400.0, 18400.0, 270.000)
endfunction

function CreateBuildingsForPlayer8 takes nothing returns nothing
    local player p= Player(8)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'nwc2', 22784.0, 14144.0, 270.000)
    set u=CreateUnit(p, 'nwc1', 19008.0, 14272.0, 270.000)
    set u=CreateUnit(p, 'ncaw', 23824.2, 17530.2, 215.784)
    call IssueImmediateOrder(u, "unroot")
    call IssueImmediateOrder(u, "root")
    set u=CreateUnit(p, 'hgtw', 20160.0, 13632.0, 270.000)
    set u=CreateUnit(p, 'hctw', 19712.0, 12096.0, 270.000)
    set u=CreateUnit(p, 'hctw', 19648.0, 12608.0, 270.000)
    set u=CreateUnit(p, 'hgtw', 20608.0, 13056.0, 270.000)
    set u=CreateUnit(p, 'obea', 21952.0, 13568.0, 270.000)
    set u=CreateUnit(p, 'owtw', 22592.0, 12992.0, 270.000)
    set u=CreateUnit(p, 'owtw', 22016.0, 12864.0, 270.000)
    set gg_unit_ncp3_0325=CreateUnit(p, 'ncp3', - 6592.0, - 13504.0, 270.000)
    set u=CreateUnit(p, 'nbfl', 22464.0, 13376.0, 270.000)
    set u=CreateUnit(p, 'owtw', 21376.0, 13056.0, 270.000)
    set u=CreateUnit(p, 'ndfl', 18496.0, 13760.0, 270.000)
    set gg_unit_ncp3_0437=CreateUnit(p, 'ncp3', - 640.0, - 15168.0, 270.000)
    set u=CreateUnit(p, 'oalt', 96.0, - 1888.0, 270.000)
    set u=CreateUnit(p, 'edob', 1856.0, 384.0, 270.000)
endfunction

function CreateUnitsForPlayer8 takes nothing returns nothing
    local player p= Player(8)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set gg_unit_h02D_0001=CreateUnit(p, 'h02D', 149.8, 4957.4, 213.650)
    set u=CreateUnit(p, 'H004', 28253.9, 28646.8, 290.960)
    call SetUnitState(u, UNIT_STATE_MANA, 35)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set gg_unit_h01Q_0026=CreateUnit(p, 'h01Q', - 1499.3, - 8976.2, 11.770)
    set gg_unit_h01P_0028=CreateUnit(p, 'h01P', - 991.5, - 9448.5, 77.650)
    set gg_unit_h005_0030=CreateUnit(p, 'h005', 14.5, 5204.3, 251.870)
    set u=CreateUnit(p, 'H000', 23283.8, - 26543.8, 275.980)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'h02E', 809.4, 489.3, 248.970)
    set u=CreateUnit(p, 'H001', 28053.0, 28496.6, 342.640)
    call SetUnitState(u, UNIT_STATE_MANA, 60)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H002', 28540.3, 28636.5, 239.150)
    call SetUnitState(u, UNIT_STATE_MANA, 60)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H011', 25353.9, - 27089.3, 272.867)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'h01O', - 8856.7, - 10327.2, 325.120)
    set u=CreateUnit(p, 'H00Q', 28024.5, - 26869.5, 265.024)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00C', 28014.5, - 26666.6, 272.521)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00L', 29114.7, - 26644.6, 270.386)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'opeo', 25088.3, - 26377.0, 273.241)
    set u=CreateUnit(p, 'H01A', 26226.1, - 27089.1, 273.898)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00G', 26365.9, - 26643.0, 272.575)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00Z', 28167.2, - 27097.5, 273.380)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00J', 23910.9, - 26668.9, 270.760)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00N', 25349.3, - 26871.3, 265.330)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00Y', 25975.7, - 27089.4, 283.730)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H012', 28418.3, - 27104.6, 276.188)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H003', 23939.8, - 26894.3, 271.080)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00A', 23439.7, - 26671.6, 281.460)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00M', 23161.7, - 26888.9, 267.853)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00O', 23175.5, - 27122.6, 266.518)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H014', 23942.6, - 27090.2, 270.190)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H010', 23681.0, - 27096.6, 271.692)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00U', 26875.5, - 26814.6, 268.080)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 55)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00B', 25331.8, - 26660.6, 278.596)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00F', 24857.7, - 26647.1, 265.726)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 55)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H018', 26495.8, - 27086.7, 276.818)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00P', 23552.5, - 26900.0, 272.450)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00H', 26852.6, - 26620.9, 268.269)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'nbee', 26484.8, - 26361.7, 268.076)
    set u=CreateUnit(p, 'nhef', 28424.8, - 26390.5, 265.007)
    set u=CreateUnit(p, 'H019', 28669.3, - 27096.7, 277.541)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00I', 28794.2, - 26648.0, 275.153)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00W', 28801.1, - 26863.9, 274.949)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00V', 28418.6, - 26860.4, 273.943)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00E', 28412.3, - 26627.6, 272.722)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00D', 25998.6, - 26621.6, 268.680)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'n00V', 576.0, - 9536.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H016', 27009.4, - 27096.9, 259.510)
    call SetHeroLevel(u, 125, false)
    call SetHeroStr(u, 58, true)
    call SetHeroAgi(u, 39, true)
    call SetHeroInt(u, 400, true)
    call SetUnitState(u, UNIT_STATE_MANA, 675)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H001', 23686.7, - 26381.4, 266.875)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H01G', 1309.8, 760.4, 140.990)
    call SetUnitState(u, UNIT_STATE_MANA, 100095)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'efon', 1151.9, 867.3, 264.350)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'H01G', 1008.5, 754.2, 45.244)
    call SetUnitState(u, UNIT_STATE_MANA, 100095)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'H01G', 1165.2, 1029.3, 267.364)
    call SetUnitState(u, UNIT_STATE_MANA, 100095)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set gg_unit_h02A_0101=CreateUnit(p, 'h02A', - 205.3, 5087.4, 266.790)
    set u=CreateUnit(p, 'h01H', - 1497.4, 1708.4, 171.410)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'h01H', - 1458.6, 1605.4, 182.615)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'h01H', - 1605.5, 1680.4, 359.265)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'H00K', 28728.2, 28508.0, 202.760)
    call SetUnitState(u, UNIT_STATE_MANA, 75)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'U004', 28939.2, - 27098.4, 270.490)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 75)
    call SetUnitColor(u, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'h01H', - 1559.4, 1575.6, 0.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'h01J', - 1688.2, 1704.2, 5.385)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'h01J', - 1683.4, 1593.5, 15.090)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'h02F', - 1635.9, - 6658.7, 34.560)
    set u=CreateUnit(p, 'H00X', 25977.1, - 26847.0, 288.970)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 40)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00T', 26356.8, - 26824.3, 279.940)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 55)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H017', 26742.1, - 27105.1, 266.865)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H00S', 24961.1, - 26904.8, 269.551)
    call SetHeroLevel(u, 35, false)
    call SetUnitState(u, UNIT_STATE_MANA, 55)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'H015', 24970.4, - 27104.8, 264.701)
    call SetHeroLevel(u, 70, false)
    call SetUnitState(u, UNIT_STATE_MANA, 55)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'hmpr', 18556.3, 18477.1, 230.740)
    set u=CreateUnit(p, 'Hblm', 18240.8, 18147.4, 81.535)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'hsor', 18414.9, 18091.1, 93.019)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nmed', 23377.8, 17509.3, 332.067)
    call SetUnitState(u, UNIT_STATE_MANA, 35)
    set u=CreateUnit(p, 'Hpb1', 23873.7, 17149.8, 150.107)
    call SetUnitState(u, UNIT_STATE_MANA, 85)
    set u=CreateUnit(p, 'h01I', - 1430.1, 1746.9, 220.762)
    call SetUnitColor(u, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'h01I', - 1359.4, 1656.9, 210.885)
    call SetUnitColor(u, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'nvl2', - 1250.1, - 599.7, 186.817)
    set u=CreateUnit(p, 'h01K', - 1753.9, 1409.5, 58.455)
    set u=CreateUnit(p, 'h01L', - 1288.6, 1427.2, 151.760)
    set gg_unit_h01M_0233=CreateUnit(p, 'h01M', 2219.5, 4479.9, 69.137)
    call SetUnitColor(gg_unit_h01M_0233, ConvertPlayerColor(0))
    set gg_unit_h01M_0234=CreateUnit(p, 'h01M', 2455.5, 4865.6, 234.814)
    call SetUnitColor(gg_unit_h01M_0234, ConvertPlayerColor(0))
    set gg_unit_h01M_0235=CreateUnit(p, 'h01M', 2522.8, 4615.3, 163.048)
    call SetUnitColor(gg_unit_h01M_0235, ConvertPlayerColor(0))
    set gg_unit_h01M_0236=CreateUnit(p, 'h01M', 2173.0, 4833.9, 316.862)
    call SetUnitColor(gg_unit_h01M_0236, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'h02G', 626.2, 4797.6, 262.830)
    set u=CreateUnit(p, 'hrif', - 1.7, 3919.8, 238.462)
    set u=CreateUnit(p, 'hcth', - 100.0, 3770.0, 259.587)
    set u=CreateUnit(p, 'hcth', - 322.2, 3762.9, 269.780)
    set gg_unit_h02C_0245=CreateUnit(p, 'h02C', - 447.8, 5212.1, 299.570)
    set gg_unit_h02I_0246=CreateUnit(p, 'h02I', 799.1, - 6707.3, 206.433)
    set u=CreateUnit(p, 'uktg', 2065.5, 5009.2, 307.720)
    set gg_unit_h021_0252=CreateUnit(p, 'h021', - 861.6, 4387.3, 20.108)
    call SetUnitColor(gg_unit_h021_0252, ConvertPlayerColor(2))
    set gg_unit_h021_0253=CreateUnit(p, 'h021', - 1070.9, - 7324.0, 177.460)
    call SetUnitColor(gg_unit_h021_0253, ConvertPlayerColor(2))
    call UnitAddItemToSlotById(gg_unit_h021_0253, 'bzbe', 0)
    call UnitAddItemToSlotById(gg_unit_h021_0253, 'sclp', 1)
    set u=CreateUnit(p, 'hrif', - 448.8, 3926.0, 238.462)
    set u=CreateUnit(p, 'h006', - 1071.2, 5014.9, 358.550)
    set u=CreateUnit(p, 'H023', 29194.2, - 26856.3, 265.840)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 12312)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'emtg', - 20350.9, - 10034.3, 17.909)
    set u=CreateUnit(p, 'npn5', - 17597.1, - 8841.0, 226.170)
    set u=CreateUnit(p, 'nwzd', - 18466.5, - 8899.8, 315.260)
    set u=CreateUnit(p, 'Efur', - 18009.2, - 8544.3, 279.760)
    call SetUnitState(u, UNIT_STATE_MANA, 90)
    set u=CreateUnit(p, 'enec', - 20646.3, - 8794.1, 355.880)
    set u=CreateUnit(p, 'Hvwd', - 20596.6, - 8557.3, 308.990)
    call SetUnitState(u, UNIT_STATE_MANA, 75)
    set u=CreateUnit(p, 'Hmkg', 19189.4, 13814.8, 221.626)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'Hpal', 18091.2, 13691.8, 346.460)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SelectHeroSkill(u, 'AHad')
    set u=CreateUnit(p, 'hfoo', 19195.3, 13545.5, 114.877)
    set u=CreateUnit(p, 'hfoo', 19006.1, 13377.1, 50.616)
    set u=CreateUnit(p, 'hfoo', 19445.4, 12693.6, 43.156)
    set u=CreateUnit(p, 'hmil', 18205.1, 13282.0, 356.007)
    set u=CreateUnit(p, 'hrtt', 18344.7, 13228.5, 96.108)
    set u=CreateUnit(p, 'hrtt', 18516.2, 13151.0, 91.234)
    set u=CreateUnit(p, 'hpea', 18622.5, 13183.2, 185.858)
    set u=CreateUnit(p, 'hpea', 18440.8, 13276.6, 314.392)
    set u=CreateUnit(p, 'hmtm', 18206.8, 14031.3, 349.595)
    set u=CreateUnit(p, 'hrif', 19824.2, 12234.7, 20.776)
    set u=CreateUnit(p, 'hrif', 19949.2, 12122.6, 45.141)
    set u=CreateUnit(p, 'hrif', 19853.9, 12440.5, 350.016)
    set u=CreateUnit(p, 'Hamg', 20086.5, 13153.7, 303.410)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SelectHeroSkill(u, 'AHab')
    set u=CreateUnit(p, 'hmpr', 20276.3, 13123.2, 191.201)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'hmpr', 20020.4, 13057.6, 28.774)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'hmpr', 18113.6, 13541.4, 57.290)
    call SetUnitState(u, UNIT_STATE_MANA, 200)
    set u=CreateUnit(p, 'Obla', 22458.4, 14003.6, 303.562)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'otbk', 23110.8, 13287.9, 164.952)
    set u=CreateUnit(p, 'opeo', 21797.5, 13513.3, 24.085)
    set u=CreateUnit(p, 'opeo', 22171.0, 13594.2, 169.667)
    set u=CreateUnit(p, 'eshd', 17757.8, 18530.6, 353.740)
    set u=CreateUnit(p, 'ogru', 22198.1, 12790.3, 175.832)
    set u=CreateUnit(p, 'ogru', 21866.6, 13091.4, 234.446)
    set u=CreateUnit(p, 'ogru', 21509.0, 13243.5, 255.415)
    set u=CreateUnit(p, 'Oshd', 22456.9, 12943.9, 182.186)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'oshm', 23170.3, 13610.4, 188.223)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ohwd', 22163.7, 13252.3, 314.372)
    set u=CreateUnit(p, 'osp1', 22303.1, 12938.0, 248.334)
    set gg_unit_h021_0324=CreateUnit(p, 'h021', - 18748.1, - 9299.1, 201.788)
    call SetUnitColor(gg_unit_h021_0324, ConvertPlayerColor(2))
    call UnitAddItemToSlotById(gg_unit_h021_0324, 'bzbe', 0)
    call UnitAddItemToSlotById(gg_unit_h021_0324, 'sclp', 1)
    set u=CreateUnit(p, 'n00V', - 18272.0, - 8832.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'Umal', 23062.8, - 26502.7, 264.660)
    call SetUnitState(u, UNIT_STATE_MANA, 90)
    set u=CreateUnit(p, 'h02H', - 2076.3, 4438.3, 315.180)
    set u=CreateUnit(p, 'Ewrd', 27900.5, - 27093.2, 272.950)
    call SetUnitState(u, UNIT_STATE_MANA, 75)
    set u=CreateUnit(p, 'odkt', 24703.3, - 27124.7, 272.672)
    set u=CreateUnit(p, 'nchw', 24701.9, - 26898.9, 278.610)
    set u=CreateUnit(p, 'even', 27746.3, - 26794.5, 269.198)
    set u=CreateUnit(p, 'espv', 27642.0, - 27028.1, 287.813)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'Ewar', 1639.1, 601.6, 223.348)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'Edem', 1223.1, - 303.9, 76.880)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'Ekee', 1859.7, - 31.4, 165.240)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set gg_unit_h02B_0480=CreateUnit(p, 'h02B', - 439.3, 4709.6, 312.720)
    set u=CreateUnit(p, 'Harf', 23407.2, - 27099.6, 277.830)
    call SetUnitState(u, UNIT_STATE_MANA, 85)
    set gg_unit_ndog_0521=CreateUnit(p, 'ndog', - 1385.3, 227.0, 224.120)
    set gg_unit_nrac_0522=CreateUnit(p, 'nrac', - 2149.9, 124.5, 266.360)
    set gg_unit_nfro_0524=CreateUnit(p, 'nfro', - 1434.7, 4377.4, 290.240)
    set u=CreateUnit(p, 'nvil', - 1418.6, - 1424.4, 62.198)
    set u=CreateUnit(p, 'nvlk', - 2026.3, 661.8, 132.154)
    set u=CreateUnit(p, 'nvlw', - 2399.6, - 465.4, 323.380)
    set u=CreateUnit(p, 'nvk2', - 1941.7, 766.2, 319.931)
    set u=CreateUnit(p, 'nvlw', - 557.9, 2583.3, 342.640)
    set u=CreateUnit(p, 'h022', 1401.8, - 8938.5, 207.250)
    set gg_unit_nech_0746=CreateUnit(p, 'nech', 1574.9, 3043.0, 258.280)
    set u=CreateUnit(p, 'efon', - 1529.5, - 7480.9, 231.434)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'efon', - 1804.2, - 7940.0, 23.827)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set gg_unit_h029_0757=CreateUnit(p, 'h029', 86.3, 4601.3, 205.450)
endfunction

function CreateNeutralHostileBuildings takes nothing returns nothing
    local player p= Player(PLAYER_NEUTRAL_AGGRESSIVE)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'uzg1', 23392.0, 8032.0, 270.000)
    set u=CreateUnit(p, 'uzg1', 23840.0, 6816.0, 270.000)
    set u=CreateUnit(p, 'usap', 24256.0, 7872.0, 270.000)
    set u=CreateUnit(p, 'o001', - 14208.0, - 6912.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 11200.0, - 6016.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 11328.0, - 4096.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 10432.0, - 4864.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 11200.0, - 2752.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 12288.0, - 1984.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 12480.0, - 3264.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 13504.0, - 3968.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 14656.0, - 3520.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 14912.0, - 4480.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 14016.0, - 4864.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 15680.0, - 4480.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 16832.0, - 4352.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 16000.0, - 5184.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 14784.0, - 6016.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 12864.0, - 5760.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 13312.0, - 6848.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 13696.0, - 7872.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 13760.0, - 8000.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 13312.0, - 8384.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 14656.0, - 7680.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 16256.0, - 6144.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 17664.0, - 6272.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 18240.0, - 5568.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 19392.0, - 6144.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 19200.0, - 4992.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 18944.0, - 3712.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 18176.0, - 3712.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 17792.0, - 2944.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 16832.0, - 2688.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 16128.0, - 2048.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 15104.0, - 2048.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'o001', - 13952.0, - 1536.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(12))
endfunction

function CreateNeutralHostile takes nothing returns nothing
    local player p= Player(PLAYER_NEUTRAL_AGGRESSIVE)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'n001', - 3349.0, - 7274.7, 337.372)
    set u=CreateUnit(p, 'n001', - 3311.5, - 7397.9, 351.890)
    set u=CreateUnit(p, 'n001', - 4220.4, - 9680.2, 348.772)
    set u=CreateUnit(p, 'n001', - 3035.2, - 8250.1, 132.104)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 3191.5, - 8252.9, 2.050)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 4669.1, - 6792.6, 328.985)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n002', - 4506.4, - 6712.8, 291.810)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n002', - 3958.1, - 6200.1, 278.380)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 2843.0, - 9601.2, 214.822)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'n001', - 2726.0, - 9674.6, 159.658)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'n002', - 2813.4, - 9845.7, 34.311)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'n002', - 3987.5, - 9534.5, 199.628)
    set u=CreateUnit(p, 'n002', - 3962.6, - 9813.5, 324.810)
    set u=CreateUnit(p, 'n002', - 4694.8, - 8457.6, 26.346)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 4832.3, - 8260.9, 317.416)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 4883.1, - 8561.9, 237.477)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 4832.6, - 7646.7, 14.060)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 4079.0, - 6079.5, 221.433)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 5084.8, - 6193.6, 7.280)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 4898.1, - 6022.6, 307.682)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n00C', - 1681.9, - 16400.2, 303.089)
    set u=CreateUnit(p, 'n004', - 2112.8, - 13780.8, 76.950)
    call IssueImmediateOrder(u, "")
    call IssueImmediateOrder(u, "")
    call IssueImmediateOrder(u, "")
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000025_DropItems)
    set u=CreateUnit(p, 'n001', - 3055.3, - 11100.9, 58.328)
    set u=CreateUnit(p, 'n001', - 4777.2, - 12054.2, 170.315)
    set u=CreateUnit(p, 'n00H', - 8015.7, - 10091.9, 251.397)
    set u=CreateUnit(p, 'n001', - 2705.1, - 6942.5, 276.830)
    set u=CreateUnit(p, 'ngst', 2363.1, - 19921.2, 244.587)
    set u=CreateUnit(p, 'n001', - 2957.5, - 8969.4, 45.030)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n00J', - 18180.2, - 2503.9, 244.959)
    set u=CreateUnit(p, 'n00J', - 18009.1, - 2499.7, 164.141)
    set gg_unit_n00F_0106=CreateUnit(p, 'n00F', - 4996.1, - 11117.3, 82.288)
    set u=CreateUnit(p, 'n00C', 981.2, - 15510.3, 60.482)
    set u=CreateUnit(p, 'n00H', - 6112.5, - 10149.7, 252.491)
    set u=CreateUnit(p, 'n009', - 7943.6, - 7505.1, 264.440)
    set u=CreateUnit(p, 'n00D', 364.7, - 15333.8, 33.893)
    set u=CreateUnit(p, 'n00D', - 1615.3, - 16158.4, 42.736)
    set u=CreateUnit(p, 'n00C', 769.1, - 14050.8, 209.867)
    set u=CreateUnit(p, 'n000', - 12596.3, - 6105.3, 196.712)
    set u=CreateUnit(p, 'n00C', - 1438.1, - 15999.0, 303.089)
    set u=CreateUnit(p, 'n00H', - 6816.2, - 8640.9, 202.495)
    set u=CreateUnit(p, 'n009', - 2664.6, - 16180.0, 174.073)
    set u=CreateUnit(p, 'n007', - 7774.8, - 7662.1, 193.066)
    set u=CreateUnit(p, 'n003', - 6481.2, - 15403.3, 246.396)
    set u=CreateUnit(p, 'n00C', 1554.6, - 14805.8, 159.548)
    set u=CreateUnit(p, 'n00D', 597.1, - 14144.6, 312.025)
    set u=CreateUnit(p, 'n00C', 359.4, - 15163.3, 188.465)
    set u=CreateUnit(p, 'n00C', 869.0, - 15728.8, 110.800)
    set u=CreateUnit(p, 'n00D', 1400.4, - 16109.9, 122.148)
    set u=CreateUnit(p, 'n00D', - 502.2, - 17049.6, 64.536)
    set u=CreateUnit(p, 'n00C', - 767.2, - 15352.3, 139.102)
    set u=CreateUnit(p, 'n00C', - 536.2, - 15532.9, 235.543)
    set u=CreateUnit(p, 'n00C', - 64.1, - 16381.6, 301.057)
    set u=CreateUnit(p, 'n00C', - 189.9, - 16706.5, 49.594)
    set u=CreateUnit(p, 'n00C', - 425.4, - 16749.7, 152.297)
    set u=CreateUnit(p, 'n00C', - 128.8, - 16850.4, 303.089)
    set u=CreateUnit(p, 'n00D', 2388.7, - 15305.9, 55.782)
    set u=CreateUnit(p, 'n00C', 2301.6, - 15036.5, 111.965)
    set u=CreateUnit(p, 'n00C', 2615.4, - 15176.7, 325.491)
    set u=CreateUnit(p, 'n00C', 3070.6, - 13076.1, 189.355)
    set u=CreateUnit(p, 'n00C', 1751.7, - 13396.6, 172.194)
    set u=CreateUnit(p, 'n00C', 1439.8, - 14672.9, 218.261)
    set u=CreateUnit(p, 'n00C', 1622.3, - 13340.0, 174.205)
    set u=CreateUnit(p, 'n00C', 1425.1, - 13454.0, 331.413)
    set u=CreateUnit(p, 'n00C', 2445.0, - 13393.0, 338.763)
    set u=CreateUnit(p, 'n00D', 3568.7, - 13626.0, 172.275)
    set u=CreateUnit(p, 'n00G', - 9802.6, - 9048.0, 47.660)
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000166_DropItems)
    set u=CreateUnit(p, 'n003', - 6673.9, - 15455.0, 275.703)
    set gg_unit_n00N_0152=CreateUnit(p, 'n00N', 2755.7, - 6603.3, 323.500)
    call IssueImmediateOrder(gg_unit_n00N_0152, "bloodluston")
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, gg_unit_n00N_0152, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, gg_unit_n00N_0152, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000155_DropItems)
    set u=CreateUnit(p, 'n00C', 3427.7, - 13467.3, 352.364)
    set u=CreateUnit(p, 'n00J', - 17666.8, - 3061.2, 276.732)
    set u=CreateUnit(p, 'n00C', 487.8, - 16714.3, 81.455)
    set u=CreateUnit(p, 'n003', - 7740.1, - 13137.8, 10.855)
    set u=CreateUnit(p, 'ndrd', - 8921.1, - 5298.8, 328.941)
    set u=CreateUnit(p, 'n009', - 3109.6, - 14720.5, 334.181)
    set u=CreateUnit(p, 'n003', - 7822.2, - 13347.9, 218.338)
    set u=CreateUnit(p, 'n003', - 8914.5, - 13894.5, 100.759)
    set u=CreateUnit(p, 'n003', - 8686.4, - 13984.3, 77.599)
    set u=CreateUnit(p, 'n006', - 7613.5, - 13325.3, 146.947)
    set u=CreateUnit(p, 'n006', - 8909.8, - 14087.8, 253.232)
    set u=CreateUnit(p, 'n006', - 9875.7, - 15229.4, 143.475)
    set u=CreateUnit(p, 'n003', - 9629.9, - 15122.2, 205.484)
    set u=CreateUnit(p, 'n003', - 9747.6, - 15439.2, 243.366)
    set u=CreateUnit(p, 'n003', - 9119.8, - 15652.6, 297.398)
    set u=CreateUnit(p, 'n003', - 7414.9, - 15648.6, 261.285)
    set u=CreateUnit(p, 'n003', - 7422.1, - 15804.8, 313.054)
    set u=CreateUnit(p, 'n006', - 7664.6, - 15666.6, 139.959)
    set u=CreateUnit(p, 'n006', - 5498.5, - 16940.4, 131.547)
    set u=CreateUnit(p, 'n003', - 5702.8, - 16975.6, 107.616)
    set u=CreateUnit(p, 'n003', - 5125.7, - 15660.6, 269.129)
    set u=CreateUnit(p, 'n003', - 6216.9, - 16306.9, 333.885)
    set gg_unit_n008_0180=CreateUnit(p, 'n008', 20205.8, 638.6, 293.320)
    call UnitAddItemToSlotById(gg_unit_n008_0180, 'I013', 0)
    call UnitAddItemToSlotById(gg_unit_n008_0180, 'I007', 1)
    set u=CreateUnit(p, 'n00C', - 545.2, - 15341.8, 235.543)
    set u=CreateUnit(p, 'n00C', - 936.9, - 15311.9, 235.543)
    set u=CreateUnit(p, 'n00H', - 8074.6, - 7626.6, 308.483)
    set u=CreateUnit(p, 'n009', - 2675.6, - 16331.8, 175.424)
    set u=CreateUnit(p, 'n009', - 3954.7, - 15927.9, 248.595)
    set u=CreateUnit(p, 'n009', - 4093.9, - 15834.2, 96.243)
    set u=CreateUnit(p, 'n009', - 3177.5, - 14855.5, 184.158)
    set u=CreateUnit(p, 'n00C', - 1087.6, - 15487.8, 235.543)
    set u=CreateUnit(p, 'n009', - 4811.6, - 14391.1, 93.980)
    set u=CreateUnit(p, 'n00H', - 8941.4, - 8466.8, 70.545)
    set u=CreateUnit(p, 'n007', - 8945.6, - 8248.0, 85.772)
    set u=CreateUnit(p, 'n007', - 9101.2, - 8405.3, 326.701)
    set u=CreateUnit(p, 'n00J', - 17771.2, - 3261.8, 147.408)
    set u=CreateUnit(p, 'n009', - 6621.9, - 11778.1, 147.606)
    set u=CreateUnit(p, 'n009', - 6378.6, - 11611.0, 200.012)
    set u=CreateUnit(p, 'n007', - 6571.8, - 11508.4, 294.900)
    set u=CreateUnit(p, 'n007', - 6325.8, - 9905.7, 275.755)
    set u=CreateUnit(p, 'n007', - 6735.8, - 8828.2, 219.118)
    set u=CreateUnit(p, 'n002', - 2710.9, - 5983.3, 303.592)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n002', - 2850.4, - 6159.0, 329.910)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n00J', - 17811.4, - 3141.3, 50.176)
    set u=CreateUnit(p, 'n00J', - 18659.1, - 3356.4, 157.900)
    set u=CreateUnit(p, 'nane', 1704.8, - 20203.6, 305.697)
    set u=CreateUnit(p, 'n00J', - 18496.7, - 3187.5, 11.151)
    set u=CreateUnit(p, 'n00J', - 18599.0, - 3919.4, 249.408)
    set u=CreateUnit(p, 'ndrd', - 5362.7, - 4387.7, 39.640)
    set u=CreateUnit(p, 'n001', - 1189.9, - 10886.4, 58.328)
    set u=CreateUnit(p, 'n005', - 5097.6, - 9474.3, 288.026)
    set u=CreateUnit(p, 'n005', - 3452.5, - 11045.8, 128.302)
    set u=CreateUnit(p, 'n005', - 2050.4, - 12430.2, 57.977)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 1718.3, - 12239.8, 75.566)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 1530.6, - 12390.2, 102.528)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n001', - 5173.3, - 9708.1, 109.702)
    set u=CreateUnit(p, 'n001', - 3212.1, - 11108.5, 352.496)
    set u=CreateUnit(p, 'n005', - 4405.7, - 12006.1, 48.100)
    set u=CreateUnit(p, 'n007', - 7019.2, - 8763.6, 14.425)
    set u=CreateUnit(p, 'n009', - 6428.3, - 10169.3, 141.585)
    set u=CreateUnit(p, 'n00J', - 18856.6, - 3927.8, 356.594)
    set u=CreateUnit(p, 'n005', - 5025.0, - 6076.4, 288.026)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    call SetUnitAcquireRange(u, 200.0)
    set u=CreateUnit(p, 'n00J', - 18427.6, - 4768.9, 94.430)
    set u=CreateUnit(p, 'n00C', - 929.5, - 15413.4, 106.790)
    set u=CreateUnit(p, 'n00J', - 19129.2, - 4816.4, 92.090)
    set u=CreateUnit(p, 'n00J', - 19291.3, - 4265.0, 45.320)
    set u=CreateUnit(p, 'n00J', - 19282.6, - 4116.0, 92.442)
    set u=CreateUnit(p, 'n00J', - 18635.6, - 4957.4, 175.765)
    set u=CreateUnit(p, 'n00J', - 18909.9, - 5473.6, 34.927)
    set u=CreateUnit(p, 'n00J', - 20158.1, - 6331.4, 247.914)
    set u=CreateUnit(p, 'n00J', - 20098.3, - 6207.0, 39.409)
    set u=CreateUnit(p, 'n00J', - 19658.1, - 6159.3, 288.543)
    set u=CreateUnit(p, 'n007', - 8068.5, - 9935.5, 142.233)
    set u=CreateUnit(p, 'n00J', - 16980.2, - 2718.0, 177.918)
    set u=CreateUnit(p, 'n00J', - 17074.8, - 2482.6, 225.358)
    set u=CreateUnit(p, 'n00J', - 16227.4, - 2508.4, 88.190)
    set u=CreateUnit(p, 'n00J', - 16020.6, - 2522.5, 356.045)
    set u=CreateUnit(p, 'n00J', - 15393.5, - 1878.8, 145.046)
    set u=CreateUnit(p, 'n00J', - 14986.3, - 1926.5, 355.792)
    set u=CreateUnit(p, 'n00J', - 14852.3, - 1540.3, 149.441)
    set u=CreateUnit(p, 'n00J', - 14800.4, - 1343.0, 277.380)
    set u=CreateUnit(p, 'n00J', - 14668.1, - 1459.0, 194.958)
    set u=CreateUnit(p, 'n00J', - 13776.8, - 1423.8, 54.637)
    set u=CreateUnit(p, 'n00J', - 13004.9, - 2013.5, 198.210)
    set u=CreateUnit(p, 'n00J', - 12783.7, - 2005.5, 69.447)
    set u=CreateUnit(p, 'n00J', - 13369.6, - 1717.0, 145.090)
    set u=CreateUnit(p, 'n00J', - 12277.9, - 2746.1, 298.782)
    set u=CreateUnit(p, 'n00J', - 12400.0, - 2588.0, 177.204)
    set u=CreateUnit(p, 'n00J', - 11316.8, - 3425.2, 56.449)
    set u=CreateUnit(p, 'n00J', - 11111.9, - 3284.8, 256.703)
    set u=CreateUnit(p, 'n00J', - 11021.3, - 4001.0, 46.177)
    set u=CreateUnit(p, 'n00J', - 10833.6, - 3919.6, 276.435)
    set u=CreateUnit(p, 'n00J', - 10907.2, - 5021.9, 192.673)
    set u=CreateUnit(p, 'n00J', - 10679.7, - 4997.2, 289.971)
    set u=CreateUnit(p, 'n00J', - 10980.8, - 3835.6, 313.186)
    set u=CreateUnit(p, 'n00J', - 13008.9, - 3443.9, 130.379)
    set u=CreateUnit(p, 'n00J', - 13131.8, - 3298.9, 4.043)
    set u=CreateUnit(p, 'n00J', - 13831.8, - 3714.7, 100.638)
    set u=CreateUnit(p, 'n00J', - 14008.9, - 3684.5, 207.516)
    set u=CreateUnit(p, 'n00J', - 14042.6, - 3480.6, 222.623)
    set u=CreateUnit(p, 'n00J', - 14767.0, - 3792.3, 352.595)
    set u=CreateUnit(p, 'n00J', - 14840.9, - 4097.5, 193.728)
    set u=CreateUnit(p, 'n00J', - 14953.6, - 3910.8, 81.301)
    set u=CreateUnit(p, 'n00J', - 14147.7, - 4683.6, 121.853)
    set u=CreateUnit(p, 'n00J', - 14191.4, - 4849.5, 179.083)
    set u=CreateUnit(p, 'n00J', - 14493.8, - 4724.9, 28.917)
    set u=CreateUnit(p, 'n00J', - 15878.5, - 4208.3, 96.924)
    set u=CreateUnit(p, 'n00J', - 16121.0, - 4089.7, 53.582)
    set u=CreateUnit(p, 'n00J', - 15749.9, - 5742.3, 214.954)
    set u=CreateUnit(p, 'n00J', - 16797.2, - 6407.4, 76.621)
    set u=CreateUnit(p, 'n00J', - 18828.5, - 5832.8, 192.267)
    set u=CreateUnit(p, 'n00J', - 18888.4, - 6579.7, 77.115)
    set u=CreateUnit(p, 'n00J', - 19062.2, - 6593.7, 344.432)
    set u=CreateUnit(p, 'n00K', - 18550.6, - 4854.7, 224.776)
    set u=CreateUnit(p, 'n00K', - 19026.5, - 5355.5, 120.414)
    set u=CreateUnit(p, 'n00K', - 19157.8, - 4223.2, 150.221)
    set u=CreateUnit(p, 'n00K', - 18735.7, - 4021.2, 330.226)
    set u=CreateUnit(p, 'n00K', - 18704.7, - 3131.4, 106.175)
    set u=CreateUnit(p, 'n00K', - 18101.7, - 2691.0, 3.505)
    set u=CreateUnit(p, 'n00K', - 17201.2, - 3196.0, 187.487)
    set u=CreateUnit(p, 'n00K', - 17178.2, - 2602.2, 307.275)
    set u=CreateUnit(p, 'n00K', - 16201.4, - 2263.9, 5.999)
    set u=CreateUnit(p, 'n00K', - 15255.6, - 1950.7, 167.569)
    set u=CreateUnit(p, 'n00K', - 14691.8, - 1640.4, 278.512)
    set u=CreateUnit(p, 'n00K', - 13668.7, - 1606.0, 51.242)
    set u=CreateUnit(p, 'n00K', - 12718.5, - 2163.6, 327.776)
    set u=CreateUnit(p, 'n00K', - 12515.4, - 2844.8, 226.809)
    set u=CreateUnit(p, 'n00K', - 11315.9, - 3228.8, 346.475)
    set u=CreateUnit(p, 'n00K', - 10754.3, - 5128.6, 69.842)
    set u=CreateUnit(p, 'n00K', - 13864.0, - 3529.3, 74.676)
    set u=CreateUnit(p, 'n00K', - 14404.8, - 4866.6, 185.762)
    set u=CreateUnit(p, 'n00K', - 16000.4, - 4288.1, 280.457)
    set u=CreateUnit(p, 'n00K', - 16565.4, - 6303.9, 176.973)
    set u=CreateUnit(p, 'n00K', - 16660.4, - 6525.4, 165.580)
    set u=CreateUnit(p, 'n00K', - 18702.4, - 5602.8, 19.666)
    set u=CreateUnit(p, 'n00K', - 19101.4, - 6436.8, 53.813)
    set u=CreateUnit(p, 'n00K', - 19903.1, - 6444.0, 226.084)
    set u=CreateUnit(p, 'n00K', - 19985.4, - 5896.1, 184.631)
    set u=CreateUnit(p, 'n00K', - 17003.6, - 6740.2, 255.550)
    set u=CreateUnit(p, 'n00K', - 15675.3, - 5875.4, 91.310)
    set u=CreateUnit(p, 'n00K', - 15479.2, - 5766.8, 130.302)
    set u=CreateUnit(p, 'n00J', - 14633.2, - 6251.0, 236.894)
    set u=CreateUnit(p, 'n00J', - 14493.0, - 6499.0, 357.198)
    set u=CreateUnit(p, 'n00K', - 14723.3, - 6472.8, 68.161)
    set u=CreateUnit(p, 'n00K', - 14896.3, - 7612.7, 223.754)
    set u=CreateUnit(p, 'n00K', - 15004.2, - 7475.2, 276.348)
    set u=CreateUnit(p, 'n00J', - 14640.7, - 7394.1, 161.295)
    set u=CreateUnit(p, 'n00J', - 14781.4, - 7203.4, 314.471)
    set u=CreateUnit(p, 'n00J', - 12680.3, - 6328.9, 251.166)
    set u=CreateUnit(p, 'n00J', - 12326.0, - 6137.5, 317.591)
    set u=CreateUnit(p, 'n00K', - 12321.0, - 5923.5, 44.232)
    set u=CreateUnit(p, 'n00K', - 12606.7, - 5870.4, 189.190)
    set gg_unit_n00I_0434=CreateUnit(p, 'n00I', - 29447.0, 29309.2, 284.790)
    set u=CreateUnit(p, 'n006', - 6659.5, - 15268.4, 139.959)
    set u=CreateUnit(p, 'n00J', - 10840.8, - 6195.9, 192.673)
    set u=CreateUnit(p, 'n00J', - 10658.9, - 6231.1, 289.971)
    set u=CreateUnit(p, 'n00K', - 10940.0, - 6360.7, 69.842)
    set u=CreateUnit(p, 'ndrw', - 6326.6, - 4616.7, 292.696)
    set u=CreateUnit(p, 'ndrw', - 6082.2, - 4968.7, 224.809)
    set u=CreateUnit(p, 'ndrs', - 6213.8, - 5836.9, 48.308)
    set u=CreateUnit(p, 'ndrf', - 6037.4, - 5663.3, 206.681)
    set u=CreateUnit(p, 'n00C', 1537.9, - 15933.7, 139.102)
    set u=CreateUnit(p, 'ncnk', 13368.3, 13357.5, 195.180)
    set u=CreateUnit(p, 'nfov', - 18042.2, - 15799.0, 15.730)
    set u=CreateUnit(p, 'nsw3', - 17870.8, - 12911.3, 23.250)
    set u=CreateUnit(p, 'ngh2', - 11900.0, - 8566.9, 184.213)
    call SetUnitState(u, UNIT_STATE_MANA, 400)
    set u=CreateUnit(p, 'ngh2', - 12183.4, - 8659.5, 57.658)
    call SetUnitState(u, UNIT_STATE_MANA, 400)
    set u=CreateUnit(p, 'ndqp', - 13374.8, - 10997.4, 1.090)
    set u=CreateUnit(p, 'njgb', 4708.7, 88.7, 237.593)
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000499_DropItems)
    set u=CreateUnit(p, 'n00H', - 440.0, - 6092.2, 160.680)
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000041_DropItems)
    set u=CreateUnit(p, 'ndrf', - 6357.7, - 5691.5, 324.161)
    set u=CreateUnit(p, 'ndrf', - 6164.7, - 4677.7, 124.578)
    set u=CreateUnit(p, 'ndrf', - 7632.2, - 4692.5, 281.204)
    set u=CreateUnit(p, 'ndrf', - 7927.6, - 4911.6, 126.643)
    set u=CreateUnit(p, 'ndrw', - 7938.3, - 4703.0, 36.289)
    set u=CreateUnit(p, 'ndrw', - 8941.3, - 5470.0, 240.839)
    set u=CreateUnit(p, 'ndrw', - 9026.0, - 5304.1, 291.641)
    set u=CreateUnit(p, 'njg1', 3631.2, - 2447.7, 337.741)
    set u=CreateUnit(p, 'njg1', 3966.3, - 2290.9, 341.817)
    set u=CreateUnit(p, 'njg1', 3746.3, - 2134.6, 104.417)
    set u=CreateUnit(p, 'njg1', 2933.1, - 3294.7, 51.187)
    set u=CreateUnit(p, 'njg1', 3095.7, - 3685.2, 27.038)
    set u=CreateUnit(p, 'njg1', 2515.3, - 3437.3, 139.706)
    set u=CreateUnit(p, 'njg1', 954.7, - 3679.1, 283.588)
    set u=CreateUnit(p, 'njg1', 643.5, - 3333.3, 328.870)
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000180_DropItems)
    set u=CreateUnit(p, 'n009', - 5189.5, - 14546.3, 39.047)
    set u=CreateUnit(p, 'n005', - 1241.9, - 10665.4, 128.302)
    set u=CreateUnit(p, 'n001', - 1484.9, - 10754.2, 352.496)
    set u=CreateUnit(p, 'ngh2', - 11970.5, - 10913.0, 132.785)
    set u=CreateUnit(p, 'ngh2', - 11756.1, - 10875.5, 169.510)
    set u=CreateUnit(p, 'ngh2', - 11914.8, - 9841.2, 241.553)
    set u=CreateUnit(p, 'ngh2', - 10768.2, - 11835.4, 207.560)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 11863.0, - 13447.9, 278.874)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 12026.0, - 13324.3, 276.589)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 12191.0, - 14695.3, 327.117)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 12396.6, - 14774.9, 347.464)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 13713.6, - 13054.9, 290.751)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 13669.5, - 13308.7, 300.057)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 14022.4, - 13091.6, 348.530)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 15191.9, - 12640.6, 285.203)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 15160.5, - 12371.7, 116.063)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 16975.8, - 12179.1, 351.474)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 17072.0, - 12009.8, 104.055)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 16708.5, - 13594.5, 92.244)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 16539.5, - 13676.4, 28.291)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 16729.1, - 14899.9, 143.453)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 16374.5, - 14990.5, 130.522)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 14288.7, - 15701.0, 151.352)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 14406.7, - 15465.5, 339.839)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 14349.2, - 16994.2, 7.823)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 14002.5, - 16889.7, 172.480)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 13980.9, - 18104.2, 32.125)
    set u=CreateUnit(p, 'ngh2', - 14205.9, - 18177.3, 116.975)
    set u=CreateUnit(p, 'ngh2', - 15557.0, - 15917.9, 113.283)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 15706.5, - 15747.1, 143.815)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ngh2', - 16012.0, - 15930.8, 207.329)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ndmu', - 12260.5, - 14863.9, 21.633)
    set u=CreateUnit(p, 'ndmu', - 12075.3, - 13448.3, 61.602)
    set u=CreateUnit(p, 'ndmu', - 11738.8, - 13264.7, 131.444)
    set u=CreateUnit(p, 'ndmu', - 13863.8, - 13326.4, 34.872)
    set u=CreateUnit(p, 'ndmu', - 13645.5, - 13155.7, 300.134)
    set u=CreateUnit(p, 'ndmu', - 14943.6, - 12576.8, 176.863)
    set u=CreateUnit(p, 'ndmu', - 17224.8, - 12176.2, 338.005)
    set u=CreateUnit(p, 'ndmu', - 16896.6, - 11977.2, 283.961)
    set u=CreateUnit(p, 'ndmu', - 16699.9, - 13772.9, 334.104)
    set u=CreateUnit(p, 'ndmu', - 16574.1, - 13885.2, 24.951)
    set u=CreateUnit(p, 'ndmu', - 16515.6, - 14904.6, 99.506)
    set u=CreateUnit(p, 'ndmu', - 16627.4, - 15108.4, 103.626)
    set u=CreateUnit(p, 'ndmu', - 15736.1, - 16016.0, 67.063)
    set u=CreateUnit(p, 'ndmu', - 14470.3, - 15785.3, 45.232)
    set u=CreateUnit(p, 'ndmu', - 14155.4, - 15485.2, 148.342)
    set u=CreateUnit(p, 'ndmu', - 14177.7, - 16871.6, 349.277)
    set u=CreateUnit(p, 'ndmu', - 13908.1, - 17083.2, 207.758)
    set u=CreateUnit(p, 'ndmu', - 10874.2, - 11882.4, 357.319)
    set u=CreateUnit(p, 'ndmu', - 10896.9, - 11733.5, 303.001)
    set u=CreateUnit(p, 'ndmu', - 12096.8, - 9973.8, 345.805)
    set u=CreateUnit(p, 'ndmu', - 12194.4, - 9658.9, 61.987)
    set u=CreateUnit(p, 'ndmu', - 11604.5, - 10893.4, 129.950)
    set u=CreateUnit(p, 'ndmu', - 11889.9, - 10771.4, 309.538)
    set u=CreateUnit(p, 'ndmu', - 11995.2, - 8793.2, 118.601)
    set u=CreateUnit(p, 'n003', - 9209.1, - 12780.9, 10.855)
    set u=CreateUnit(p, 'n006', - 9368.3, - 12716.6, 146.947)
    set u=CreateUnit(p, 'n009', - 5042.1, - 14583.0, 35.547)
    set gg_unit_n00E_0787=CreateUnit(p, 'n00E', 22610.6, 2090.6, 332.632)
    set u=CreateUnit(p, 'n006', - 9012.4, - 12668.6, 146.947)
    set u=CreateUnit(p, 'n007', - 2914.1, - 14588.3, 197.840)
    set u=CreateUnit(p, 'n007', - 3892.9, - 15695.3, 105.890)
    set u=CreateUnit(p, 'n007', - 2785.2, - 16408.7, 80.595)
    set gg_unit_nina_0795=CreateUnit(p, 'nina', - 27775.8, 29283.8, 274.080)
endfunction

function CreateNeutralPassiveBuildings takes nothing returns nothing
    local player p= Player(PLAYER_NEUTRAL_PASSIVE)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'emow', - 1760.0, - 6496.0, 270.000)
    call SetUnitState(u, UNIT_STATE_MANA, 10)
    set u=CreateUnit(p, 'n00M', - 1728.0, 3008.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'n016', - 9408.0, - 3968.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(11))
    set u=CreateUnit(p, 'n018', - 1984.0, 2688.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'n00B', - 64.0, - 8064.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'ncap', - 15160.5, 2969.0, 270.000)
    call IssueImmediateOrder(u, "unroot")
    set u=CreateUnit(p, 'nfgo', 19840.0, - 11200.0, 270.000)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'n00T', - 3904.0, - 4096.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(11))
    set gg_unit_n00U_0525=CreateUnit(p, 'n00U', 1728.0, 3008.0, 270.000)
    call SetUnitColor(gg_unit_n00U_0525, ConvertPlayerColor(11))
    set u=CreateUnit(p, 'ngob', 19648.0, - 5888.0, 270.000)
    set u=CreateUnit(p, 'nbsm', 23552.0, - 11840.0, 270.000)
    set u=CreateUnit(p, 'nshr', 22272.0, - 5504.0, 270.000)
    set gg_unit_n00Q_0775=CreateUnit(p, 'n00Q', - 1216.0, 192.0, 270.000)
    call SetUnitColor(gg_unit_n00Q_0775, ConvertPlayerColor(8))
    set gg_unit_n00R_0776=CreateUnit(p, 'n00R', - 2240.0, 128.0, 270.000)
    call SetUnitColor(gg_unit_n00R_0776, ConvertPlayerColor(8))
    set gg_unit_n00S_0777=CreateUnit(p, 'n00S', - 1344.0, 4288.0, 270.000)
    call SetUnitColor(gg_unit_n00S_0777, ConvertPlayerColor(11))
endfunction

function CreateNeutralPassive takes nothing returns nothing
    local player p= Player(PLAYER_NEUTRAL_PASSIVE)
    local unit u
    local integer unitID
    local trigger t
    local real life
    set u=CreateUnit(p, 'h01R', 3922.7, - 12433.2, 239.290)
    set u=CreateUnit(p, 'ewsp', - 1808.5, - 6371.6, 228.578)
    set u=CreateUnit(p, 'hrdh', 1067.5, - 6820.0, 182.852)
    set u=CreateUnit(p, 'ewsp', - 1878.1, - 6605.5, 177.248)
    set u=CreateUnit(p, 'ewsp', - 1458.0, - 6738.2, 114.404)
    set u=CreateUnit(p, 'h007', - 67.9, - 1819.1, 156.406)
    set gg_unit_h02J_0161=CreateUnit(p, 'h02J', 23680.3, 28378.5, 221.529)
    call SetUnitColor(gg_unit_h02J_0161, ConvertPlayerColor(0))
    set gg_unit_h009_0164=CreateUnit(p, 'h009', 21441.7, - 365.4, 258.397)
    set u=CreateUnit(p, 'U000', 12602.0, 21680.5, 273.210)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 12312)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'ucs3', - 15199.7, 2763.2, 80.543)
    set u=CreateUnit(p, 'Hamg', - 6473.2, - 18069.0, 38.990)
    call SetUnitState(u, UNIT_STATE_MANA, 95)
    set u=CreateUnit(p, 'h01N', - 1884.5, 4640.6, 79.852)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'h01N', - 1741.5, 4597.2, 94.406)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'h01N', - 1983.5, 4618.1, 72.594)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set gg_unit_h02J_0254=CreateUnit(p, 'h02J', 21522.5, 28178.0, 191.909)
    call SetUnitColor(gg_unit_h02J_0254, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'ucs1', - 15550.6, 2979.5, 357.163)
    set gg_unit_h02J_0272=CreateUnit(p, 'h02J', 19386.9, 28208.3, 224.864)
    call SetUnitColor(gg_unit_h02J_0272, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'ucs1', - 14890.1, 2976.9, 183.384)
    set u=CreateUnit(p, 'nmed', - 3600.7, - 13085.0, 285.260)
    call SetUnitState(u, UNIT_STATE_MANA, 35)
    set u=CreateUnit(p, 'h008', - 6602.8, - 3393.3, 217.110)
    call WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_077), GetRectCenterY(gg_rct_Rect_077))
    call WaygateActivate(u, true)
    set u=CreateUnit(p, 'h008', - 9754.3, 2184.1, 294.520)
    call WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_080), GetRectCenterY(gg_rct_Rect_080))
    call WaygateActivate(u, true)
    set u=CreateUnit(p, 'h008', - 7945.3, 1316.2, 266.310)
    call WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_078), GetRectCenterY(gg_rct_Rect_078))
    call WaygateActivate(u, true)
    set u=CreateUnit(p, 'h008', - 10690.5, 3365.4, 195.080)
    call WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_079), GetRectCenterY(gg_rct_Rect_079))
    call WaygateActivate(u, true)
    set u=CreateUnit(p, 'h008', - 16868.4, 3812.8, 116.910)
    call WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_081), GetRectCenterY(gg_rct_Rect_081))
    call WaygateActivate(u, true)
    set u=CreateUnit(p, 'h008', - 11160.3, 752.3, 167.610)
    call WaygateSetDestination(u, GetRectCenterX(gg_rct_Rect_082), GetRectCenterY(gg_rct_Rect_082))
    call WaygateActivate(u, true)
    set u=CreateUnit(p, 'uloc', - 15386.3, 3210.4, 311.297)
    set u=CreateUnit(p, 'uloc', - 15052.9, 2933.2, 166.524)
    set u=CreateUnit(p, 'uloc', - 15265.2, 2986.4, 345.276)
    set u=CreateUnit(p, 'uloc', - 15135.9, 3190.6, 262.357)
    set u=CreateUnit(p, 'uloc', - 15209.8, 2778.4, 76.714)
    set u=CreateUnit(p, 'uloc', - 14974.6, 2826.4, 145.102)
    set u=CreateUnit(p, 'ucs2', - 15038.6, 2818.3, 131.529)
    set u=CreateUnit(p, 'osw1', - 180.3, - 1990.0, 132.690)
    set t=CreateTrigger()
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_DEATH)
    call TriggerRegisterUnitEvent(t, u, EVENT_UNIT_CHANGE_OWNER)
    call TriggerAddAction(t, function Unit000513_DropItems)
    set u=CreateUnit(p, 'ucs2', - 15366.9, 2839.4, 31.194)
    set u=CreateUnit(p, 'ucs2', - 15367.0, 3033.2, 340.058)
    set u=CreateUnit(p, 'ucs2', - 14841.4, 3101.5, 203.426)
    set u=CreateUnit(p, 'ucs2', - 15027.3, 2663.3, 115.142)
    set gg_unit_h02J_0462=CreateUnit(p, 'h02J', 17304.3, 28387.9, 181.236)
    call SetUnitColor(gg_unit_h02J_0462, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'ucsB', - 14977.0, 3086.3, 213.525)
    set u=CreateUnit(p, 'nvde', 17662.1, - 1086.3, 29.060)
    set u=CreateUnit(p, 'ucsB', - 14899.6, 2911.9, 169.683)
    set u=CreateUnit(p, 'H023', 11845.7, 21606.3, 265.845)
    call SetHeroLevel(u, 10, false)
    call SetUnitState(u, UNIT_STATE_MANA, 12312)
    call SetUnitColor(u, ConvertPlayerColor(12))
    set u=CreateUnit(p, 'ucsB', - 15345.2, 2739.9, 51.039)
    set u=CreateUnit(p, 'ucsB', - 15474.0, 3125.5, 331.758)
    set u=CreateUnit(p, 'ucs3', - 15043.2, 3144.6, 236.111)
    set u=CreateUnit(p, 'nlur', 21178.9, - 6056.5, 51.864)
    set u=CreateUnit(p, 'nbdo', 20054.6, - 5676.2, 206.976)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nbds', 19365.2, - 5603.2, 314.565)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nbdw', 19661.1, - 6326.2, 94.379)
    set u=CreateUnit(p, 'nbal', 22543.7, - 6267.6, 268.963)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nfgt', 19571.9, - 11087.0, 336.182)
    set u=CreateUnit(p, 'nech', 1197.7, - 6664.9, 348.640)
    set u=CreateUnit(p, 'nech', 1264.4, - 6712.0, 9.569)
    set u=CreateUnit(p, 'necr', - 102.5, - 6870.3, 60.734)
    set u=CreateUnit(p, 'nfgt', 20072.8, - 11152.3, 191.467)
    set u=CreateUnit(p, 'npn5', 21180.8, - 5798.8, 270.770)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'npn6', 21377.0, - 6207.5, 140.717)
    set u=CreateUnit(p, 'npn4', 20972.1, - 6125.5, 19.655)
    set u=CreateUnit(p, 'nfgt', 20061.9, - 11383.7, 141.707)
    set u=CreateUnit(p, 'nfgt', 19615.1, - 11351.0, 34.747)
    set u=CreateUnit(p, 'nfgt', 19840.2, - 11475.2, 91.940)
    set u=CreateUnit(p, 'nfgt', 19839.2, - 10988.3, 267.774)
    set u=CreateUnit(p, 'nrac', 1232.3, - 5979.6, 62.657)
    set u=CreateUnit(p, 'ndog', 710.7, - 6619.8, 258.395)
    set u=CreateUnit(p, 'nlv2', 20872.5, - 6253.5, 33.167)
    set u=CreateUnit(p, 'nlv1', 20994.1, - 5987.8, 341.935)
    set u=CreateUnit(p, 'nlv3', 20833.8, - 6042.9, 358.879)
    set u=CreateUnit(p, 'ntor', 21135.9, - 5592.1, 89.596)
    set u=CreateUnit(p, 'ngst', 21508.0, - 6099.1, 171.334)
    set u=CreateUnit(p, 'ngrk', 21274.6, - 6309.9, 109.161)
    set u=CreateUnit(p, 'nfa2', 22529.9, - 10296.0, 183.312)
    set u=CreateUnit(p, 'nfa1', 22817.6, - 10581.0, 86.905)
    set u=CreateUnit(p, 'nfac', 22468.9, - 10631.4, 145.628)
    set u=CreateUnit(p, 'ncg3', 22812.8, - 10320.1, 69.590)
    set u=CreateUnit(p, 'ncg3', 22968.9, - 10390.5, 227.567)
    set u=CreateUnit(p, 'ncg3', 22988.8, - 10723.1, 129.159)
    set u=CreateUnit(p, 'ncg3', 22654.4, - 10690.7, 237.927)
    set u=CreateUnit(p, 'ncg3', 22533.1, - 10933.4, 274.568)
    set u=CreateUnit(p, 'ncg3', 22278.8, - 10591.9, 348.728)
    set u=CreateUnit(p, 'ncg3', 22319.9, - 10409.7, 279.402)
    set u=CreateUnit(p, 'ncg3', 22147.8, - 10416.1, 276.370)
    set u=CreateUnit(p, 'ncg3', 22382.0, - 10796.0, 189.223)
    set u=CreateUnit(p, 'ncg3', 22480.6, - 10057.0, 273.293)
    set u=CreateUnit(p, 'ngir', 22626.5, - 10483.2, 281.765)
    set u=CreateUnit(p, 'Nngs', 23169.5, - 7561.0, 270.022)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nmmu', 23366.0, - 7351.5, 218.530)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nmfs', 22960.8, - 7369.2, 313.636)
    set u=CreateUnit(p, 'nmrm', 23366.9, - 7752.5, 134.559)
    set u=CreateUnit(p, 'nmrr', 22983.3, - 7761.4, 53.846)
    set u=CreateUnit(p, 'nhdc', 23676.9, - 11722.2, 229.870)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhdc', 23433.5, - 11739.8, 322.103)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhdc', 23479.0, - 11982.4, 55.600)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhdc', 23704.4, - 11969.0, 137.511)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhhr', 23830.3, - 11839.4, 181.728)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhhr', 23308.5, - 11863.3, 3.485)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhhr', 23556.0, - 11584.5, 273.390)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nhhr', 23584.4, - 12137.2, 92.547)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ndtw', 21238.0, - 9230.7, 41.591)
    set u=CreateUnit(p, 'ndth', 21239.6, - 9548.4, 313.724)
    set u=CreateUnit(p, 'nfsh', 20853.0, - 9571.7, 235.345)
    set u=CreateUnit(p, 'nftk', 20837.6, - 9247.2, 134.515)
    set u=CreateUnit(p, 'ners', 23503.8, - 6259.7, 279.115)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nfgb', 23777.1, - 9125.0, 237.152)
    set u=CreateUnit(p, 'nfel', 22653.8, - 9030.4, 288.675)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ndqt', 23509.7, - 8949.7, 262.716)
    set u=CreateUnit(p, 'nbal', 23216.6, - 8935.8, 264.443)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nitw', 21031.8, - 9112.3, 87.080)
    set u=CreateUnit(p, 'nitp', 21055.1, - 9671.4, 286.879)
    set u=CreateUnit(p, 'ninf', 19867.6, - 7794.9, 93.376)
    set u=CreateUnit(p, 'Oshd', 20220.2, - 8102.6, 92.440)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'osp2', 20263.3, - 7761.6, 90.000)
    set u=CreateUnit(p, 'osp2', 20213.9, - 7755.6, 90.000)
    set u=CreateUnit(p, 'osp2', 20165.6, - 7748.0, 90.000)
    set u=CreateUnit(p, 'osp2', 20258.6, - 7816.5, 90.000)
    set u=CreateUnit(p, 'osp2', 20207.7, - 7812.2, 90.000)
    set u=CreateUnit(p, 'osp2', 20154.7, - 7804.8, 90.000)
    set u=CreateUnit(p, 'osp2', 20256.9, - 7865.3, 90.000)
    set u=CreateUnit(p, 'osp2', 20206.0, - 7858.2, 90.000)
    set u=CreateUnit(p, 'osp2', 20147.5, - 7859.6, 90.000)
    set u=CreateUnit(p, 'Ogld', 19853.6, - 8085.4, 85.582)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'efon', 19577.2, - 7693.1, 77.328)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'Naka', 18914.3, - 6904.9, 296.780)
    call SetUnitState(u, UNIT_STATE_MANA, 95)
    set u=CreateUnit(p, 'efon', 19512.2, - 7652.9, 52.229)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'efon', 19332.2, - 7723.9, 38.397)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'efon', 19527.4, - 7813.6, 73.856)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'efon', 19419.3, - 7666.1, 40.021)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'efon', 19442.0, - 7839.3, 60.086)
    call SetUnitColor(u, ConvertPlayerColor(10))
    set u=CreateUnit(p, 'Efur', 19483.5, - 8105.2, 88.406)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nsts', 23329.7, - 6268.2, 265.432)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nerw', 22916.4, - 8937.4, 293.963)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'Nbbc', 23131.1, - 6267.7, 266.657)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'ndrs', 22954.6, - 6283.6, 278.439)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'Eevi', 22788.2, - 6278.6, 260.637)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set u=CreateUnit(p, 'nvl2', - 792.6, 1562.3, 229.750)
    set u=CreateUnit(p, 'n00V', - 256.0, 3200.0, 270.000)
    call SetUnitColor(u, ConvertPlayerColor(8))
    set u=CreateUnit(p, 'uabc', 11059.2, 21518.7, 267.816)
    set u=CreateUnit(p, 'uban', 12517.0, 21373.7, 273.354)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
    set gg_unit_h02J_0750=CreateUnit(p, 'h02J', 14561.4, 28333.6, 304.542)
    call SetUnitColor(gg_unit_h02J_0750, ConvertPlayerColor(0))
    set gg_unit_h02J_0753=CreateUnit(p, 'h02J', 13149.1, 28186.9, 183.475)
    call SetUnitColor(gg_unit_h02J_0753, ConvertPlayerColor(0))
    set gg_unit_h02J_0759=CreateUnit(p, 'h02J', 10685.0, 28402.2, 261.197)
    call SetUnitColor(gg_unit_h02J_0759, ConvertPlayerColor(0))
    set u=CreateUnit(p, 'uloc', 10935.9, 21254.8, 289.843)
    set u=CreateUnit(p, 'ugar', 10923.8, 21274.0, 290.702)
    set u=CreateUnit(p, 'ucs1', 11078.0, 21352.8, 264.050)
    set u=CreateUnit(p, 'ucs1', 11139.7, 21378.1, 255.997)
    set u=CreateUnit(p, 'uloc', 10842.4, 21288.8, 301.664)
    set u=CreateUnit(p, 'uske', 12705.1, 21388.4, 274.771)
    set u=CreateUnit(p, 'uskm', 12705.9, 21527.9, 249.000)
    set u=CreateUnit(p, 'uloc', 10997.9, 21303.6, 276.931)
    set u=CreateUnit(p, 'ucs3', 11041.9, 21284.3, 269.335)
    set u=CreateUnit(p, 'ushd', 11732.5, 21491.9, 279.287)
    set u=CreateUnit(p, 'ushd', 11733.6, 21414.7, 281.025)
    set u=CreateUnit(p, 'nvdl', 11936.6, 21533.4, 254.842)
    set u=CreateUnit(p, 'nvdg', 11923.9, 21339.5, 247.838)
    set u=CreateUnit(p, 'uswb', 12529.0, 21512.1, 270.331)
    call SetUnitState(u, UNIT_STATE_MANA, 0)
endfunction

function CreatePlayerBuildings takes nothing returns nothing
    call CreateBuildingsForPlayer0()
    call CreateBuildingsForPlayer1()
    call CreateBuildingsForPlayer2()
    call CreateBuildingsForPlayer3()
    call CreateBuildingsForPlayer4()
    call CreateBuildingsForPlayer5()
    call CreateBuildingsForPlayer6()
    call CreateBuildingsForPlayer8()
endfunction

function CreatePlayerUnits takes nothing returns nothing
    call CreateUnitsForPlayer8()
endfunction

function CreateAllUnits takes nothing returns nothing
    call CreateNeutralHostileBuildings()
    call CreateNeutralPassiveBuildings()
    call CreatePlayerBuildings()
    call CreateNeutralHostile()
    call CreateNeutralPassive()
    call CreateUnitsForPlayer8() // INLINED!!
endfunction

function CreateRegions takes nothing returns nothing
    local weathereffect we
    set gg_rct________________029=Rect(2272.0, 4640.0, 2368.0, 4736.0)
    set gg_rct_HeroSpawn1stVillage=Rect(160.0, - 9664.0, 352.0, - 9504.0)
    set gg_rct_PickElf=Rect(28416.0, 28480.0, 28512.0, 28576.0)
    set gg_rct_PickHightElf=Rect(28576.0, 28384.0, 28672.0, 28480.0)
    set gg_rct_PickHuman=Rect(28096.0, 28384.0, 28192.0, 28480.0)
    set gg_rct_PickOrc=Rect(28256.0, 28480.0, 28352.0, 28576.0)
    set gg_rct_PlayMap=Rect(- 30368.0, - 30112.0, 16832.0, 20160.0)
    set gg_rct_RainInForest1=Rect(- 10208.0, - 16448.0, 4352.0, - 4640.0)
    set gg_rct_RainInForest2=Rect(- 10016.0, - 18368.0, 32.0, - 16320.0)
    set gg_rct_WispSpawn=Rect(28288.0, 28128.0, 28480.0, 28256.0)
    set gg_rct_DruEffect=Rect(1088.0, - 64.0, 1568.0, 480.0)
    set gg_rct_5lvlinst_enter=Rect(2400.0, - 6368.0, 2944.0, - 6048.0)
    set gg_rct_Sovuh1=Rect(20992.0, - 448.0, 21120.0, - 320.0)
    set gg_rct_Sovuh2=Rect(19712.0, 160.0, 19840.0, 288.0)
    set gg_rct_SovuhIn=Rect(21472.0, - 1056.0, 21696.0, - 896.0)
    set gg_rct_SovuhEnter=Rect(- 6720.0, - 13632.0, - 6464.0, - 13344.0)
    set gg_rct_SovuhLeave=Rect(19488.0, 192.0, 19584.0, 288.0)
    set gg_rct________________046=Rect(18912.0, - 256.0, 19008.0, - 160.0)
    set gg_rct________________047=Rect(18880.0, - 448.0, 18944.0, - 384.0)
    set gg_rct________________048=Rect(18688.0, - 544.0, 18784.0, - 448.0)
    set gg_rct________________049=Rect(18528.0, - 448.0, 18624.0, - 352.0)
    set gg_rct________________050=Rect(18496.0, - 224.0, 18592.0, - 160.0)
    set gg_rct________________051=Rect(18624.0, - 96.0, 18720.0, 0.0)
    set gg_rct________________052=Rect(18816.0, - 96.0, 18912.0, 0.0)
    set gg_rct________________053=Rect(18720.0, - 288.0, 18784.0, - 224.0)
    set gg_rct________________091=Rect(20480.0, 320.0, 20576.0, 416.0)
    set gg_rct________________092=Rect(20640.0, - 32.0, 20736.0, 32.0)
    set gg_rct________________093=Rect(20416.0, - 224.0, 20480.0, - 192.0)
    set gg_rct________________094=Rect(20096.0, - 96.0, 20160.0, - 32.0)
    set gg_rct________________095=Rect(20096.0, 320.0, 20160.0, 352.0)
    set gg_rct________________096=Rect(20352.0, 64.0, 20416.0, 128.0)
    set gg_rct________________097=Rect(20800.0, - 224.0, 20928.0, - 96.0)
    set gg_rct________________100=Rect(- 1408.0, 1376.0, - 1216.0, 1568.0)
    set gg_rct________________102=Rect(- 192.0, - 1856.0, - 32.0, - 1696.0)
    set gg_rct________________103=Rect(544.0, 4576.0, 704.0, 4736.0)
    set gg_rct________________104=Rect(- 1856.0, 1312.0, - 1664.0, 1504.0)
    set gg_rct________________105=Rect(672.0, 352.0, 896.0, 544.0)
    set gg_rct________________106=Rect(- 2080.0, 4288.0, - 1920.0, 4448.0)
    set gg_rct________________107=Rect(3776.0, - 12576.0, 3904.0, - 12416.0)
    set gg_rct________________108=Rect(- 8832.0, - 10464.0, - 8608.0, - 10272.0)
    set gg_rct________________109=Rect(- 1024.0, 4928.0, - 864.0, 5088.0)
    set gg_rct________________111=Rect(- 1696.0, - 6720.0, - 1504.0, - 6528.0)
    set gg_rct________________110=Rect(- 29056.0, 27840.0, - 28800.0, 28096.0)
    set gg_rct________________113=Rect(3648.0, - 6752.0, 3808.0, - 6592.0)
    set gg_rct________________114=Rect(19488.0, 192.0, 19584.0, 288.0)
    set gg_rct_Amatista_spawnEgg2=Rect(23296.0, 1664.0, 23392.0, 1760.0)
    set gg_rct_Amatista_spawnEgg3=Rect(22432.0, 1824.0, 22528.0, 1920.0)
    set gg_rct_Amatista_spawnEgg1=Rect(23296.0, 2112.0, 23392.0, 2208.0)
    set gg_rct_Amatista_spawnEgg4=Rect(22464.0, 2304.0, 22560.0, 2400.0)
    set gg_rct_Amatista_center=Rect(22880.0, 1952.0, 23008.0, 2080.0)
    set gg_rct_AmatistaEntrase=Rect(23680.0, 1696.0, 23808.0, 1824.0)
    set gg_rct_AmatistaEnter=Rect(- 768.0, - 15296.0, - 480.0, - 15104.0)
    set gg_rct_AmatistaArea=Rect(21568.0, 992.0, 24384.0, 3136.0)
    set gg_rct_Eidirsgul=Rect(- 1472.0, - 9024.0, - 1344.0, - 8896.0)
    set gg_rct_SovuhResp=Rect(20192.0, 608.0, 20224.0, 640.0)
    set gg_rct________________064=Rect(22560.0, 2048.0, 22624.0, 2112.0)
    set gg_rct_SovuhArea=Rect(19616.0, - 448.0, 21120.0, 1216.0)
    set gg_rct_TeleportT1=Rect(- 1280.0, - 7392.0, - 1088.0, - 7296.0)
    set gg_rct_TeleportT1t2=Rect(- 5152.0, - 13376.0, - 4928.0, - 13184.0)
    set gg_rct_TeleportT1t1=Rect(- 2144.0, - 11456.0, - 1888.0, - 11232.0)
    set gg_rct_TeleportT1t3=Rect(2240.0, - 14144.0, 2464.0, - 13888.0)
    set gg_rct_TeleportT1t4=Rect(- 8576.0, - 16608.0, - 8384.0, - 16288.0)
    set gg_rct_TeleportT1T2=Rect(- 352.0, 2880.0, - 128.0, 3008.0)
    set gg_rct_TeleportT2=Rect(- 832.0, 4352.0, - 608.0, 4448.0)
    set gg_rct_TeleportT2T1=Rect(- 992.0, - 8448.0, - 800.0, - 8256.0)
    set gg_rct_Rect_007=Rect(- 448.0, - 640.0, - 32.0, - 288.0)
    set gg_rct_LoadingAreaRed=Rect(23168.0, 28160.0, 23360.0, 28352.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet=Rect(23424.0, 28160.0, 23616.0, 28352.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010=Rect(23264.0, 28608.0, 23584.0, 28704.0)
    set we=AddWeatherEffect(gg_rct_Rect_010, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRed_Copy=Rect(20992.0, 28192.0, 21184.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed_Copy, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet_Copy=Rect(21248.0, 28192.0, 21440.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010_Copy=Rect(21088.0, 28640.0, 21408.0, 28736.0)
    set we=AddWeatherEffect(gg_rct_Rect_010_Copy, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRed_Copy_2=Rect(18816.0, 28192.0, 19008.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_2, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet_Copy_2=Rect(19072.0, 28192.0, 19264.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_2, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010_Copy_2=Rect(18912.0, 28640.0, 19232.0, 28736.0)
    set we=AddWeatherEffect(gg_rct_Rect_010_Copy_2, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRed_Copy_3=Rect(16768.0, 28192.0, 16960.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_3, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet_Copy_3=Rect(17024.0, 28192.0, 17216.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_3, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010_Copy_3=Rect(16864.0, 28640.0, 17184.0, 28736.0)
    set we=AddWeatherEffect(gg_rct_Rect_010_Copy_3, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRed_Copy_4=Rect(14592.0, 28192.0, 14784.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_4, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet_Copy_4=Rect(14848.0, 28192.0, 15040.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_4, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010_Copy_4=Rect(14688.0, 28640.0, 15008.0, 28736.0)
    set we=AddWeatherEffect(gg_rct_Rect_010_Copy_4, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRed_Copy_5=Rect(12544.0, 28192.0, 12736.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_5, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet_Copy_5=Rect(12800.0, 28192.0, 12992.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_5, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010_Copy_5=Rect(12640.0, 28640.0, 12960.0, 28736.0)
    set we=AddWeatherEffect(gg_rct_Rect_010_Copy_5, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRed_Copy_6=Rect(10240.0, 28192.0, 10432.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRed_Copy_6, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_LoadingAreaRedPet_Copy_6=Rect(10496.0, 28192.0, 10688.0, 28384.0)
    set we=AddWeatherEffect(gg_rct_LoadingAreaRedPet_Copy_6, 'RAhr')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_010_Copy_6=Rect(10336.0, 28640.0, 10656.0, 28736.0)
    set we=AddWeatherEffect(gg_rct_Rect_010_Copy_6, 'LRma')
    call EnableWeatherEffect(we, true)
    set gg_rct________________098=Rect(27360.0, - 20800.0, 27968.0, - 20256.0)
    set gg_rct_Rect_013=Rect(28704.0, - 20512.0, 28896.0, - 20320.0)
    set gg_rct_Rect_020=Rect(- 2176.0, - 13824.0, - 2048.0, - 13696.0)
    set gg_rct_Rect_039=Rect(- 9856.0, - 9152.0, - 9728.0, - 9024.0)
    set gg_rct_Rect_040=Rect(2624.0, - 6592.0, 2816.0, - 6464.0)
    set gg_rct_TP_bandits=Rect(- 17184.0, - 5344.0, - 17024.0, - 5184.0)
    set gg_rct_Rect_057=Rect(2336.0, - 9920.0, 2464.0, - 9792.0)
    set gg_rct_Rect_058=Rect(- 2496.0, - 16320.0, - 2368.0, - 16192.0)
    set gg_rct_Rect_059=Rect(22144.0, 16576.0, 22304.0, 16704.0)
    set gg_rct_Rect_060=Rect(22208.0, 18976.0, 22368.0, 19136.0)
    set gg_rct_Rect_061=Rect(22016.0, 18752.0, 22176.0, 18912.0)
    set gg_rct_Rect_062=Rect(22176.0, 16384.0, 22336.0, 16544.0)
    set gg_rct_Rect_063=Rect(2496.0, - 9952.0, 2688.0, - 9760.0)
    set gg_rct_Rect_074=Rect(- 2688.0, - 16352.0, - 2528.0, - 16160.0)
    set gg_rct_TP_iceHills=Rect(- 19552.0, - 10176.0, - 19360.0, - 10016.0)
    set gg_rct_Rect_076=Rect(- 21792.0, - 20320.0, - 10336.0, - 7520.0)
    set we=AddWeatherEffect(gg_rct_Rect_076, 'SNls')
    call EnableWeatherEffect(we, true)
    set gg_rct_Rect_077=Rect(- 8096.0, 1024.0, - 7872.0, 1248.0)
    set gg_rct_Rect_078=Rect(- 6976.0, - 3488.0, - 6752.0, - 3296.0)
    set gg_rct_Rect_079=Rect(- 9824.0, 1824.0, - 9600.0, 2048.0)
    set gg_rct_Rect_080=Rect(- 10976.0, 3168.0, - 10784.0, 3360.0)
    set gg_rct_Rect_081=Rect(- 11424.0, 736.0, - 11200.0, 960.0)
    set gg_rct_Rect_082=Rect(- 17056.0, 3936.0, - 16864.0, 4096.0)
    set gg_rct_Rect_083=Rect(- 18944.0, - 9472.0, - 18816.0, - 9344.0)
endfunction

function CodeGen_SaveToDisk takes string loadcode,string filename returns nothing
    call PreloadGenClear()
    call PreloadGenStart()
    call Preload(loadcode)
    call PreloadGenEnd(filename)
    call ClearSelection()
endfunction

function CodeGen_Init takes nothing returns nothing
    local integer i= 1
    local integer b= udg_SaveLoad_Base
    local integer m= udg_SaveLoad_MaxValue
    loop
        exitwhen i >= udg_SaveLoad_MaxValue
        set udg_SaveLoad_Char[i]=SubString(udg_SaveLoad_Alphabet, i, i + 1)
        set i=i + 1
    endloop
    set udg_SaveLoad_Alphabet=SubString(udg_SaveLoad_Alphabet, 0, 1) + SubString(udg_SaveLoad_Alphabet, m + 1, b)
    set udg_SaveLoad_Base=b - m
endfunction

function CodeGen_ConvertItem takes integer id returns integer
    local integer i= 1
    loop
        exitwhen i > udg_SaveLoad_ItemCount
        if ( id == udg_SaveLoad_Item[i] ) then
            return i
        endif
        set i=i + 1
    endloop
    return 0
endfunction

function CodeGen_ConvertUnit takes integer id returns integer
    local integer i= 1
    loop
        exitwhen i > udg_SaveLoad_HeroCount
        if ( id == udg_SaveLoad_Hero[i] ) then
            return i
        endif
        set i=i + 1
    endloop
    return 0
endfunction

function CodeGen_Encode takes integer i returns string
    local integer b
    local string s= ""
    
    if i <= udg_SaveLoad_Base then
        return SubString(udg_SaveLoad_Alphabet, i, i + 1)
    endif
    
    loop
        exitwhen i <= 0
        set b=i - ( i / udg_SaveLoad_Base ) * udg_SaveLoad_Base
        set s=SubString(udg_SaveLoad_Alphabet, b, b + 1) + s
        set i=i / udg_SaveLoad_Base
    endloop
    
    return s
endfunction

function CodeGen_StrPos takes string s returns integer
    local integer i= 0
    loop
        exitwhen i > udg_SaveLoad_Base
        if s == SubString(udg_SaveLoad_Alphabet, i, i + 1) then
            return i
        endif
        set i=i + 1
    endloop
    return - 1
endfunction

function CodeGen_Decode takes string s returns integer
    local integer a= 0
    
    loop
        exitwhen StringLength(s) == 1
        set a=a * udg_SaveLoad_Base + udg_SaveLoad_Base * CodeGen_StrPos(SubString(s, 0, 1))
        set s=SubString(s, 1, 99)
    endloop
    
    return a + CodeGen_StrPos(s)
endfunction

function CodeGen_StringChecksum takes string in returns integer
    local integer i= 0
    local integer l= StringLength(in)
    local integer t= 0
    local integer o= 0
    loop
        exitwhen i >= l
        set t=CodeGen_Decode(SubString(in, i, i + 1))
        set o=o + t
        set i=i + 1
    endloop
    return o
endfunction

function CodeGen_Color takes string char returns string
    local integer i= 0
    local integer l= StringLength(udg_SaveLoad_Full)
    local string x= ""
    loop
        exitwhen i >= l
        set x=SubString(udg_SaveLoad_Full, i, i + 1)
        if char == x then
            if ( x == "0" or S2I(x) > 0 ) then
                return udg_SaveLoad_Number + char + "|r"
            elseif StringCase(x, false) == x then
                return udg_SaveLoad_Lower + char + "|r"
            elseif StringCase(x, true) == x then
                return udg_SaveLoad_Upper + char + "|r"
            endif
        endif
        set i=i + 1
    endloop
    return char
endfunction

function CodeGen_Format takes string s returns string
    local integer i= 0
    local integer x= StringLength(s)
    local integer j= 1
    local string s2= ""
    
    loop
        exitwhen i >= x
        
        set s2=s2 + CodeGen_Color(SubString(s, i, i + 1))
        
        if ( j >= udg_SaveLoad_HyphenSpace and i != ( x - 1 ) ) then
            set j=0
            set s2=s2 + udg_SaveLoad_SeperationChar
        endif
        
        set j=j + 1
        set i=i + 1
    endloop
    
    return s2
endfunction

function CodeGen_Strip takes string s returns string
    local integer i= 0
    local integer x= StringLength(s)
    local string out= ""
    local string a= ""
    
    loop
        exitwhen i >= x
        set a=SubString(s, i, i + 1)
        if ( a != udg_SaveLoad_SeperationChar ) then
            set out=out + a
        endif
        set i=i + 1
    endloop
    
    return out
endfunction

function CodeGen_Load takes string s returns nothing
    local string str= CodeGen_Strip(s)
    local string tmp= ""
    local string c= ""
    local integer x= 0
    local integer i= 1
    local integer l= 0
    local integer j= 1
    local integer f= 0
    local boolean b= true
    
    set udg_SaveLoad_Valid=false
    
    if ( udg_SaveLoad_Security ) then
        loop
            exitwhen i > 3
            if ( CodeGen_Decode(SubString(str, 0, i)) == CodeGen_StringChecksum(SubString(str, i, 999)) ) then
                set udg_SaveLoad_Valid=true
                set str=SubString(str, i, 999)
                set i=4
            endif
            set i=i + 1
        endloop
    endif
    
    if ( not udg_SaveLoad_Valid ) then
        set udg_SaveLoad_Error="Invalid Code"
        return
    endif
    
    set i=0
    set l=StringLength(str)
    
    if ( udg_SaveLoad_CheckName ) then
        set c=CodeGen_Encode(CodeGen_StringChecksum(GetPlayerName(GetTriggerPlayer())))
        set i=StringLength(c)
        if ( c != SubString(str, l - i, i) ) then
            set udg_SaveLoad_Valid=false
            set udg_SaveLoad_Error="Wrong username"
            return
        endif
        set l=l - i
    endif
    
    set i=0
    
    loop
        exitwhen i >= l
        set tmp=SubString(str, i, i + 1)
        
        set b=true
        set f=0
        set j=1
        
        loop
            exitwhen f >= ( udg_SaveLoad_MaxValue )
            if ( tmp == udg_SaveLoad_Char[f] ) then
                set j=f + 2
                set udg_Load[x]=CodeGen_Decode(SubString(str, i + 1, i + ( j )))
                set b=false
                set f=udg_SaveLoad_MaxValue
            endif
            set f=f + 1
        endloop
        
        if ( b ) then
            set udg_Load[x]=CodeGen_Decode(tmp)
        endif
        
        set i=i + j
        set x=x + 1
    endloop
    
    set udg_SaveLoad_Valid=true
endfunction

function CodeGen_Compile takes nothing returns string
    local integer i= 0
    local integer j= 0
    local string out= ""
    local string ln= ""
    local string x= ""
    loop
        exitwhen i > udg_SaveCount
        set x=CodeGen_Encode(udg_Save[i])
        set j=StringLength(x)
        if ( j > 1 ) then
            set out=out + udg_SaveLoad_Char[j - 1]
        endif
        
        set out=out + x
        set i=i + 1
    endloop
    if ( udg_SaveLoad_CheckName ) then
        set out=out + CodeGen_Encode(CodeGen_StringChecksum(GetPlayerName(GetTriggerPlayer())))
    endif
    
    if ( udg_SaveLoad_Security ) then
        set out=CodeGen_Encode(CodeGen_StringChecksum(out)) + out
    endif
    
    if udg_SaveLoad_SaveToDisk and GetLocalPlayer() == GetTriggerPlayer() then
        call CodeGen_SaveToDisk(out , udg_SaveLoad_Directory + "\\" + udg_SaveLoad_Filename)
    endif
                
    return CodeGen_Format(out)
endfunction

function ISS_Add_Stack takes nothing returns boolean
    local unit u
    local integer unitId
    local integer index= LoadInteger(udg_ISS_Hashtable, GetItemTypeId(GetManipulatedItem()), 0)
    local integer level
    local integer abilityId
    local integer buffId
    local integer tooltip
    
    //The item is not attached to an item set.
    if index == 0 then
        return false
    endif
    
    set u=GetManipulatingUnit()
    set unitId=GetHandleId(u)
    set level=LoadInteger(udg_ISS_Hashtable, unitId, index)
    set abilityId=LoadInteger(udg_ISS_Hashtable, index, level * 2 + 1)
    set buffId=LoadInteger(udg_ISS_Hashtable, index, level * 2)
    set tooltip=LoadInteger(udg_ISS_Hashtable, index, 0)
    
    call SaveInteger(udg_ISS_Hashtable, unitId, index, level + 1)
    
    call UnitRemoveAbility(u, buffId)
    //Increase the level of the tooltip
    if GetUnitAbilityLevel(u, tooltip) > 0 then
        call SetUnitAbilityLevel(u, tooltip, level + 1)
    else
        call UnitAddAbility(u, tooltip)
    endif
    
    //Increase the level of the effect.
    if abilityId != 0 then
        if GetUnitAbilityLevel(u, abilityId) > 0 then
            call IncUnitAbilityLevel(u, abilityId)
        else
            call UnitAddAbility(u, abilityId)
        endif
    endif
    
    set u=null
    return false
endfunction

function ISS_Remove_Stack takes nothing returns boolean
    local unit u
    local integer unitId
    local integer index= LoadInteger(udg_ISS_Hashtable, GetItemTypeId(GetManipulatedItem()), 0)
    local integer level
    local integer abilityId
    local integer buffId
    local integer tooltip
    
    //The item is not attached to an item set.
    if index == 0 then
        return false
    endif
    
    set u=GetManipulatingUnit()
    set unitId=GetHandleId(u)
    set level=LoadInteger(udg_ISS_Hashtable, unitId, index) - 1
    set abilityId=LoadInteger(udg_ISS_Hashtable, index, level * 2 + 1)
    set buffId=LoadInteger(udg_ISS_Hashtable, index, level * 2 + 2)
    set tooltip=LoadInteger(udg_ISS_Hashtable, index, 0)
    
    call SaveInteger(udg_ISS_Hashtable, unitId, index, level)
    
    call UnitRemoveAbility(u, buffId)
    //Decrease the level of the tooltip.
    if GetUnitAbilityLevel(u, tooltip) > 1 then
        call SetUnitAbilityLevel(u, tooltip, level)
    else
        call UnitRemoveAbility(u, tooltip)
    endif
    
    //Decrease the level of the effect.
    if abilityId != 0 then
        if GetUnitAbilityLevel(u, abilityId) > 1 then
            call DecUnitAbilityLevel(u, abilityId)
        else
            call UnitRemoveAbility(u, abilityId)
        endif
    endif
    
    set u=null
    return false
endfunction

function ISS_Create_Set takes nothing returns boolean
    //Requires:
    //  - ISS_Item_Type[]
    //  - ISS_Item_Type_Number
    //  - ISS_Ability[]
    //  - ISS_Ability_Number
    //  - ISS_Tooltip[]
    
    local integer i= 0
    local integer index= 0
    
    set udg_ISS_Param_Index=udg_ISS_Param_Index + 1
    call SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, 0, udg_ISS_Param_Tooltip)
    
    loop
        exitwhen i > udg_ISS_Param_Item_Type_Number
        call SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Item_Type_Array[i], 0, udg_ISS_Param_Index)
        set i=i + 1
    endloop
    
    set i=0
    loop
        exitwhen i > udg_ISS_Param_Ability_Number * 2
        call SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, i + 1, udg_ISS_Param_Ability_Array[index])
        call SaveInteger(udg_ISS_Hashtable, udg_ISS_Param_Index, i + 2, udg_ISS_Param_Buff_Array[index])
        set i=i + 2
        set index=index + 1
    endloop
    
    return false
endfunction

function InitCustomTriggers takes nothing returns nothing
    call InitTrig_RainInForest()
    call InitTrig_PustoshWater()
    call InitTrig_NecromsSpell()
    call InitTrig_TeleporterAnimation()
    call InitTrig_PetsStayNear()
    call InitTrig_SaveLoad_Horse()
    call InitTrig_DundeonCircles()
    call InitTrig_Introduction_Info()
    call InitTrig_Info_board_content()
    set udg_Hash=InitHashtableBJ() // INLINED!!
    call InitTrig_Players_multiboard_init()
    call InitTrig_Players_multiboard_update()
    call InitTrig_ORPGamer()
    call InitTrig_Gold()
    call InitTrig_Heal()
    call InitTrig_ms()
    call InitTrig_fog()
    call InitTrig_foggy()
    call InitTrig_roll()
    call InitTrig_delete_item()
    call InitTrig_clear()
    call InitTrig_zoom()
    call InitTrig_time_loop()
    call InitTrig_time()
    call InitTrig_gameinfo()
    call InitTrig_siucide()
    call InitTrig_Difficulty_Init()
    call InitTrig_Difficulty_Loop()
    call InitTrig_Difficulty_Set()
    call InitTrig_Party()
    call InitTrig_Friendly_fire()
    call InitTrig_Leave()
    call InitTrig_MagTmiSkill1()
    call InitTrig_Padshii_1_skill()
    call InitTrig_Padshii_2_skill_animation()
    call InitTrig_Padshii_2_skill_stance()
    call InitTrig_Padshii_2_skill_attack()
    call InitTrig_Padshii_3_skill_animation()
    call InitTrig_Padshii_3_skill_add()
    call InitTrig_Padshii_3_skill_add2()
    call InitTrig_VolwebnicaSkill1()
    call InitTrig_HElf0_Magic()
    call InitTrig_HElf0_Heal()
    call InitTrig_Shaman1_Lightning_Strike()
    call InitTrig_Spawn_Souls()
    call InitTrig_Pick_Human()
    call InitTrig_Pick_Orc()
    call InitTrig_Pick_MageElf()
    call InitTrig_Pick_Elf()
    call InitTrig_Proff_1_Setup()
    call InitTrig_Proff_1_Get()
    call InitTrig_Proff1_Sham()
    call InitTrig_Proff1_DarkMag()
    call InitTrig_Proff1_Knight()
    call InitTrig_Proff1_Volshenica()
    call InitTrig_Proff1_Gonec()
    call InitTrig_Proff1_Archer()
    call InitTrig_Proff1_CURSED()
    call InitTrig_Proff1_BDruid()
    call InitTrig_Proff1_Mage()
    call InitTrig_Proff1_Druid()
    call InitTrig_Respawn()
    call InitTrig_PetToggleShow()
    call InitTrig_PetTPNear()
    call InitTrig_PetFollow()
    call InitTrig_PetAfraidAttack()
    call InitTrig_PetAfraidAttaced()
    call InitTrig_PetAfraidCast()
    call InitTrig_PetSyncHP()
    call InitTrig_PetPotions()
    call InitTrig_PetTPTown()
    call InitTrig_PetLevel()
    call InitTrig_PetHeroDead()
    call InitTrig_Setup_System()
    call InitTrig_Setup_Quests_QMarks()
    call InitTrig_Setup_Quests_1_to_10()
    call InitTrig_Setup_Quests_11_to_20()
    call InitTrig_Quest_1_wolf()
    call InitTrig_Quest_2_wolf()
    call InitTrig_Quest_3_wolf()
    call InitTrig_Quest_4_beorn()
    call InitTrig_Quest_4_beorn_Old()
    call InitTrig_Quest_4_beorn_add()
    call InitTrig_Quest_5_beorn()
    call InitTrig_Quest_5_beorn_Old()
    call InitTrig_Quest_5_beorn_action()
    call InitTrig_Quest_6_beorn()
    call InitTrig_Quest_6_beorn_Old()
    call InitTrig_Quest_7_Amatista()
    call InitTrig_Quest_7_Amatista_Old()
    call InitTrig_Quest_8_Poison()
    call InitTrig_Quest_8_Poison_Old()
    call InitTrig_Quest_9_Noaru_prt_1()
    call InitTrig_Quest_9_Noaru_prt_1_Old()
    call InitTrig_Quest_9_Noaru_prt_2()
    call InitTrig_Quest_9_Noaru_prt_3()
    call InitTrig_Quest_10_Sovuhi_Energy()
    call InitTrig_Quest_10_Sovuhi_Energy_Old()
    call InitTrig_Quest_11_Sovuhi_Rage()
    call InitTrig_Quest_11_Sovuhi_Rage_Old()
    call InitTrig_Quest_onKill()
    call InitTrig_OpenGates()
    call InitTrig_SecretAdd()
    call InitTrig_Azus()
    call InitTrig_AzusBuff()
    call InitTrig_Vulfern()
    call InitTrig_Vulfern1()
    call InitTrig_Bernaoz()
    call InitTrig_Bernaoz2()
    call InitTrig_TaroZulagStart()
    call InitTrig_TaroZulagStart1()
    call InitTrig_TaroZulagStart2()
    call InitTrig_TaroZulagDead()
    call InitTrig_TaroAddsGo()
    call InitTrig_AmatistaInstEnter()
    call InitTrig_AmatistaInst_EVADE()
    call InitTrig_AmatistaInst_onLeave()
    call InitTrig_AmatistaInst_onDied()
    call InitTrig_AmatistaBegin()
    call InitTrig_AmatistaDead()
    call InitTrig_Amatista_LS_effect()
    call InitTrig_Amatista_LS_chance()
    call InitTrig_Amatista_LS_ended()
    call InitTrig_Amatista_egg_runTimer()
    call InitTrig_Amatista_egg_goToLoop()
    call InitTrig_Amatista_egg_cameToEggSpawn()
    call InitTrig_Amatista_egg_create()
    call InitTrig_Amatista_egg_spawnSpiders()
    call InitTrig_Amatista_egg_died()
    call InitTrig_Amatista_goToCenter()
    call InitTrig_AmatistaShakle()
    call InitTrig_AmatistaPoison()
    call InitTrig_SovuhInstEnter()
    call InitTrig_SovuhInstLeave()
    call InitTrig_SovuhEnter()
    call InitTrig_Sovuh_EVADE()
    call InitTrig_Sovuh_onLeave()
    call InitTrig_Sovuh_onDied()
    call InitTrig_SovuhBegin()
    call InitTrig_SovuhDead()
    call InitTrig_SovuhSkillsTPLoop()
    call InitTrig_SovuhSkillsTP()
    call InitTrig_SovuhSkillsSovaLoop()
    call InitTrig_SovuhSkillsSova1()
    call InitTrig_SovuhSkillsSova2()
    call InitTrig_SovuhSkillsSova3()
    call InitTrig_SovuhSkillsSova4()
    call InitTrig_SovuhSkillsSova5()
    call InitTrig_SovuhSkillsSovaEnd()
    call InitTrig_SovuhSkillsSovaCreate()
    call InitTrig_SovuhSkillsSovaKill()
    call InitTrig_SovuhSkillsUltimate()
    call InitTrig_SovuhSkillsUltimate1()
    call InitTrig_SovuhBomb()
    call InitTrig_EnterOvo()
    call InitTrig_ovo7run1()
    call InitTrig_ovo7run2()
    call InitTrig_ovo7run3()
    call InitTrig_ovo7run4()
    call InitTrig_ovo7run5()
    call InitTrig_ovo7run6()
    call InitTrig_ovo7run7()
    call InitTrig_ovo7runSkills()
    call InitTrig_OvoSkills()
    //Function not found: call InitTrig_Inventory()
    //Function not found: call InitTrig_Inventory_Bags()
    //Function not found: call InitTrig_Inventory_Full_Inventory_Order()
    //Function not found: call InitTrig_Inventory_StackConfig()
    //Function not found: call InitTrig_Inventory_SplitConfig()
    call InitTrig_Trophy()
    call InitTrig_IDBSetup()
    call InitTrig_IDBInit()
    call InitTrig_IDSetup()
    call InitTrig_IDInit()
    call InitTrig_GoldCoin()
    call InitTrig_Set_Setup()
    call InitTrig_ISS_Initialization()
    call InitTrig_ISS_System()
    call InitTrig_CodeGen_Init()
    call InitTrig_CodeGen_Save()
    call InitTrig_CodeGen_Load()
    call InitTrig_Exp_Init()
    call InitTrig_Exp_onDie_Lisener()
    call InitTrig_Bound_Setup()
    call InitTrig_Bound_onPickup()
    call InitTrig_Bound_onShopBuy()
    call InitTrig_Item_Lvl()
    call InitTrig_Items_Classes()
    call InitTrig_Items_Hero_Classes()
    call InitTrig_Items_Hero_Classes_Get()
    call InitTrig_SP_Init()
    call InitTrig_onSpellPower()
    call InitTrig_onHealPower()
    call InitTrig_Respmob_start()
    call InitTrig_Respmob_start_resp_pleer()
    call InitTrig_Respmob_start_game_pleer()
    call InitTrig_Respmob_avtostart()
    call InitTrig_Respmob_units_life()
    call InitTrig_Respmob_dead()
    call InitTrig_Respmob_life()
    call InitTrig_Respmob_gametime()
    call InitTrig_Resb_RB_Lisener()
    call InitTrig_Resp_Wolfern()
    call InitTrig_Resp_Bernaoz()
    call InitTrig_Resp_Tarozulag()
    call InitTrig_Initialize_Recipes()
    //Function not found: call InitTrig_Recipe_Engine()
    call InitTrig_Teleport_Init()
    call InitTrig_Teleport_Great_Forest_dialog()
    call InitTrig_Teleport_Great_Forest_move()
    call InitTrig_Teleport_Middlestone_dialog()
    call InitTrig_Teleport_Middlestone_move()
    call InitTrig_Teleport_Loading_dialog()
    call InitTrig_Teleport_Loading_move()
    call InitTrig_Teleport_IceHills_dialog()
    call InitTrig_Teleport_IceHills_move()
    call InitTrig_Configuration()
    call InitTrig_Damage_Event()
    call InitTrig_After_Damage_Event()
    call InitTrig_Heal_Configuration()
    call InitTrig_Heal_Check_Loop()
    call InitTrig_Heal_Add_Unit()
    call InitTrig_Heal_Remove_Unit()
    call InitTrig_On_Heal()
    call InitTrig_Heal_Unit()
    call InitTrig_Heal_Adjust_On_Damage()
    call InitTrig_Heal_Adjust_After_Damage()
    call InitTrig_Update_Hero_Level_Req()
    call InitTrig_Level_up_spellbook_used()
    call InitTrig_Level_up_skill_selected()
    //Function not found: call InitTrig_OrderType()
    //Function not found: call InitTrig_OrderIds()
    //Function not found: call InitTrig_VectorT()
    //Function not found: call InitTrig_UnitDex()
    //Function not found: call InitTrig_Alloc()
    //Function not found: call InitTrig_RegisterNativeEvent()
    //Function not found: call InitTrig_RegisterPlayerUnitEvent()
    //Function not found: call InitTrig_TimerUtils()
    //Function not found: call InitTrig_Table()
    //Function not found: call InitTrig_PlayerUtils()
    call InitTrig_Unit_Event()
    call InitTrig_VKSetup()
    call InitTrig_VKRefresh()
    call InitTrig_VKCommands()
    call InitTrig_VKEndKick()
    call InitTrig_Human0_Stunning_blow()
    call InitTrig_Elf0_Mana_Strike()
    call InitTrig_Elf0_Nature_Strike()
endfunction

function RunInitializationTriggers takes nothing returns nothing
    call ConditionalTriggerExecute(gg_trg_PustoshWater)
    call ConditionalTriggerExecute(gg_trg_SaveLoad_Horse)
    call ConditionalTriggerExecute(gg_trg_DundeonCircles)
    call ConditionalTriggerExecute(gg_trg_Introduction_Info)
    call ConditionalTriggerExecute(gg_trg_Info_board_content)
    call ConditionalTriggerExecute(gg_trg_Spawn_Souls)
    call ConditionalTriggerExecute(gg_trg_Proff_1_Setup)
    call ConditionalTriggerExecute(gg_trg_SecretAdd)
    call ConditionalTriggerExecute(gg_trg_IDBSetup)
    call ConditionalTriggerExecute(gg_trg_IDSetup)
    call ConditionalTriggerExecute(gg_trg_Set_Setup)
    call ConditionalTriggerExecute(gg_trg_ISS_Initialization)
    call ConditionalTriggerExecute(gg_trg_CodeGen_Init)
    call ConditionalTriggerExecute(gg_trg_Exp_Init)
    call ConditionalTriggerExecute(gg_trg_Bound_Setup)
    call ConditionalTriggerExecute(gg_trg_Items_Hero_Classes)
    call ConditionalTriggerExecute(gg_trg_SP_Init)
    call ConditionalTriggerExecute(gg_trg_Respmob_start)
    call ConditionalTriggerExecute(gg_trg_Initialize_Recipes)
    call ConditionalTriggerExecute(gg_trg_Recipe_Engine)
    call ConditionalTriggerExecute(gg_trg_Configuration)
    call ConditionalTriggerExecute(gg_trg_Heal_Configuration)
    call ConditionalTriggerExecute(gg_trg_VKSetup)
endfunction

function InitCustomPlayerSlots takes nothing returns nothing
    // Player 0
    call SetPlayerStartLocation(Player(0), 0)
    call ForcePlayerStartLocation(Player(0), 0)
    call SetPlayerColor(Player(0), ConvertPlayerColor(0))
    call SetPlayerRacePreference(Player(0), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(0), false)
    call SetPlayerController(Player(0), MAP_CONTROL_USER)
    // Player 1
    call SetPlayerStartLocation(Player(1), 1)
    call ForcePlayerStartLocation(Player(1), 1)
    call SetPlayerColor(Player(1), ConvertPlayerColor(1))
    call SetPlayerRacePreference(Player(1), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(1), false)
    call SetPlayerController(Player(1), MAP_CONTROL_USER)
    // Player 2
    call SetPlayerStartLocation(Player(2), 2)
    call ForcePlayerStartLocation(Player(2), 2)
    call SetPlayerColor(Player(2), ConvertPlayerColor(2))
    call SetPlayerRacePreference(Player(2), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(2), false)
    call SetPlayerController(Player(2), MAP_CONTROL_USER)
    // Player 3
    call SetPlayerStartLocation(Player(3), 3)
    call ForcePlayerStartLocation(Player(3), 3)
    call SetPlayerColor(Player(3), ConvertPlayerColor(3))
    call SetPlayerRacePreference(Player(3), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(3), false)
    call SetPlayerController(Player(3), MAP_CONTROL_USER)
    // Player 4
    call SetPlayerStartLocation(Player(4), 4)
    call ForcePlayerStartLocation(Player(4), 4)
    call SetPlayerColor(Player(4), ConvertPlayerColor(4))
    call SetPlayerRacePreference(Player(4), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(4), false)
    call SetPlayerController(Player(4), MAP_CONTROL_USER)
    // Player 5
    call SetPlayerStartLocation(Player(5), 5)
    call ForcePlayerStartLocation(Player(5), 5)
    call SetPlayerColor(Player(5), ConvertPlayerColor(5))
    call SetPlayerRacePreference(Player(5), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(5), false)
    call SetPlayerController(Player(5), MAP_CONTROL_USER)
    // Player 6
    call SetPlayerStartLocation(Player(6), 6)
    call ForcePlayerStartLocation(Player(6), 6)
    call SetPlayerColor(Player(6), ConvertPlayerColor(6))
    call SetPlayerRacePreference(Player(6), RACE_PREF_HUMAN)
    call SetPlayerRaceSelectable(Player(6), false)
    call SetPlayerController(Player(6), MAP_CONTROL_USER)
    // Player 8
    call SetPlayerStartLocation(Player(8), 7)
    call ForcePlayerStartLocation(Player(8), 7)
    call SetPlayerColor(Player(8), ConvertPlayerColor(8))
    call SetPlayerRacePreference(Player(8), RACE_PREF_NIGHTELF)
    call SetPlayerRaceSelectable(Player(8), false)
    call SetPlayerController(Player(8), MAP_CONTROL_NEUTRAL)
    // Player 9
    call SetPlayerStartLocation(Player(9), 8)
    call ForcePlayerStartLocation(Player(9), 8)
    call SetPlayerColor(Player(9), ConvertPlayerColor(9))
    call SetPlayerRacePreference(Player(9), RACE_PREF_UNDEAD)
    call SetPlayerRaceSelectable(Player(9), false)
    call SetPlayerController(Player(9), MAP_CONTROL_COMPUTER)
endfunction

function InitCustomTeams takes nothing returns nothing
    // Force: TRIGSTR_047
    call SetPlayerTeam(Player(0), 0)
    call SetPlayerState(Player(0), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(1), 0)
    call SetPlayerState(Player(1), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(2), 0)
    call SetPlayerState(Player(2), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(3), 0)
    call SetPlayerState(Player(3), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(4), 0)
    call SetPlayerState(Player(4), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(5), 0)
    call SetPlayerState(Player(5), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(6), 0)
    call SetPlayerState(Player(6), PLAYER_STATE_ALLIED_VICTORY, 1)
    call SetPlayerTeam(Player(8), 0)
    call SetPlayerState(Player(8), PLAYER_STATE_ALLIED_VICTORY, 1)
    //   Allied
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(6), true)
    call SetPlayerAllianceStateAllyBJ(Player(0), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(6), true)
    call SetPlayerAllianceStateAllyBJ(Player(1), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(6), true)
    call SetPlayerAllianceStateAllyBJ(Player(2), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(6), true)
    call SetPlayerAllianceStateAllyBJ(Player(3), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(6), true)
    call SetPlayerAllianceStateAllyBJ(Player(4), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(6), true)
    call SetPlayerAllianceStateAllyBJ(Player(5), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(6), Player(8), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(0), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(1), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(2), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(3), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(4), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(5), true)
    call SetPlayerAllianceStateAllyBJ(Player(8), Player(6), true)
    //   Shared Vision
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(6), true)
    call SetPlayerAllianceStateVisionBJ(Player(0), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(6), true)
    call SetPlayerAllianceStateVisionBJ(Player(1), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(6), true)
    call SetPlayerAllianceStateVisionBJ(Player(2), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(6), true)
    call SetPlayerAllianceStateVisionBJ(Player(3), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(6), true)
    call SetPlayerAllianceStateVisionBJ(Player(4), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(6), true)
    call SetPlayerAllianceStateVisionBJ(Player(5), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(6), Player(8), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(0), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(1), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(2), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(3), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(4), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(5), true)
    call SetPlayerAllianceStateVisionBJ(Player(8), Player(6), true)
    // Force: TRIGSTR_1665
    call SetPlayerTeam(Player(9), 1)
endfunction

function InitAllyPriorities takes nothing returns nothing
    call SetStartLocPrioCount(0, 6)
    call SetStartLocPrio(0, 0, 1, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(0, 1, 2, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(0, 2, 3, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(0, 3, 4, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(0, 4, 5, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(0, 5, 6, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrioCount(1, 6)
    call SetStartLocPrio(1, 0, 0, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(1, 1, 2, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(1, 2, 3, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(1, 3, 4, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(1, 4, 5, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(1, 5, 6, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrioCount(2, 6)
    call SetStartLocPrio(2, 0, 0, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(2, 1, 1, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(2, 2, 3, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(2, 3, 4, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(2, 4, 5, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(2, 5, 6, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrioCount(3, 6)
    call SetStartLocPrio(3, 0, 0, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(3, 1, 1, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(3, 2, 2, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(3, 3, 4, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(3, 4, 5, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(3, 5, 6, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrioCount(4, 6)
    call SetStartLocPrio(4, 0, 0, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(4, 1, 1, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(4, 2, 2, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(4, 3, 3, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(4, 4, 5, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(4, 5, 6, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrioCount(5, 6)
    call SetStartLocPrio(5, 0, 0, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(5, 1, 1, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(5, 2, 2, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(5, 3, 3, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(5, 4, 4, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(5, 5, 6, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrioCount(6, 6)
    call SetStartLocPrio(6, 0, 0, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(6, 1, 1, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(6, 2, 2, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(6, 3, 3, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(6, 4, 4, MAP_LOC_PRIO_HIGH)
    call SetStartLocPrio(6, 5, 5, MAP_LOC_PRIO_HIGH)
endfunction

function main takes nothing returns nothing
    call SetCameraBounds(- 29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), - 30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), - 29952.0 + GetCameraMargin(CAMERA_MARGIN_LEFT), 29696.0 - GetCameraMargin(CAMERA_MARGIN_TOP), 29952.0 - GetCameraMargin(CAMERA_MARGIN_RIGHT), - 30208.0 + GetCameraMargin(CAMERA_MARGIN_BOTTOM))
    call SetDayNightModels("Environment\\DNC\\DNCLordaeron\\DNCLordaeronTerrain\\DNCLordaeronTerrain.mdl", "Environment\\DNC\\DNCLordaeron\\DNCLordaeronUnit\\DNCLordaeronUnit.mdl")
    call SetTerrainFogEx(0, 1550.0, 4250.0, 0.600, 0.824, 0.882, 0.824)
    call SetWaterBaseColor(255, 255, 255, 255)
    call NewSoundEnvironment("Default")
    call SetAmbientDaySound("VillageDay")
    call SetAmbientNightSound("VillageNight")
    call SetMapMusic("Music", true, 0)
    call CreateRegions()
    call CreateAllDestructables()
    call CreateAllItems()
    call CreateAllUnits()
    call InitBlizzard()

call ExecuteFunc("jasshelper__initstructs2429794140")
call ExecuteFunc("Ascii__onInit")
call ExecuteFunc("ItemRecipe__init")
call ExecuteFunc("TimerUtils__init")
call ExecuteFunc("YDTriggerSaveLoadSystem___Init")
call ExecuteFunc("PK_MapInit")

    call InitGlobals()
    call InitCustomTriggers()
    call RunInitializationTriggers()
endfunction

function config takes nothing returns nothing
    call SetMapName("TRIGSTR_000")
    call SetMapDescription("TRIGSTR_4980")
    call SetPlayers(9)
    call SetTeams(9)
    call SetGamePlacement(MAP_PLACEMENT_TEAMS_TOGETHER)
    call DefineStartLocation(0, 28352.0, 28288.0)
    call DefineStartLocation(1, 28352.0, 28288.0)
    call DefineStartLocation(2, 28352.0, 28288.0)
    call DefineStartLocation(3, 28352.0, 28288.0)
    call DefineStartLocation(4, 28352.0, 28288.0)
    call DefineStartLocation(5, 28352.0, 28288.0)
    call DefineStartLocation(6, 28352.0, 28288.0)
    call DefineStartLocation(7, 28352.0, 28288.0)
    call DefineStartLocation(8, 28352.0, 28288.0)
    // Player setup
    call InitCustomPlayerSlots()
    call InitCustomTeams()
    call InitAllyPriorities()
endfunction

function sa__Bag_getCurrentBag takes nothing returns boolean
    set f__result_integer=s__Bag_getCurrentBag(f__arg_unit1)
   return true
endfunction

function sa__Bag_setCurrentBag takes nothing returns boolean
    set f__result_boolean=s__Bag_setCurrentBag(f__arg_unit1,f__arg_integer1)
   return true
endfunction

function sa__UnitInventory_getFreeSlot takes nothing returns boolean
    set f__result_integer=s__UnitInventory_getFreeSlot(f__arg_unit1)
   return true
endfunction

function sa__UnitInventory_getItemSlot takes nothing returns boolean
    set f__result_integer=s__UnitInventory_getItemSlot(f__arg_unit1,f__arg_item1)
   return true
endfunction

function sa__UnitInventory_stackItem takes nothing returns boolean
    set f__result_boolean=s__UnitInventory_stackItem(f__arg_unit1,f__arg_item1)
   return true
endfunction

function sa__UnitInventory__set_drop_enabled takes nothing returns boolean
local boolean flag=f__arg_boolean1
        set Inventory__drop_enabled_p=flag
   return true
endfunction

function sa__InventoryData_isItemOwned takes nothing returns boolean
    set f__result_boolean=(HaveSavedInteger(Table__ht, (s__InventoryData_table), (GetHandleId((f__arg_item1))))) // INLINED!!
   return true
endfunction

function sa__InventoryData_getItemVector takes nothing returns boolean
    set f__result_integer=(LoadInteger(Table__ht, (s__InventoryData_table), (GetHandleId((f__arg_item1))))) // INLINED!!
   return true
endfunction

function sa__InventoryData_removeItem takes nothing returns boolean
    set f__result_boolean=s__InventoryData_removeItem(f__arg_this,f__arg_item1)
   return true
endfunction

function sa__UnitDex_Remove takes nothing returns boolean
    set f__result_boolean=s__UnitDex_Remove(f__arg_unit1,f__arg_boolean1)
   return true
endfunction

function sa___prototype22_TimerUtils__init takes nothing returns boolean

     local integer i=0
     local integer o=- 1
     local boolean oops= false
        if ( TimerUtils__didinit ) then
    return true
        else
            set TimerUtils__didinit=true
        endif
            set TimerUtils__ht=InitHashtable()
            loop
                exitwhen ( i == TimerUtils__QUANTITY )
                set s__TimerUtils__tT[i]= CreateTimer()
                call SaveInteger(TimerUtils__ht, 0, GetHandleId((s__TimerUtils__tT[i] )), ( TimerUtils__HELD)) // INLINED!!
                set i=i + 1
            endloop
            set TimerUtils__tN=TimerUtils__QUANTITY
    return true
endfunction

function jasshelper__initstructs2429794140 takes nothing returns nothing
    set st__Bag_getCurrentBag=CreateTrigger()
    call TriggerAddCondition(st__Bag_getCurrentBag,Condition( function sa__Bag_getCurrentBag))
    set st__Bag_setCurrentBag=CreateTrigger()
    call TriggerAddCondition(st__Bag_setCurrentBag,Condition( function sa__Bag_setCurrentBag))
    set st__UnitInventory_getFreeSlot=CreateTrigger()
    call TriggerAddCondition(st__UnitInventory_getFreeSlot,Condition( function sa__UnitInventory_getFreeSlot))
    set st__UnitInventory_getItemSlot=CreateTrigger()
    call TriggerAddCondition(st__UnitInventory_getItemSlot,Condition( function sa__UnitInventory_getItemSlot))
    set st__UnitInventory_stackItem=CreateTrigger()
    call TriggerAddCondition(st__UnitInventory_stackItem,Condition( function sa__UnitInventory_stackItem))
    set st__UnitInventory__set_drop_enabled=CreateTrigger()
    call TriggerAddCondition(st__UnitInventory__set_drop_enabled,Condition( function sa__UnitInventory__set_drop_enabled))
    set st__InventoryData_isItemOwned=CreateTrigger()
    call TriggerAddCondition(st__InventoryData_isItemOwned,Condition( function sa__InventoryData_isItemOwned))
    set st__InventoryData_getItemVector=CreateTrigger()
    call TriggerAddCondition(st__InventoryData_getItemVector,Condition( function sa__InventoryData_getItemVector))
    set st__InventoryData_removeItem=CreateTrigger()
    call TriggerAddCondition(st__InventoryData_removeItem,Condition( function sa__InventoryData_removeItem))
    set st__UnitDex_Remove=CreateTrigger()
    call TriggerAddCondition(st__UnitDex_Remove,Condition( function sa__UnitDex_Remove))
    set st___prototype22[1]=CreateTrigger()
    call TriggerAddAction(st___prototype22[1],function sa___prototype22_TimerUtils__init)
    call TriggerAddCondition(st___prototype22[1],Condition(function sa___prototype22_TimerUtils__init))


call ExecuteFunc("s__User_PlayerUtils__PlayerUtilsInit___onInit")
















































call ExecuteFunc("s__UnitDex_UnitDex__UnitDexCore___onInit")


call ExecuteFunc("s__RegisterNativeEvent__NativeEvent_RegisterNativeEvent__NativeEventInit___onInit")

call ExecuteFunc("s__IntegerVector_Alloc___onInit")

call ExecuteFunc("s__ItemSplit_Inventory__Init_T___onInit")
call ExecuteFunc("s__ItemSplit_ItemSplitConfig___onInit")

call ExecuteFunc("s__ItemStack_Inventory__Init_T___onInit")
call ExecuteFunc("s__ItemStack_ItemStackConfig___onInit")

call ExecuteFunc("s__ItemVector_Alloc___onInit")

call ExecuteFunc("s__InventoryData_Inventory__Init_T___onInit")






    call ExecuteFunc("s__OrderType_onInit")
    call ExecuteFunc("s__Inventory_onInit")
    call ExecuteFunc("s__UnitInventory_onInit")
    call ExecuteFunc("s__Bag_onInit")
    call ExecuteFunc("s__FullInventory_onInit")
endfunction

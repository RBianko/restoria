function Trig_CodeGen_LoadConditions takes nothing returns boolean
    return ( ( StringCase(SubStringBJ(GetEventPlayerChatString(), 1, 6), false) == "-load " ) )
endfunction

function Trig_CodeGen_LoadFunc010002 takes nothing returns nothing
    call RemoveUnit(GetEnumUnit())
endfunction

function Trig_CodeGen_LoadFunc011A takes nothing returns nothing
    set udg_IB_Item=GetEnumItem()
    set udg_IB_Key=GetHandleId(udg_IB_Item)
    if HaveSavedBoolean(udg_IB_Hashtable, udg_IB_Key, 0) then
    set udg_IB_PlayerOwned=LoadPlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1)
    if ( ( GetTriggerPlayer() == udg_IB_PlayerOwned ) ) then
        call RemoveItem(GetEnumItem())
    else
    endif
    else
    endif
endfunction

function Trig_CodeGen_LoadActions takes nothing returns nothing
    // --------------------
    // Check if load is valid
    // --------------------
    set udg_Code=SubStringBJ(GetEventPlayerChatString(), 7, 999)
    call CodeGen_Load(udg_Code)
    if ( ( udg_SaveLoad_Valid == false ) ) then
        call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetTriggerPlayer()), 10.00, udg_SaveLoad_Error)
        return
    else
    endif
    // --------------------
    set udg_LoadCount=0
    call ForGroupBJ((YDWEGetUnitsOfPlayerMatchingNull((GetTriggerPlayer()) , null)), function Trig_CodeGen_LoadFunc010002) // INLINED!!
    call EnumItemsInRectBJ(GetPlayableMapRect(), function Trig_CodeGen_LoadFunc011A)
    // --------------------
    // We being with loading the hero first (because that's what we saved first).
    // --------------------
    call CreateNUnitsAtLoc(1, udg_SaveLoad_Hero[udg_Load[udg_LoadCount]], GetTriggerPlayer(), GetRectCenter(udg_SaveLoad_SpotHero[GetConvertedPlayerId(GetTriggerPlayer())]), bj_UNIT_FACING)
    set udg_Hero=GetLastCreatedUnit()
    call SelectUnitForPlayerSingle(GetLastCreatedUnit(), GetTriggerPlayer())
    set udg_HeroPlayer[GetConvertedPlayerId(GetTriggerPlayer())]=GetLastCreatedUnit()
    set udg_PetHero[GetConvertedPlayerId(GetTriggerPlayer())]=GetLastCreatedUnit()
    call PanCameraToTimedLocForPlayer(GetTriggerPlayer(), GetUnitLoc(GetLastCreatedUnit()), 0.10)
    // --------------------
    // Load heroes level
    // --------------------
    set udg_LoadCount=( udg_LoadCount + 1 )
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=( udg_Load[udg_LoadCount] - 1 )
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        call SetHeroLevelBJ(udg_Hero, ( GetHeroLevel(udg_Hero) + 1 ), false)
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    // Create pet
    call CreateNUnitsAtLoc(1, 'U002', GetTriggerPlayer(), GetRectCenter(udg_SaveLoad_SpotPet[GetConvertedPlayerId(GetTriggerPlayer())]), bj_UNIT_FACING)
    call SetHeroLevelBJ(GetLastCreatedUnit(), ( GetHeroLevel(udg_Hero) + 5 ), false)
    call SuspendHeroXPBJ(false, GetLastCreatedUnit())
    set udg_Pet[GetConvertedPlayerId(GetTriggerPlayer())]=GetLastCreatedUnit()
    set udg_TempPet=GetLastCreatedUnit()
    set udg_DPet=GetLastCreatedUnit()
    call s__Bag_setBagAmount(udg_DPet , 2)
    set udg_i=s__Bag_getCurrentBag(udg_DPet)
    set udg_PetShow[( GetConvertedPlayerId(GetTriggerPlayer()) - 1 )]=1
    // --------------------
    // Load players gold
    // --------------------
    set udg_LoadCount=( udg_LoadCount + 1 )
    call SetPlayerStateBJ(GetTriggerPlayer(), PLAYER_STATE_RESOURCE_GOLD, udg_Load[udg_LoadCount])
    // --------------------
    // Hero items
    // --------------------
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=6
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        set udg_LoadCount=( udg_LoadCount + 1 )
        call CreateItemLoc(udg_SaveLoad_Item[udg_Load[udg_LoadCount]], GetRectCenter(udg_SaveLoad_SpotHero[GetConvertedPlayerId(GetTriggerPlayer())]))
        // BOUND
        set udg_IB_Item=GetLastCreatedItem()
        set udg_IB_Key=GetHandleId(udg_IB_Item)
        set udg_IB_IsOwned=true
        set udg_IB_PlayerOwned=GetTriggerPlayer()
        call SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
        call SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
    // --------------------
    // Load backpack
    // --------------------
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=3
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        // Loop for Bags
        set udg_Bag=GetForLoopIndexA()
        set bj_forLoopBIndex=1
        set bj_forLoopBIndexEnd=7
        loop
            exitwhen bj_forLoopBIndex > bj_forLoopBIndexEnd
            set udg_LoadCount=( udg_LoadCount + 1 )
            call CreateItemLoc(udg_SaveLoad_Item[udg_Load[udg_LoadCount]], GetRectCenter(udg_SaveLoad_SpotPet[GetConvertedPlayerId(GetTriggerPlayer())]))
            // BOUND
            set udg_IB_Item=GetLastCreatedItem()
            set udg_IB_Key=GetHandleId(udg_IB_Item)
            set udg_IB_IsOwned=true
            set udg_IB_PlayerOwned=GetTriggerPlayer()
            call SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
            call SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
            set bj_forLoopBIndex=bj_forLoopBIndex + 1
        endloop
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_CodeGen_Load takes nothing returns nothing
    set gg_trg_CodeGen_Load=CreateTrigger()
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(0), "-load ", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(1), "-load ", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(2), "-load ", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(3), "-load ", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(4), "-load ", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(5), "-load ", false)
    call TriggerRegisterPlayerChatEvent(gg_trg_CodeGen_Load, Player(6), "-load ", false)
    call TriggerAddCondition(gg_trg_CodeGen_Load, Condition(function Trig_CodeGen_LoadConditions))
    call TriggerAddAction(gg_trg_CodeGen_Load, function Trig_CodeGen_LoadActions)
endfunction

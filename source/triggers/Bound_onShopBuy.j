function Trig_Bound_onShopBuyActions takes nothing returns nothing
    set udg_IB_Item=GetSoldItem()
    set udg_IB_Key=GetHandleId(udg_IB_Item)
    set udg_IB_IsOwned=true
    set udg_IB_PlayerOwned=GetOwningPlayer(GetBuyingUnit())
    call SaveBoolean(udg_IB_Hashtable, udg_IB_Key, 0, udg_IB_IsOwned)
    call SavePlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1, udg_IB_PlayerOwned)
endfunction

function InitTrig_Bound_onShopBuy takes nothing returns nothing
    set gg_trg_Bound_onShopBuy=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Bound_onShopBuy, EVENT_PLAYER_UNIT_SELL_ITEM)
    call TriggerAddAction(gg_trg_Bound_onShopBuy, function Trig_Bound_onShopBuyActions)
endfunction

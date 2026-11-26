function Trig_Bound_onPickupActions takes nothing returns nothing
    set udg_IB_Item=GetManipulatedItem()
    set udg_IB_Key=GetHandleId(udg_IB_Item)
    if HaveSavedBoolean(udg_IB_Hashtable, udg_IB_Key, 0) then
    set udg_IB_PlayerOwned=LoadPlayerHandle(udg_IB_Hashtable, udg_IB_Key, 1)
    if ( ( GetTriggerPlayer() == udg_IB_PlayerOwned ) ) then
    else
        set udg_TempPlayerGroup=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
        call UnitRemoveItemSwapped(udg_IB_Item, GetTriggerUnit())
        call CreateTextTagUnitBJ(( ( udg_MessageColor + udg_IB_WarningMessage ) + ( udg_PlayerColor[GetConvertedPlayerId(udg_IB_PlayerOwned)] + ( GetPlayerName(udg_IB_PlayerOwned) + "|r" ) ) ), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
        set udg_TempFloatingText=GetLastCreatedTextTag()
        call SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
        call SetTextTagPermanent(udg_TempFloatingText, false)
        call SetTextTagLifespan(udg_TempFloatingText, udg_IB_FloatingTextLifeTime)
        call SetTextTagFadepoint(udg_TempFloatingText, udg_IB_FloatingTextLifeTimeFade)
        call DestroyForce(udg_TempPlayerGroup)
    endif
    else
    endif
endfunction

function InitTrig_Bound_onPickup takes nothing returns nothing
    set gg_trg_Bound_onPickup=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Bound_onPickup, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddAction(gg_trg_Bound_onPickup, function Trig_Bound_onPickupActions)
endfunction

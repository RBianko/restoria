function Trig_Item_LvlActions takes nothing returns nothing
    set udg_ItemLevel=R2I(GetItemLifeBJ(GetManipulatedItem()))
    if ( ( GetHeroLevel(GetTriggerUnit()) >= udg_ItemLevel ) ) then
    else
        set udg_TempPlayerGroup=YDWEGetForceOfPlayerNull(GetTriggerPlayer())
        call UnitRemoveItemSwapped(GetManipulatedItem(), GetTriggerUnit())
        call CreateTextTagUnitBJ(( ( udg_MessageColor + "Required Level: " ) + ( "|cFFD70000" + I2S(udg_ItemLevel) ) ), GetTriggerUnit(), 0, 10, 100.00, 100, 100.00, 0)
        set udg_TempFloatingText=GetLastCreatedTextTag()
        call SetTextTagVelocityBJ(udg_TempFloatingText, udg_IB_FloatingTextSpeed, GetRandomDirectionDeg())
        call SetTextTagPermanent(udg_TempFloatingText, false)
        call SetTextTagLifespan(udg_TempFloatingText, udg_IB_FloatingTextLifeTime)
        call SetTextTagFadepoint(udg_TempFloatingText, udg_IB_FloatingTextLifeTimeFade)
        call DestroyForce(udg_TempPlayerGroup)
    endif
endfunction

function InitTrig_Item_Lvl takes nothing returns nothing
    set gg_trg_Item_Lvl=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Item_Lvl, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddAction(gg_trg_Item_Lvl, function Trig_Item_LvlActions)
endfunction

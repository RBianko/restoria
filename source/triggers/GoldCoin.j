function Trig_GoldCoinConditions takes nothing returns boolean
    return ( ( GetItemTypeId(GetManipulatedItem()) == 'I029' ) )
endfunction

function Trig_GoldCoinActions takes nothing returns nothing
    call SetPlayerStateBJ(GetOwningPlayer(GetManipulatingUnit()), PLAYER_STATE_RESOURCE_GOLD, ( GetPlayerState(GetOwningPlayer(GetManipulatingUnit()), PLAYER_STATE_RESOURCE_GOLD) + ( GetRandomInt(10, 15) + ( GetUnitLevel(GetManipulatingUnit()) * 2 ) ) ))
endfunction

function InitTrig_GoldCoin takes nothing returns nothing
    set gg_trg_GoldCoin=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_GoldCoin, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_GoldCoin, Condition(function Trig_GoldCoinConditions))
    call TriggerAddAction(gg_trg_GoldCoin, function Trig_GoldCoinActions)
endfunction

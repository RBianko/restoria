function Trig_Items_Hero_Classes_GetConditions takes nothing returns boolean
    return ( ( GetUnitTypeId(GetTriggerUnit()) != 'U002' ) )
endfunction

function Trig_Items_Hero_Classes_GetFunc002Func001Func001Func001001001 takes nothing returns boolean
    return ( ( GetFilterPlayer() == GetOwningPlayer(GetTriggerUnit()) ) )
endfunction

function Trig_Items_Hero_Classes_GetActions takes nothing returns nothing
    set bj_forLoopAIndex=1
    set bj_forLoopAIndexEnd=udg_ItemHeroClassCount
    loop
        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
        if ( ( GetItemTypeId(GetManipulatedItem()) == udg_ItemHeroClass[GetForLoopIndexA()] ) ) then
            if ( ( GetUnitTypeId(GetManipulatingUnit()) == udg_ItemHero[GetForLoopIndexA()] ) ) then
            else
                call DisplayTextToForce(YDWEGetPlayersMatchingNull(Condition(function Trig_Items_Hero_Classes_GetFunc002Func001Func001Func001001001)), ( "This item can only be equipped by " + ( "|cffffcc00" + udg_ItemHeroName[1] ) ))
                call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
            endif
        else
        endif
        set bj_forLoopAIndex=bj_forLoopAIndex + 1
    endloop
endfunction

function InitTrig_Items_Hero_Classes_Get takes nothing returns nothing
    set gg_trg_Items_Hero_Classes_Get=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Items_Hero_Classes_Get, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Items_Hero_Classes_Get, Condition(function Trig_Items_Hero_Classes_GetConditions))
    call TriggerAddAction(gg_trg_Items_Hero_Classes_Get, function Trig_Items_Hero_Classes_GetActions)
endfunction

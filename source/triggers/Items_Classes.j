function Trig_Items_ClassesConditions takes nothing returns boolean
    return ( ( GetManipulatingUnit() == udg_HeroPlayer[GetConvertedPlayerId(GetOwningPlayer(GetManipulatingUnit()))] ) )
endfunction

function Trig_Items_ClassesActions takes nothing returns nothing
    set udg_Items_Integer_1=0
    set udg_Items_Integer_2=0
    set udg_Items_Integer_3=0
    set udg_Items_Variable_1=1
    set udg_Items_Variable_2=1
    set udg_Items_Variable_3=1
    if ( ( ( GetItemLevel(GetManipulatedItem()) == 0 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT ) ) ) then
        set bj_forLoopAIndex=1
        set bj_forLoopAIndexEnd=6
        loop
            exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
            if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT ) ) ) then
                set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
            else
            endif
            set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
            set bj_forLoopAIndex=bj_forLoopAIndex + 1
        endloop
        if ( ( udg_Items_Integer_1 >= 2 ) ) then
            call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
            call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2774")
        else
        endif
    else
        if ( ( ( GetItemLevel(GetManipulatedItem()) == 1 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT ) ) ) then
            set bj_forLoopAIndex=1
            set bj_forLoopAIndexEnd=6
            loop
                exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT ) ) ) then
                    set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                else
                endif
                set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                set bj_forLoopAIndex=bj_forLoopAIndex + 1
            endloop
            if ( ( udg_Items_Integer_1 >= 2 ) ) then
                call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2773")
            else
            endif
        else
            if ( ( ( GetItemLevel(GetManipulatedItem()) == 2 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_PERMANENT ) ) ) then
                set bj_forLoopAIndex=1
                set bj_forLoopAIndexEnd=6
                loop
                    exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                    if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_PERMANENT ) ) ) then
                        set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                    else
                    endif
                    set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                    set bj_forLoopAIndex=bj_forLoopAIndex + 1
                endloop
                if ( ( udg_Items_Integer_1 >= 2 ) ) then
                    call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2772")
                else
                endif
            else
                if ( ( ( GetItemLevel(GetManipulatedItem()) == 1 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED ) ) ) then
                    set bj_forLoopAIndex=1
                    set bj_forLoopAIndexEnd=6
                    loop
                        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                        if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED ) ) ) then
                            set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                        else
                        endif
                        set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                        if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 3 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED ) ) ) then
                            set udg_Items_Integer_2=( udg_Items_Integer_2 + 1 )
                        else
                        endif
                        set udg_Items_Variable_2=( udg_Items_Variable_2 + 1 )
                        if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 2 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED ) ) ) then
                            set udg_Items_Integer_3=( udg_Items_Integer_3 + 1 )
                        else
                        endif
                        set udg_Items_Variable_3=( udg_Items_Variable_3 + 1 )
                        set bj_forLoopAIndex=bj_forLoopAIndex + 1
                    endloop
                    if ( ( udg_Items_Integer_1 >= 3 ) ) then
                        call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                        call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2771")
                    else
                        if ( ( udg_Items_Integer_2 >= 1 ) ) then
                            call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                            call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2770")
                        else
                            if ( ( udg_Items_Integer_1 >= 2 ) and ( udg_Items_Integer_3 >= 1 ) ) then
                                call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2769")
                            else
                            endif
                        endif
                    endif
                else
                    if ( ( ( GetItemLevel(GetManipulatedItem()) == 3 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED ) ) ) then
                        set bj_forLoopAIndex=1
                        set bj_forLoopAIndexEnd=6
                        loop
                            exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                            if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 3 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED ) ) ) then
                                set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                            else
                            endif
                            set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                            if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 1 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED ) ) ) then
                                set udg_Items_Integer_2=( udg_Items_Integer_2 + 1 )
                            else
                            endif
                            set udg_Items_Variable_2=( udg_Items_Variable_2 + 1 )
                            if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 2 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED ) ) ) then
                                set udg_Items_Integer_3=( udg_Items_Integer_3 + 1 )
                            else
                            endif
                            set udg_Items_Variable_3=( udg_Items_Variable_3 + 1 )
                            set bj_forLoopAIndex=bj_forLoopAIndex + 1
                        endloop
                        if ( ( udg_Items_Integer_1 >= 2 ) ) then
                            call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                            call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2768")
                        else
                            if ( ( udg_Items_Integer_2 >= 1 ) ) then
                                call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2767")
                            else
                                if ( ( udg_Items_Integer_3 >= 1 ) ) then
                                    call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2766")
                                else
                                endif
                            endif
                        endif
                    else
                        if ( ( ( GetItemLevel(GetManipulatedItem()) == 2 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED ) ) ) then
                            set bj_forLoopAIndex=1
                            set bj_forLoopAIndexEnd=6
                            loop
                                exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                                if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED ) ) ) then
                                    set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                                else
                                endif
                                set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                                if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == 1 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_2)) == ITEM_TYPE_CHARGED ) ) ) then
                                    set udg_Items_Integer_2=( udg_Items_Integer_2 + 1 )
                                else
                                endif
                                set udg_Items_Variable_2=( udg_Items_Variable_2 + 1 )
                                if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == 3 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_3)) == ITEM_TYPE_CHARGED ) ) ) then
                                    set udg_Items_Integer_3=( udg_Items_Integer_3 + 1 )
                                else
                                endif
                                set udg_Items_Variable_3=( udg_Items_Variable_3 + 1 )
                                set bj_forLoopAIndex=bj_forLoopAIndex + 1
                            endloop
                            if ( ( udg_Items_Integer_1 >= 2 ) ) then
                                call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2765")
                            else
                                if ( ( udg_Items_Integer_2 >= 2 ) ) then
                                    call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2764")
                                else
                                    if ( ( udg_Items_Integer_3 >= 1 ) ) then
                                        call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                        call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2763")
                                    else
                                    endif
                                endif
                            endif
                        else
                            if ( ( ( GetItemLevel(GetManipulatedItem()) == 0 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP ) ) ) then
                                set bj_forLoopAIndex=1
                                set bj_forLoopAIndexEnd=6
                                loop
                                    exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                                    if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP ) ) ) then
                                        set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                                    else
                                    endif
                                    set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                                    set bj_forLoopAIndex=bj_forLoopAIndex + 1
                                endloop
                                if ( ( udg_Items_Integer_1 >= 2 ) ) then
                                    call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2762")
                                else
                                endif
                            else
                                if ( ( ( GetItemLevel(GetManipulatedItem()) == 1 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP ) ) ) then
                                    set bj_forLoopAIndex=1
                                    set bj_forLoopAIndexEnd=6
                                    loop
                                        exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                                        if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 1 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP ) ) ) then
                                            set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                                        else
                                        endif
                                        set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                                        set bj_forLoopAIndex=bj_forLoopAIndex + 1
                                    endloop
                                    if ( ( udg_Items_Integer_1 >= 3 ) ) then
                                        call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                        call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2761")
                                    else
                                    endif
                                else
                                    if ( ( ( GetItemLevel(GetManipulatedItem()) == 2 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP ) ) ) then
                                        set bj_forLoopAIndex=1
                                        set bj_forLoopAIndexEnd=6
                                        loop
                                            exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                                            if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 2 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP ) ) ) then
                                                set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                                            else
                                            endif
                                            set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                                            set bj_forLoopAIndex=bj_forLoopAIndex + 1
                                        endloop
                                        if ( ( udg_Items_Integer_1 >= 2 ) ) then
                                            call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                            call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2760")
                                        else
                                        endif
                                    else
                                        if ( ( ( GetItemLevel(GetManipulatedItem()) == 3 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_POWERUP ) ) ) then
                                            set bj_forLoopAIndex=1
                                            set bj_forLoopAIndexEnd=6
                                            loop
                                                exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                                                if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 3 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_POWERUP ) ) ) then
                                                    set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                                                else
                                                endif
                                                set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                                                set bj_forLoopAIndex=bj_forLoopAIndex + 1
                                            endloop
                                            if ( ( udg_Items_Integer_1 >= 2 ) ) then
                                                call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                                call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2759")
                                            else
                                            endif
                                        else
                                            if ( ( ( GetItemLevel(GetManipulatedItem()) == 0 ) and ( GetItemType(GetManipulatedItem()) == ITEM_TYPE_CHARGED ) ) ) then
                                                set bj_forLoopAIndex=1
                                                set bj_forLoopAIndexEnd=6
                                                loop
                                                    exitwhen bj_forLoopAIndex > bj_forLoopAIndexEnd
                                                    if ( ( ( GetItemLevel(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == 0 ) and ( GetItemType(UnitItemInSlotBJ(GetManipulatingUnit(), udg_Items_Variable_1)) == ITEM_TYPE_CHARGED ) ) ) then
                                                        set udg_Items_Integer_1=( udg_Items_Integer_1 + 1 )
                                                    else
                                                    endif
                                                    set udg_Items_Variable_1=( udg_Items_Variable_1 + 1 )
                                                    set bj_forLoopAIndex=bj_forLoopAIndex + 1
                                                endloop
                                                if ( ( udg_Items_Integer_1 >= 2 ) ) then
                                                    call UnitRemoveItemSwapped(GetManipulatedItem(), GetManipulatingUnit())
                                                    call DisplayTimedTextToForce(YDWEGetForceOfPlayerNull(GetOwningPlayer(GetManipulatingUnit())), 5.00, "TRIGSTR_2758")
                                                else
                                                endif
                                            else
                                            endif
                                        endif
                                    endif
                                endif
                            endif
                        endif
                    endif
                endif
            endif
        endif
    endif
endfunction

function InitTrig_Items_Classes takes nothing returns nothing
    set gg_trg_Items_Classes=CreateTrigger()
    call TriggerRegisterAnyUnitEventBJ(gg_trg_Items_Classes, EVENT_PLAYER_UNIT_PICKUP_ITEM)
    call TriggerAddCondition(gg_trg_Items_Classes, Condition(function Trig_Items_ClassesConditions))
    call TriggerAddAction(gg_trg_Items_Classes, function Trig_Items_ClassesActions)
endfunction

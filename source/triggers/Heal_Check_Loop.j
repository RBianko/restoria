function Trig_Heal_Check_LoopActions takes nothing returns nothing
    set udg_heal_exitwhen=( udg_heal_count - 1 )
    set udg_heal_integer=0
    loop
        exitwhen udg_heal_integer > udg_heal_exitwhen
        set udg_heal_integer=udg_heal_indices[udg_heal_integer]
        //  
        set udg_heal_target=udg_UDexUnits[udg_heal_integer]
        set udg_heal_life=GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target)
        set udg_heal_diff=( udg_heal_life - udg_heal_lastLife[udg_heal_integer] )
        set udg_heal_lastLife[udg_heal_integer]=udg_heal_life
        //  
        set udg_heal_amount=( udg_heal_diff - RMaxBJ(0.00, udg_heal_regen[udg_heal_integer]) )
        if ( ( udg_heal_amount >= udg_HEAL_THRESHOLD ) ) then
            set udg_HealEvent=1.00
            set udg_HealEvent=0.00
        else
            set udg_heal_regen[udg_heal_integer]=( ( udg_heal_regen[udg_heal_integer] + udg_heal_diff ) * 0.50 )
            // The next section was added in version 1.1.0.0 to introduce regeneration events.
            set udg_regen_buildup[udg_heal_integer]=( udg_regen_buildup[udg_heal_integer] + udg_heal_diff )
            set udg_regen_timeleft[udg_heal_integer]=( udg_regen_timeleft[udg_heal_integer] - udg_HEAL_CHECK_INTERVAL )
            if ( ( udg_regen_timeleft[udg_heal_integer] <= 0.00 ) ) then
                // Reset the regen event clock
                set udg_regen_timeleft[udg_heal_integer]=udg_REGEN_EVENT_INTERVAL
                // Analyze the amount regenerated in the past REGEN_CHECK_INTERVAL
                set udg_heal_amount=udg_regen_buildup[udg_heal_integer]
                set udg_regen_buildup[udg_heal_integer]=0.00
                if ( ( IsUnitType(udg_heal_target, UNIT_TYPE_HERO) == true ) ) then
                    // Don't spam the event due to regeneration caused by hero attributes
                    set udg_heal_diff=( udg_heal_amount - ( I2R(GetHeroStatBJ(bj_HEROSTAT_STR, udg_heal_target, true)) * udg_REGEN_STRENGTH_VALUE ) )
                else
                    set udg_heal_diff=udg_heal_amount
                endif
                if ( ( udg_heal_diff >= udg_REGEN_THRESHOLD ) ) then
                    set udg_HealEvent=0.50
                    set udg_HealEvent=0.00
                else
                endif
            else
            endif
        endif
        //  
        set udg_heal_integer=udg_heal_indexRef[udg_heal_integer]
        set udg_heal_integer=udg_heal_integer + 1
    endloop
endfunction

function InitTrig_Heal_Check_Loop takes nothing returns nothing
    set gg_trg_Heal_Check_Loop=CreateTrigger()
    call DisableTrigger(gg_trg_Heal_Check_Loop)
    call TriggerRegisterTimerExpireEvent(gg_trg_Heal_Check_Loop, udg_heal_timer)
    call TriggerAddAction(gg_trg_Heal_Check_Loop, function Trig_Heal_Check_LoopActions)
endfunction

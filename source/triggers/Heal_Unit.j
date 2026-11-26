function Trig_Heal_UnitActions takes nothing returns nothing
    local integer id= udg_heal_integer
    local real amount= udg_heal_amount
    local unit source
    set udg_heal_target=udg_NextHealTarget
    set udg_heal_integer=GetUnitUserData(udg_heal_target)
    set udg_heal_life=GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target)
    if ( ( udg_heal_check == true ) ) then
        set udg_heal_check=false
        set udg_heal_amount=( ( udg_heal_life - ( ( udg_heal_regen[udg_heal_integer] * TimerGetElapsed(udg_heal_timer) ) / udg_HEAL_CHECK_INTERVAL ) ) - udg_heal_lastLife[udg_heal_integer] )
        // A potential heal still has to exceed HEAL_THRESHOLD
        set udg_heal_diff=udg_HEAL_THRESHOLD
    else
        call SetUnitLifeBJ(udg_heal_target, ( GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target) + udg_NextHealAmount ))
        set udg_heal_amount=( GetUnitStateSwap(UNIT_STATE_LIFE, udg_heal_target) - udg_heal_life )
        // If the heal ended up being less than 1.00, ignore the event
        set udg_heal_diff=1.00
    endif
    // Don't run the event if there was little to nothing to heal
    if ( ( udg_heal_amount >= udg_heal_diff ) ) then
        // Don't let the event for this heal run more than once
        set udg_heal_lastLife[udg_heal_integer]=( udg_heal_lastLife[udg_heal_integer] + udg_heal_amount )
        // Set the source, if one was assigned
        set source=udg_heal_source
        set udg_heal_source=udg_NextHealSource
        // Fire the event
        set udg_HealEvent=0.00
        set udg_HealEvent=1.00
        set udg_HealEvent=0.00
        // Reset the source, if a previous one was assigned
        set udg_heal_source=source
        set source=null
    else
    endif
    // Reset variables to their previous states
    set udg_heal_amount=amount
    set udg_heal_integer=id
    set udg_heal_target=udg_UDexUnits[udg_heal_integer]
    set udg_NextHealAmount=0.00
    set udg_NextHealSource=null
    set udg_NextHealTarget=null
endfunction

function InitTrig_Heal_Unit takes nothing returns nothing
    set gg_trg_Heal_Unit=CreateTrigger()
    call TriggerAddAction(gg_trg_Heal_Unit, function Trig_Heal_UnitActions)
endfunction

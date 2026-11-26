function InitTrig_Damage_Engine takes nothing returns nothing
    local unit u= CreateUnit(Player(bj_PLAYER_NEUTRAL_EXTRA), 'uloc', 0, 0, 0)
    local integer i= bj_MAX_PLAYERS

    //Create this trigger with UnitIndexEvents in order add and remove units
    //as they are created or removed.
    local trigger t= CreateTrigger()
    call TriggerRegisterVariableEvent(t, "PKG_DE_UnitIndexEvent", EQUAL, 1.00)
    call TriggerRegisterVariableEvent(t, "PKG_DE_UnitIndexEvent", EQUAL, 2.00)
    call TriggerAddCondition(t, Filter(function SetupDmgEv))
    set t=null
    
    //Create trigger for storing all EVENT_UNIT_DAMAGED events.
    call CreateDmgEvTrg()
    
    //Create GUI-friendly trigger for cleaning up after UnitDamageTarget.
    set PKG_DE_ClearDamageEvent=CreateTrigger()
    call TriggerAddCondition(PKG_DE_ClearDamageEvent, Filter(function PreCheckDamagedLifeEvent))
    
    //Disable SpellDamageAbility for every player.
    loop
        set i=i - 1
        call SetPlayerAbilityAvailable(Player(i), PKG_DE_SpellDamageAbility, false)
        exitwhen i == 0
    endloop
    
    //Preload abilities.
    call UnitAddAbility(u, PKG_DE_DamageBlockingAbility)
    call UnitAddAbility(u, PKG_DE_SpellDamageAbility)
    call RemoveUnit(u)
    set u=null
endfunction

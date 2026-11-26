function Trig_Damage_EventActions takes nothing returns nothing
    set PKG_DE_DamageEventAmount=((PKG_DE_DamageEventAmount)*1.0) // INLINED!!
endfunction

function InitTrig_Damage_Event takes nothing returns nothing
    set gg_trg_Damage_Event=CreateTrigger()
    call PK_DE_DamageEvent(gg_trg_Damage_Event)
    call TriggerAddAction(gg_trg_Damage_Event, function Trig_Damage_EventActions)
endfunction

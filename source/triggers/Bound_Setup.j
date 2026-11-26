function Trig_Bound_SetupActions takes nothing returns nothing
    // IB_FloatingTextLifeTime sets the duration of the Floating Text
    // IB_FloatingTextLifeTimeFade sets the fading duration of the Floating Text, it is suggested this value should be half the IB_FloatingTextLifeTime value
    // IB_FloatingTextSpeed sets the speed of the Floating Text
    // IB_WarningMessage sets the message that would appear for the Floating Text, you should leave a space at end of the message
    // ----------
    // DATA CONFIGURABLES
    set udg_IB_FloatingTextLifeTime=3.00
    set udg_IB_FloatingTextLifeTimeFade=1.50
    set udg_IB_FloatingTextSpeed=32.00
    // END OF DATA CONFIGURABLES
    // ----------
    // MISC CONFIGURABLES
    set udg_MessageColor="|cffffcc00"
    set udg_IB_WarningMessage="This item *bound* to: "
    // END OF MISC CONFIGURABLES
    // ----------
    set udg_IB_Hashtable=InitHashtable()
    set udg_PlayerColor[1]="|CFFFF0303"
    set udg_PlayerColor[2]="|CFF0042FF"
    set udg_PlayerColor[3]="|CFF1CB619"
    set udg_PlayerColor[4]="|CFF540081"
    set udg_PlayerColor[5]="|CFFFFFF01"
    set udg_PlayerColor[6]="|CFFFE8A0E"
    set udg_PlayerColor[7]="|CFF20C000"
    set udg_PlayerColor[8]="|CFFE55BB0"
    set udg_PlayerColor[9]="|CFF959697"
    set udg_PlayerColor[10]="|CFF7EBFF1"
    set udg_PlayerColor[11]="|CFF106246"
    set udg_PlayerColor[12]="|CFF4E2A04"
endfunction

function InitTrig_Bound_Setup takes nothing returns nothing
    set gg_trg_Bound_Setup=CreateTrigger()
    call TriggerAddAction(gg_trg_Bound_Setup, function Trig_Bound_SetupActions)
endfunction

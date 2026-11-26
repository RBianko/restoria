function Trig_ConfigurationActions takes nothing returns nothing
    // Configure the duration and size of the floating texts
    set udg_Text_Duration=2.00
    set udg_TextSize_dmg=7.50
    set udg_TextSize_spells=10.00
    // -
    // These are strings to make the floating texts use the matching players colors
    // Neutral Hostile will be using white
    set udg_PlayerColors[1]="|c00FF0303"
    set udg_PlayerColors[2]="|c000042FF"
    set udg_PlayerColors[3]="|c001CE6B9"
    set udg_PlayerColors[4]="|c00540081"
    set udg_PlayerColors[5]="|c00FFFC01"
    set udg_PlayerColors[6]="|c00fEBA0E"
    set udg_PlayerColors[7]="|c0020C000"
    set udg_PlayerColors[8]="|c00E55BB0"
    set udg_PlayerColors[9]="|c00959697"
    set udg_PlayerColors[10]="|c007EBFF1"
    set udg_PlayerColors[11]="|c00106246"
    set udg_PlayerColors[12]="|c004E2A04"
endfunction

function InitTrig_Configuration takes nothing returns nothing
    set gg_trg_Configuration=CreateTrigger()
    call TriggerAddAction(gg_trg_Configuration, function Trig_ConfigurationActions)
endfunction

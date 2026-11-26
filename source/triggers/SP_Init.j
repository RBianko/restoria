function Trig_SP_InitActions takes nothing returns nothing
    // --------------------
    // Spell Power
    call SaveReal(YDHT, 'I00H', 0x7A49924C, 0.05)
    call SaveReal(YDHT, 'I000', 0x7A49924C, 0.10)
    call SaveReal(YDHT, 'I031', 0x7A49924C, 0.15)
    call SaveReal(YDHT, 'I02M', 0x7A49924C, 0.20)
    // --------------------
    // --------------------
    // Heal Power
    call SaveReal(YDHT, 'I00H', 0x8AD50ED0, 0.05)
    call SaveReal(YDHT, 'I02G', 0x8AD50ED0, 0.10)
    call SaveReal(YDHT, 'I00B', 0x8AD50ED0, 0.10)
    // --------------------
endfunction

function InitTrig_SP_Init takes nothing returns nothing
    set gg_trg_SP_Init=CreateTrigger()
    call TriggerAddAction(gg_trg_SP_Init, function Trig_SP_InitActions)
endfunction

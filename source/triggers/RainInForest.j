function Trig_RainInForestActions takes nothing returns nothing
    call AddWeatherEffectSaveLast(gg_rct_RainInForest2, 'RLlr')
    call EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
    call AddWeatherEffectSaveLast(gg_rct_RainInForest1, 'RLlr')
    call EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
    call AddWeatherEffectSaveLast(gg_rct_DruEffect, 'RAlr')
    call EnableWeatherEffect(GetLastCreatedWeatherEffect(), true)
    call SetMapMusicRandomBJ("music")
endfunction

function InitTrig_RainInForest takes nothing returns nothing
    set gg_trg_RainInForest=CreateTrigger()
    call TriggerRegisterTimerEventSingle(gg_trg_RainInForest, 1.00)
    call TriggerAddAction(gg_trg_RainInForest, function Trig_RainInForestActions)
endfunction

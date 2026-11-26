function Trig_TeleporterAnimationActions takes nothing returns nothing
    call SetUnitAnimation(gg_unit_h021_0252, "spell attack")
    call SetUnitAnimation(gg_unit_h021_0253, "spell attack")
    call SetUnitAnimation(gg_unit_h021_0324, "spell attack")
endfunction

function InitTrig_TeleporterAnimation takes nothing returns nothing
    set gg_trg_TeleporterAnimation=CreateTrigger()
    call TriggerRegisterTimerEventPeriodic(gg_trg_TeleporterAnimation, 1.17)
    call TriggerAddAction(gg_trg_TeleporterAnimation, function Trig_TeleporterAnimationActions)
endfunction

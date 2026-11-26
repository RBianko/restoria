function Trig_SovuhSkillsTPLoopActions takes nothing returns nothing
    call ConditionalTriggerExecute(gg_trg_SovuhSkillsTP)
endfunction

function InitTrig_SovuhSkillsTPLoop takes nothing returns nothing
    set gg_trg_SovuhSkillsTPLoop=CreateTrigger()
    call DisableTrigger(gg_trg_SovuhSkillsTPLoop)
    call TriggerRegisterTimerEventPeriodic(gg_trg_SovuhSkillsTPLoop, 22.00)
    call TriggerAddAction(gg_trg_SovuhSkillsTPLoop, function Trig_SovuhSkillsTPLoopActions)
endfunction

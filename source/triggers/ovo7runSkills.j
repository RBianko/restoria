function Trig_ovo7runSkillsActions takes nothing returns nothing
    call DisableTrigger(gg_trg_ovo7run1)
    call DisableTrigger(gg_trg_ovo7run2)
    call DisableTrigger(gg_trg_ovo7run3)
    call DisableTrigger(gg_trg_ovo7run4)
    call DisableTrigger(gg_trg_ovo7run5)
    call DisableTrigger(gg_trg_ovo7run6)
    call DisableTrigger(gg_trg_ovo7run7)
    call AddSpecialEffectLocBJ(GetRectCenter(gg_rct________________053), "Abilities\\Spells\\Human\\MarkOfChaos\\MarkOfChaosTarget.mdl")
    call TriggerSleepAction(0.10)
    call SetUnitPositionLoc(gg_unit_n00I_0434, GetRectCenter(gg_rct________________053))
endfunction

function InitTrig_ovo7runSkills takes nothing returns nothing
    set gg_trg_ovo7runSkills=CreateTrigger()
    call TriggerAddAction(gg_trg_ovo7runSkills, function Trig_ovo7runSkillsActions)
endfunction
